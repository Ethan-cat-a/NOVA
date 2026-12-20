import Foundation
import Combine

struct CustomQuickAction: Identifiable, Hashable, Codable {
    enum Context: String, CaseIterable, Codable {
        case manual = "Never"
        case study = "Study material"
        case code = "Code and errors"
        case email = "Emails"
        case prose = "Everyday text"
    }

    var id = UUID()
    var name = ""
    var instruction = ""
    var context: Context = .manual

    static let templates = [
        Self(name: "Exam notes", instruction: "Turn this passage into concise exam notes. Define key terms, preserve any formulas, then ask two practice questions.", context: .study),
        Self(name: "Simplify", instruction: "Explain this to a twelve-year-old. Use one everyday analogy, then briefly explain where the analogy breaks down.", context: .prose),
        Self(name: "Code review", instruction: "Review this code. Identify likely bugs, suggest the smallest useful fix and give one test case. Do not execute anything.", context: .code),
        Self(name: "Warm reply", instruction: "Draft a short, friendly reply in the sender’s language. Address open questions without inventing details or commitments.", context: .email),
        Self(name: "Line edit", instruction: "Tighten this passage while preserving the author’s voice. Give the revised text first, then explain the two most useful changes.", context: .prose)
    ]

    var trimmed: Self {
        Self(id: id, name: name.trimmingCharacters(in: .whitespacesAndNewlines),
             instruction: instruction.trimmingCharacters(in: .whitespacesAndNewlines), context: context)
    }

    var valid: Bool {
        !trimmed.name.isEmpty && name.count <= 24 && name.utf8.count <= 96 &&
        name.rangeOfCharacter(from: .newlines.union(.controlCharacters)) == nil &&
        !trimmed.instruction.isEmpty && instruction.count <= 2000 && instruction.utf8.count <= 8000
    }
}

struct QuickActionSettings: Codable, Equatable {
    struct Slot: Codable, Equatable {
        var actionID: String?
        var digit: Int?
    }

    var custom: [CustomQuickAction] = []
    var slots = Array(repeating: Slot(), count: 3)
    // Direct shortcuts are opt-in for a specific saved provider configuration.
    var shortcutProvider: AIProviderConfiguration?

    var actions: [QuickAction] { custom.map(QuickAction.custom) + QuickAction.builtIns }
    var digits: Set<Int> { Set(slots.compactMap(\.digit)) }

    func action(_ id: String?) -> QuickAction? {
        guard let id else { return nil }
        return actions.first { $0.id == id }
    }

    func nameTaken(_ draft: CustomQuickAction) -> Bool {
        actions.contains { $0.id != draft.id.uuidString &&
            $0.title.caseInsensitiveCompare(draft.trimmed.name) == .orderedSame }
    }

    var valid: Bool {
        let pins = slots.compactMap(\.actionID)
        let shortcuts = slots.compactMap(\.digit)
        return slots.count == 3 && custom.allSatisfy { $0.valid && !nameTaken($0) } &&
            Set(custom.map(\.id)).count == custom.count &&
            Set(pins).count == pins.count && pins.allSatisfy { action($0) != nil } &&
            slots.allSatisfy { $0.digit == nil || $0.actionID != nil } &&
            digits.count == shortcuts.count && digits.allSatisfy { (1...9).contains($0) }
    }

    mutating func setAction(_ id: String?, at index: Int) {
        guard slots[index].actionID != id else { return }
        if let id, let old = slots.firstIndex(where: { $0.actionID == id }) {
            slots.swapAt(index, old)
        } else {
            // Replacing a favorite must never transfer its direct-send shortcut.
            slots[index] = Slot(actionID: id)
        }
    }

    mutating func remove(_ item: CustomQuickAction) {
        custom.removeAll { $0.id == item.id }
        for i in slots.indices where slots[i].actionID == item.id.uuidString {
            slots[i] = Slot()
        }
    }

