import AppKit
import UniformTypeIdentifiers

@MainActor
enum DesktopAgent {
    enum Command: String, CaseIterable {
        case list = "ls -1p ."
        case details = "ls -lhp ."
        case location = "pwd"
        case space = "df -h ."

        var invocation: (String, [String]) {
            switch self {
            case .list: return ("/bin/ls", ["-1p", "."])
            case .details: return ("/bin/ls", ["-lhp", "."])
            case .location: return ("/bin/pwd", [])
            case .space: return ("/bin/df", ["-h", "."])
            }
        }
    }

    static let names: Set<String> = ["terminal_inspect", "vaeltrio_search", "vaeltrio_page", "open_app", "share_from_app", "draft_for_app"]
    static let instructions = """
    Desktop tools require fresh approval each time. Use terminal_inspect with command exactly 'ls -1p .', 'ls -lhp .', 'pwd' or 'df -h .' in a folder the user picks. For other Terminal output request share_from_app with app 'Terminal'. Use vaeltrio_search with query for a new Vaeltrio search or vaeltrio_page with no arguments for the current selection/article. For any app use open_app with app (the user chooses the installed app), share_from_app with app (user pastes text), or draft_for_app with app and text (user reviews and copies, never auto-sent). Never claim a draft was posted, pasted or saved. No other commands or arbitrary app control.
    """

    // This path only sees a fresh composer submission. Never parse a transcript,
    // attachment, tool result, saved preference or model response as user intent.
    struct Request {
        let name: String
        let arguments: [String: Any]
        init(_ name: String, _ arguments: [String: String] = [:]) {
            self.name = name
            self.arguments = arguments
        }
    }

