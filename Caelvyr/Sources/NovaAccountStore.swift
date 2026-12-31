import AppKit
import Combine
import CryptoKit
import Foundation
import Security
import LocalAuthentication

struct NovaAuthSession: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Date
    let email: String?
    let isAnonymous: Bool?
}

enum CloudPlan: String, CaseIterable {
    case free, plus, pro

    var title: String { rawValue.capitalized }
    var hasFiveHourLimit: Bool { self != .pro }
    var priceFen: Int {
        switch self {
        case .free: return 0
        case .plus: return 100
        case .pro: return 1_000
        }
    }
    var price: String {
        self == .free ? "¥0" : "¥\(priceFen / 100) / month"
    }
    var benefits: [String] {
        switch self {
        case .free: return ["Standard 5-hour limit", "Standard weekly limit", "Rapid, Precision and Agent"]
        case .plus: return ["2× both Free limits", "Longer Rapid and Precision replies", "50 notes, styles and themes"]
        case .pro: return ["No 5-hour cap · 10× weekly", "All Plus perks + longer Agent replies", "200 notes and 4 parallel jobs"]
        }
    }
}

@MainActor
final class NovaAccountStore: ObservableObject {
    static let shared = NovaAccountStore()

    @Published private(set) var session: NovaAuthSession?
    @Published private(set) var isWorking = false
    @Published private(set) var isGoogleSignInInProgress = false
    @Published private(set) var isOwner = false
    @Published private(set) var statusMessage: String?
    @Published private(set) var cloudPlan = CloudPlan.free
    private var expiryRefresh: Task<Void, Never>?
    @Published private(set) var planExpiresAt: Date? {
        didSet {
            expiryRefresh?.cancel()
            guard let expiry = planExpiresAt, expiry > Date() else { return }
            let delay = min(3_000_000, max(1, expiry.timeIntervalSinceNow + 1))
            expiryRefresh = Task { [weak self] in
                do { try await Task.sleep(nanoseconds: UInt64(delay * 1e9)) } catch { return }
                guard let self, !Task.isCancelled else { return }
                self.objectWillChange.send()
                await self.refreshCreditBalance()
            }
        }
    }
    @Published private(set) var fiveHourUsagePercent = 0
    @Published private(set) var weeklyUsagePercent = 0
    @Published private(set) var fiveHourResetAt: Date?
    @Published private(set) var weeklyResetAt: Date?
    @Published private(set) var hasVerifiedCreditBalance = false
    @Published private(set) var isRefreshingCreditBalance = false
    @Published private(set) var creditServiceUnavailable = false
    @Published private(set) var hasRefillBalance = false
    @Published private(set) var aiProviderConfiguration = AIProviderConfiguration()

    private let supabaseURL = URL(string: "https://nhzpodixkjhynvcwnzok.supabase.co")!
    private let publishableKey = "sb_publishable_LqyBAJMOMir72jmLcziX_A_wArHa_L0"
    private let keychainService = "com.novatechnologies.novacopilot.auth"
    private let keychainAccount = "supabase-session"
    private let providerKeychainService = "com.novatechnologies.caelvyr.ai"
    private let providerSettingsDefaultsKey = "com.caelvyr.ai-provider-settings.v1"
    private let oauthCallbackScheme = "com.novatechnologies.novacopilot"
    private var pendingPKCEVerifier: String?
    private var lastOverviewRefresh: Date?
    private var refreshingOverview = false
    private var sessionTask: Task<String, Error>?
    private var sessionRevision = 0
    private var sessionLoaded = false
    @Published private(set) var needsSessionUnlock = false

    var email: String? { session?.email }
    var hasSession: Bool { session != nil }
    var isGuest: Bool { session?.isAnonymous == true }
    var displayedUsagePercent: Int {
        cloudPlan.hasFiveHourLimit ? max(fiveHourUsagePercent, weeklyUsagePercent) : weeklyUsagePercent
    }
    var usageDescription: String {
        let five = cloudPlan.hasFiveHourLimit ? "\(fiveHourUsagePercent)% of 5-hour limit" : "No 5-hour cap"
        return "\(cloudPlan.title) · \(five) · \(weeklyUsagePercent)% of weekly limit used"
    }
    var usesCaelvyrCloud: Bool { aiProviderConfiguration.provider == .caelvyrCloud }

