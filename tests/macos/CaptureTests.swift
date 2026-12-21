import SwiftUI

@MainActor
enum CaptureTests {
    private final class Store: CaptureStore {
        var options: [CaptureDestination] = []
        var saved: [(CaptureDraft, CaptureDestination)] = []
        var duringRequest: (() -> Void)?
        var denied = false
        var changed = false
        var requests = 0

        func destinations(for kind: CaptureKind) async throws -> [CaptureDestination] {
            requests += 1
            duringRequest?()
            if denied { throw ToolIssue("Access denied") }
            return options
        }

        func add(_ draft: CaptureDraft, to destination: CaptureDestination) throws {
            guard options.contains(destination), !changed else { throw ToolIssue("List changed") }
            saved.append((draft, destination))
        }
    }

    static func run() async throws {
        let example = "Call Sam tomorrow at 3 pm"
        let speech = VoiceCommand.parse("Remind me to " + example + ".")
        precondition(speech == .capture(.reminder, example) && speech?.button == "Review")
        precondition(VoiceCommand.parse("Create event Team lunch") == .capture(.event, "Team lunch"))
        precondition(VoiceCommand.parse("Ask remind me to call") == .ask("remind me to call"))
        precondition(VoiceCommand.parse("Remind me to") == nil)
        let now = Date()
        var draft = CaptureDraft("Project review 2099-06-12 13:15\nBring the prototype", kind: .event)
        precondition(draft.title == "Project review 2099-06-12 13:15" && draft.notes == "Bring the prototype")
        precondition(draft.scheduled && draft.end.timeIntervalSince(draft.start) == 3600)
        draft.end = draft.start.addingTimeInterval(2700)
        draft.moveStart(to: now.addingTimeInterval(7200))
        precondition(draft.end.timeIntervalSince(draft.start) == 2700)
        try draft.validate()
        draft.end = draft.start
        precondition((try? draft.validate()) == nil)
        draft.kind = .reminder
        draft.start = now.addingTimeInterval(-60)
        precondition((try? draft.validate()) == nil)
        draft.scheduled = false
        try draft.validate()
        draft.notes = String(repeating: "x", count: 10001)
        precondition((try? draft.validate()) == nil)
        precondition((try? CaptureDraft("  ").validate()) == nil)
        precondition((try? CaptureDraft(String(repeating: "x", count: 241)).validate()) == nil)
        precondition(!CaptureDraft("Meet 2099-06-10 and follow up 2099-06-15").scheduled)
        precondition(!CaptureDraft("Old deadline 2010-04-21").scheduled)
        print("Quick Capture voice review, local date suggestions, duration and field validation passed.")

        let store = Store()
        let work = CaptureDestination(id: "work", name: "Planning", account: "Work", kind: .event)
        let home = CaptureDestination(id: "home", name: "Personal", account: "iCloud", kind: .event)
        let list = CaptureDestination(id: "list", name: "Tasks", account: "iCloud", kind: .reminder)
        let review = CaptureReview(draft: CaptureDraft(example), store: store)
        review.add()
        precondition(store.saved.isEmpty && store.requests == 0)
        store.denied = true
        await review.load()
        precondition(review.issue != nil && !review.loading && review.choices.isEmpty)
        store.denied = false
        store.options = [work, home]
        await review.load()
        precondition(review.issue != nil && review.choices.isEmpty)
        store.options.append(list)
        store.duringRequest = { [weak review] in review?.reset() }
        await review.load()
        precondition(!review.loading && review.choices.isEmpty)
        store.duringRequest = nil
        await review.load()
        precondition(review.choices == [list] && store.saved.isEmpty)
        review.draft.kind = .event
        review.add()
        precondition(store.saved.isEmpty)
        review.reset()
        review.draft = CaptureDraft("Design review tomorrow at 3 pm\nBring the draft.", kind: .event)
        await review.load()
        precondition(review.choices == [work, home] && review.selection == work.id)
        review.selection = home.id
        store.changed = true
        review.add()
        precondition(review.saved == nil && review.issue != nil && store.saved.isEmpty)
        store.changed = false
        review.add()
        review.add()
        precondition(review.saved == home && store.saved.count == 1 && store.saved[0].0 == review.draft)
        let reminder = CaptureReview(draft: CaptureDraft(example), store: store)
        await reminder.load()
        reminder.add()
        precondition(store.saved.count == 2 && reminder.saved == list)
        print("Quick Capture simulated permission denial, stale destinations, cancellation and single saves passed.")

        guard let folder = ProcessInfo.processInfo.environment["CAELVYR_CAPTURE_PREVIEWS"] else { return }
        _ = NSApplication.shared
        func preview(_ name: String, _ model: CaptureReview) throws {
            let view = NSHostingView(rootView: CapturePanel(review: model, close: {}).environment(\.colorScheme, .light))
            let panel = NSPanel(contentRect: NSRect(origin: .zero, size: view.fittingSize),
                                styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.contentView = view
            view.layoutSubtreeIfNeeded()
            let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: bitmap)
            try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
        }
        try preview("saved", review)
        let panel = CaptureReview(draft: CaptureDraft(""), store: store)
        try preview("empty", panel)
        panel.draft = CaptureDraft(example)
        await panel.load()
        try preview("reminder", panel)
        panel.draft = review.draft
        await panel.load()
        try preview("event", panel)
        print("Rendered Quick Capture in four states offscreen.")
    }
}
