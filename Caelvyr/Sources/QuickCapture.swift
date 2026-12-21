import SwiftUI
import EventKit

enum CaptureKind: String, CaseIterable {
    case reminder = "Reminder", event = "Event"
    var destination: String { self == .event ? "calendar" : "list" }
    var service: String { self == .event ? "Calendar" : "Reminders" }
    var entity: EKEntityType { self == .event ? .event : .reminder }
}

struct CaptureDestination: Identifiable, Equatable {
    let id: String
    let name: String
    let account: String
    let kind: CaptureKind
    var label: String { account.isEmpty ? name : name + " · " + account }
}

struct CaptureDraft: Equatable {
    var kind: CaptureKind
    var title: String
    var notes: String
    var scheduled = false
    var start: Date
    var end: Date
    var notice: String?
    private static let dates = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)

    init(_ text: String, kind: CaptureKind = .reminder, now: Date = Date(), calendar: Calendar = .current) {
        self.kind = kind
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = trimmed.split(maxSplits: 1, whereSeparator: \.isNewline)
        title = lines.first.map(String.init) ?? ""
        notes = lines.count > 1 ? String(lines[1]).trimmingCharacters(in: .whitespacesAndNewlines) : ""
        let nextHour = calendar.dateInterval(of: .hour, for: now)?.end ?? now.addingTimeInterval(3600)
        start = nextHour
        end = nextHour.addingTimeInterval(3600)
        if !trimmed.isEmpty { detect(now: now) }
    }

    mutating func detect(now: Date = Date()) {
        let text = title + "\n" + notes
        guard text.utf8.count <= 20_000 else {
            notice = "Shorten the text to detect a date."
            return
        }
        let matches = Self.dates?.matches(in: text, range: NSRange(text.startIndex..., in: text)) ?? []
        guard matches.count == 1, let match = matches.first, let date = match.date else {
            notice = matches.isEmpty ? "No date recognized. Set a time manually if needed." : "Several dates found. Choose a time manually."
            return
        }
        guard date > now else {
            notice = "The detected time has passed. Choose a future time."
            return
        }
        start = date
        end = date.addingTimeInterval(match.duration > 0 ? match.duration : 3600)
        scheduled = true
        notice = "Suggested from the text. Check the date and time."
    }

    mutating func moveStart(to date: Date) {
        let duration = end.timeIntervalSince(start)
        start = date
        end = date.addingTimeInterval(duration > 0 ? duration : 3600)
        notice = nil
    }

    func validate(now: Date = Date()) throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ToolIssue("Enter a title.") }
        guard trimmed.count <= 240, !trimmed.contains(where: \.isNewline) else {
            throw ToolIssue("Use a one-line title up to 240 characters.")
        }
        guard notes.count <= 10_000 else { throw ToolIssue("Shorten the notes to 10,000 characters.") }
        guard kind == .event || scheduled else { return }
        guard start > now else { throw ToolIssue("Choose a future time.") }
        guard kind != .event || end > start else { throw ToolIssue("The event must end after it starts.") }
    }
}

@MainActor
protocol CaptureStore {
    func destinations(for kind: CaptureKind) async throws -> [CaptureDestination]
    func add(_ draft: CaptureDraft, to destination: CaptureDestination) throws
}

@MainActor
final class AppleCaptureStore: CaptureStore {
    private let store = EKEventStore()

    private func describe(_ calendar: EKCalendar, kind: CaptureKind) -> CaptureDestination {
        CaptureDestination(id: calendar.calendarIdentifier, name: calendar.title,
                           account: calendar.source?.title ?? "", kind: kind)
    }

    func destinations(for kind: CaptureKind) async throws -> [CaptureDestination] {
        let permission = ToolIssue("Allow access to \(kind.service) in Privacy & Security, then try again.")
        let allowed: Bool
        do {
            if #available(macOS 14, *) {
                switch kind {
                case .event: allowed = try await store.requestFullAccessToEvents()
                case .reminder: allowed = try await store.requestFullAccessToReminders()
                }
            } else {
                allowed = try await store.requestAccess(to: kind.entity)
            }
        } catch { throw permission }
        try Task.checkCancellation()
        guard allowed else { throw permission }
        let preferred = kind == .event ? store.defaultCalendarForNewEvents : store.defaultCalendarForNewReminders()
        return store.calendars(for: kind.entity).filter(\.allowsContentModifications)
            .map { describe($0, kind: kind) }
            .sorted { lhs, rhs in
                let left = lhs.id == preferred?.calendarIdentifier
                let right = rhs.id == preferred?.calendarIdentifier
                return left != right ? left : lhs.label.localizedStandardCompare(rhs.label) == .orderedAscending
            }
    }

    func add(_ draft: CaptureDraft, to destination: CaptureDestination) throws {
        try draft.validate()
        guard draft.kind == destination.kind,
              let target = store.calendars(for: draft.kind.entity).first(where: { $0.calendarIdentifier == destination.id }),
              target.allowsContentModifications, describe(target, kind: draft.kind) == destination else {
            throw ToolIssue("The destination changed. Choose a \(draft.kind.destination) again.")
        }
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = draft.notes.isEmpty ? nil : draft.notes
        switch draft.kind {
        case .reminder:
            let reminder = EKReminder(eventStore: store)
            reminder.calendar = target
            reminder.title = title
            reminder.notes = notes
            if draft.scheduled {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = .current
                reminder.dueDateComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute, .timeZone], from: draft.start)
                reminder.addAlarm(EKAlarm(absoluteDate: draft.start))
            }
            try store.save(reminder, commit: true)
        case .event:
            let event = EKEvent(eventStore: store)
            event.calendar = target
            event.title = title
            event.notes = notes
            event.startDate = draft.start
            event.endDate = draft.end
            try store.save(event, span: .thisEvent, commit: true)
        }
    }
}

