import SwiftUI
import NaturalLanguage

enum QuickAction: Hashable, Identifiable {
    case explain, rewrite, summarize, grammar, shorten, professional
    case reply, translate, quiz, debug, flashcards, formula
    case custom(CustomQuickAction)

    static let builtIns: [Self] = [.explain, .rewrite, .summarize, .grammar, .shorten, .professional,
                                   .reply, .translate, .quiz, .debug, .flashcards, .formula]

    var id: String {
        // These IDs are saved in preferences and must survive label changes.
        switch self {
        case .custom(let item): return item.id.uuidString
        case .explain: return "explain"
        case .rewrite: return "rewrite"
        case .summarize: return "summarize"
        case .grammar: return "grammar"
        case .shorten: return "shorten"
        case .professional: return "professional"
        case .reply: return "reply"
        case .translate: return "translate"
        case .quiz: return "quiz"
        case .debug: return "debug"
        case .formula: return "formula"
        case .flashcards: return "flashcards"
        }
    }

    var title: String {
        switch self {
        case .explain: return "Explain"
        case .rewrite: return "Rewrite"
        case .summarize: return "Summarize"
        case .grammar: return "Grammar"
        case .shorten: return "Shorten"
        case .professional: return "Professional"
        case .reply: return "Reply"
        case .translate: return "Translate"
        case .quiz: return "Quiz me"
        case .debug: return "Debug"
        case .formula: return "Formula"
        case .flashcards: return "Make flashcards"
        case .custom(let item): return item.name
        }
    }

    var icon: String {
        switch self {
        case .custom: return "wand.and.stars"
        case .explain: return "sparkles"
        case .rewrite: return "pencil"
        case .summarize: return "text.alignleft"
        case .grammar: return "checkmark.circle"
        case .shorten: return "text.justifyleft"
        case .professional: return "briefcase"
        case .reply: return "arrowshape.turn.up.left"
        case .translate: return "globe"
        case .quiz: return "questionmark.circle"
        case .debug: return "ladybug"
        case .formula: return "function"
        case .flashcards: return "rectangle.stack.fill"
        }
    }

    var isEdit: Bool {
        [.rewrite, .grammar, .shorten, .professional, .translate].contains(self)
    }

    var prompt: String {
        let edit = " Keep facts, names, numbers and paragraph breaks. Copy codes and identifiers character for character, including punctuation. Return only the replacement text, without commentary, quotation wrappers or added Markdown."
        switch self {
        case .custom(let item): return item.instruction
        case .explain: return "Explain this selected text in plain language. Define important terms and give one short example if useful."
        case .rewrite: return "Rewrite for clarity and flow in the original voice and language." + edit
        case .summarize: return "Summarize the key points in up to three concise bullets. Preserve important qualifications."
        case .grammar: return "Fix only spelling, punctuation and grammar in the original language. Preserve the author's voice." + edit
        case .shorten: return "Make this shorter without losing meaning. Preserve tone and language." + edit
        case .professional: return "Rewrite in a professional, natural tone in the original language." + edit
        case .reply: return "Draft a brief, friendly reply. Do not invent commitments or personal details. Return only the draft."
        case .translate:
            let language = Locale.preferredLanguages.first ?? "en"
            let name = Locale(identifier: "en").localizedString(forIdentifier: language) ?? language
            return "Translate naturally into " + name + ". Use complete sentences for complete sentences in the original. Copy identifiers and times exactly." + edit
        case .formula:
            return "Explain the selected formula step by step. Define each symbol, show the reasoning, give a small worked example and check units where applicable. Identify ambiguous notation instead of guessing."
        case .flashcards:
            return """
            Make 1 to 5 distinct flashcards in the language of the passage, based only on its facts.
            Each question must stand alone without the passage. Give the answer in one or two short sentences.
            Output only a JSON array of objects with string fields "question" and "answer". No Markdown.
            Limit questions to 300 characters and answers to 800. If the source has no facts, return [].
            """
        case .quiz: return "Ask one short question about the selection. Wait for my attempt before explaining the answer."
        case .debug: return "Identify the likely cause of this code issue. Suggest a minimal fix and how to verify it. Do not execute anything."
        }
    }

