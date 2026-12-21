import AppKit
import SwiftUI

@MainActor
enum ClipboardTests {
    static func run() async throws {
        let board = NSPasteboard.withUniqueName()
        let suite = "Caelvyr.Clipboard.Tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { board.releaseGlobally(); defaults.removePersistentDomain(forName: suite) }
        var persisted: [String] = []
        var fail = false
        var allowed = true
        var accesses = 0
        var secure = false
        let storage = ClipPins(load: { persisted }, save: { values in
            if fail { throw ToolIssue("Keychain unavailable") }
            persisted = values
        })
        func write(_ text: String) {
            board.clearContents()
            precondition(board.setString(text, forType: .string))
        }
        let library = ClipLibrary(board: board, defaults: defaults, storage: storage,
                                  mayReadInBackground: { _ in allowed },
                                  context: { accesses += 1; return ("org.test", secure) })
        defer { library.stop() }
        let now = Date()
        write("Before opt-in")
        library.start()
        library.poll()
        precondition(!library.enabled && library.items.isEmpty && accesses == 0)
        library.open()
        precondition(library.current?.text == "Before opt-in" && library.recent.isEmpty)
        library.close()
        precondition(library.items.isEmpty)
        library.setEnabled(true)
        library.poll()
        precondition(library.items.isEmpty && accesses == 1)
        allowed = false
        write("No background permission")
        library.poll()
        precondition(library.paused && accesses == 1 && library.items.isEmpty)
        allowed = true
        write("Automatic capture")
        for _ in 0..<30 where library.recent.isEmpty { try await Task.sleep(nanoseconds: 100_000_000) }
        precondition(library.recent.first?.text == "Automatic capture")
        for i in 0...52 {
            write("clip \(i)")
            library.poll(now: now)
        }
        precondition(!library.paused && library.recent.count == 50 && library.recent.last?.text == "clip 3")
        let third = library.recent[2].id
        write("clip 50")
        library.poll(now: now)
        precondition(library.recent.count == 50 && library.recent.first?.id == third)
        let first = library.recent[0], second = library.recent[1]
        precondition(first.matches("CLIP 50") && !first.matches("missing"))
        let combined = try library.joined([second.id, first.id])
        precondition(combined == "clip 52\n\nclip 50")
        try library.togglePin(first)
        precondition(persisted == ["clip 50"] && library.pins.count == 1 && library.recent.count == 49)
        fail = true
        precondition((try? library.togglePin(second)) == nil && library.recent.contains(second))
        precondition((try? library.clearPins()) == nil && library.pins.contains(first))
        fail = false
        write("New clipboard")
        precondition((try? library.copy(combined)) == nil && board.string(forType: .string) == "New clipboard")
        library.poll(now: now)
        try library.copy(combined)
        precondition(board.string(forType: .string) == combined)
        library.poll(now: now.addingTimeInterval(86400))
        precondition(library.items == [first] && (try? library.joined([second.id])) == nil)
        let relaunched = ClipLibrary(board: board, defaults: defaults, storage: storage,
                                     mayReadInBackground: { _ in true }, context: { ("test",false) })
        relaunched.start()
        relaunched.open()
        relaunched.stop()
        precondition(relaunched.enabled && relaunched.items.map(\.text) == persisted)
        write("Clear just this")
        library.poll()
        library.clearHistory()
        library.refresh()
        precondition(library.items == [first] && board.string(forType: .string) == "Clear just this")
        for text in ["one","two"] {
            write(String(repeating: text + " ", count: 16000))
            library.poll()
        }
        precondition((try? library.joined(library.recent.map(\.id))) == nil)
        try library.remove(library.recent[0])
        library.refresh()
        precondition(library.recent.count == 1)
        library.setEnabled(false)
        precondition(library.recent.isEmpty && persisted.count == 1)
        try library.clearPins()
        precondition(library.items.isEmpty && persisted.isEmpty)
        print("Smart Clipboard opt-in, permission pause, bounds, expiry, selection order, stale copy and simulated Keychain passed.")

        secure = true
        write("Private entry")
        library.refresh()
        secure = false
        library.refresh()
        precondition(library.items.isEmpty && library.skipped)
        for marker in ["org.nspasteboard.ConcealedType","org.nspasteboard.TransientType",
                       "org.nspasteboard.AutoGeneratedType","com.agilebits.onepassword"] {
            write("Should not appear")
            board.setString("1", forType: .init(marker))
            library.refresh()
            precondition(library.items.isEmpty && library.skipped)
        }
        for input in ["123456", "password=example", "api_key: hidden", "-----BEGIN PRIVATE KEY-----",
                      "Authorization: Bearer example", "https://user:secret@example.org/",
                      "https://host/?token=abc", "ghp_example", "1234 5678 1234 5678",
                      "sample!Test001", " \n ", String(repeating: "x", count: 100001)] {
            precondition(!ClipPrivacy.accepts(input))
        }
        precondition(!ClipPrivacy.allowsSource("com.apple.Passwords", secure: false))
        precondition(!ClipPrivacy.allowsSource("org.test", secure: true))
        precondition(!ClipPrivacy.allowsTypes([.string, .fileURL]))
        let cases: [(String, ClipKind, String)] = [
            ("https://example.org/path?a=%2F&utm_medium=email&fbclid=2#top", .link, "https://example.org/path?a=%2F#top"),
            ("user@example.org", .email, "example.org"),
            ("123 Main Street\nPortland", .address, "123 Main Street, Portland"),
            ("let n = 1", .code, "```\nlet n = 1\n```"),
            ("Build log\nError: missing file\nend", .error, "Error: missing file"),
            ("  good   morning  ", .text, "good morning")
        ]
        for (sample, kind, result) in cases {
            precondition(ClipPrivacy.accepts(sample) && ClipKind.detect(sample) == kind)
            precondition(kind.suggestion(sample)?.result == result)
        }
        print("Smart Clipboard private markers, sensitive patterns and local actions for six clip types passed.")

        guard let folder = ProcessInfo.processInfo.environment["CAELVYR_CLIPBOARD_PREVIEWS"] else { return }
        _ = NSApplication.shared
        func preview(_ name: String, selected: [UUID] = [], settings: Bool = false) throws {
            let view = NSHostingView(rootView: ClipboardPanel(library: library, session: .shared, selection: selected,
                                                             showSettings: settings).environment(\.colorScheme, .light))
            let panel = NSPanel(contentRect: NSRect(origin: .zero, size: view.fittingSize),
                                styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.contentView = view
            view.layoutSubtreeIfNeeded()
            let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: bitmap)
            try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
        }
        library.clearHistory()
        try preview("empty")
        library.setEnabled(true)
        for (text, _, _) in cases.reversed() {
            write(text)
            library.poll()
        }
        try library.togglePin(library.recent[1])
        try preview("smart", selected: [library.recent[0].id])
        try preview("combined", selected: [library.recent[2].id, library.recent[1].id])
        allowed = false
        write("permission check")
        library.poll()
        try preview("settings", settings: true)
        print("Rendered four Smart Clipboard states offscreen.")
    }
}
