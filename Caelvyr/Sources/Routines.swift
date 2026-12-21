import SwiftUI
import EventKit

struct RoutineStep: Codable, Equatable, Identifiable {
    enum Kind: String, Codable, CaseIterable {
        case app = "Open app", site = "Open website", folder = "Open folder"
        case focus = "Run Focus shortcut", organize = "Sort files", briefing = "Today’s briefing"
        var icon: String {
            switch self {
            case .app: return "macwindow"
            case .site: return "globe"
            case .folder: return "folder"
            case .focus: return "moon"
            case .organize: return "tray.2"
            case .briefing: return "calendar"
            }
        }
    }
    var id = UUID()
    let kind: Kind
    var value = ""
    var bookmark: Data?

    init(_ kind: Kind, _ value: String = "", bookmark: Data? = nil) {
        self.kind = kind
        self.value = value
        self.bookmark = bookmark
    }

    var summary: String {
        switch kind {
        case .app: return value
        case .site: return siteURL?.host ?? value
        case .folder: return value.isEmpty ? "Choose folder" : (value as NSString).lastPathComponent
        case .focus: return "Shortcut · " + value
        case .organize: return "Review files by type before moving"
        case .briefing: return "Today’s events and reminders"
        }
    }

    var title: String {
        switch kind {
        case .app: return "Open " + value
        case .site: return siteURL?.absoluteString ?? value
        case .folder: return value.isEmpty ? "Choose a folder in Finder" : value
        case .focus: return "Run shortcut “\(value)”"
        case .organize: return "Choose a folder and review file moves"
        case .briefing: return "Read today’s calendar and due reminders"
        }
    }

    var siteURL: URL? {
        guard !value.contains(where: \.isWhitespace), !value.contains("\\"),
              let url = URL(string: value.contains("://") ? value : "https://" + value),
              url.scheme?.lowercased() == "https", let host = url.host, host.contains("."),
              !host.hasPrefix("."), !host.hasSuffix("."), url.port == nil,
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil else { return nil }
        return url
    }

    var shortcutURL: URL? {
        var url = URLComponents()
        url.scheme = "shortcuts"
        url.host = "run-shortcut"
        url.queryItems = [URLQueryItem(name: "name", value: value)]
        return url.url
    }

    var allowsTrust: Bool {
        switch kind {
        case .app: return true
        case .folder: return bookmark != nil
        case .site: return siteURL?.path.isEmpty == true || siteURL?.path == "/"
        default: return false
        }
    }

    func validate() throws {
        guard value.count <= 512, value.rangeOfCharacter(from: .controlCharacters) == nil else {
            throw ToolIssue("Keep each action on one line and under 513 characters.")
        }
        switch kind {
        case .app:
            guard QuickLaunch.parse("open " + value) == .application(value) else {
                throw ToolIssue("Enter an installed app name, such as Notes.")
            }
        case .site:
            guard siteURL != nil else { throw ToolIssue("Enter an HTTPS site without credentials, a port, query or fragment.") }
        case .folder:
            guard (value.isEmpty && bookmark == nil) || (value.hasPrefix("/") && bookmark != nil) else {
                throw ToolIssue("Choose a folder again.")
            }
        case .focus:
            guard !value.isEmpty, value.count <= 80, shortcutURL != nil else { throw ToolIssue("Enter the name of your Focus shortcut.") }
        case .organize, .briefing: break
        }
    }

    @MainActor
    static func chooseFolder(_ prompt: String) -> URL? {
        let panel = NSOpenPanel()
        panel.message = prompt
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        return panel.runModal() == .OK ? panel.url : nil
    }

    @MainActor
    func execute() async throws -> String {
        try Task.checkCancellation()
        try validate()
        switch kind {
        case .app:
            try await QuickLaunch.application(value).run()
        case .site:
            guard let url = siteURL else { throw ToolIssue("Check the website address.") }
            try await QuickLaunch.site(url).run()
        case .folder:
            let folder: URL
            if let bookmark {
                var stale = false
                folder = try URL(resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutUI],
                                 relativeTo: nil, bookmarkDataIsStale: &stale)
                guard !stale, folder.path == value else { throw ToolIssue("Folder moved. Edit the routine and choose it again.") }
            } else {
                guard let chosen = Self.chooseFolder("Choose a folder to open in Finder.") else { throw CancellationError() }
                folder = chosen
            }
            let access = folder.startAccessingSecurityScopedResource()
            defer { if access { folder.stopAccessingSecurityScopedResource() } }
            try RoutineSort.checkFolder(folder)
            try Task.checkCancellation()
            guard NSWorkspace.shared.open(folder) else { throw ToolIssue("Finder couldn’t open the chosen folder.") }
            return "Opened \(folder.lastPathComponent)"
        case .focus:
            guard let url = shortcutURL, NSWorkspace.shared.open(url) else { throw ToolIssue("Unable to open Apple Shortcuts.") }
            return "Sent “\(value)” to Shortcuts. Check Focus in Control Center."
        case .briefing:
            return try await RoutineBriefing().today()
        case .organize:
            throw ToolIssue("Review file moves first.")
        }
        return title
    }
}

