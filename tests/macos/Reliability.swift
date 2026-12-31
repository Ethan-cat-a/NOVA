import Foundation
import Sparkle

// Runs without loading chat history, making network requests or asking macOS for permissions.
@main
struct Reliability {
    @MainActor
    static func testGitSummary() async throws {
        let scope = UUID().uuidString
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(scope, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let library = DocumentLibraryStore.shared
        library.selectSpace(scope)
        defer {
            library.selectSpace(OrbitSpace.active(.standard).scope)
            UserDefaults.standard.removeObject(forKey: "com.novatech.NOVACompanion.documentFolders.v1" + scope)
            try? FileManager.default.removeItem(at: root)
        }
        for arguments in [["init", "-q"], ["commit", "--allow-empty", "-qm", "Git summary fixture"]] {
            let git = Process()
            git.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            git.environment = ["HOME": root.path, "GIT_CONFIG_NOSYSTEM": "1", "PATH": "/usr/bin:/bin"]
            git.arguments = ["-C", root.path, "-c", "user.name=Fixture", "-c", "user.email=test@example.invalid",
                             "-c", "core.hooksPath=/dev/null"] + arguments
            try git.run()
            git.waitUntilExit()
            precondition(git.terminationStatus == 0)
        }
        try Data("fixture".utf8).write(to: root.appendingPathComponent("Pending.swift"))
        try library.addFolders(at: [root])
        let summary = try await library.retrieveGitSummary()
        precondition(summary.contains("?? Pending.swift") && summary.contains("Git summary fixture"))
        print("Read-only Git summary with an untracked file and latest commit passed.")
    }

    @MainActor
    static func main() async throws {
        try await testGitSummary()
        try await ClipboardTests.run()
        try await OrbitTests.run()
        try await PerkTests.run()
        try await CaptureTests.run()
        for granted in [false, true] {
            for explicit in [false, true] {
                var operations = [PointerRequest.Operation]()
                do {
                    try await ComputerUse.verifyAccess(requestIfMissing: explicit) { operation in
                        operations.append(operation)
                        if !granted { throw PointerPermissionError.accessRequired }
                    }
                    precondition(granted)
                } catch PointerPermissionError.accessRequired {
                    precondition(!granted)
                }
                precondition(operations == (!granted && explicit ? [.status, .prompt] : [.status]))
            }
        }
        enum Unavailable: Error { case disconnected }
        var calls = 0
        do {
            try await ComputerUse.verifyAccess(requestIfMissing: true) { _ in
                calls += 1
                throw Unavailable.disconnected
            }
            fatalError("A failed helper connection must not grant access")
        } catch Unavailable.disconnected { precondition(calls == 1) }
        print("Pointer checks passed with simulated replies. Only a deliberate request can prompt.")

        func planResponse(_ json: String) throws -> TokenStatusResponse {
            try JSONDecoder().decode(TokenStatusResponse.self, from: Data(json.utf8))
        }
        let pro = try planResponse(#"{"plan":"pro","limit_5h":null,"limit_7d":2500000,"plan_expires_at":"2027-02-01T00:00:00Z"}"#)
        precondition(pro.cloudPlan == .pro && !pro.cloudPlan.hasFiveHourLimit && pro.planExpiresAt != nil)
        let plus = try planResponse(#"{"plan":"plus","limit_5h":200000,"limit_7d":500000}"#)
        precondition(plus.cloudPlan == .plus && plus.cloudPlan.hasFiveHourLimit)
        let legacy = try planResponse(#"{"limit_5h":100000,"limit_7d":250000}"#)
        let unknown = try planResponse(#"{"plan":"other"}"#)
        precondition(legacy.cloudPlan == .free && unknown.cloudPlan == .free)
        precondition(CloudPlan.plus.price == "¥1 / month" && CloudPlan.pro.price == "¥10 / month")
        let instant = Date(timeIntervalSince1970: 1_800_000_000)
        for plan in [CloudPlan.plus, .pro] {
            let other: CloudPlan = plan == .plus ? .pro : .plus
            let checkout = CloudStorefront.Checkout(id: "fixture", qr: URL(string: "https://mobilecodec.alipay.com/show.htm?code=test")!,
                until: "2028-01-01T00:00:00.000Z", tier: plan.rawValue, amountFen: plan.priceFen, currency: "CNY", period: "MONTH")
            precondition(checkout.matches(plan, now: instant))
            precondition(!checkout.matches(other, now: instant))
            let expiry = ISO8601DateFormatter().date(from: "2028-01-01T00:00:00Z")!
            precondition(checkout.matches(plan, now: expiry.addingTimeInterval(-1)))
            precondition(!checkout.matches(plan, now: expiry))
            let mismatch = CloudStorefront.Checkout(id: checkout.id, qr: checkout.qr, until: checkout.until,
                tier: plan.rawValue, amountFen: other.priceFen, currency: "CNY", period: "MONTH")
            precondition(!mismatch.matches(plan, now: instant))
        }
        let customer = BillingAudience.account("billing@example.invalid")
        func offers(_ plan: String, pending: String? = nil) -> CloudStorefront {
            CloudStorefront(expires: nil, plan: plan, available: ["free", "plus", "pro"],
                            pending: pending, checkout: nil, orders: [])
        }
        let open = offers("free")
        precondition(customer.offer(for: .free, catalog: open) == .current)
        precondition(BillingAudience.guest.offer(for: .free, catalog: open) == .stayFree)
        for tier in [CloudPlan.plus, .pro] {
            let other = tier == .plus ? CloudPlan.pro : .plus
            precondition(customer.offer(for: tier, catalog: nil) == .unknown)
            precondition(customer.offer(for: tier, catalog: open) == .buy)
            precondition(customer.offer(for: tier, catalog: offers(tier.rawValue)) == .current)
            precondition(customer.offer(for: tier, catalog: offers("free", pending: tier.rawValue)) == .resume)
            precondition(BillingAudience.guest.offer(for: tier, catalog: open) == .signIn)
            for restricted in [BillingAudience.direct, .owner] {
                precondition(!restricted.canCheck)
                guard case .status = restricted.offer(for: tier, catalog: open) else { fatalError("Unexpected offer") }
            }
            for blocked in [offers("free", pending: other.rawValue), offers("owner"), offers(other.rawValue), offers("unknown")] {
                let action = customer.offer(for: tier, catalog: blocked)
                precondition(action != .buy && action != .resume)
            }
        }
        print("Cloud plan actions, checkout amounts, expiry, Pro weekly-only status and legacy defaults passed.")

        let status = UpdaterStatus()
        status.beginCheck()
        precondition(status.isChecking)
        status.dismiss()
        precondition(!status.isChecking && status.message == nil)
        status.beginCheck()
        status.foundUpdate(version: "3.2.2", description: "• New version", format: "plain-text")
        precondition(status.hasReleaseNotes && status.hasAvailableUpdate && !status.isChecking)
        for code: SUError in [.installationCanceledError, .installationAuthorizeLaterError, .runningFromDiskImageError,
                              .runningTranslocated, .validationError, .signatureError, .downloadError] {
            status.beginCheck()
            status.finishFailure(NSError(domain: SUSparkleErrorDomain, code: Int(code.rawValue)))
            precondition(!status.isChecking && !status.hasAvailableUpdate)
            if code == .installationCanceledError || code == .installationAuthorizeLaterError {
                precondition(status.message == nil && !status.isError)
            } else {
                precondition(status.message != nil && status.isError)
            }
        }
        status.beginCheck()
        status.finishUpToDate()
        precondition(!status.isChecking && !status.isError)
        status.dismiss()
        print("Update availability, note display, cancellation, errors and recovery passed.")

        for status in [400, 401, 403, 408, 429, 500, 503] {
            precondition(NovaAccountStore.refreshRejected(status: status, code: "refresh_token_not_found") == [400,401,403].contains(status))
            precondition(!NovaAccountStore.refreshRejected(status: status, code: "request_timeout"))
            precondition(!NovaAccountStore.refreshRejected(status: status, code: nil))
        }
        precondition(!AppDelegate.snapOpen(exposed: 212, travel: 425))
        precondition(AppDelegate.snapOpen(exposed: 212.5, travel: 425))
        precondition(AppDelegate.snapOpen(exposed: 425, travel: 425))
        print("Session error classification and drawer thresholds passed.")

        try await AgentRunTests.run()

        let stream = NovaResponseStreamBuffer()
        stream.append("")
        stream.append("Hello")
        precondition(stream.text == "Hello")
        let chunk = "中👩🏽‍💻e\u{301}\n"
        for _ in 0..<3000 { stream.append(chunk) }
        let expected = "Hello" + String(repeating: chunk, count: 3000)
        precondition(stream.completeText.utf8.elementsEqual(expected.utf8))
        stream.flush()
        stream.flush()
        precondition(stream.text.utf8.elementsEqual(expected.utf8))
        stream.append("done")
        try await Task.sleep(nanoseconds: 180_000_000)
        precondition(stream.text == expected + "done")
        print("Immediate first text and lossless streaming passed for \(stream.text.utf8.count) UTF-8 bytes.")
    }
}