    func mode(for current: NovaMode) -> NovaMode {
        if isEdit || self == .reply || self == .summarize { return .fast }
        return current == .thinker ? .thinker : .fast
    }

    // Rank locally. Never ask a provider to classify a selection.
    static func suggested(for source: String) -> [Self] {
        let sample = String(source.prefix(800))
        let text = sample.lowercased()
        if ["traceback (most recent", "error:", "exception:", "func ", "def ", "=>", "import ", "function "].contains(where: text.contains) {
            return [.debug, .explain, .summarize]
        }
        if ["dear ", "hi ", "hello ", "hey ", "can you ", "could you ", "are you free", "would you ", "subject:", "from:"].contains(where: text.hasPrefix) || text.contains("\nregards,") {
            return [.reply, .professional, .shorten]
        }
        if ["∫", "∑", "√", "±", "≈", "²", "³", "∂", "\\frac", "\\sqrt"].contains(where: text.contains)
            || (text.contains("=") && text.rangeOfCharacter(from: .decimalDigits) != nil && text.count < 180) {
            return [.formula, .explain, .quiz]
        }
        if sample.utf8.count >= 24, let language = NLLanguageRecognizer.dominantLanguage(for: sample),
           language.rawValue.split(separator: "-").first != Locale.preferredLanguages.first?.split(separator: "-").first {
            return [.translate, .explain, .summarize]
        }
        if sample.count > 400 { return [.summarize, .shorten, .rewrite] }
        return [.explain, .rewrite, .grammar]
    }
}

struct QuickActionBar: View {
    let preview: String
    let provider: String
    let suggestions: [QuickAction]
    let onChoose: (QuickAction) -> Void
    let onDismiss: () -> Void
    let useClipboard: () -> Void
    var write: (() -> Void)?
    var isReading = false
    var actions = QuickAction.builtIns
    var capture: (() -> Void)?
    var practice: (() -> Void)?
    var customize: (() -> Void)?
    static let size = NSSize(width: 410, height: 102)

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                CaelvyrMark(size: 23)
                VStack(alignment: .leading, spacing: 1) {
                    Text(provider).font(.system(size: 10, weight: .bold)).foregroundStyle(CaelvyrTheme.deepViolet)
                    Text(verbatim: preview).font(.system(size: 12)).foregroundStyle(CaelvyrTheme.ink).lineLimit(1)
                }
                Spacer(minLength: 0)
                Button(action: onDismiss) {
                    Image(systemName: "xmark").font(.system(size: 11, weight: .semibold))
                        .frame(width: 23, height: 23).background(CaelvyrTheme.lavender, in: Circle())
                }.accessibilityLabel("Close Quick Actions")
            }
            HStack(spacing: 6) {
                if isReading {
                    VioletThinkingDots().accessibilityHidden(true)
                    Text("Reading selection…")
                    Spacer()
                } else if suggestions.isEmpty {
                    if let write {
                        Button("Write…", action: write)
                            .padding(.horizontal, 14).frame(height: 30)
                            .foregroundStyle(.white).background(CaelvyrTheme.violet, in: Capsule())
                    }
                    Button("Use copied text", action: useClipboard)
                        .padding(.horizontal, 12).frame(height: 30)
                        .background(CaelvyrTheme.lavender, in: Capsule())
                } else {
                    ForEach(suggestions, id: \.self) { action in
                        let primary = action == suggestions.first
                        Button { onChoose(action) } label: {
                            HStack(spacing: 4) {
                                Image(systemName: action.icon)
                                Text(verbatim: action.title).truncationMode(.tail)
                            }
                            .padding(.horizontal, 11).frame(height: 30)
                            .foregroundStyle(primary ? Color.white : CaelvyrTheme.deepViolet)
                            .background(primary ? CaelvyrTheme.violet : CaelvyrTheme.lavender, in: Capsule())
                        }.help(action.title + " — " + action.prompt)
                        .accessibilityLabel(action.title)
                    }
                    Spacer(minLength: 0)
                    Menu {
                        ForEach(actions.filter { !suggestions.contains($0) }) { action in
                            Button { onChoose(action) } label: { Label(action.title, systemImage: action.icon) }
                        }
                        if let capture {
                            Divider()
                            Button(action: capture) { Label("Quick Capture…", systemImage: "calendar.badge.plus") }
                        }
                        if let practice {
                            Divider()
                            Button { practice() } label: { Label("Practice in Study…", systemImage: "graduationcap") }
                        }
                        if let customize {
                            Divider()
                            Button("Customize Quick Actions…", action: customize)
                        }
                    } label: {
                        Image(systemName: "ellipsis").frame(width: 30, height: 30)
                            .background(CaelvyrTheme.lavender, in: Circle())
                    }
                    .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                    .accessibilityLabel("More Quick Actions")
                }
            }
            .font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.85)
        }
        .buttonStyle(.plain)
        .foregroundStyle(CaelvyrTheme.deepViolet)
        .padding(.horizontal, 15)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(LinearGradient(colors: [CaelvyrTheme.lavender.opacity(0.68), .white], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 21))
        .background(.white, in: RoundedRectangle(cornerRadius: 21))
        .overlay(RoundedRectangle(cornerRadius: 21).strokeBorder(CaelvyrTheme.violet.opacity(0.38)))
        .environment(\.colorScheme, .light)
    }
}

