import SwiftUI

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
    let expires: String?
    let plan: String
    let available: [String]
    let pending: String?
    let checkout: Checkout?
    let orders: [Order]
}

// Never infer purchase eligibility from cached usage or a locally displayed price.
enum BillingAudience: Hashable {
    case guest, owner, direct, account(String)

    var canCheck: Bool {
        if case .account = self { return true }
        return false
    }

    func offer(for tier: CloudPlan, catalog: CloudStorefront?) -> PlanOffer {
        switch self {
        case .guest: return tier == .free ? .stayFree : .signIn
        case .direct: return .status("Cloud only")
        case .owner: return .status("Included with Owner")
        case .account:
            guard let catalog else { return .unknown }
            if catalog.plan == "owner" { return .status("Included with Owner") }
            if catalog.plan == tier.rawValue { return .current }
            guard let active = CloudPlan(rawValue: catalog.plan) else { return .unknown }
            if active != .free {
                return .status(tier == .free ? "Resumes after expiry" : "Switch after expiry")
            }
            guard tier != .free, catalog.available.contains(tier.rawValue) else {
                return .status(catalog.pending == nil ? "Unavailable" : "Checkout pending")
            }
            if let pending = catalog.pending {
                return pending == tier.rawValue ? .resume : .status("Checkout pending")
            }
            return .buy
        }
    }
}

enum PlanOffer: Equatable {
    case stayFree, signIn, current, buy, resume, unknown, status(String)
}

@MainActor
struct CloudPlansView: View {
    @ObservedObject var store: NovaAccountStore
    let compact: Bool

    private var audience: BillingAudience {
        if !store.usesCaelvyrCloud { return .direct }
        if store.isOwner { return .owner }
        guard store.hasSession, !store.isGuest, let email = store.email, !email.isEmpty else { return .guest }
        return .account(email)
    }

    var body: some View {
        BillingSheet(store: store, audience: audience, compact: compact)
            // Discard old orders and QR codes when the signed-in profile changes.
            .id(audience)
            .onAppear { if store.usesCaelvyrCloud { store.restoreSessionIfNeeded() } }
    }
}

@MainActor
private struct BillingSheet: View {
    @ObservedObject var store: NovaAccountStore
    let audience: BillingAudience
    let compact: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Page: Hashable {
        case plans, signIn(CloudPlan), history, payment
    }