    static func explicitRequest(_ question: String, web: Bool, allApps: Bool, selectedApp: Bool = false) -> Request? {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.utf8.count <= 1400, !text.contains(where: \.isNewline) else { return nil }
        let prefix = #"(?i)^(?:please\s+|can you\s+|could you\s+)?(?:use (?:the )?desktop tool to |request to )?"#
        func match(_ pattern: String) -> [String]? {
            guard let regex = try? NSRegularExpression(pattern: prefix + pattern),
                  let result = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
            return (1..<result.numberOfRanges).map {
                Range(result.range(at: $0), in: text).map { String(text[$0]) } ?? ""
            }
        }

        let end = #"(?:[.?!](?:\s|$)|$)"#
        let app = #"([\p{L}\p{N}][\p{L}\p{N} +_-]{0,65}?)"#
        if let m = match(#"(?:open|launch)\s+"# + app + #"(?: on my mac)?(?: with (?:the|your) desktop tool)?"# + end) {
            return Request("open_app", ["app":m[0]])
        }
        if let m = match(#"(?:ask me to )?(?:request|share|read|import) (?:the )?(?:selected )?text from "# + app + #"(?: using (?:the )?desktop app sharing tool)?"# + end) {
            return Request("share_from_app", ["app":m[0]])
        }
        if let m = match(#"(?:use (?:the )?desktop draft tool to )?(?:prepare|create|write) (?:a )?"# + app + #" draft (?:with|containing) (?:the )?(?:exact )?(?:text )?['"“](.+?)['"”](?:[.?!]?(?:\s|$))"#) {
            return Request("draft_for_app", ["app":m[0], "text":m[1]])
        }
        if match(#"use vaeltrio_page to (?:read|summarize|inspect) (?:my |the )?(?:active |current )?(?:tab|page|selection)(?: or selection)?"# + end) != nil {
            return Request("vaeltrio_page")
        }
        if match(#"(?:read|request|summarize|inspect|share|show)(?: me)? (?:the |my )?(?:current |active )?vaeltrio (?:tab|page|selection|article)"# + end) != nil {
            return Request("vaeltrio_page")
        }

        // Capture only the query, never the rest of a multi-sentence instruction.
        let query = #"(?:(?:['"“]([^'"”]+)['"”])|(.+?))(?: now)?"# + end
        let vaeltrio = #"(?:use (?:the )?vaeltrio search tool to search (?:for )?|search (?:in )?vaeltrio (?:for )?|(?:request|use) vaeltrio_search (?:with )?(?:the )?(?:exact )?query[: ]+)"#
        let publicSearch = #"(?:search (?:the )?web (?:for )?|look up online |(?:request|use) web_search (?:with )?(?:the )?(?:exact )?query[: ]+)"#
        for (pattern, name) in [(vaeltrio,"vaeltrio_search"),(publicSearch,web ? "web_search" : "vaeltrio_search")] {
            if let m = match(pattern + query) {
                let raw = m[0].isEmpty ? m[1] : m[0]
                guard let term = AgentSearch.query(["query": raw]),
                      term.range(of: #"(?i)\b(?:and then|then|unless|instead|do not|don't)\b"#, options:.regularExpression) == nil else { return nil }
                return Request(name, ["query":term])
            }
        }
        if selectedApp, match(#"(?:use computer_controls to )?show (?:me )?the (?:available )?controls in the selected app"# + end) != nil {
            return Request("computer_controls")
        }
        if allApps, let m = match(#"(?:switch to|activate) "# + app + end) {
            return Request("computer_activate", ["app":m[0]])
        }
        if allApps, let m = match(#"show (?:me )?(?:the )?controls (?:in|for) "# + app + end) {
            return Request("computer_controls", ["app":m[0]])
        }
        if allApps, let m = match(#"(?:use computer_controls to )?(?:request|list|show|inspect) (?:the )?"# + app + #" controls"# + end) {
            return Request("computer_controls", ["app":m[0]])
        }
        if match(#"(?:use (?:the )?(?:read-only )?(?:terminal_inspect|terminal inspection tool)|run |list (?:the )?(?:files|contents)\b|show (?:the )?files\b)"#) != nil,
           text.range(of: #"[;&|<>$]|\b(?:unless|instead|except|without)\b"#,options:[.regularExpression,.caseInsensitive]) == nil {
            let commands = Command.allCases.filter { command in
                let literal = NSRegularExpression.escapedPattern(for: command.rawValue)
                return text.range(of: #"(?:^|\s|['"\x60])"# + literal + #"(?=['"\x60]?([.?!]?(?:$|\s+(?:in|on|then|and|now)\b)))"#, options:[.regularExpression,.caseInsensitive]) != nil
            }
            if commands.count == 1 {
                return Request("terminal_inspect", ["command":commands[0].rawValue])
            }
            if match(#"(?:use terminal_inspect to )?(?:list|show) (?:the )?(?:files|contents)(?: in (?:the |a |my )?(?:current |selected )?folder(?: I choose)?)?(?:,? then |[.?!]?$)"#) != nil {
                return Request("terminal_inspect", ["command":Command.list.rawValue])
            }
        }
        return nil
    }

    static func approval(_ name: String, _ args: [String: Any], _ provider: String) -> AgentToolApprovalRequest? {
        func field(_ key: String, _ limit: Int) -> String? {
            guard let value = args[key] as? String, value.utf8.count <= limit,
                  !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !value.unicodeScalars.contains(where: { (0x202A...0x202E).contains($0.value) || (0x2066...0x2069).contains($0.value) || ($0.value < 32 && !(key == "text" && [9,10,13].contains($0.value))) }) else { return nil }
            return value
        }
        let title: String, summary: String, detail: String
        switch name {
        case "terminal_inspect":
            guard args.count == 1, let command = field("command", 20), Command(rawValue: command) != nil else { return nil }
            title = "Run this read-only command?"
            summary = "Choose a folder next. Review the output before sharing it with \(provider)."
            detail = "$ " + command
        case "vaeltrio_search":
            guard args.count == 1, let query = field("query", 512) else { return nil }
            title = "Search in Vaeltrio?"
            summary = "Open a new search tab. Review the results in Vaeltrio before sharing with \(provider)."
            detail = query
        case "vaeltrio_page":
            guard args.isEmpty else { return nil }
            title = "Read the active Vaeltrio tab?"
            summary = "Review the selection or article in Vaeltrio before sharing with \(provider)."
            detail = "Active tab · Up to 6,000 characters"
        case "open_app", "share_from_app", "draft_for_app":
            guard let app = field("app", 80), args.count == (name == "draft_for_app" ? 2 : 1) else { return nil }
            if name == "open_app" {
                title = "Open an application?"
                summary = "You choose the installed app. Only the launch status goes to \(provider)."
                detail = "Requested app · " + app
            } else if name == "share_from_app" {
                title = "Share text from an app?"
                summary = "Paste only what you want \(provider) to read. You can edit it before sharing."
                detail = "Requested source · " + app
            } else {
                guard let text = field("text", 3500) else { return nil }
                title = "Prepare a draft for another app?"
                summary = "Review and copy the draft to your clipboard. You paste and send it yourself."
                detail = app + "\n\n" + text
            }
        default: return nil
        }
        return AgentToolApprovalRequest(toolName: name, title: title, summary: summary, argumentsPreview: detail, providerName: provider)
    }

    static let cancelled = "Cancelled. No content was shared. Do not retry."

    static func execute(_ name: String, _ args: [String: Any], provider: String) async throws -> String {
        guard approval(name, args, provider) != nil else { throw NovaAPIError.invalidResponse }
        try Task.checkCancellation()
        switch name {
        case "terminal_inspect":
            guard let command = Command(rawValue: args["command"] as? String ?? "") else { throw NovaAPIError.invalidResponse }
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.allowsMultipleSelection = false
            panel.message = "Run “\(command.rawValue)” here, then review the output."
            panel.prompt = "Run once"
            guard panel.runModal() == .OK, let folder = panel.url else { return cancelled }
            try Task.checkCancellation()
            let scoped = folder.startAccessingSecurityScopedResource()
            defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
            let invocation = command.invocation
            let output = try await Task.detached(priority: .userInitiated) {
                try run(invocation, in: folder)
            }.value
            try Task.checkCancellation()
            return review(command.rawValue, content: output, provider: provider) ?? cancelled
        case "vaeltrio_search", "vaeltrio_page":
            return try await vaeltrio(query: args["query"] as? String ?? "") ?? cancelled
        case "open_app":
            let panel = NSOpenPanel()
            panel.directoryURL = URL(fileURLWithPath: "/Applications")
            panel.allowedContentTypes = [.applicationBundle]
            panel.message = "Choose the app you want to open. Agent suggested " + (args["app"] as? String ?? "")
            panel.prompt = "Open once"
            guard panel.runModal() == .OK, let url = panel.url else { return cancelled }
            try Task.checkCancellation()
            _ = try await NSWorkspace.shared.openApplication(at: url, configuration: .init())
            return "Opened the user-selected application. No window contents were read."
        case "share_from_app":
            return review("Paste text from " + (args["app"] as? String ?? ""), content: "", provider: provider) ?? cancelled
        case "draft_for_app":
            guard let draft = review("Draft for " + (args["app"] as? String ?? ""), content: args["text"] as? String ?? "", provider: nil) else { return cancelled }
            try Task.checkCancellation()
            NSPasteboard.general.clearContents()
            guard NSPasteboard.general.setString(draft, forType: .string) else {
                throw NovaAPIError.providerConfiguration("Copy failed.")
            }
            return "Draft copied for manual pasting. Nothing was sent."
        default: throw NovaAPIError.invalidResponse
        }
    }

    // Never accept executable paths, shell text, environment or file operands from the model.
    nonisolated private static func run(_ invocation: (String, [String]), in directory: URL) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: invocation.0)
        process.arguments = invocation.1
        process.environment = ["LC_ALL": "C", "PATH": "/usr/bin:/bin"]
        process.currentDirectoryURL = directory
        process.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 8, execute: timeout)
        defer {
            timeout.cancel()
            try? pipe.fileHandleForReading.close()
            if process.isRunning { process.terminate() }
        }
        var data = Data()
        while data.count <= 16384 {
            guard let part = try pipe.fileHandleForReading.read(upToCount: 4096), !part.isEmpty else { break }
            data.append(part)
        }
        let output = String(decoding: data.prefix(16384), as: UTF8.self)
        if data.count > 16384 || output.count > 5900 { return String(output.prefix(5900)) + "\n[Output clipped]" }
        process.waitUntilExit()
        return "Exit \(process.terminationStatus)\n" + output
    }