// Only the review panel owns a save operation. Discovering destinations can never write.
@MainActor
final class CaptureReview: ObservableObject {
    @Published var draft: CaptureDraft
    @Published private(set) var choices: [CaptureDestination] = []
    @Published var selection: String = ""
    @Published private(set) var loading = false
    @Published private(set) var saved: CaptureDestination?
    @Published private(set) var issue: String?
    private let store: CaptureStore
    private var request: UUID?
    private var saving = false

    init(draft: CaptureDraft, store: CaptureStore) {
        self.draft = draft
        self.store = store
    }

    func keepCurrentDraft() {
        issue = "Your previous draft is still open. Finish or close it before capturing new text."
    }

    func reset() {
        request = nil
        loading = false
        choices = []
        selection = ""
        issue = nil
    }

    func load() async {
        guard saved == nil, !loading, !saving else { return }
        reset()
        let id = UUID()
        request = id
        let kind = draft.kind
        loading = true
        defer { if request == id { loading = false } }
        do {
            let options = try await store.destinations(for: kind).filter { $0.kind == kind }
            guard !Task.isCancelled, request == id, draft.kind == kind else { return }
            guard let first = options.first else {
                throw ToolIssue("No writable \(kind.destination) found. Create one in \(kind.service) first.")
            }
            choices = options
            selection = first.id
        } catch {
            if request == id, !Task.isCancelled { issue = error.localizedDescription }
        }
    }

    func add() {
        guard !saving, saved == nil, !loading,
              let destination = choices.first(where: { $0.id == selection && $0.kind == draft.kind }) else { return }
        saving = true
        defer { saving = false }
        do {
            try draft.validate()
            try store.add(draft, to: destination)
            saved = destination
            issue = nil
        } catch {
            issue = error.localizedDescription
        }
    }
}

@MainActor
final class CaptureSession {
    static let shared = CaptureSession()
    private var panel: SelectionBubblePanel?
    private var review: CaptureReview?

    func open(_ text: String = "", kind: CaptureKind = .reminder) {
        if let panel, let review, review.saved == nil {
            if !text.isEmpty { review.keepCurrentDraft() }
            panel.makeKeyAndOrderFront(nil)
            return
        }
        close()
        let model = CaptureReview(draft: CaptureDraft(text, kind: kind), store: AppleCaptureStore())
        review = model
        let view = CapturePanel(review: model, close: { [weak self] in self?.close() }, resize: { [weak self] height in
            guard let self, self.review === model, let panel = self.panel else { return }
            var frame = panel.frame
            frame.origin.y = frame.midY - height / 2
            frame.size.height = height
            if let visible = panel.screen?.visibleFrame {
                frame.origin.y = max(visible.minY, min(frame.origin.y, visible.maxY - height))
            }
            panel.setFrame(frame.integral, display: true)
        })
        panel = SelectionBubblePanel.present(view, title: "Quick Capture") { [weak self] in self?.close() }
        panel?.isMovableByWindowBackground = true
    }

    private func close() {
        review?.reset()
        review = nil
        panel?.orderOut(nil)
        panel?.contentView = nil
        panel = nil
    }
}