struct DesktopRoutine: Codable, Equatable, Identifiable {
    var id = UUID()
    var name = ""
    var steps: [RoutineStep] = []
    var trusted = false
    var allowsTrust: Bool { !steps.isEmpty && steps.allSatisfy(\.allowsTrust) }
    var skipReview: Bool { trusted && allowsTrust }

    var icon: String {
        if steps.contains(where: { $0.kind == .focus }) { return "moon.stars" }
        if steps.contains(where: { $0.kind == .briefing }) { return "sunrise" }
        if steps.contains(where: { $0.kind == .organize }) { return "tray.2" }
        if steps.contains(where: { $0.kind == .app && $0.value == "Visual Studio Code" }) { return "chevron.left.forwardslash.chevron.right" }
        if steps.contains(where: { $0.kind == .app && $0.value == "FaceTime" }) { return "video" }
        return steps.first?.kind.icon ?? "square.stack"
    }

    static let starters: [DesktopRoutine] = [
        .init(name: "Start coding", steps: [.init(.app, "Visual Studio Code"), .init(.site, "github.com"), .init(.folder)]),
        .init(name: "Meeting prep", steps: [.init(.app, "Calendar"), .init(.app, "Notes"), .init(.app, "FaceTime")]),
        .init(name: "Focus mode", steps: [.init(.app, "Notes"), .init(.focus, "Caelvyr Focus")]),
        .init(name: "Clean downloads", steps: [.init(.organize)]),
        .init(name: "Morning briefing", steps: [.init(.briefing)])
    ]

    static func key(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ").lowercased()
    }

    func validate() throws {
        guard !Self.key(name).isEmpty, name.count <= 48, name.rangeOfCharacter(from: .controlCharacters) == nil,
              !name.hasSuffix("."), !name.hasSuffix("?"), !name.hasSuffix("!") else {
            throw ToolIssue("Choose a name up to 48 characters without ending punctuation.")
        }
        guard (1...10).contains(steps.count), Set(steps.map(\.id)).count == steps.count else {
            throw ToolIssue("Include 1 to 10 actions.")
        }
        guard !steps.dropLast().contains(where: { $0.kind == .organize }) else {
            throw ToolIssue("Put Sort files last so you can review the moves.")
        }
        for step in steps { try step.validate() }
    }
}

@MainActor
final class RoutineLibrary: ObservableObject {
    static let shared = RoutineLibrary(scope: OrbitSpace.active(.standard).scope)
    private let defaults: UserDefaults
    private var key = ""
    @Published private(set) var items: [DesktopRoutine]

    init(defaults: UserDefaults = .standard, scope: String = "") {
        self.defaults = defaults
        items = []
        selectSpace(scope)
    }

    func selectSpace(_ scope: String) {
        key = "caelvyr.desktopRoutines.v1" + scope
        if let data = defaults.data(forKey: key), let items = try? JSONDecoder().decode([DesktopRoutine].self, from: data) {
            self.items = items
        } else {
            items = DesktopRoutine.starters
        }
    }

    func matching(_ name: String) -> DesktopRoutine? {
        items.first { DesktopRoutine.key($0.name) == DesktopRoutine.key(name) }
    }

    private func replace(_ next: [DesktopRoutine]) throws {
        let data = try JSONEncoder().encode(next)
        defaults.set(data, forKey: key)
        items = next
    }

    @discardableResult
    func save(_ draft: DesktopRoutine) throws -> DesktopRoutine {
        var result = draft
        result.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        for i in result.steps.indices where result.steps[i].kind != .folder {
            result.steps[i].value = result.steps[i].value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        try result.validate()
        if let match = matching(result.name), match.id != result.id { throw ToolIssue("That routine name is already in use.") }
        result.trusted = false
        var next = items
        if let index = next.firstIndex(where: { $0.id == result.id }) { next[index] = result }
        else { next.append(result) }
        try replace(next)
        return result
    }

    func remove(_ routine: DesktopRoutine) throws {
        try replace(items.filter { $0.id != routine.id })
    }

    func setTrust(_ value: Bool, for routine: DesktopRoutine) throws {
        guard let index = items.firstIndex(of: routine), !value || routine.allowsTrust else {
            throw ToolIssue("Review the current actions first.")
        }
        var next = items
        next[index].trusted = value
        try replace(next)
    }
}

struct RoutineSort {
    struct Move: Identifiable {
        let file: PickedFile
        let target: URL
        var id: URL { file.url }
    }
    let folder: URL
    let moves: [Move]
    let skipped: Int

    static func checkFolder(_ url: URL) throws {
        let attr = try FileManager.default.attributesOfItem(atPath: url.path)
        guard url.isFileURL, attr[.type] as? FileAttributeType == .typeDirectory,
              try url.resourceValues(forKeys: [.isPackageKey]).isPackage != true else {
            throw ToolIssue("Choose a regular folder. Apps, packages and links are skipped.")
        }
    }