// The Agent never gets a reference to this connection, its token or the text.
@MainActor
final class QuickEdit: ObservableObject {
    private let pid: Int32
    private let send: (PointerRequest) async throws -> PointerResponse
    private var token: String?
    private let original: String
    enum State: Equatable { case ready, applying, applied, undone, unavailable }
    @Published private(set) var state: State = .ready

    init(pid: Int32, original: String, token: String,
         send: @escaping (PointerRequest) async throws -> PointerResponse) {
        self.pid = pid
        self.original = original
        self.token = token
        self.send = send
    }

    // Restore outer whitespace trimmed for the provider. A truncated selection
    // is never eligible for an in-place edit.
    var inserting: Bool { original.isEmpty }

    func replacement(_ result: String) -> String? {
        if inserting {
            guard result.utf16.count <= 30000, !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return result
        }
        let body = result.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty, original.utf16.count <= ContextTextExtractor.maximumCharacters,
              let start = original.firstIndex(where: { !$0.isWhitespace }),
              let end = original.lastIndex(where: { !$0.isWhitespace }) else { return nil }
        let text = String(original[..<start]) + body + String(original[original.index(after: end)...])
        return text.utf16.count <= 30000 && text != original ? text : nil
    }

    func apply(_ result: String) async {
        guard let token, state == .ready || state == .applied else { return }
        let undo = state == .applied
        let text = undo ? nil : replacement(result)
        guard undo || text != nil else { return }
        state = .applying
        self.token = nil
        do {
            let reply = try await send(PointerRequest(operation: undo ? .undoSelection : .replaceSelection,
                                                      pid: pid, control: token, replacement: text))
            self.token = reply.editToken
            state = undo ? .undone : (reply.editToken == nil ? .unavailable : .applied)
        } catch { state = .unavailable }
    }
}

struct QuickEditButton<StyleMenu: View>: View {
    @ObservedObject var edit: QuickEdit
    let text: String
    @ViewBuilder let styleMenu: () -> StyleMenu

    var body: some View {
        switch edit.state {
        case .ready:
            if edit.replacement(text) != nil {
                Button { Task { await edit.apply(text) } } label: {
                    Text(edit.inserting ? "Insert" : "Replace").padding(.horizontal, 12).frame(height: 23)
                }
                    .buttonStyle(SendActionStyle(shape: Capsule()))
                    .help(edit.inserting ? "Insert plain text at the confirmed cursor without sending" : "Replace the original selection with this plain text")
            } else { Text("Copy only") }
            styleMenu()
        case .applying: Text("Working…")
        case .applied: Button(edit.inserting ? "Undo insert" : "Undo edit") { Task { await edit.apply(text) } }
        case .undone: Text("Restored")
        case .unavailable: Text("Check source app").help("The selection changed or the app did not confirm the edit. Check it before copying.")
        }
    }
}
