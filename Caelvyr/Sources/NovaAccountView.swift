import AppKit
import SwiftUI

@MainActor
private final class NovaAccountForm: ObservableObject {
    @Published var email: String
    @Published var password = ""
    @Published var ownerCode = ""
    @Published var refillCode = ""
    @Published var refillTokenAmount = 25_000
    @Published var errorMessage: String?
    @Published var statusMessage: String?

    init(email: String) {
        self.email = email
    }
}

@MainActor
struct NovaAccountView: View {
    @ObservedObject var store: NovaAccountStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var form: NovaAccountForm
    @State private var showsExistingAccountOptions = true
    @State private var ownerBarShimmers = false
    @State private var isRefillActionInProgress = false
    @State private var showsPlans = false
    @State private var generatedRefillCode: String?

    init(store: NovaAccountStore) {
        self.store = store
        _form = StateObject(wrappedValue: NovaAccountForm(email: store.email ?? ""))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: store.hasSession ? "person.crop.circle.badge.checkmark" : "person.crop.circle")
                    .font(.system(size: 26))
                    .foregroundStyle(CaelvyrTheme.deepViolet)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Caelvyr Account").font(.system(size: 17, weight: .bold, design: .rounded))
                    Text(store.usesCaelvyrCloud ? "Profile and usage" : "Direct provider selected")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
            }

            if store.hasSession {
                VStack(alignment: .leading, spacing: 8) {
                    Text(store.isGuest ? "GUEST PROFILE" : "SIGNED IN")
                        .font(.system(size: 10, weight: .bold)).foregroundStyle(CaelvyrTheme.deepViolet)
                    Text(store.isGuest ? "This device’s guest profile" : (store.email ?? "Caelvyr account"))
                        .font(.system(size: 13, weight: .medium))
                    if !store.usesCaelvyrCloud {
                        Label("Using \(store.aiProviderConfiguration.destination)", systemImage: store.aiProviderConfiguration.isLocalOllama ? "desktopcomputer" : "key.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(CaelvyrTheme.deepViolet)
                        Text("Direct requests go to the server in Preferences and bypass Caelvyr Cloud limits. Hosted providers may charge your account.")
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        HStack {
                            Label(store.isOwner ? "Owner profile · unlimited usage" :
                                  (store.hasVerifiedCreditBalance ? "Caelvyr \(store.cloudPlan.title)" : "Usage"),
                                  systemImage: store.isOwner ? "star.circle.fill" : "checkmark.seal.fill")
                            Spacer()
                            Button("Plans") { showsPlans = true }
                                .buttonStyle(.plain)
                                .popover(isPresented: $showsPlans) { CloudPlansView(store: store) }
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(CaelvyrTheme.deepViolet)
                        if !store.isOwner, let end = store.planExpiresAt {
                            Text("Expires \(end.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    if store.usesCaelvyrCloud && !store.isOwner {
                        if store.creditServiceUnavailable {
                            Text("Usage status unavailable. Sign-in and the server connection may need a moment to recover.")
                                .font(.system(size: 10)).foregroundStyle(.orange)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            if store.cloudPlan.hasFiveHourLimit {
                                usageWindowRow(
                                    title: "5-hour usage",
                                    percentage: store.fiveHourUsagePercent,
                                    resetAt: store.fiveHourResetAt
                                )
                            } else {
                                Label("No 5-hour cap", systemImage: "infinity")
                                    .font(.caption).foregroundStyle(CaelvyrTheme.deepViolet)
                            }
                            usageWindowRow(
                                title: "Weekly usage",
                                percentage: store.weeklyUsagePercent,
                                resetAt: store.weeklyResetAt
                            )
                            if store.hasRefillBalance {
                                Label("Refill balance available", systemImage: "bolt.circle.fill")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Color(red: 0.42, green: 0.25, blue: 0.78))
                                Text("Refill is used automatically when a usage limit is reached.")
                                    .font(.system(size: 9)).foregroundStyle(.secondary)
                            }
                            if store.isRefreshingCreditBalance {
                                ProgressView().controlSize(.small).scaleEffect(0.7)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            }
                            Text("Usage is estimated from text length because NOVA V8 doesn’t report token counts. Rapid is 1×, Precision is 1.5× and Agent is 2×. A refill balance is used automatically when a limit is reached.")
                                .font(.system(size: 9)).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } else if store.usesCaelvyrCloud && store.isOwner {
                        ownerUsageMeter
                    }
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .caelvyrCard(radius: 14)

                if !store.isOwner {
                    ownerCodeSection
                    refillCodeSection
                    if store.isGuest {
                        DisclosureGroup("Restore owner access across devices", isExpanded: $showsExistingAccountOptions) {
                            existingAccountSection
                                .padding(.top, 8)
                        }
                        .font(.system(size: 11, weight: .medium))
                    }
                } else {
                    refillCodeGeneratorSection
                }

                if let message = store.statusMessage {
                    Label(message, systemImage: store.isOwner ? "checkmark.seal.fill" : "info.circle")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(store.isOwner ? CaelvyrTheme.deepViolet : Color.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let message = form.statusMessage {
                    Label(message, systemImage: "checkmark.circle.fill")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.green)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let errorMessage = form.errorMessage {
                    Text(errorMessage).font(.system(size: 10)).foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack {
                    Spacer()
                    Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
                    if !store.isGuest {
                        Button("Sign out", role: .destructive) {
                            Task { await store.signOut(); dismiss() }
                        }
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    if store.needsSessionUnlock {
                        Text("Your saved profile couldn’t be read. Unlock it to keep using the same account.")
                            .font(.caption).fixedSize(horizontal: false, vertical: true)
                        Button("Unlock saved profile…") {
                            store.restoreSessionIfNeeded(interactive: true)
                            if store.needsSessionUnlock {
                                form.errorMessage = "Keychain didn’t open the profile. Try again or sign in."
                            } else {
                                form.errorMessage = nil
                                Task { await store.refreshOverviewIfNeeded() }
                            }
                        }
                    } else {
                        Text("Use Caelvyr as a guest without creating an account. Your guest profile is created automatically when you chat.")
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    ownerCodeSection
                    refillCodeSection
                    CaelvyrRule()
                    existingAccountSection
                }

                if let errorMessage = form.errorMessage {
                    Text(errorMessage).font(.system(size: 10)).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                }

                HStack {
                    Spacer()
                    Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                }
            }
        }
        .padding(20)
        .frame(width: 370)
        .caelvyrPanel()
        .task {
            store.restoreSessionIfNeeded()
            if store.usesCaelvyrCloud { await store.refreshOverviewIfNeeded() }
            else { await store.refreshOwnerStatus() }
        }
        .onChange(of: store.hasSession) { signedIn in
            if signedIn && !store.isGuest { dismiss() }
        }
        .onChange(of: store.isGuest) { isGuest in
            if store.hasSession && !isGuest { dismiss() }
        }
    }

    private var existingAccountSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            Button {
                form.errorMessage = nil
                do {
                    try store.beginGoogleSignIn()
                } catch {
                    form.errorMessage = error.localizedDescription
                }
            } label: {
                Label("Continue with Google", systemImage: "globe")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(LavenderButtonStyle())
            .disabled(store.isWorking || store.isGoogleSignInInProgress)

            Text("If your one-time owner code was used on another device, sign in with the Google account registered as the Caelvyr owner. Owner access follows that account across Macs and app updates.")
                .font(.system(size: 10)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            TextField("Email address", text: $form.email)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
            SecureField("Password", text: $form.password)
                .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("Sign in") { Task { await submit() } }
                    .keyboardShortcut(.defaultAction)
                    .disabled(store.isWorking || store.isGoogleSignInInProgress || form.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || form.password.isEmpty)
            }
        }
    }

    private func usageWindowRow(title: String, percentage: Int, resetAt: Date?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.system(size: 10, weight: .medium))
                Spacer()
                Text("\(percentage)% used")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            ProgressView(value: Double(percentage), total: 100)
                .tint(percentage >= 90 ? .orange : CaelvyrTheme.deepViolet)
            Text(resetAt.map { "Next usage expires \(relativeResetText($0))" } ?? "No recent usage")
                .font(.system(size: 9)).foregroundStyle(.secondary)
        }
    }

    private var ownerUsageMeter: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: .white.opacity(0.95), radius: ownerBarShimmers ? 8 : 3)
                    .scaleEffect(ownerBarShimmers ? 1.18 : 0.92)
                    .rotationEffect(.degrees(ownerBarShimmers ? -5 : 5))
                    .animation(.easeInOut(duration: 0.38).repeatForever(autoreverses: true), value: ownerBarShimmers)
                Text("OWNER POWER")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.0)
                    .foregroundStyle(Color(red: 0.38, green: 0.22, blue: 0.65))
                Spacer()
                Text("∞")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.47, green: 0.23, blue: 0.82))
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.91, green: 0.85, blue: 0.99))
                    Capsule()
                        .fill(LinearGradient(
                            colors: [
                                Color(red: 0.48, green: 0.25, blue: 0.84),
                                Color(red: 0.66, green: 0.40, blue: 0.96),
                                Color(red: 0.46, green: 0.23, blue: 0.82)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                        .shadow(color: Color.purple.opacity(ownerBarShimmers ? 0.48 : 0.24), radius: ownerBarShimmers ? 10 : 5)
                    LinearGradient(
                        colors: [.clear, .white.opacity(0.95), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 42)
                    .offset(x: ownerBarShimmers ? geometry.size.width : -42)
                    .blendMode(.screen)
                    .animation(.linear(duration: 2.2).repeatForever(autoreverses: false), value: ownerBarShimmers)
                }
                .clipShape(Capsule())
            }
            .frame(height: 9)

            Text("Unlimited usage · requests still have a brief anti-spam limit")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color(red: 0.43, green: 0.39, blue: 0.49))
        }
        .padding(11)
        .background {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(LinearGradient(
                    colors: [.white, Color(red: 0.98, green: 0.96, blue: 1.0)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .overlay {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(Color(red: 0.72, green: 0.60, blue: 0.88).opacity(0.26), lineWidth: 1)
                }
                .shadow(color: .white.opacity(0.78), radius: ownerBarShimmers ? 10 : 5, y: 1)
                .shadow(color: .purple.opacity(0.12), radius: 11, y: 3)
        }
        .onAppear { ownerBarShimmers = true }
        .onDisappear { ownerBarShimmers = false }
    }

    private func relativeResetText(_ date: Date) -> String {
        RelativeDateTimeFormatter().localizedString(for: date, relativeTo: Date())
    }

    private var ownerCodeSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("OWNER PROFILE")
                .font(.system(size: 10, weight: .bold)).foregroundStyle(CaelvyrTheme.deepViolet)
            HStack(spacing: 8) {
                SecureField("One-time owner access code", text: $form.ownerCode)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.oneTimeCode)
                    .autocorrectionDisabled()
                Button("Paste", systemImage: "doc.on.clipboard") {
                    pasteOwnerCode()
                }
                .buttonStyle(LavenderButtonStyle())
                .help("Paste the owner access code from the clipboard")
                .accessibilityLabel("Paste owner access code")
            }
            Button {
                Task { await redeemOwnerCode() }
            } label: {
                Label("Activate owner profile", systemImage: "star.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(LavenderButtonStyle())
            .disabled(store.isWorking || form.ownerCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private var refillCodeSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("REFILL CODE")
                .font(.system(size: 10, weight: .bold)).foregroundStyle(CaelvyrTheme.deepViolet)
            Text("A one-use code adds refill tokens to your balance. They’re used automatically when a usage limit is reached.")
                .font(.system(size: 10)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                TextField("CVR-…", text: $form.refillCode)
                    .textFieldStyle(.roundedBorder)
                    .textCase(.uppercase)
                    .autocorrectionDisabled()
                Button("Paste", systemImage: "doc.on.clipboard") {
                    pasteRefillCode()
                }
                .buttonStyle(LavenderButtonStyle())
                .help("Paste a Caelvyr refill code")
            }
            Button {
                Task { await redeemRefillCode() }
            } label: {
                Label("Redeem refill", systemImage: "arrow.down.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(LavenderButtonStyle())
            .disabled(isRefillActionInProgress || form.refillCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private var refillCodeGeneratorSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("SHARE A REFILL")
                .font(.system(size: 10, weight: .bold)).foregroundStyle(CaelvyrTheme.deepViolet)
            Text("Generate a one-use code for a friend. Copy it now; it can’t be shown again after you close Account.")
                .font(.system(size: 10)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Picker("Refill size", selection: $form.refillTokenAmount) {
                Text("10,000").tag(10_000)
                Text("25,000").tag(25_000)
                Text("50,000").tag(50_000)
                Text("100,000").tag(100_000)
            }
            .pickerStyle(.menu)
            Button {
                Task { await generateRefillCode() }
            } label: {
                Label(generatedRefillCode == nil ? "Generate refill code" : "Generate another code", systemImage: "ticket")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(LavenderButtonStyle())
            .disabled(isRefillActionInProgress)

            if let generatedRefillCode {
                HStack(spacing: 7) {
                    TextField("Generated code", text: .constant(generatedRefillCode))
                        .textFieldStyle(.roundedBorder)
                        .textSelection(.enabled)
                        .font(.system(size: 10, design: .monospaced))
                    Button("Copy", systemImage: "doc.on.doc") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(generatedRefillCode, forType: .string)
                        form.statusMessage = "Copied. Share this code with your friend."
                    }
                    .buttonStyle(LavenderButtonStyle())
                    .help("Copy the new refill code")
                }
            }
        }
    }

    private func pasteOwnerCode() {
        form.errorMessage = nil
        guard let pastedCode = NSPasteboard.general.string(forType: .string) else {
            form.errorMessage = "The clipboard does not contain plain text."
            return
        }
        form.ownerCode = pastedCode.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func pasteRefillCode() {
        form.errorMessage = nil
        guard let pastedCode = NSPasteboard.general.string(forType: .string) else {
            form.errorMessage = "The clipboard does not contain plain text."
            return
        }
        form.refillCode = pastedCode.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @MainActor
    private func submit() async {
        form.errorMessage = nil
        do {
            try await store.signIn(email: form.email, password: form.password)
            dismiss()
        } catch {
            form.errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func redeemOwnerCode() async {
        form.errorMessage = nil
        do {
            try await store.redeemOwnerCode(form.ownerCode)
            form.ownerCode = ""
            await store.refreshOwnerStatus()
            await store.refreshCreditBalance()
        } catch {
            form.errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func redeemRefillCode() async {
        form.errorMessage = nil
        form.statusMessage = nil
        isRefillActionInProgress = true
        defer { isRefillActionInProgress = false }
        do {
            try await store.redeemRefillCode(form.refillCode)
            form.refillCode = ""
            form.statusMessage = "Refill added. It will be used if you reach a usage limit."
        } catch {
            form.errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func generateRefillCode() async {
        form.errorMessage = nil
        form.statusMessage = nil
        generatedRefillCode = nil
        isRefillActionInProgress = true
        defer { isRefillActionInProgress = false }
        do {
            generatedRefillCode = try await store.createRefillCode(tokenAmount: form.refillTokenAmount)
            form.statusMessage = "Code created for \(form.refillTokenAmount.formatted()) tokens. Copy and send it to your friend."
        } catch {
            form.errorMessage = error.localizedDescription
        }
    }
}

enum CloudCheckoutError: Error { case unavailable }

struct CloudStorefront: Decodable {
    struct Checkout: Decodable {
        let id: String
        let qr: URL
        let until: String
        let tier: String
        let amountFen: Int
        let currency: String
        let period: String

        @MainActor func matches(_ plan: CloudPlan, now: Date = Date()) -> Bool {
            guard let expiry = NovaAccountStore.parseServerDate(until) else { return false }
            return !id.isEmpty && plan != .free && tier == plan.rawValue &&
                currency == "CNY" && period == "MONTH" && amountFen == plan.priceFen &&
                expiry > now && qr.scheme == "https" && qr.host?.hasSuffix(".alipay.com") == true &&
                qr.user == nil && qr.password == nil && qr.port == nil
        }
    }
    struct Order: Decodable, Identifiable {
        let id: String
        let tier: String
        let status: String
        let created_at: String
    }
    let plan: String
    let available: [String]
    let pending: String?
    let checkout: Checkout?
    let orders: [Order]
}

@MainActor
private struct CloudPlansView: View {
    @ObservedObject var store: NovaAccountStore
    @State private var catalog: CloudStorefront?
    @State private var checkout: CloudStorefront.Checkout?
    @State private var busy = false
    @State private var message: String?
    @State private var command = "catalog"
    @State private var revision = 0
    @State private var history = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Caelvyr Cloud").font(.headline)
                Spacer()
                if busy { ProgressView().controlSize(.small) }
            }
            if let checkout, let selected = CloudPlan(rawValue: checkout.tier) {
                Text("Caelvyr \(selected.title) · ¥\(checkout.amountFen / 100)")
                    .font(.subheadline.bold())
                Text("Scan with Alipay · One month · No auto-renewal")
                if let email = store.email {
                    Text("For \(email)").foregroundStyle(.secondary).lineLimit(1)
                }
                AsyncImage(url: checkout.qr) { phase in
                    if let image = phase.image {
                        image.resizable().interpolation(.none).scaledToFit()
                    } else if phase.error != nil {
                        Link("View Alipay QR code", destination: checkout.qr)
                    } else {
                        ProgressView()
                    }
                }
                .frame(width: 210, height: 210).background(Color.white)
                .frame(maxWidth: .infinity)
                if let end = NovaAccountStore.parseServerDate(checkout.until) {
                    Text("Code expires \(end.formatted(date: .abbreviated, time: .shortened))")
                }
                Text("After payment, check your plan here. If confirmation takes a moment, avoid paying again.")
                Button("Check payment") { run("refresh") }.disabled(busy)
            } else {
                ForEach(CloudPlan.allCases, id: \.rawValue) { plan in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(plan.title).fontWeight(.semibold)
                            if !store.isOwner && (catalog?.plan ?? (store.hasVerifiedCreditBalance ? store.cloudPlan.rawValue : "")) == plan.rawValue {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(CaelvyrTheme.violet).accessibilityLabel("Current plan")
                            }
                            Spacer()
                            Text(plan.price).fontWeight(.medium)
                        }
                        Text(plan.allowance).foregroundStyle(.secondary)
                        if catalog?.available.contains(plan.rawValue) == true {
                            Button(catalog?.pending == plan.rawValue ? "Resume Alipay checkout" : "Buy \(plan.title) with Alipay") {
                                run(plan.rawValue)
                            }.disabled(busy)
                        }
                    }
                }
                Text("CNY · One calendar month · No auto-renewal. Short anti-spam limits apply. You can buy again after expiry.")
                    .foregroundStyle(.secondary)
                Divider()
                if store.isGuest || !store.hasSession {
                    Text("Sign in with a verified account to buy a plan.")
                } else if store.isOwner {
                    Text("Your owner account already includes all benefits.")
                } else {
                    if catalog?.pending != nil {
                        Text("A checkout is pending. Refresh after paying or resume the same checkout.")
                    } else if catalog?.plan == "free", catalog?.available.isEmpty == true {
                        Text("No plans are on sale right now.")
                    }
                    HStack {
                        Button("Refresh") { run("catalog") }.disabled(busy)
                        if let orders = catalog?.orders, !orders.isEmpty {
                            Button(history ? "Hide history" : "Recent checkouts") { history.toggle() }
                        }
                    }
                    if history {
                        ForEach(catalog?.orders ?? []) { order in
                            HStack {
                                Text(order.tier.capitalized)
                                if let date = NovaAccountStore.parseServerDate(order.created_at) {
                                    Text(date, style: .date)
                                }
                                Spacer()
                                Text(order.status)
                            }.help("Checkout reference " + order.id)
                        }
                    }
                }
            }
            if let message { Text(message).foregroundStyle(.secondary) }
        }
        .font(.caption)
        .fixedSize(horizontal: false, vertical: true)
        .padding(16).frame(width: 346)
        .task(id: revision) { await execute(command) }
    }

    private func run(_ action: String) {
        busy = true
        command = action
        revision += 1
    }

    private func execute(_ action: String) async {
        guard store.hasSession, !store.isGuest, !store.isOwner else { return }
        busy = true
        message = nil
        defer { busy = false }
        do {
            let tier = CloudPlan(rawValue: action)
            let result = try await request(tier == nil ? action : "checkout", tier)
            catalog = result
            if let entry = result.checkout { checkout = entry }
            if result.plan != "free" || result.pending == nil {
                checkout = nil
                await store.refreshCreditBalance()
                if result.plan != "free" { message = "Your \(result.plan.capitalized) access is verified." }
                if action == "refresh" && result.plan == "free" { run("catalog") }
                return
            }
            if checkout == nil { return }
            busy = false
            message = "Waiting for Alipay confirmation…"
            for delay in [4, 5, 7, 10, 15, 20] {
                try await Task.sleep(nanoseconds: UInt64(delay) * 1_000_000_000)
                let check = try await request("refresh", nil)
                if check.plan != "free" || check.pending == nil {
                    checkout = nil
                    catalog = check
                    await store.refreshCreditBalance()
                    if check.plan == "free" { run("catalog") }
                    else { message = "Your \(check.plan.capitalized) access is verified." }
                    return
                }
            }
            message = "Still pending. Use Check payment again later."
        } catch {
            guard !Task.isCancelled else { return }
            catalog = nil
            checkout = nil
            message = error is CloudCheckoutError
                ? "Alipay checkout isn’t available yet. You can continue using your current plan."
                : "Unable to confirm Alipay status. Refresh before trying another payment."
        }
    }

    private func request(_ action: String, _ tier: CloudPlan?) async throws -> CloudStorefront {
        let token = try await store.accessTokenForRequest()
        guard store.hasSession, !store.isGuest else { throw URLError(.userAuthenticationRequired) }
        var request = URLRequest(url: URL(string: "https://nova-v8.vercel.app/api/billing")!)
        request.httpMethod = "POST"
        request.timeoutInterval = 35
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var body = ["action": action]
        body["tier"] = tier?.rawValue
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await NovaNetworkSession.shared.data(for: request)
        try Task.checkCancellation()
        guard store.session?.accessToken == token, let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        if http.statusCode == 404 || (http.statusCode == 503 &&
            (try? JSONDecoder().decode([String: String].self, from: data))?["code"] == "CHECKOUT_UNAVAILABLE") {
            throw CloudCheckoutError.unavailable
        }
        guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
        let result = try JSONDecoder().decode(CloudStorefront.self, from: data)
        if let entry = result.checkout {
            guard let tier, result.plan == "free", result.pending == tier.rawValue, entry.matches(tier) else {
                throw URLError(.badServerResponse)
            }
        }
        return result
    }
}
