import SwiftUI
import UniformTypeIdentifiers

// A user-picked regular file. Recheck identity at the point of reading or moving it.
struct PickedFile {
    let url: URL
    private let deviceID: UInt64
    private let fileID: UInt64
    private let modified: Date
    private let size: Int

    init(_ url: URL) throws {
        guard url.isFileURL else { throw ToolIssue("Choose a local file.") }
        // URL resource values can be cached across edits. Read identity, type, size
        // and timestamp from a fresh filesystem lookup each time.
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
              try url.resourceValues(forKeys: [.isAliasFileKey]).isAliasFile != true else {
            throw ToolIssue("Choose a regular file. Aliases, folders and apps are unsupported.")
        }
        guard let device = attributes[.systemNumber] as? NSNumber,
              let inode = attributes[.systemFileNumber] as? NSNumber,
              let date = attributes[.modificationDate] as? Date,
              let bytes = attributes[.size] as? NSNumber else { throw ToolIssue("Couldn’t identify this file.") }
        deviceID = device.uint64Value
        fileID = inode.uint64Value
        self.url = url
        modified = date
        size = bytes.intValue
    }

    func check() throws {
        let current = try PickedFile(url)
        guard deviceID == current.deviceID, fileID == current.fileID,
              modified == current.modified, size == current.size else {
            throw ToolIssue("The file changed. Choose it again to refresh the preview.")
        }
    }

    func target(in directory: URL, stem: String) throws -> URL {
        let name = stem.trimmingCharacters(in: .whitespacesAndNewlines)
        guard directory.isFileURL, !name.isEmpty, !name.hasPrefix("."), !name.contains("/"), !name.contains(":"),
              !name.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else {
            throw ToolIssue("Choose a visible filename without slashes, colons or line breaks.")
        }
        let ext = url.pathExtension
        let leaf = ext.isEmpty ? name : name + "." + ext
        guard leaf.utf8.count <= 255 else { throw ToolIssue("Choose a shorter filename.") }
        return directory.appendingPathComponent(leaf, isDirectory: false)
    }

    func move(to target: URL) throws -> PickedFile {
        try check()
        guard target.isFileURL, target.pathExtension == url.pathExtension,
              !FileManager.default.fileExists(atPath: target.path) else {
            throw ToolIssue("Choose a different name or folder. Existing files won’t be overwritten.")
        }
        try FileManager.default.moveItem(at: url, to: target)
        return try PickedFile(target)
    }

    func read() async throws -> ContextAttachment {
        try check()
        let result = try await ContextTextExtractor.readFile(at: url)
        try check()
        return result
    }
}

enum TextExport: String, CaseIterable {
    case text = "txt", word = "docx", pdf = "pdf"
    var type: UTType {
        switch self {
        case .text: return .utf8PlainText
        case .word: return WordDocument.docxType
        case .pdf: return .pdf
        }
    }

    @MainActor
    func write(_ text: String, to target: URL) throws {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ToolIssue("No text to export.") }
        guard target.isFileURL, target.pathExtension.lowercased() == rawValue,
              !FileManager.default.fileExists(atPath: target.path) else { throw ToolIssue("Choose a new file ending in .\(rawValue).") }
        switch self {
        case .text: try Data(text.utf8).write(to: target, options: .withoutOverwriting)
        case .word: try WordDocument.makeData(text: text).write(to: target, options: .withoutOverwriting)
        case .pdf:
            let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf")
            defer { try? FileManager.default.removeItem(at: temp) }
            try WordDocument.writePDF(text: text, to: temp)
            try FileManager.default.moveItem(at: temp, to: target)
        }
    }
}

