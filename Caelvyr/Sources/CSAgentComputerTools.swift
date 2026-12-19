import AppKit
import Foundation

enum CSAgentComputerTools {
    static func searchGoogleInChrome(_ query: String) throws {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CSAgentComputerToolError.emptyQuery }
        guard let chromeURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.Chrome") else {
            throw CSAgentComputerToolError.appNotInstalled("Google Chrome")
        }
        var components = URLComponents(string: "https://www.google.com/search")!
        components.queryItems = [URLQueryItem(name: "q", value: String(trimmed.prefix(300)))]
        guard let searchURL = components.url else { throw CSAgentComputerToolError.invalidURL }
        NSWorkspace.shared.open([searchURL], withApplicationAt: chromeURL, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            if let error { NSLog("Caelvyr could not open Google Chrome: %@", error.localizedDescription) }
        }
    }

    static func openMicrosoftWord() throws {
        guard let wordURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.microsoft.Word") else {
            throw CSAgentComputerToolError.appNotInstalled("Microsoft Word")
        }
        NSWorkspace.shared.openApplication(at: wordURL, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            if let error { NSLog("Caelvyr could not open Microsoft Word: %@", error.localizedDescription) }
        }
    }

    static func openXcodeProject(in folder: URL) throws {
        guard let xcodeURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.dt.Xcode") else {
            throw CSAgentComputerToolError.appNotInstalled("Xcode")
        }
        let project = (try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ))?.first(where: { ["xcworkspace", "xcodeproj"].contains($0.pathExtension.lowercased()) }) ?? folder
        NSWorkspace.shared.open([project], withApplicationAt: xcodeURL, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            if let error { NSLog("Caelvyr could not open Xcode project: %@", error.localizedDescription) }
        }
    }

    @MainActor
    static func readCurrentChromePage() throws -> ContextAttachment {
        let source = #"""
        tell application "Google Chrome"
            if (count of windows) is 0 then return ""
            set currentTab to active tab of front window
            set pageTitle to title of currentTab
            set pageURL to URL of currentTab
            set pageText to execute currentTab javascript "document.body ? document.body.innerText : ''"
            return pageTitle & linefeed & pageURL & linefeed & pageText
        end tell
        """#
        guard let script = NSAppleScript(source: source) else {
            throw CSAgentComputerToolError.chromeScriptUnavailable
        }
        var errorInfo: NSDictionary?
        let result = script.executeAndReturnError(&errorInfo)
        if let errorInfo {
            let detail = errorInfo["NSAppleScriptErrorMessage"] as? String ?? "macOS denied access to Google Chrome."
            throw CSAgentComputerToolError.chromeReadFailed(detail)
        }
        let raw = result.stringValue ?? ""
        let lines = raw.components(separatedBy: .newlines)
        guard lines.count >= 3, let pageURL = lines.dropFirst().first, pageURL.hasPrefix("http") else {
            throw CSAgentComputerToolError.noActiveChromePage
        }
        let title = String(lines[0].prefix(180)).trimmingCharacters(in: .whitespacesAndNewlines)
        let pageText = lines.dropFirst(2).joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !pageText.isEmpty else { throw CSAgentComputerToolError.noReadablePageText }
        let excerpt = String(pageText.prefix(ContextTextExtractor.maximumCharacters))
        let safeTitle = title.isEmpty ? "Untitled page" : title
        let sourceText = "Page title: \(safeTitle)\nPage URL: \(pageURL)\n\n\(excerpt)"
        return ContextAttachment(
            name: "Chrome · \(safeTitle)",
            kind: .textDocument,
            extractedText: sourceText,
            previewData: nil,
            originalCharacterCount: pageText.count
        )
    }

    @MainActor
    static func googleSearchAndReadChrome(_ query: String) async throws -> String {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CSAgentComputerToolError.emptyQuery }
        guard NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.Chrome") != nil else {
            throw CSAgentComputerToolError.appNotInstalled("Google Chrome")
        }
        var components = URLComponents(string: "https://www.google.com/search")!
        components.queryItems = [URLQueryItem(name: "q", value: String(trimmed.prefix(300)))]
        guard let searchURL = components.url else { throw CSAgentComputerToolError.invalidURL }
        let urlLiteral = searchURL.absoluteString
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let source = #"""
        tell application "Google Chrome"
            if (count of windows) is 0 then make new window
            set targetTab to active tab of front window
            set URL of targetTab to "\#(urlLiteral)"
            repeat 40 times
                if (loading of targetTab) is false then exit repeat
                delay 0.25
            end repeat
            set pageTitle to title of targetTab
            set pageURL to URL of targetTab
            set pageText to execute targetTab javascript "document.body ? document.body.innerText : ''"
            return pageTitle & linefeed & pageURL & linefeed & pageText
        end tell
        """#
        return try await Task.detached(priority: .userInitiated) {
            let raw = try Self.executeAppleScript(source)
            let page = try Self.parseChromePage(raw)
            return "Google results: \(page.title.isEmpty ? "Search results" : page.title)\nURL: \(page.url)\n\n\(page.text.prefix(5_000))"
        }.value
    }

    @MainActor
    static func readCurrentChromePageForAgent() async throws -> String {
        let source = #"""
        tell application "Google Chrome"
            if (count of windows) is 0 then return ""
            set currentTab to active tab of front window
            set pageTitle to title of currentTab
            set pageURL to URL of currentTab
            set pageText to execute currentTab javascript "document.body ? document.body.innerText : ''"
            return pageTitle & linefeed & pageURL & linefeed & pageText
        end tell
        """#
        return try await Task.detached(priority: .userInitiated) {
            let raw = try Self.executeAppleScript(source)
            let page = try Self.parseChromePage(raw)
            return "Page title: \(page.title.isEmpty ? "Untitled page" : page.title)\nPage URL: \(page.url)\n\n\(page.text.prefix(ContextTextExtractor.maximumCharacters))"
        }.value
    }

    private static func executeAppleScript(_ source: String) throws -> String {
        guard let script = NSAppleScript(source: source) else {
            throw CSAgentComputerToolError.chromeScriptUnavailable
        }
        var errorInfo: NSDictionary?
        let result = script.executeAndReturnError(&errorInfo)
        if let errorInfo {
            let detail = errorInfo["NSAppleScriptErrorMessage"] as? String ?? "macOS denied access to Google Chrome."
            throw CSAgentComputerToolError.chromeReadFailed(detail)
        }
        return result.stringValue ?? ""
    }

    private static func parseChromePage(_ raw: String) throws -> (title: String, url: String, text: String) {
        let lines = raw.components(separatedBy: .newlines)
        guard lines.count >= 3, let pageURL = lines.dropFirst().first, pageURL.hasPrefix("http") else {
            throw CSAgentComputerToolError.noActiveChromePage
        }
        let title = String(lines[0].prefix(180)).trimmingCharacters(in: .whitespacesAndNewlines)
        let pageText = lines.dropFirst(2).joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !pageText.isEmpty else { throw CSAgentComputerToolError.noReadablePageText }
        return (title, pageURL, pageText)
    }

    static func calculate(_ expression: String) throws -> String {
        var parser = SafeArithmeticParser(expression)
        let value = try parser.evaluate()
        if value.rounded() == value, abs(value) < 1_000_000_000_000 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.10g", value)
    }

    static func searchSuppliedDocuments(_ query: String, messages: [NovaAPIMessage]) throws -> String {
        let terms = Array(Set(query.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init).filter { $0.count > 1 }))
        guard !terms.isEmpty else { throw CSAgentComputerToolError.emptyQuery }
        let sources = messages.filter { $0.role == "user" }.flatMap { message -> [String] in
            let startMarker = "--- BEGIN EXTRACTED TEXT ---"
            let endMarker = "--- END EXTRACTED TEXT ---"
            var remaining = message.content[...]
            var extracted: [String] = []
            while let start = remaining.range(of: startMarker),
                  let end = remaining[start.upperBound...].range(of: endMarker) {
                let text = String(remaining[start.upperBound..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty { extracted.append(text) }
                remaining = remaining[end.upperBound...]
            }
            return extracted
        }
        var matches: [(score: Int, excerpt: String)] = []
        for source in sources {
            let lower = source.lowercased()
            let positions = terms.compactMap { term -> Int? in
                guard let range = lower.range(of: term) else { return nil }
                return lower.distance(from: lower.startIndex, to: range.lowerBound)
            }
            guard let first = positions.min() else { continue }
            let startOffset = max(0, first - 300)
            let start = source.index(source.startIndex, offsetBy: startOffset)
            let end = source.index(start, offsetBy: min(1_000, source.distance(from: start, to: source.endIndex)))
            let excerpt = String(source[start..<end])
            let score = terms.reduce(0) { total, term in total + min(5, lower.components(separatedBy: term).count - 1) }
            matches.append((score, excerpt))
        }
        let selected = matches.sorted { $0.score > $1.score }.prefix(4)
        guard !selected.isEmpty else { return "No matching text was found in the documents attached to this chat." }
        return selected.enumerated().map { "Result \($0.offset + 1):\n\($0.element.excerpt)" }.joined(separator: "\n\n")
    }

    static func readPublicGitHub(_ arguments: [String: Any]) async throws -> String {
        func component(_ name: String) throws -> String {
            guard let raw = arguments[name] as? String,
                  raw.range(of: #"^[A-Za-z0-9_.-]{1,100}$"#, options: .regularExpression) != nil,
                  raw != ".", raw != ".." else {
                throw CSAgentComputerToolError.invalidGitHubRequest
            }
            return raw.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? raw
        }
        func get(_ path: String, query: [URLQueryItem] = []) async throws -> Any {
            var components = URLComponents(string: "https://api.github.com\(path)")!
            if !query.isEmpty { components.queryItems = query }
            guard let url = components.url else { throw CSAgentComputerToolError.invalidURL }
            var request = URLRequest(url: url)
            request.timeoutInterval = 10
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
            request.setValue("Caelvyr-Agent/\(CaelvyrBrand.version)", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await NovaNetworkSession.shared.data(for: request)
            guard data.count <= 1_000_000 else { throw CSAgentComputerToolError.gitHubResponseTooLarge }
            guard let http = response as? HTTPURLResponse else { throw NovaAPIError.invalidResponse }
            if http.statusCode == 404 { throw CSAgentComputerToolError.gitHubNotFound }
            if http.statusCode == 403 || http.statusCode == 429 { throw CSAgentComputerToolError.gitHubRateLimited }
            guard (200..<300).contains(http.statusCode) else {
                throw CSAgentComputerToolError.gitHubHTTPStatus(http.statusCode)
            }
            return try JSONSerialization.jsonObject(with: data)
        }
        func string(_ value: Any?) -> String { value as? String ?? "" }

        let action = arguments["action"] as? String ?? ""
        if action == "search_repositories" {
            let query = String((arguments["query"] as? String ?? "").prefix(120)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !query.isEmpty else { throw CSAgentComputerToolError.invalidGitHubRequest }
            let result = try await get("/search/repositories", query: [URLQueryItem(name: "q", value: query), URLQueryItem(name: "per_page", value: "5")])
            let items = (result as? [String: Any])?["items"] as? [[String: Any]] ?? []
            guard !items.isEmpty else { return "No public repositories matched that search." }
            return items.prefix(5).map { item in
                "\(string(item["full_name"])) — \(string(item["description"]))\nURL: \(string(item["html_url"]))\nStars: \(item["stargazers_count"] ?? 0) · Language: \(string(item["language"]))"
            }.joined(separator: "\n\n")
        }

        let owner = try component("owner")
        let repo = try component("repo")
        let base = "/repos/\(owner)/\(repo)"
        if action == "get_repository" {
            let data = try await get(base) as? [String: Any] ?? [:]
            return "\(string(data["full_name"])): \(string(data["description"]))\nURL: \(string(data["html_url"]))\nDefault branch: \(string(data["default_branch"])) · Language: \(string(data["language"]))\nStars: \(data["stargazers_count"] ?? 0) · Open issues: \(data["open_issues_count"] ?? 0)"
        }
        if action == "read_file" {
            guard let rawPath = arguments["path"] as? String, !rawPath.isEmpty, rawPath.count <= 300,
                  !rawPath.hasPrefix("/"), !rawPath.split(separator: "/").contains("..") else {
                throw CSAgentComputerToolError.invalidGitHubRequest
            }
            let path = rawPath.split(separator: "/").map { String($0).addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? String($0) }.joined(separator: "/")
            var query: [URLQueryItem] = []
            if let ref = arguments["ref"] as? String, !ref.isEmpty { query.append(URLQueryItem(name: "ref", value: String(ref.prefix(120)))) }
            let data = try await get("\(base)/contents/\(path)", query: query) as? [String: Any] ?? [:]
            guard data["type"] as? String == "file", let encoded = data["content"] as? String,
                  let fileData = Data(base64Encoded: encoded.filter { !$0.isWhitespace }) else {
                throw CSAgentComputerToolError.invalidGitHubRequest
            }
            let content = String(decoding: fileData, as: UTF8.self)
            return "\(string(data["path"])) — \(string(data["html_url"]))\n\n\(content.prefix(4_000))\(content.count > 4_000 ? "\n[Excerpt truncated.]" : "")"
        }
        if action == "search_issues" {
            let query = String((arguments["query"] as? String ?? "").prefix(120)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !query.isEmpty else { throw CSAgentComputerToolError.invalidGitHubRequest }
            let result = try await get("/search/issues", query: [URLQueryItem(name: "q", value: "repo:\(arguments["owner"] as? String ?? "")/\(arguments["repo"] as? String ?? "") \(query)"), URLQueryItem(name: "per_page", value: "5")])
            let items = (result as? [String: Any])?["items"] as? [[String: Any]] ?? []
            guard !items.isEmpty else { return "No public issues or pull requests matched that search." }
            return items.prefix(5).map { item in
                "#\(item["number"] ?? "") \(string(item["title"]))\nURL: \(string(item["html_url"]))\n\(string(item["body"]).prefix(500))"
            }.joined(separator: "\n\n")
        }
        if action == "list_pull_requests" {
            let requestedState = arguments["state"] as? String ?? "open"
            let state = ["open", "closed", "all"].contains(requestedState) ? requestedState : "open"
            let result = try await get("\(base)/pulls", query: [URLQueryItem(name: "state", value: state), URLQueryItem(name: "per_page", value: "5")])
            let items = result as? [[String: Any]] ?? []
            guard !items.isEmpty else { return "No public pull requests matched that state." }
            return items.prefix(5).map { item in "#\(item["number"] ?? "") \(string(item["title"]))\nURL: \(string(item["html_url"]))" }.joined(separator: "\n\n")
        }
        throw CSAgentComputerToolError.invalidGitHubRequest
    }
}

private struct SafeArithmeticParser {
    private let characters: [Character]
    private var index = 0

    init(_ expression: String) { characters = Array(expression.prefix(120)) }

    mutating func evaluate() throws -> Double {
        guard !characters.isEmpty else { throw CSAgentComputerToolError.invalidCalculation }
        let value = try parseExpression()
        skipWhitespace()
        guard index == characters.count, value.isFinite else { throw CSAgentComputerToolError.invalidCalculation }
        return value
    }

    private mutating func parseExpression() throws -> Double {
        var value = try parseTerm()
        while true {
            skipWhitespace()
            if consume("+") { value += try parseTerm() }
            else if consume("-") { value -= try parseTerm() }
            else { return value }
        }
    }

    private mutating func parseTerm() throws -> Double {
        var value = try parsePower()
        while true {
            skipWhitespace()
            if consume("*") { value *= try parsePower() }
            else if consume("/") {
                let divisor = try parsePower()
                guard divisor != 0 else { throw CSAgentComputerToolError.divisionByZero }
                value /= divisor
            } else if consume("%") {
                let divisor = try parsePower()
                guard divisor != 0 else { throw CSAgentComputerToolError.divisionByZero }
                value = value.truncatingRemainder(dividingBy: divisor)
            } else { return value }
        }
    }

    private mutating func parsePower() throws -> Double {
        let base = try parseUnary()
        skipWhitespace()
        if consume("^") {
            let exponent = try parsePower()
            let value = Foundation.pow(base, exponent)
            guard value.isFinite else { throw CSAgentComputerToolError.invalidCalculation }
            return value
        }
        return base
    }

    private mutating func parseUnary() throws -> Double {
        skipWhitespace()
        if consume("+") { return try parseUnary() }
        if consume("-") { return -(try parseUnary()) }
        return try parsePrimary()
    }

    private mutating func parsePrimary() throws -> Double {
        skipWhitespace()
        if consume("(") {
            let value = try parseExpression()
            skipWhitespace()
            guard consume(")") else { throw CSAgentComputerToolError.invalidCalculation }
            return value
        }
        let start = index
        var decimalSeen = false
        while index < characters.count {
            let character = characters[index]
            if character.isNumber { index += 1 }
            else if character == ".", !decimalSeen { decimalSeen = true; index += 1 }
            else { break }
        }
        guard index > start, let value = Double(String(characters[start..<index])), value.isFinite else {
            throw CSAgentComputerToolError.invalidCalculation
        }
        return value
    }

    private mutating func consume(_ character: Character) -> Bool {
        guard index < characters.count, characters[index] == character else { return false }
        index += 1
        return true
    }

    private mutating func skipWhitespace() {
        while index < characters.count, characters[index].isWhitespace { index += 1 }
    }
}

enum CSAgentComputerToolError: LocalizedError {
    case emptyQuery
    case invalidURL
    case appNotInstalled(String)
    case chromeScriptUnavailable
    case chromeReadFailed(String)
    case noActiveChromePage
    case noReadablePageText
    case invalidCalculation
    case divisionByZero
    case invalidGitHubRequest
    case gitHubResponseTooLarge
    case gitHubNotFound
    case gitHubRateLimited
    case gitHubHTTPStatus(Int)

    var errorDescription: String? {
        switch self {
        case .emptyQuery:
            return "Type a question before opening Google Search."
        case .invalidURL:
            return "Caelvyr couldn’t make that Google Search link."
        case .appNotInstalled(let name):
            return "\(name) isn’t installed in the Applications folder."
        case .chromeScriptUnavailable:
            return "Caelvyr couldn’t prepare the Google Chrome page reader."
        case .chromeReadFailed(let detail):
            return "Couldn’t read the current Chrome page. Allow Caelvyr to control Google Chrome in System Settings. In Chrome, also enable View → Developer → Allow JavaScript from Apple Events. (\(detail))"
        case .noActiveChromePage:
            return "Open a web page in Google Chrome, then try Share Chrome page again."
        case .noReadablePageText:
            return "The current Chrome page has no readable text to share."
        case .invalidCalculation:
            return "Use a numeric expression with parentheses and +, -, *, /, %, or ^."
        case .divisionByZero:
            return "The expression divides by zero."
        case .invalidGitHubRequest:
            return "Caelvyr couldn’t validate that public GitHub request."
        case .gitHubResponseTooLarge:
            return "GitHub returned too much data. Narrow the file or repository request."
        case .gitHubNotFound:
            return "That public GitHub repository or item wasn’t found."
        case .gitHubRateLimited:
            return "GitHub’s public API rate limit was reached. Try again later."
        case .gitHubHTTPStatus(let status):
            return "GitHub returned HTTP \(status)."
        }
    }
}