    static func category(_ url: URL) -> String? {
        switch url.pathExtension.lowercased() {
        case "png", "jpg", "jpeg", "webp", "gif", "heic", "tiff": return "Images"
        case "pdf", "txt", "rtf", "md", "docx", "doc", "xls", "xlsx", "pptx", "ppt", "csv", "pages", "key", "numbers": return "Documents"
        case "mp3", "mp4", "wav", "mov", "m4a", "m4v": return "Media"
        case "zip", "tar", "gz", "7z", "rar": return "Archives"
        default: return nil
        }
    }

    init(_ root: URL) throws {
        try Self.checkFolder(root)
        let files = try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil,
                                                                 options: [.skipsHiddenFiles])
        var plan: [Move] = []
        for url in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            try Task.checkCancellation()
            guard plan.count < 100, let group = Self.category(url), let file = try? PickedFile(url) else { continue }
            let directory = root.appendingPathComponent(group, isDirectory: true)
            if FileManager.default.fileExists(atPath: directory.path), (try? Self.checkFolder(directory)) == nil { continue }
            let target = directory.appendingPathComponent(url.lastPathComponent)
            if !FileManager.default.fileExists(atPath: target.path) { plan.append(Move(file: file, target: target)) }
        }
        folder = root
        moves = plan
        skipped = files.count - plan.count
    }

    // A change after review never authorizes a different file or a replacement.
    func apply() -> (moved: Int, failures: [String]) {
        var moved = 0
        var failures: [String] = []
        for move in moves {
            if Task.isCancelled { break }
            do {
                try Self.checkFolder(folder)
                try move.file.check()
                let directory = move.target.deletingLastPathComponent()
                if !FileManager.default.fileExists(atPath: directory.path) {
                    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
                }
                try Self.checkFolder(directory)
                _ = try move.file.move(to: move.target)
                moved += 1
            } catch { failures.append(move.file.url.lastPathComponent) }
        }
        return (moved, failures)
    }
}

struct RoutineAgenda {
    struct Event {
        let start: Date
        let end: Date
        let allDay: Bool
        let title: String
    }

    static func summary(now: Date, events: [Event]?, reminders: [String]?) -> String {
        var lines = [now.formatted(date: .complete, time: .omitted)]
        if let events {
            let remaining = events.filter { $0.end > now }.sorted { $0.start < $1.start }
            let count = remaining.count
            lines.append("\n\(count) remaining " + (count == 1 ? "event" : "events"))
            for event in remaining.prefix(12) {
                let time = event.allDay ? "All day" : event.start.formatted(date: .omitted, time: .shortened)
                let prefix = !event.allDay && event.start <= now ? "Now · " : ""
                lines.append(prefix + time + " · " + event.title)
            }
            if count > 12 { lines.append("+ \(count - 12) more in Calendar") }
        } else { lines.append("\nCalendar unavailable. Check access in System Settings.") }
        if let reminders {
            let count = reminders.count
            lines.append("\n\(count) " + (count == 1 ? "reminder" : "reminders") + " due today")
            lines.append(contentsOf: reminders.prefix(12).map { "• " + $0 })
            if count > 12 { lines.append("+ \(count - 12) more in Reminders") }
        } else { lines.append("\nReminders unavailable. Check access in System Settings.") }
        return lines.joined(separator: "\n")
    }
}

private actor RoutineBriefing {
    private let store = EKEventStore()

    private func access(_ kind: EKEntityType) async throws -> Bool {
        if #available(macOS 14, *) {
            if kind == .event { return try await store.requestFullAccessToEvents() }
            return try await store.requestFullAccessToReminders()
        }
        return try await store.requestAccess(to: kind)
    }

    func today() async throws -> String {
        let calendar = Calendar.current
        let now = Date()
        guard let day = calendar.dateInterval(of: .day, for: now) else { throw ToolIssue("Couldn’t determine today’s date.") }
        var events: [RoutineAgenda.Event]?
        var reminders: [String]?
        try Task.checkCancellation()
        if (try? await access(.event)) == true {
            try Task.checkCancellation()
            let predicate = store.predicateForEvents(withStart: day.start, end: day.end, calendars: nil)
            events = store.events(matching: predicate).compactMap { event in
                guard event.status != .canceled, let start = event.startDate, let end = event.endDate else { return nil }
                return RoutineAgenda.Event(start: start, end: end, allDay: event.isAllDay, title: event.title ?? "Untitled")
            }
        }
        try Task.checkCancellation()
        if (try? await access(.reminder)) == true {
            try Task.checkCancellation()
            let predicate = store.predicateForIncompleteReminders(withDueDateStarting: day.start, ending: day.end, calendars: nil)
            reminders = await withCheckedContinuation { continuation in
                _ = store.fetchReminders(matching: predicate) { entries in
                    continuation.resume(returning: entries?.map { $0.title ?? "Untitled" })
                }
            }
        }
        return RoutineAgenda.summary(now: now, events: events, reminders: reminders)
    }
}