    private init() {
        #if CAELVYR_TESTING
        // Offscreen SwiftUI tests must not touch the user's login Keychain.
        sessionLoaded = true
        #else
        aiProviderConfiguration = loadAIProviderConfiguration()
        if usesCaelvyrCloud { restoreSessionIfNeeded() }
        #endif
    }

    func restoreSessionIfNeeded(interactive: Bool = false) {
        guard !sessionLoaded, interactive || !needsSessionUnlock else { return }
        do {
            session = try loadSession(interactive: interactive)
            sessionLoaded = true
            needsSessionUnlock = false
        } catch {
            // A locked or declined item must never look like a new guest profile.
            needsSessionUnlock = true
        }
    }

    func refreshOverviewIfNeeded() async {
        guard usesCaelvyrCloud, !refreshingOverview else { return }
        restoreSessionIfNeeded()
        guard session != nil, !isRefreshingCreditBalance,
              lastOverviewRefresh.map({ Date().timeIntervalSince($0) >= 60 }) ?? true else { return }
        refreshingOverview = true
        lastOverviewRefresh = Date()
        defer { refreshingOverview = false }
        await refreshCreditBalance()
        if let session, session.expiresAt.timeIntervalSinceNow > 60, creditServiceUnavailable {
            await refreshOwnerStatus()
        }
    }

    func saveAIProviderSettings(
        provider: AIProvider,
        baseURL: String,
        modelOverride: String,
        modeModelOverrides: [String: String] = [:],
        apiKey: String,
        removeSavedAPIKey: Bool = false
    ) throws {
        let normalizedBaseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if provider != .caelvyrCloud {
            try Self.validateProviderBaseURL(normalizedBaseURL)
        }

        if removeSavedAPIKey {
            try saveProviderAPIKey(nil, for: provider)
        } else {
            let cleanedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleanedKey.isEmpty { try saveProviderAPIKey(cleanedKey, for: provider) }
        }

        let cleanedModeOverrides = Dictionary(modeModelOverrides.compactMap { key, value in
            let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return cleaned.isEmpty ? nil : (key, cleaned)
        }, uniquingKeysWith: { first, _ in first })
        let configuration = AIProviderConfiguration(
            provider: provider,
            baseURL: provider == .caelvyrCloud ? "" : normalizedBaseURL,
            // Keep the Rapid model as the legacy fallback for downgrade compatibility.
            modelOverride: modelOverride.trimmingCharacters(in: .whitespacesAndNewlines),
            modeModelOverrides: cleanedModeOverrides.isEmpty ? nil : cleanedModeOverrides
        )
        guard let data = try? JSONEncoder().encode(configuration) else {
            throw NovaAccountError.message("Caelvyr couldn’t save the AI provider settings.")
        }
        UserDefaults.standard.set(data, forKey: providerSettingsDefaultsKey)
        aiProviderConfiguration = configuration
        if usesCaelvyrCloud { restoreSessionIfNeeded() }
    }

    func savedProviderAPIKeyExists(for provider: AIProvider) -> Bool {
        guard provider != .caelvyrCloud else { return false }
        // Checking Preferences only needs the presence of an item, never its secret.
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: providerKeychainService,
            kSecAttrAccount as String: provider.rawValue,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        return SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
    }