    private static func review(_ title: String, content: String, provider: String?) -> String? {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = provider.map { "Only the text below goes to \($0). Remove anything private." }
            ?? "Copying replaces your clipboard. Review the text before pasting it into another app."
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 420, height: 200))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        let editor = NSTextView(frame: scroll.contentView.bounds)
        editor.isRichText = false
        editor.isVerticallyResizable = true
        editor.autoresizingMask = [.width]
        editor.textContainer?.widthTracksTextView = true
        editor.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        editor.string = content
        scroll.documentView = editor
        alert.accessoryView = scroll
        alert.window.initialFirstResponder = editor
        alert.addButton(withTitle: provider == nil ? "Copy draft" : "Share once")
        alert.addButton(withTitle: "Cancel")
        while alert.runModal() == .alertFirstButtonReturn {
            if (1...6000).contains(editor.string.count), editor.string.utf8.count <= 32000 { return editor.string }
            alert.informativeText = "Enter 1 to 6,000 characters and keep the text under 32 KB."
        }
        return nil
    }

    private static var pendingToken: String?
    private static var responseText: String?

    static func receive(_ url: URL) {
        guard let token = pendingToken, responseText == nil,
              let id = UUID(uuidString: url.lastPathComponent),
              url.absoluteString == "com.novatechnologies.novacopilot://agent-reply/" + id.uuidString else { return }
        let board = NSPasteboard(name: .init("com.novaos.reply." + id.uuidString))
        guard let bytes = board.data(forType: .init("com.novaos.agent.response")), bytes.count <= 65536,
              let fields = try? JSONDecoder().decode([String:String].self, from: bytes),
              fields["request"] == token, let text = fields["text"], text.count <= 6000 else { return }
        board.clearContents()
        responseText = text
    }

    private static func vaeltrio(query: String) async throws -> String? {
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.novaos.desktop"),
              Bundle(url: app)?.object(forInfoDictionaryKey: "CaelvyrAgentBridge") as? Int == 1 else {
            throw NovaAPIError.providerConfiguration("Install or update Vaeltrio to 2.2.1 or later, then reopen it.")
        }
        guard pendingToken == nil else { throw NovaAPIError.invalidResponse }
        let token = UUID().uuidString
        pendingToken = token
        defer { pendingToken = nil; responseText = nil }
        let board = NSPasteboard(name: .init("com.novaos.agent." + token))
        board.clearContents()
        defer { board.clearContents(); board.releaseGlobally() }
        let data = try JSONEncoder().encode(["pid": String(ProcessInfo.processInfo.processIdentifier),
                                            "issued": String(Date().timeIntervalSince1970), "query": query])
        guard board.setData(data, forType: .init("com.novaos.agent.request")),
              let url = URL(string: "vaeltrio-agent://request/" + token) else { throw NovaAPIError.invalidResponse }
        let config = NSWorkspace.OpenConfiguration()
        config.addsToRecentItems = false
        _ = try await NSWorkspace.shared.open([url], withApplicationAt: app, configuration: config)
        for _ in 0..<600 {
            try Task.checkCancellation()
            if let result = responseText {
                guard result.count <= 6000 else { throw NovaAPIError.invalidResponse }
                return result.isEmpty ? nil : result
            }
            try await Task.sleep(nanoseconds: 200_000_000)
        }
        throw NovaAPIError.providerConfiguration("Vaeltrio review timed out.")
    }
}
