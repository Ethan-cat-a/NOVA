import AppKit
import UniformTypeIdentifiers

// Only confirmed commands from the palette or Voice Commands can launch anything.
enum QuickLaunch: Equatable {
    case site(URL)
    case application(String)
    case document(String)

    static let documents = Set(["txt","md","rtf","pdf","doc","docx","xls","xlsx","csv","ppt","pptx","pages","key","numbers","png","jpg","jpeg","heic","webp","gif","mov","mp4","mp3","wav"])

    static func parse(_ query: String) -> Self? {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count <= 1024, !clean.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else { return nil }
        let lower = clean.lowercased()
        guard let start = ["please open ", "open ", "launch ", "visit ", "go to "].first(where: lower.hasPrefix) else { return nil }
        var request = String(clean.dropFirst(start.count)).trimmingCharacters(in: .whitespaces)
        if request.lowercased().hasPrefix("file ") { request = String(request.dropFirst(5)); return .document(request) }
        if ["file", "a file", "my file", "document"].contains(request.lowercased()) { return .document("") }
        if request.lowercased().hasPrefix("app ") { request = String(request.dropFirst(4)) }
        guard !request.isEmpty else { return nil }
        let website = start == "visit " || start == "go to "
        let ext = (request as NSString).pathExtension.lowercased()
        if !website, !request.contains("://"), documents.contains(ext) { return .document(request) }
        if !website, request.hasSuffix(".app"), !request.contains("/") { request = String(request.dropLast(4)) }
        if request.contains(".") || request.contains(":") || request.contains("/") {
            guard !request.contains("\\"), !request.contains(where: \.isWhitespace),
                  let url = URL(string: request.contains("://") ? request : "https://" + request),
                  ["https","http"].contains(url.scheme?.lowercased() ?? ""),
                  let host = url.host, host.contains("."), !host.hasPrefix("."), !host.hasSuffix("."),
                  url.user == nil, url.password == nil else { return nil }
            return .site(url)
        }
        guard !website, request.count <= 100, request.first?.isLetter == true,
              request.allSatisfy({ $0.isLetter || $0.isNumber || " -_+".contains($0) }) else { return nil }
        return .application(request)
    }

    var title: String {
        switch self {
        case .site(let url): return "Open " + (url.host ?? url.absoluteString)
        case .application(let name): return "Launch " + name
        case .document(let name): return name.isEmpty ? "Choose a document…" : "Open " + (name as NSString).lastPathComponent
        }
    }

    var detail: String {
        switch self {
        case .site(let url): return url.absoluteString
        case .application: return "Open an installed app on this Mac"
        case .document(let name): return name.hasPrefix("/") || name.hasPrefix("~/") ? name : "Confirm the file in the Mac file picker"
        }
    }

    var icon: String {
        switch self {
        case .site: return "globe"
        case .application: return "app"
        case .document: return "doc"
        }
    }

    static func app(named name: String, roots: [URL]) -> URL? {
        let keys = [name, name.lowercased() == "chrome" ? "Google Chrome" : name,
                    name.lowercased() == "word" ? "Microsoft Word" : name]
        for root in roots {
            let items = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil,
                                                                    options: .skipsHiddenFiles)) ?? []
            if let match = items.first(where: { candidate in
                candidate.pathExtension == "app" && keys.contains(where: {
                    candidate.deletingPathExtension().lastPathComponent.caseInsensitiveCompare($0) == .orderedSame
                })
            }) { return match }
        }
        return nil
    }

    static func safeDocument(_ url: URL) -> Bool {
        guard url.isFileURL, documents.contains(url.pathExtension.lowercased()),
              let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isAliasFileKey, .isSymbolicLinkKey, .isPackageKey]),
              values.isRegularFile == true, values.isAliasFile != true, values.isSymbolicLink != true, values.isPackage != true else { return false }
        return true
    }

    @MainActor
    func run() async throws {
        let workspace = NSWorkspace.shared
        switch self {
        case .site(let url):
            guard workspace.open(url) else { throw ToolIssue("Couldn’t open this address.") }
        case .application(let name):
            let roots = ["/System/Applications","/Applications","/System/Applications/Utilities",
                         "/Applications/Utilities","/System/Library/CoreServices",NSHomeDirectory() + "/Applications"]
                .map { URL(fileURLWithPath: $0) }
            let known = ["safari": "com.apple.Safari", "chrome": "com.google.Chrome",
                         "google chrome": "com.google.Chrome", "word": "com.microsoft.Word",
                         "microsoft word": "com.microsoft.Word", "finder": "com.apple.finder"]
            let match: URL?
            if let id = known[name.lowercased()], let installed = workspace.urlForApplication(withBundleIdentifier: id) {
                match = installed
            } else {
                match = await Task.detached { Self.app(named: name, roots: roots) }.value
            }
            guard let match else { throw ToolIssue("No installed app matched “\(name)”. Try its full name.") }
            try Task.checkCancellation()
            _ = try await workspace.openApplication(at: match, configuration: .init())
        case .document(let name):
            let target: URL
            let direct = name.hasPrefix("/") || name.hasPrefix("~/")
            let requested = direct ? URL(fileURLWithPath: (name as NSString).expandingTildeInPath).standardizedFileURL : nil
            if let requested, Self.safeDocument(requested), FileManager.default.isReadableFile(atPath: requested.path) {
                target = requested
            } else {
                // A typed path cannot grant file access to the sandbox.
                let panel = NSOpenPanel()
                panel.resolvesAliases = false
                if let requested, name.hasPrefix("/") { panel.directoryURL = requested.deletingLastPathComponent() }
                panel.message = name.isEmpty ? "Choose a document to open." : "Choose “\(name)” to open."
                panel.allowedContentTypes = Self.documents.compactMap { UTType(filenameExtension: $0) }
                panel.allowsMultipleSelection = false
                guard panel.runModal() == .OK, let chosen = panel.url else { return }
                target = chosen
            }
            guard Self.safeDocument(target), workspace.open(target) else {
                throw ToolIssue("Choose an existing document, image or media file. Apps and scripts can’t open as documents.")
            }
        }
    }
}