    @State private var page = Page.plans
    @State private var catalog: CloudStorefront?
    @State private var activated: CloudPlan?
    @State private var busy = false
    @State private var message: String?
    @State private var command = "catalog"
    @State private var revision = 0
    @State private var checkout: CloudStorefront.Checkout?

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Group {
                switch page {
                case .plans:
                    PlanComparison(compact: compact, audience: audience, catalog: catalog,
                                   busy: busy, activated: activated, select: select)
                case .signIn(let plan):
                    PlanSignIn(store: store, plan: plan)
                case .history:
                    history
                case .payment:
                    if let checkout {
                        PaymentView(checkout: checkout, email: store.email ?? "", busy: busy) {
                            run("refresh")
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id(page)
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 12)))
            if page == .plans || page == .payment {
                footer
            }
        }
        .frame(width: compact ? 398 : 882, height: compact ? 616 : 554)
        .background(LinearGradient(colors: [CaelvyrTheme.control, .white, .white],
                                   startPoint: .top, endPoint: .bottom))
        .foregroundStyle(CaelvyrTheme.ink)
        .environment(\.colorScheme, .light)
        .tint(CaelvyrTheme.violet)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.23), value: page)
        .task(id: revision) {
            let action = command
            // Reappearance may reload the catalog, but never replay a purchase.
            command = "catalog"
            await execute(action)
        }
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            if page == .plans {
                HStack(spacing: 7) {
                    CaelvyrLogo(size: 24)
                    Text("Caelvyr").font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("Billing").foregroundStyle(CaelvyrTheme.secondaryInk)
                }
            } else {
                Button { back() } label: { Label("All plans", systemImage: "chevron.left") }
                    .buttonStyle(LavenderButtonStyle())
            }
            Spacer()
            if busy { ProgressView().controlSize(.small) }
            if page == .plans && audience.canCheck {
                if let orders = catalog?.orders, !orders.isEmpty {
                    Button { page = .history } label: { Label("History", systemImage: "clock") }
                        .disabled(busy).help("Recent checkouts")
                }
                Button { run("catalog") } label: {
                    Image(systemName: "arrow.clockwise").frame(width: 24, height: 28)
                }
                .disabled(busy).accessibilityLabel("Refresh plans and payment status")
                .help("Refresh plans and payment status")
            }
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 11, weight: .bold))
                    .frame(width: 28, height: 28).background(.black.opacity(0.06), in: Circle())
            }
            .keyboardShortcut(.cancelAction)
            .accessibilityLabel("Close plans and billing")
        }
        .buttonStyle(.plain)
        .font(.system(size: 12, weight: .medium))
        .padding(.horizontal, compact ? 15 : 22)
        .frame(height: 54)
    }

    private var history: some View {
        VStack(spacing: 16) {
            Text("Recent checkouts").font(.title.bold())
            ForEach(catalog?.orders ?? []) { order in
                HStack {
                    Text(order.tier.capitalized).fontWeight(.semibold)
                    if let date = NovaAccountStore.parseServerDate(order.created_at) {
                        Text(date, style: .date).foregroundStyle(CaelvyrTheme.secondaryInk)
                    }
                    Spacer()
                    Text(order.status).foregroundStyle(CaelvyrTheme.deepViolet)
                }
                .font(.callout).padding(14).caelvyrCard(radius: 14)
                .help("Checkout reference " + order.id)
            }
        }
        .frame(maxWidth: 500).padding(.horizontal, 18)
    }

    private var footerText: String {
        if let message { return message }
        switch audience {
        case .guest: return "Sign in to buy a plan. You can keep using Free as a guest."
        case .owner: return "Owner access is unlimited. All plan benefits are included."
        case .direct: return "These plans apply to Caelvyr Cloud. Your direct provider settings won’t change."
        case .account:
            if busy { return "Checking with Alipay…" }
            if catalog?.plan == "owner" { return "Owner access is unlimited." }
            if catalog?.pending != nil { return "Payment pending. If you’ve paid, refresh before trying again." }
            if let end = NovaAccountStore.parseServerDate(catalog?.expires),
               let name = catalog?.plan, name != "free" {
                return "\(name.capitalized) active until \(end.formatted(date: .abbreviated, time: .shortened)). You can buy again after expiry."
            }
            if catalog?.plan == "free", catalog?.available.isEmpty == true { return "No plans are on sale right now." }
            return "Prices in CNY. Short anti-spam limits apply to every plan."
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Image(systemName: audience == .owner ? "bolt.fill" : "info.circle")
            Text(footerText).fixedSize(horizontal: false, vertical: true)
            if audience.canCheck && page == .plans && catalog == nil && !busy {
                Button("Retry") { run("catalog") }.buttonStyle(LavenderButtonStyle())
            }
        }
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(CaelvyrTheme.secondaryInk)
        .padding(.horizontal, 18)
        .frame(minHeight: 48)
    }

    private func select(_ tier: CloudPlan) {
        guard !busy else { return }
        switch audience.offer(for: tier, catalog: catalog) {
        case .stayFree: dismiss()
        case .signIn: page = .signIn(tier)
        case .buy, .resume: run(tier.rawValue)
        default: break
        }
    }

    private func back() {
        if page == .payment {
            checkout = nil
            run("catalog")
        }
        page = .plans
    }

    private func run(_ action: String) {
        busy = true
        command = action
        revision += 1
    }

    private func execute(_ action: String) async {
        guard audience.canCheck else { return }
        busy = true
        message = nil
        defer { if !Task.isCancelled { busy = false } }
        do {
            let previousPending = catalog?.pending
            let tier = CloudPlan(rawValue: action)
            var result = try await request(tier == nil ? action : "checkout", tier)
            if let entry = result.checkout {
                checkout = entry
                page = .payment
            }
            catalog = result
            if checkout != nil && result.pending != nil && result.plan == "free" {
                busy = false
                message = "Waiting for Alipay confirmation…"
                for delay in [4, 5, 7, 10, 15, 20] {
                    try await Task.sleep(nanoseconds: UInt64(delay) * 1_000_000_000)
                    result = try await request("refresh", nil)
                    if result.plan != "free" || result.pending == nil { break }
                }
                if result.plan == "free", result.pending != nil {
                    message = "Still pending. Check payment again later."
                    return
                }
                busy = true
            }
            let requested = checkout?.tier ?? previousPending
            if let plan = CloudPlan(rawValue: result.plan), plan != .free, plan.rawValue == requested {
                activated = plan
            } else {
                activated = nil
            }
            message = nil
            checkout = nil
            if page == .payment { page = .plans }
            // Refresh responses omit sale offers. Only catalog requests may refill them.
            if result.plan == "free", result.pending == nil, action != "catalog" {
                result = try await request("catalog", nil)
            }
            catalog = result
            busy = false
            if !store.hasVerifiedCreditBalance || store.cloudPlan.rawValue != result.plan || activated != nil {
                await store.refreshCreditBalance()
            }
        } catch {
            guard !Task.isCancelled else { return }
            activated = nil
            catalog = nil
            checkout = nil
            page = .plans
            message = error is CloudCheckoutError
                ? "Alipay checkout is unavailable. You can keep using your current plan."
                : "Unable to confirm Alipay status. Refresh before trying another payment."
        }
    }

    private func request(_ action: String, _ tier: CloudPlan?) async throws -> CloudStorefront {
        try Task.checkCancellation()
        guard case .account(let email) = audience, store.email == email, !store.isGuest,
              store.usesCaelvyrCloud, !store.isOwner else { throw URLError(.userAuthenticationRequired) }
        let token = try await store.accessTokenForRequest()
        try Task.checkCancellation()
        guard store.email == email, !store.isGuest, store.session?.accessToken == token else {
            throw URLError(.userAuthenticationRequired)
        }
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

private struct PaymentView: View {
    let checkout: CloudStorefront.Checkout
    let email: String
    let busy: Bool
    let check: () -> Void

    var body: some View {
        VStack(spacing: 11) {
            Text("Caelvyr \(checkout.tier.capitalized) · ¥\(checkout.amountFen / 100)")
                .font(.system(size: 25, weight: .bold, design: .rounded))
            Text("One calendar month · No auto-renewal")
            Text(email).lineLimit(1).truncationMode(.middle).foregroundStyle(CaelvyrTheme.secondaryInk)
            if let end = NovaAccountStore.parseServerDate(checkout.until) {
                TimelineView(.explicit([Date(), end])) { context in
                    if context.date < end {
                        VStack(spacing: 8) {
                            AsyncImage(url: checkout.qr) { phase in
                                if let image = phase.image {
                                    image.resizable().interpolation(.none).scaledToFit()
                                } else if phase.error != nil {
                                    Link("View Alipay QR code", destination: checkout.qr)
                                } else {
                                    ProgressView()
                                }
                            }
                            .frame(width: 202, height: 202).padding(10)
                            .background(.white, in: RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(CaelvyrTheme.rule))
                            Text("Scan with Alipay. Confirm the merchant and amount.")
                            Text("Code expires \(end.formatted(date: .abbreviated, time: .shortened))")
                                .foregroundStyle(CaelvyrTheme.secondaryInk)
                        }
                    } else {
                        Text("This code expired. Check payment before starting again.")
                            .frame(height: 222)
                    }
                }
            }
            Button(action: check) {
                Text("Check payment").fontWeight(.semibold).frame(width: 206, height: 36)
            }
            .buttonStyle(SendActionStyle(shape: Capsule())).disabled(busy)
        }
        .font(.callout).multilineTextAlignment(.center).padding(.horizontal, 20)
    }
}
