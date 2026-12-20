import SwiftUI

struct ToolIssue: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

enum EverydayTool: String, Identifiable, CaseIterable {
    case clipboard = "Format clipboard"
    case file = "File actions"
    case tasks = "Saved tasks"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .clipboard: return "doc.on.clipboard"
        case .file: return "doc.badge.gearshape"
        case .tasks: return "bookmark"
        }
    }
    var detail: String {
        switch self {
        case .clipboard: return "Clean text or make lists and tables locally"
        case .file: return "Rename, move, summarize or export text"
        case .tasks: return "Insert a reusable prompt into a draft"
        }
    }
}

enum ClipboardFormat: String, CaseIterable {
    case clean = "Clean text", bullets = "Bullets", checklist = "Checklist", table = "Markdown table", json = "Format JSON"

    static func suggested(_ input: String) -> Self {
        if input.contains("\t") { return .table }
        if ["{","["].contains(input.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1).description) { return .json }
        return input.contains("\n") ? .bullets : .clean
    }

    func transform(_ input: String) throws -> String {
        guard input.utf8.count <= 100_000 else { throw ToolIssue("Choose less text (up to 100 KB).") }
        let lines = input.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty else { throw ToolIssue("Copy some text first, then click Refresh.") }
        switch self {
        case .clean: return lines.map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }.joined(separator: "\n")
        case .bullets, .checklist:
            let prefix = self == .bullets ? "• " : "- [ ] "
            return lines.map { line in
                if line.hasPrefix("- [x] ") || line.hasPrefix("- [X] ") { return line }
                let marker = ["- [ ] ", "• ", "- ", "* "].first(where: line.hasPrefix) ?? ""
                return prefix + line.dropFirst(marker.count)
            }.joined(separator: "\n")
        case .table:
            let rows = input.split(whereSeparator: \.isNewline).map { $0.components(separatedBy: "\t") }
            guard let header = rows.first, (2...32).contains(header.count),
                  rows.allSatisfy({ $0.count == header.count }) else {
                throw ToolIssue("Copy tab-separated cells with the same number of columns (2–32). The first row becomes the header.")
            }
            var result = rows.map { row in
                "| " + row.map { $0.replacingOccurrences(of: "|", with: "\\|") }.joined(separator: " | ") + " |"
            }
            result.insert("| " + Array(repeating: "---", count: header.count).joined(separator: " | ") + " |", at: 1)
            return result.joined(separator: "\n")
        case .json:
            guard let parsed = try? JSONSerialization.jsonObject(with: Data(input.utf8)) else {
                throw ToolIssue("Copy a valid JSON object or array.")
            }
            return String(decoding: try JSONSerialization.data(withJSONObject: parsed, options: [.prettyPrinted,.sortedKeys]), as: UTF8.self)
        }
    }
}

struct ClipboardSnapshot {
    let text: String
    private let revision: Int

    @MainActor init(_ board: NSPasteboard) {
        revision = board.changeCount
        text = board.string(forType: .string) ?? ""
    }

    @MainActor func copy(_ result: String, to board: NSPasteboard) throws {
        guard board.changeCount == revision else { throw ToolIssue("Clipboard changed. Refresh to use the new text.") }
        board.clearContents()
        guard board.setString(result, forType: .string) else { throw ToolIssue("Couldn’t copy this result.") }
    }
}

struct ClipboardToolView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var snapshot: ClipboardSnapshot?
    @State private var format: ClipboardFormat = .clean
    @State private var output = ""
    @State private var issue: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Format clipboard", systemImage: "doc.on.clipboard").font(.headline)
                Spacer()
                Button("Refresh") { read() }
            }
            Picker("Format", selection: $format) {
                ForEach(ClipboardFormat.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.onChange(of: format) { _ in preview() }
            TextEditor(text: $output).font(.system(size: 13, design: .monospaced))
                .scrollContentBackground(.hidden).padding(10).caelvyrCard(radius: 12).accessibilityLabel("Editable result")
            if let issue { Text(issue).font(.callout).foregroundStyle(.red) }
            else { Text("On this Mac · Only the result you copy replaces your clipboard.").font(.caption).foregroundStyle(.secondary) }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Copy result") {
                    guard let snapshot else { return }
                    do { try snapshot.copy(output, to: .general); dismiss() }
                    catch { issue = error.localizedDescription }
                }.disabled(output.isEmpty).keyboardShortcut(.defaultAction)
            }
        }.padding(20).frame(width: 390, height: 360).caelvyrPanel().onAppear { read() }
    }

    private func read() {
        let current = ClipboardSnapshot(.general)
        snapshot = current
        format = ClipboardFormat.suggested(current.text)
        preview()
    }

    private func preview() {
        do { output = try format.transform(snapshot?.text ?? ""); issue = nil }
        catch { output = ""; issue = error.localizedDescription }
    }
}

struct SavedPrompt: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var text: String

    func placed(in draft: String) -> String {
        draft.isEmpty ? text : draft + "\n\n" + text
    }
}