struct FileActionsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var file: PickedFile?
    @State private var name = ""
    @State private var folder: URL?
    @State private var issue: String?
    @State private var notice: String?
    @State private var pending: URL?
    @State private var reading = false
    @State private var previewing = false
    @State private var excerpt = ""
    @State private var warning: String?
    @State private var provider: AIProviderConfiguration?
    @StateObject private var summary = SelectionAnswerModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("File actions", systemImage: "doc.badge.gearshape").font(.headline)
                Spacer()
                Button(file == nil ? "Choose file…" : "Change file…") { choose() }.disabled(reading || summary.isThinking)
            }
            if let file {
                Text(verbatim: file.url.path).lineLimit(2).truncationMode(.middle).font(.callout).textSelection(.enabled)
                if previewing { preview(file) } else { organize(file) }
            } else {
                Spacer()
                Text("Choose a file to rename or move it. For documents and images, preview the extracted text to summarize or export it.")
                    .foregroundStyle(.secondary).padding(14).caelvyrCard()
                Spacer()
            }
            if let issue { Text(issue).font(.callout).foregroundStyle(.red).lineLimit(3).help(issue) }
            if let notice { Text(notice).font(.callout).foregroundStyle(CaelvyrTheme.deepViolet) }
            HStack {
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if reading { ProgressView().controlSize(.small) }
            }
        }.padding(20).frame(width: 405, height: 400).caelvyrPanel()
        .onDisappear { summary.cancel() }
        .alert("Move or rename this file?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
               presenting: pending) { target in
            Button("Cancel", role: .cancel) {}
            Button("Apply") {
                do {
                    guard let file else { return }
                    select(try file.move(to: target))
                    notice = "File updated."
                } catch { issue = error.localizedDescription }
            }
        } message: { target in
            Text(verbatim: (file?.url.path ?? "") + "\n→ " + target.path)
        }
    }

    private func organize(_ file: PickedFile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                TextField("Filename", text: $name).textFieldStyle(.roundedBorder)
                if !file.url.pathExtension.isEmpty { Text("." + file.url.pathExtension).foregroundStyle(.secondary) }
            }
            HStack {
                Button("Choose folder…") { chooseFolder(for: file) }
                Text(verbatim: folder?.path ?? "Confirm a destination when reviewing").lineLimit(1).truncationMode(.middle).font(.caption)
            }
            Button("Review changes…") {
                do {
                    issue = nil
                    notice = nil
                    // The open panel grants access to one file. Renaming also needs
                    // permission to create a sibling at the destination.
                    if folder == nil { chooseFolder(for: file) }
                    guard let folder else { return }
                    pending = try file.target(in: folder, stem: name)
                } catch { issue = error.localizedDescription }
            }.buttonStyle(LavenderButtonStyle())
                .disabled(name == file.url.deletingPathExtension().lastPathComponent && (folder == nil || folder == file.url.deletingLastPathComponent()))
            Divider()
            Button("Preview text for summary or export") {
                reading = true
                issue = nil
                notice = nil
                Task {
                    defer { reading = false }
                    do {
                        let item = try await file.read()
                        warning = item.pageWarning ?? (item.wasTruncated ? "Excerpt only · Text cut short" : nil)
                        excerpt = item.extractedText
                        previewing = true
                        provider = NovaAccountStore.shared.aiProviderConfiguration
                    } catch { issue = error.localizedDescription }
                }
            }.buttonStyle(LavenderButtonStyle())
            Text("Reading and exporting run locally. Only Summarize sends the preview to your provider.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Spacer()
        }.disabled(reading)
    }

    @ViewBuilder private func preview(_ file: PickedFile) -> some View {
        if let warning { Text(warning).font(.caption.bold()).foregroundStyle(CaelvyrTheme.deepViolet) }
        if summary.isThinking || !summary.response.isEmpty || summary.errorMessage != nil {
            ScrollView {
                Text(verbatim: summary.errorMessage ?? (summary.response.isEmpty ? "Summarizing…" : summary.response))
                    .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            }
            Button("Back to preview") { summary.cancel() }
        } else {
            TextEditor(text: $excerpt).scrollContentBackground(.hidden).padding(8).caelvyrCard(radius: 12)
                .accessibilityLabel("Reviewed file text")
            Text("Summary uses \(provider?.destination ?? "your provider") · Exports contain only the text above.")
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Button("Back") { previewing = false; excerpt = ""; issue = nil; notice = nil }
                Spacer()
                Menu("Export…") {
                    ForEach(TextExport.allCases, id: \.self) { kind in
                        Button(kind.rawValue.uppercased()) { export(file, as: kind) }
                    }
                }.fixedSize().disabled(excerpt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Summarize") {
                    guard provider == NovaAccountStore.shared.aiProviderConfiguration else {
                        provider = NovaAccountStore.shared.aiProviderConfiguration
                        issue = "Provider changed. Check the destination, then try again."
                        return
                    }
                    issue = nil
                    summary.ask(about: excerpt, mode: .fast, action: .summarize)
                }.buttonStyle(LavenderButtonStyle())
                    .disabled(excerpt.count > ContextTextExtractor.maximumCharacters || excerpt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private func select(_ picked: PickedFile) {
        file = picked
        name = picked.url.deletingPathExtension().lastPathComponent
        folder = nil
        issue = nil
        notice = nil
        previewing = false
        excerpt = ""
        summary.cancel()
    }

    private func chooseFolder(for file: PickedFile) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.directoryURL = folder ?? file.url.deletingLastPathComponent()
        panel.message = "Choose the current folder to rename, or another folder to move this file."
        if panel.runModal() == .OK { folder = panel.url }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.resolvesAliases = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { select(try PickedFile(url)) } catch { issue = error.localizedDescription }
    }

    private func export(_ file: PickedFile, as kind: TextExport) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [kind.type]
        panel.nameFieldStringValue = file.url.deletingPathExtension().lastPathComponent + " – Text." + kind.rawValue
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try kind.write(excerpt, to: url); issue = nil; notice = "Saved " + url.lastPathComponent }
        catch { issue = error.localizedDescription }
    }
}