struct CapturePanel: View {
    @ObservedObject var review: CaptureReview
    let close: () -> Void
    var resize: (CGFloat) -> Void = { _ in }
    @FocusState private var focused: Bool
    private var kind: CaptureKind { review.draft.kind }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: review.saved == nil ? "calendar.badge.plus" : "checkmark")
                    .foregroundStyle(.white).frame(width: 34, height: 34)
                    .background(CaelvyrTheme.action, in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Quick Capture").font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("Local date detection · No AI credits").font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
                }
                Spacer()
                Button(action: close) { Image(systemName: "xmark").frame(width: 26, height: 26) }
                    .buttonStyle(.plain).keyboardShortcut(.cancelAction).accessibilityLabel("Close Quick Capture")
            }
            if let saved = review.saved {
                success(saved)
            } else {
                editor
                schedule
                destination
            }
        }
        .padding(20).frame(width: 448).fixedSize(horizontal: false, vertical: true)
        .caelvyrPanel().clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(CaelvyrTheme.rule))
        .shadow(color: .black.opacity(0.16), radius: 16, y: 5).padding(22)
        .background(GeometryReader { geometry in
            Color.clear.onChange(of: geometry.size.height, perform: resize)
        })
        .onAppear { focused = review.draft.title.isEmpty }
        .onChange(of: review.draft.title) { _ in textChanged() }
        .onChange(of: review.draft.notes) { _ in textChanged() }
    }

    private func textChanged() {
        review.draft.notice = review.draft.scheduled || kind == .event
            ? "Text edited. Check the time or use Detect date again." : nil
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Add to", selection: Binding(get: { kind }, set: { newKind in
                review.reset()
                review.draft.kind = newKind
            })) {
                ForEach(CaptureKind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.pickerStyle(.segmented).labelsHidden()
            VStack(alignment: .leading, spacing: 6) {
                TextField("Title", text: $review.draft.title, axis: .vertical)
                    .textFieldStyle(.plain).font(.headline).focused($focused).lineLimit(1...2)
                CaelvyrRule()
                TextField("Notes (optional)", text: $review.draft.notes, axis: .vertical)
                    .textFieldStyle(.plain).lineLimit(2...3)
            }.padding(12).caelvyrCard(radius: 13)
        }
    }

    private var schedule: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if kind == .reminder {
                    Toggle("Remind me", isOn: $review.draft.scheduled).toggleStyle(.switch).controlSize(.small)
                } else { Label("Event time", systemImage: "clock").font(.callout.bold()) }
                Spacer()
                Button("Detect date") { review.draft.detect() }.buttonStyle(LavenderButtonStyle())
                    .disabled(review.draft.title.isEmpty && review.draft.notes.isEmpty)
            }
            if kind == .event || review.draft.scheduled {
                Grid(alignment: .leading, verticalSpacing: 8) {
                    GridRow {
                        Text(kind == .event ? "Starts" : "Due")
                        DatePicker(kind == .event ? "Starts" : "Due", selection: Binding(get: { review.draft.start },
                                    set: { review.draft.moveStart(to: $0) })).labelsHidden()
                    }
                    if kind == .event {
                        GridRow {
                            Text("Ends")
                            DatePicker("Ends", selection: $review.draft.end).labelsHidden()
                        }
                    }
                }
            }
            if let notice = review.draft.notice {
                Text(notice).font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
        }
    }

    private var destination: some View {
        VStack(alignment: .leading, spacing: 9) {
            if !review.choices.isEmpty {
                HStack {
                    Picker("Save to", selection: $review.selection) {
                        ForEach(review.choices) { target in Text(verbatim: target.label).tag(target.id) }
                    }.lineLimit(1).help(review.choices.first { $0.id == review.selection }?.label ?? "")
                    Button { Task { await review.load() } } label: { Image(systemName: "arrow.clockwise") }
                        .accessibilityLabel("Refresh destinations")
                }
            }
            if let issue = review.issue {
                Text(issue).font(.caption).foregroundStyle(.red).lineLimit(2).help(issue)
            }
            CaelvyrRule()
            HStack(spacing: 10) {
                Text(review.choices.isEmpty ? "Allow \(kind.service) access to choose where to save." :
                        "Others may see items in shared \(kind.destination)s.")
                    .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if review.loading { ProgressView().controlSize(.small) }
                else if review.choices.isEmpty {
                    Button("Choose \(kind.destination)…") { Task { await review.load() } }
                        .buttonStyle(LavenderButtonStyle())
                } else {
                    Button { review.add() } label: {
                        Text(kind == .event ? "Add event" : "Add reminder")
                            .font(.callout.bold()).padding(.horizontal, 14).frame(height: 30)
                    }.buttonStyle(SendActionStyle(shape: Capsule()))
                }
            }
        }
    }

    private func success(_ target: CaptureDestination) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(target.kind.rawValue) added").font(.headline)
            Text(verbatim: review.draft.title).lineLimit(2)
            HStack {
                Text(verbatim: target.label).foregroundStyle(.secondary).lineLimit(1)
                Spacer()
                Button("Done", action: close).buttonStyle(LavenderButtonStyle()).keyboardShortcut(.defaultAction)
            }
        }.padding(14).caelvyrCard()
    }
}