    func suggestions(for source: String, editable: Bool = false) -> [QuickAction] {
        guard !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        let pinned = slots.compactMap { action($0.actionID) }
        if pinned.count == 3 { return pinned }
        var ranked = QuickAction.suggested(for: source)
        let context: CustomQuickAction.Context
        switch ranked.first {
        case .debug: context = .code
        case .reply: context = .email
        case .formula: context = .study
        case .translate: context = .manual
        default:
            let sample = String(source.prefix(800)).lowercased()
            let study = ["chapter ", "definition:", "theorem", "lecture ", "equation", "photosynthesis", "study guide"]
            context = ranked.first == .summarize || study.contains(where: sample.contains) ? .study : .prose
        }
        if editable && (context == .prose || context == .email || ranked.first == .summarize) {
            ranked.removeAll { $0 == .rewrite }
            ranked.insert(.rewrite, at: 0)
        }
        if context != .manual, let match = custom.first(where: {
            $0.context == context && !pinned.contains(.custom($0))
        }) {
            ranked.insert(.custom(match), at: 1)
        }
        var remaining = ranked.filter { !pinned.contains($0) }.makeIterator()
        return slots.compactMap { action($0.actionID) ?? remaining.next() }
    }

    func directAction(digit: Int, provider: AIProviderConfiguration) -> QuickAction? {
        guard shortcutProvider == provider else { return nil }
        return action(slots.first { $0.digit == digit }?.actionID)
    }
}

@MainActor
final class QuickActionStore: ObservableObject {
    typealias Registration = (Int) -> (() -> Void)?
    private let defaults: UserDefaults
    private let register: Registration
    private static let key = "com.cometbound.caelvyr.quickActions.v1"
    private var registrations: [Int: () -> Void] = [:]
    @Published var showEditor = false
    @Published private(set) var settings = QuickActionSettings()
    @Published private(set) var unavailable: Set<Int> = []

    init(defaults: UserDefaults = .standard, register: @escaping Registration) {
        self.defaults = defaults
        self.register = register
        if let data = defaults.data(forKey: Self.key),
           var stored = try? JSONDecoder().decode(QuickActionSettings.self, from: data) {
            // Preserve the identity and shortcuts of a pre-4.0 custom Formula action.
            if let i = stored.custom.firstIndex(where: { $0.trimmed.name.caseInsensitiveCompare(QuickAction.formula.title) == .orderedSame }) {
                var item = stored.custom[i]
                item.name = "My formula"
                var n = 2
                while stored.nameTaken(item) {
                    item.name = "My formula " + String(n)
                    n += 1
                }
                stored.custom[i] = item
            }
            if stored.valid { settings = stored }
        }
    }

    func start() {
        for digit in settings.digits where registrations[digit] == nil {
            registrations[digit] = register(digit)
        }
        unavailable = settings.digits.subtracting(registrations.keys)
    }

    func stop() {
        for cancel in registrations.values { cancel() }
        registrations.removeAll()
    }

    func save(_ draft: QuickActionSettings, provider: AIProviderConfiguration) -> String? {
        guard draft.valid else { return "Choose distinct names and shortcuts for your actions." }
        var next = draft
        next.shortcutProvider = next.digits.isEmpty ? nil : provider
        guard let data = try? JSONEncoder().encode(next) else { return "Couldn’t save Quick Actions." }
        // Reserve new keys before releasing working keys. Roll back on a conflict.
        var added: [Int: () -> Void] = [:]
        for digit in next.digits.sorted() where registrations[digit] == nil {
            guard let cancel = register(digit) else {
                for undo in added.values { undo() }
                return "⌃⇧\(digit) is unavailable. Choose another shortcut or turn it off."
            }
            added[digit] = cancel
        }
        for digit in Set(registrations.keys).subtracting(next.digits) {
            registrations.removeValue(forKey: digit)?()
        }
        registrations.merge(added) { _, new in new }
        defaults.set(data, forKey: Self.key)
        settings = next
        unavailable = []
        return nil
    }
}
