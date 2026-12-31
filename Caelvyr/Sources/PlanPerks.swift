import SwiftUI
import CryptoKit

// Entitlements come from the authenticated account response, never from a theme or saved job.
enum PerkTier: Int, Comparable {
    case free, plus, pro, owner
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
    static func resolve(plan: CloudPlan, verified: Bool, owner: Bool, expiry: Date?, now: Date = Date()) -> Self {
        if owner { return .owner }
        guard verified, let expiry, expiry > now else { return .free }
        switch plan {
        case .free: return .free
        case .plus: return .plus
        case .pro: return .pro
        }
    }
    var memoryLimit: Int { self >= .pro ? 200 : self == .plus ? 50 : 12 }
    var parallelism: Int { self >= .pro ? 4 : 2 }
}

extension NovaAccountStore {
    var perks: PerkTier {
        guard hasSession else { return .free }
        return .resolve(plan: cloudPlan, verified: hasVerifiedCreditBalance && !isGuest,
                        owner: isOwner, expiry: planExpiresAt)
    }

    var profileScope: String {
        guard let email, !isGuest else { return ".guest" }
        return "." + Data(SHA256.hash(data: Data(email.lowercased().utf8))).base64EncodedString()
    }
}

enum ChatPalette: String, CaseIterable, Codable {
    case classic = "Caelvyr", midnight = "Midnight", sakura = "Sakura"
    case ocean = "Ocean", lavender = "Lavender", prism = "Prismatic"

    func allowed(_ tier: PerkTier) -> Bool {
        self == .classic || tier >= (self == .prism ? .pro : .plus)
    }
    var accent: Color {
        switch self {
        case .classic: return CaelvyrTheme.deepViolet
        case .midnight: return Color(red: 0.14, green: 0.20, blue: 0.40)
        case .sakura: return Color(red: 0.72, green: 0.13, blue: 0.37)
        case .ocean: return Color(red: 0.00, green: 0.37, blue: 0.58)
        case .lavender: return Color(red: 0.40, green: 0.25, blue: 0.78)
        case .prism: return Color(red: 0.31, green: 0.18, blue: 0.72)
        }
    }
    var bubble: LinearGradient {
        if self == .classic { return CaelvyrTheme.action }
        // Darker stops keep white text legible, even in the brighter palettes.
        let stops = self == .prism ? [accent, .indigo, ChatPalette.ocean.accent, ChatPalette.sakura.accent] :
            [accent, accent.opacity(0.91)]
        return LinearGradient(colors: stops, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var colors: [Color] {
        switch self {
        case .prism: return [accent, .indigo, .teal, .pink, accent]
        case .midnight: return [accent, .indigo]
        case .sakura: return [accent, .pink]
        case .ocean: return [accent, .teal]
        case .lavender: return [accent, CaelvyrTheme.glow]
        case .classic: return [CaelvyrTheme.violet, accent]
        }
    }
}

struct ChatDecoration: Codable, Equatable {
    var folder = ""
    var symbol = "bubble.left"
    var background = "Theme"
    static let icons = ["bubble.left","star.fill","heart.fill","briefcase.fill","chevron.left.forwardslash.chevron.right",
                        "book.fill","paperplane.fill","lightbulb.fill","bolt.fill","music.note"]
    static let backgrounds = ["Theme", "Paper", "Dusk", "Bloom", "Sea"]
}

struct SavedProfile: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var instructions = ""
    var agent = false
    var tools: Set<String> = []
    var destination: Data?
    var valid: Bool {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !title.isEmpty && title.count <= 30 && !name.contains(where: \.isNewline) &&
            !instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            instructions.count <= 1000 && instructions.utf8.count <= 4000 &&
            (agent || tools.isEmpty) && tools.isSubset(of: Set(Self.availableTools.map(\.id)))
    }
    static let availableTools: [(id: String, title: String)] = [
        ("terminal_inspect","Terminal inspection"), ("open_app","Open an app"),
        ("vaeltrio_search","Search Vaeltrio"), ("vaeltrio_page","Read Vaeltrio page"),
        ("share_from_app","Review pasted text"), ("draft_for_app","Draft for app"),
        ("calculate","Calculator"), ("search_selected_documents","Attached documents"),
        ("github_public_read","Public GitHub")
    ]
    static func tools(for provider: AIProviderConfiguration) -> [(id: String, title: String)] {
        // Cloud presets use desktop calls only. Direct models can also request local plugins.
        Array(availableTools.prefix(provider.provider == .caelvyrCloud ? 6 : availableTools.count))
    }
    func available(_ tier: PerkTier, _ provider: AIProviderConfiguration) -> Bool {
        tier >= (agent ? .pro : .plus) && valid && destination == OrbitJob.fingerprint(provider) &&
            tools.isSubset(of: Set(Self.tools(for: provider).map(\.id)))
    }
}

struct PerkPreferences: Codable, Equatable {
    var theme = ChatPalette.classic
    var profiles: [SavedProfile] = []
    var personality: UUID?
    var lab = false

    func selected(_ tier: PerkTier, _ provider: AIProviderConfiguration) -> SavedProfile? {
        profiles.first { $0.id == personality && !$0.agent && $0.available(tier, provider) }
    }

    // Preserve paid settings across expiry. Re-check access at use time.
    func save(_ defaults: UserDefaults, scope: String) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        defaults.set(data, forKey: "caelvyr.personal.v1" + scope)
    }
    static func load(_ defaults: UserDefaults, scope: String) -> Self {
        guard let data = defaults.data(forKey: "caelvyr.personal.v1" + scope),
              let value = try? JSONDecoder().decode(Self.self, from: data) else { return .init() }
        return value
    }
}

@MainActor final class Personalization: ObservableObject {
    static let shared = Personalization()
    private let defaults: UserDefaults
    private let scope: () -> String
    @Published private(set) var revision = 0
    private var cache: (String, PerkPreferences)?
    init(defaults: UserDefaults = .standard, scope: @escaping @MainActor () -> String = {
        NovaAccountStore.shared.profileScope + OrbitSpace.active(.standard).scope
    }) {
        self.defaults = defaults
        self.scope = scope
    }
    var key: String { scope() }
    var value: PerkPreferences {
        let current = key
        if let cache, cache.0 == current { return cache.1 }
        let saved = PerkPreferences.load(defaults, scope: current)
        cache = (current, saved)
        return saved
    }
    func update(_ change: (inout PerkPreferences) -> Void) {
        let current = key
        var edited = value
        change(&edited)
        edited.save(defaults, scope: current)
        cache = (current, edited)
        revision += 1
    }
}