    func providerAPIKey(for provider: AIProvider) throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: providerKeychainService,
            kSecAttrAccount as String: provider.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data,
              let key = String(data: data, encoding: .utf8) else {
            throw NovaAccountError.message("Caelvyr couldn’t read the provider key from Keychain.")
        }
        return key
    }

    private func saveProviderAPIKey(_ key: String?, for provider: AIProvider) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: providerKeychainService,
            kSecAttrAccount as String: provider.rawValue
        ]
        guard let key, !key.isEmpty else {
            let status = SecItemDelete(query as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else {
                throw NovaAccountError.message("Caelvyr couldn’t remove the provider key from Keychain.")
            }
            return
        }
        let data = Data(key.utf8)
        let update: [String: Any] = [kSecValueData as String: data]
        let updateStatus = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if updateStatus == errSecSuccess { return }
        guard updateStatus == errSecItemNotFound else {
            throw NovaAccountError.message("Caelvyr couldn’t update the provider key in Keychain.")
        }
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        guard SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess else {
            throw NovaAccountError.message("Caelvyr couldn’t save the provider key in Keychain.")
        }
    }

    private func loadAIProviderConfiguration() -> AIProviderConfiguration {
        guard let data = UserDefaults.standard.data(forKey: providerSettingsDefaultsKey),
              var configuration = try? JSONDecoder().decode(AIProviderConfiguration.self, from: data) else {
            return AIProviderConfiguration()
        }
        if configuration.provider != .caelvyrCloud && configuration.baseURL.isEmpty {
            configuration.baseURL = configuration.provider.defaultBaseURL
        }
        return configuration
    }

    private static func validateProviderBaseURL(_ value: String) throws {
        guard let components = URLComponents(string: value),
              let scheme = components.scheme?.lowercased(),
              let host = components.host?.lowercased(),
              components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil else {
            throw NovaAccountError.message("Enter a valid provider base URL, such as https://api.openai.com/v1.")
        }
        let localHost = AIProviderConfiguration.isLoopback(host)
        guard scheme == "https" || (scheme == "http" && localHost) else {
            throw NovaAccountError.message("Provider URLs must use HTTPS. HTTP is allowed only for localhost Ollama.")
        }
    }

    func signIn(email: String, password: String) async throws {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let result = try await request(path: "/auth/v1/token?grant_type=password", body: [
            "email": normalizedEmail,
            "password": password
        ])
        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: result.data)
        guard let accessToken = tokenResponse.accessToken,
              let refreshToken = tokenResponse.refreshToken,
              tokenResponse.user?.emailConfirmedAt != nil else {
            throw NovaAccountError.message("Sign-in did not return a session. Verify your email and try again.")
        }
        resetUsage()
        accept(tokenResponse, accessToken: accessToken, refreshToken: refreshToken, fallbackEmail: normalizedEmail)
        await refreshOwnerStatus()
        await refreshCreditBalance()
    }

    func refreshOwnerStatus() async {
        guard session != nil else { return }
        do {
            let token = try await accessTokenForRequest()
            let data = try await rpc(path: "/rest/v1/rpc/nova_copilot_owner_status", body: [:], token: token)
            guard session?.accessToken == token else { return }
            isOwner = (try? JSONDecoder().decode(Bool.self, from: data)) ?? false
        } catch {
            // Preserve the last server-confirmed owner state during a transient outage.
        }
    }

    func refreshCreditBalance() async {
        guard session != nil, usesCaelvyrCloud || !isGuest else { return }
        isRefreshingCreditBalance = true
        defer { isRefreshingCreditBalance = false }

        do {
            let token = try await accessTokenForRequest()
            let data = try await rpc(path: "/rest/v1/rpc/nova_copilot_token_status", body: [:], token: token)
            let status = try JSONDecoder().decode(TokenStatusResponse.self, from: data)
            guard session?.accessToken == token else { return }
            applyUsageStatus(status)
            lastOverviewRefresh = Date()
            if status.isOwner == nil { await refreshOwnerStatus() }
        } catch {
            creditServiceUnavailable = true
        }
    }

    private func applyUsageStatus(_ status: TokenStatusResponse) {
        if let isOwner = status.isOwner { self.isOwner = isOwner }
        cloudPlan = status.cloudPlan
        planExpiresAt = cloudPlan == .free ? nil : Self.parseServerDate(status.planExpiresAt)
        if status.isOwner == true {
            fiveHourUsagePercent = 0
            weeklyUsagePercent = 0
            fiveHourResetAt = nil
            weeklyResetAt = nil
            hasRefillBalance = false
        } else {
            fiveHourUsagePercent = cloudPlan.hasFiveHourLimit ? Self.usagePercentage(used: status.used5h, limit: status.limit5h) : 0
            weeklyUsagePercent = Self.usagePercentage(used: status.used7d, limit: status.limit7d)
            fiveHourResetAt = cloudPlan.hasFiveHourLimit ? Self.parseServerDate(status.reset5hAt) : nil
            weeklyResetAt = Self.parseServerDate(status.reset7dAt)
            hasRefillBalance = (status.refillTokens ?? 0) > 0
        }
        hasVerifiedCreditBalance = true
        creditServiceUnavailable = false
    }

    static func parseServerDate(_ value: String?) -> Date? {
        guard let value else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: value) ?? ISO8601DateFormatter().date(from: value)
    }

    private static func usagePercentage(used: Int?, limit: Int?) -> Int {
        guard let used, let limit, limit > 0 else { return 0 }
        return min(100, max(0, Int(ceil(Double(used) * 100 / Double(limit)))))
    }

    func redeemOwnerCode(_ code: String) async throws {
        let cleaned = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count >= 20 else {
            throw NovaAccountError.message("Enter the full owner access code.")
        }
        let token = try await accessTokenForRequest()
        let data = try await rpc(
            path: "/rest/v1/rpc/nova_copilot_redeem_owner_code",
            body: ["p_code": cleaned],
            token: token
        )
        let result = try JSONDecoder().decode(OwnerCodeResponse.self, from: data)
        guard result.isOwner == true else {
            throw NovaAccountError.message("That one-time code is invalid or was claimed on another device. Sign in with your owner Google account below to restore owner access here; it persists across Macs and app updates.")
        }
        isOwner = true
        statusMessage = "Owner profile activated. Your messages are unlimited."
    }

    func createRefillCode(tokenAmount: Int) async throws -> String {
        guard isOwner else {
            throw NovaAccountError.message("Only the Caelvyr owner can generate refill codes.")
        }
        guard [10_000, 25_000, 50_000, 100_000].contains(tokenAmount) else {
            throw NovaAccountError.message("Choose one of the available refill sizes.")
        }
        var randomBytes = [UInt8](repeating: 0, count: 16)
        guard SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes) == errSecSuccess else {
            throw NovaAccountError.message("Caelvyr couldn’t generate a secure refill code. Try again.")
        }
        let code = "CVR-" + randomBytes.map { String(format: "%02X", $0) }.joined()
        let codeHash = SHA256.hash(data: Data(code.utf8)).map { String(format: "%02x", $0) }.joined()
        let token = try await accessTokenForRequest()
        let data = try await rpc(
            path: "/rest/v1/rpc/nova_copilot_generate_refill_code",
            body: ["p_code_hash": codeHash, "p_tokens": tokenAmount],
            token: token,
            failureMessage: "Caelvyr couldn’t create the refill code"
        )
        let result = try JSONDecoder().decode(RefillCodeResponse.self, from: data)
        guard result.ok == true else {
            throw NovaAccountError.message("The refill code couldn’t be created. Confirm your owner profile and try again.")
        }
        return code
    }

    func redeemRefillCode(_ code: String) async throws {
        let cleaned = code.uppercased().filter { !$0.isWhitespace }
        guard cleaned.range(of: "^CVR-[A-F0-9]{32}$", options: .regularExpression) != nil else {
            throw NovaAccountError.message("Enter a complete Caelvyr refill code.")
        }
        let token = try await accessTokenForRequest()
        let data = try await rpc(
            path: "/rest/v1/rpc/nova_copilot_redeem_refill_code",
            body: ["p_code": cleaned],
            token: token,
            failureMessage: "Caelvyr couldn’t redeem that refill code"
        )
        let result = try JSONDecoder().decode(RefillCodeResponse.self, from: data)
        guard result.ok == true else {
            throw NovaAccountError.message("That refill code is invalid or already used.")
        }
        statusMessage = "Refill added. It will be used if you reach a usage limit."
        await refreshCreditBalance()
    }

    func beginGoogleSignIn() throws {
        guard !isGoogleSignInInProgress else { return }

        var randomBytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes) == errSecSuccess else {
            throw NovaAccountError.message("Caelvyr couldn’t start secure Google sign-in. Please try again.")
        }
        let verifier = Data(randomBytes).base64URLString
        let challenge = Data(SHA256.hash(data: Data(verifier.utf8))).base64URLString
        let redirectURL = "\(oauthCallbackScheme)://auth-callback"

        guard var components = URLComponents(url: endpoint("/auth/v1/authorize"), resolvingAgainstBaseURL: false) else {
            throw NovaAccountError.message("Caelvyr couldn’t prepare Google sign-in.")
        }
        components.queryItems = [
            URLQueryItem(name: "provider", value: "google"),
            URLQueryItem(name: "redirect_to", value: redirectURL),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "s256")
        ]
        guard let authorizationURL = components.url, NSWorkspace.shared.open(authorizationURL) else {
            throw NovaAccountError.message("Caelvyr couldn’t open your browser. Try again or use email sign-in.")
        }

        pendingPKCEVerifier = verifier
        isGoogleSignInInProgress = true
        statusMessage = "Finish signing in with Google in your browser. Caelvyr will continue automatically."
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 120_000_000_000)
            guard let self, self.isGoogleSignInInProgress else { return }
            self.pendingPKCEVerifier = nil
            self.isGoogleSignInInProgress = false
            self.statusMessage = "Google sign-in timed out. Click Continue with Google and try again."
        }
    }

    func handleGoogleOAuthCallback(_ url: URL) async {
        guard url.scheme == oauthCallbackScheme, url.host == "auth-callback" else { return }
        guard isGoogleSignInInProgress, let verifier = pendingPKCEVerifier else {
            statusMessage = "That Google sign-in has expired. Start again from Caelvyr."
            return
        }

        defer {
            pendingPKCEVerifier = nil
            isGoogleSignInInProgress = false
        }

        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            statusMessage = "Google sign-in returned an invalid response. Please try again."
            return
        }
        let values = Dictionary(components.queryItems?.map { ($0.name, $0.value ?? "") } ?? [], uniquingKeysWith: { first, _ in first })
        if let error = values["error_description"] ?? values["error"], !error.isEmpty {
            statusMessage = error.replacingOccurrences(of: "+", with: " ")
            return
        }
        guard let code = values["code"], !code.isEmpty else {
            statusMessage = "Google didn’t return a sign-in code. Please try again."
            return
        }

        do {
            let result = try await request(path: "/auth/v1/token?grant_type=pkce", body: [
                "auth_code": code,
                "code_verifier": verifier
            ])
            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: result.data)
            guard let accessToken = tokenResponse.accessToken,
                  let refreshToken = tokenResponse.refreshToken,
                  let email = tokenResponse.user?.email,
                  tokenResponse.user?.emailConfirmedAt != nil else {
                throw NovaAccountError.message("Google didn’t return a verified email address. Try another Google account.")
            }
            resetUsage()
            accept(tokenResponse, accessToken: accessToken, refreshToken: refreshToken, fallbackEmail: email)
            await refreshOwnerStatus()
            await refreshCreditBalance()
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func accessTokenForRequest() async throws -> String {
        restoreSessionIfNeeded(interactive: true)
        guard sessionLoaded else { throw NovaAccountError.message("Unlock your saved profile from Caelvyr Account and try again.") }
        if let current = session, current.expiresAt.timeIntervalSinceNow > 60 { return current.accessToken }
        if let sessionTask { return try await sessionTask.value }
        // Chat and Ask Caelvyr can need the same rotated refresh token at once.
        let revision = sessionRevision
        let task = Task { try await self.renewSession(revision: revision) }
        sessionTask = task
        defer { if sessionRevision == revision { sessionTask = nil } }
        return try await task.value
    }

    private func renewSession(revision: Int) async throws -> String {
        guard revision == sessionRevision else { throw CancellationError() }
        guard let current = session else { return try await signInAnonymously(revision: revision) }
        do {
            let result = try await request(path: "/auth/v1/token?grant_type=refresh_token", body: [
                "refresh_token": current.refreshToken
            ])
            let response = try JSONDecoder().decode(TokenResponse.self, from: result.data)
            guard let accessToken = response.accessToken,
                  let refreshToken = response.refreshToken else {
                throw NovaAccountError.message("Your session expired. Sign in again.")
            }
            guard revision == sessionRevision else { throw CancellationError() }
            accept(response, accessToken: accessToken, refreshToken: refreshToken, fallbackEmail: current.email)
            return accessToken
        } catch SessionFailure.invalidRefresh {
            // Transport failures, rate limits and server errors must not erase a profile.
            guard revision == sessionRevision else { throw CancellationError() }
            if current.isAnonymous == true { return try await signInAnonymously(revision: revision) }
            clearSession()
            throw NovaAccountError.message("Your session expired. Please sign in again.")
        }
    }

    private func signInAnonymously(revision: Int) async throws -> String {
        let result = try await request(path: "/auth/v1/signup", body: ["data": [String: String]()])
        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: result.data)
        guard let accessToken = tokenResponse.accessToken,
              let refreshToken = tokenResponse.refreshToken else {
            throw NovaAccountError.message("Caelvyr couldn’t start a guest profile. Try again or sign in.")
        }
        guard revision == sessionRevision else { throw CancellationError() }
        accept(tokenResponse, accessToken: accessToken, refreshToken: refreshToken, fallbackEmail: nil)
        return accessToken
    }

    func signOut() async {
        let previous = session
        clearSession()
        if let session = previous {
            var request = URLRequest(url: endpoint("/auth/v1/logout"))
            request.httpMethod = "POST"
            request.setValue(publishableKey, forHTTPHeaderField: "apikey")
            request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
            _ = try? await NovaNetworkSession.shared.data(for: request)
        }
    }

    private func request(path: String, body: [String: Any]) async throws -> (data: Data, response: HTTPURLResponse) {
        isWorking = true
        defer { isWorking = false }

        var request = URLRequest(url: endpoint(path))
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 25

        let (data, response) = try await NovaNetworkSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NovaAccountError.message("The sign-in service returned an invalid response.")
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let errorResponse = try? JSONDecoder().decode(AuthErrorResponse.self, from: data)
            if path == "/auth/v1/token?grant_type=refresh_token",
               Self.refreshRejected(status: httpResponse.statusCode, code: errorResponse?.error_code) {
                throw SessionFailure.invalidRefresh
            }
            throw NovaAccountError.message(errorResponse?.message ?? errorResponse?.msg ?? "Account request failed (HTTP \(httpResponse.statusCode)).")
        }
        return (data, httpResponse)
    }

    static func refreshRejected(status: Int, code: String?) -> Bool {
        guard [400, 401, 403].contains(status), let code else { return false }
        return ["refresh_token_not_found", "refresh_token_already_used", "session_not_found", "session_expired"].contains(code)
    }

    private func accept(_ response: TokenResponse, accessToken: String, refreshToken: String, fallbackEmail: String?) {
        let expiry = response.expiresAt.map(Date.init(timeIntervalSince1970:))
            ?? Date().addingTimeInterval(TimeInterval(response.expiresIn ?? 3600))
        let newSession = NovaAuthSession(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: expiry,
            email: response.user?.email ?? fallbackEmail,
            isAnonymous: response.user?.isAnonymous ?? (fallbackEmail == nil && response.user?.email == nil)
        )
        sessionRevision &+= 1
        sessionTask = nil
        sessionLoaded = true
        needsSessionUnlock = false
        lastOverviewRefresh = nil
        session = newSession
        statusMessage = nil
        saveSession(newSession)
    }

    private func rpc(
        path: String,
        body: [String: Any],
        token: String,
        failureMessage: String = "Caelvyr couldn’t complete the account request"
    ) async throws -> Data {
        var request = URLRequest(url: endpoint(path))
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 25
        let (data, response) = try await NovaNetworkSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NovaAccountError.message("The Caelvyr account service returned an invalid response.")
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw NovaAccountError.message("\(failureMessage) (HTTP \(httpResponse.statusCode)).")
        }
        return data
    }

    private func endpoint(_ path: String) -> URL {
        URL(string: path, relativeTo: supabaseURL)!.absoluteURL
    }

    private func clearSession() {
        sessionRevision &+= 1
        sessionTask = nil
        sessionLoaded = true
        needsSessionUnlock = false
        lastOverviewRefresh = nil
        session = nil
        resetUsage()
        statusMessage = nil
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
    }

    private func resetUsage() {
        cloudPlan = .free
        planExpiresAt = nil
        isOwner = false
        fiveHourUsagePercent = 0
        weeklyUsagePercent = 0
        fiveHourResetAt = nil
        weeklyResetAt = nil
        hasVerifiedCreditBalance = false
        creditServiceUnavailable = false
        hasRefillBalance = false
    }

    private func loadSession(interactive: Bool) throws -> NovaAuthSession? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        if !interactive {
            let context = LAContext()
            context.interactionNotAllowed = true
            query[kSecUseAuthenticationContext as String] = context
        }
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw NovaAccountError.message("Your saved session isn’t available.")
        }
        return try JSONDecoder().decode(NovaAuthSession.self, from: data)
    }

    private func saveSession(_ session: NovaAuthSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        let update = [kSecValueData as String: data]
        let result = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if result == errSecSuccess { return }
        guard result == errSecItemNotFound else {
            statusMessage = "Keychain couldn’t update the saved session."
            return
        }
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        if SecItemAdd(attributes as CFDictionary, nil) != errSecSuccess {
            statusMessage = "Keychain couldn’t save the session."
        }
    }
}