// A reusable task is just a draft. It cannot enable memory, run Agent, or schedule itself.
@MainActor
final class TaskShelf: ObservableObject {
    static let shared = TaskShelf(defaults: .standard)
    private static let key = "com.cometbound.caelvyr.saved-prompts.v1"
    private let defaults: UserDefaults
    @Published private(set) var prompts: [SavedPrompt] = []
    private(set) var failed = false

    init(defaults: UserDefaults) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key) {
            if let items = try? JSONDecoder().decode([SavedPrompt].self, from: data), Self.valid(items) {
                prompts = items
            } else { failed = true }
        }
    }

    private static func valid(_ items: [SavedPrompt]) -> Bool {
        items.count <= 20 && Set(items.map(\.id)).count == items.count &&
        Set(items.map { $0.name.lowercased() }).count == items.count && items.allSatisfy {
            (1...48).contains($0.name.count) && !$0.name.contains(where: \.isNewline) &&
            (1...4000).contains($0.text.count) && $0.text.utf8.count <= 16_000
        }
    }

    func save(_ prompt: SavedPrompt) throws {
        var items = prompts
        let name = prompt.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = prompt.text.trimmingCharacters(in: .whitespacesAndNewlines)
        items.removeAll { $0.id == prompt.id }
        items.insert(SavedPrompt(id: prompt.id, name: name, text: text), at: 0)
        try persist(items)
    }

    func remove(_ id: UUID) throws { try persist(prompts.filter { $0.id != id }) }

    private func persist(_ items: [SavedPrompt]) throws {
        guard !failed else { throw ToolIssue("Couldn’t read saved tasks. The existing data was left intact.") }
        guard Self.valid(items) else { throw ToolIssue("Use a unique name up to 48 characters and a prompt up to 4,000 characters. Save up to 20 tasks.") }
        defaults.set(try JSONEncoder().encode(items), forKey: Self.key)
        prompts = items
    }
}

struct SavedTasksView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var shelf: TaskShelf
    let currentDraft: String
    let insert: (SavedPrompt) -> Void
    @State private var editing: SavedPrompt?
    @State private var issue: String?
    @State private var removing: SavedPrompt?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Saved tasks", systemImage: "bookmark").font(.headline)
                Spacer()
                if editing == nil {
                    Button("New task") { editing = SavedPrompt(name: "", text: ""); issue = nil }
                        .disabled(shelf.failed || shelf.prompts.count >= 20)
                }
            }
            Text("Saved on this Mac. Insert adds the prompt to your draft for review. Nothing sends automatically.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let prompt = Binding($editing) {
                TextField("Task name", text: prompt.name).textFieldStyle(.roundedBorder)
                TextEditor(text: prompt.text).scrollContentBackground(.hidden).padding(10)
                    .caelvyrCard(radius: 12).accessibilityLabel("Reusable prompt")
                if !currentDraft.isEmpty && prompt.wrappedValue.text.isEmpty {
                    Button("Use current draft") { prompt.wrappedValue.text = currentDraft }
                }
                if let issue { Text(issue).foregroundStyle(.red).font(.caption) }
                HStack {
                    Button("Cancel") { editing = nil; issue = nil }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button("Save") {
                        do { try shelf.save(prompt.wrappedValue); editing = nil; issue = nil }
                        catch { issue = error.localizedDescription }
                    }.keyboardShortcut(.defaultAction)
                }
            } else {
                if shelf.failed { Text("Saved tasks couldn’t be loaded. Your data was left intact.").foregroundStyle(.red) }
                else if shelf.prompts.isEmpty {
                    Spacer()
                    Text("Save a prompt you use often, like “Turn these meeting notes into next steps with owners and deadlines.”")
                        .foregroundStyle(.secondary).padding(14).caelvyrCard()
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(shelf.prompts) { item in
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text(verbatim: item.name).fontWeight(.semibold).lineLimit(1)
                                        Spacer()
                                        Button("Insert") { dismiss(); insert(item) }.buttonStyle(LavenderButtonStyle())
                                        Menu {
                                            Button("Edit") { editing = item; issue = nil }
                                            Button("Delete…", role: .destructive) { removing = item }
                                        } label: { Image(systemName: "ellipsis") }.menuStyle(.borderlessButton).fixedSize()
                                    }
                                    Text(verbatim: item.text).font(.callout).foregroundStyle(.secondary).lineLimit(3)
                                }.padding(12).caelvyrCard(radius: 12)
                            }
                        }.padding(1)
                    }
                }
                if let issue { Text(issue).foregroundStyle(.red) }
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
        }.padding(20).frame(width: 390, height: 375).caelvyrPanel()
        .alert(item: $removing) { item in
            Alert(title: Text("Delete “\(item.name)”?"), primaryButton: .destructive(Text("Delete")) {
                do { try shelf.remove(item.id) } catch { issue = error.localizedDescription }
            }, secondaryButton: .cancel())
        }
    }
}