private extension Data {
    var base64URLString: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

private struct TokenResponse: Decodable {
    let accessToken: String?
    let refreshToken: String?
    let expiresIn: Int?
    let expiresAt: TimeInterval?
    let user: AuthUser?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case expiresAt = "expires_at"
        case user
    }
}

private struct AuthUser: Decodable {
    let email: String?
    let emailConfirmedAt: String?
    let isAnonymous: Bool?

    enum CodingKeys: String, CodingKey {
        case email
        case emailConfirmedAt = "email_confirmed_at"
        case isAnonymous = "is_anonymous"
    }
}

private struct OwnerCodeResponse: Decodable {
    let isOwner: Bool?

    enum CodingKeys: String, CodingKey {
        case isOwner = "is_owner"
    }
}

private struct RefillCodeResponse: Decodable {
    let ok: Bool?
}

struct TokenStatusResponse: Decodable {
    let plan: String?
    let planExpiresAt: String?
    var cloudPlan: CloudPlan {
        guard isOwner != true else { return .free }
        return CloudPlan(rawValue: plan ?? "") ?? .free
    }
    let isOwner: Bool?
    let used5h: Int?
    let limit5h: Int?
    let reset5hAt: String?
    let used7d: Int?
    let limit7d: Int?
    let reset7dAt: String?
    let refillTokens: Int?

    enum CodingKeys: String, CodingKey {
        case isOwner = "is_owner"
        case plan
        case planExpiresAt = "plan_expires_at"
        case used5h = "used_5h"
        case limit5h = "limit_5h"
        case reset5hAt = "reset_5h_at"
        case used7d = "used_7d"
        case limit7d = "limit_7d"
        case reset7dAt = "reset_7d_at"
        case refillTokens = "refill_tokens"
    }
}

private enum SessionFailure: Error { case invalidRefresh }

private struct AuthErrorResponse: Decodable {
    let error_code: String?
    let message: String?
    let msg: String?
}

private enum NovaAccountError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        if case let .message(value) = self { return value }
        return nil
    }
}
