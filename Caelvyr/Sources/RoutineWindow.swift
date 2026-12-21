import SwiftUI

@MainActor
final class RoutineSession: NSObject, ObservableObject, NSWindowDelegate {
    static let shared = RoutineSession(library: .shared)
    enum Page { case library, edit, review, activity, files }
    @Published var page = Page.library
    @Published var draft = DesktopRoutine()
    @Published var remember = false
    @Published var issue: String?
    @Published private(set) var results: [String] = []
    @Published private(set) var current: String?
    @Published private(set) var plan: RoutineSort?
    var isOpen: Bool { window != nil || job != nil }
    private var window: NSWindow?
    private var job: Task<Void, Never>?
    let library: RoutineLibrary
    typealias Execute = @MainActor (RoutineStep) async throws -> String
    private let execute: Execute

    init(library: RoutineLibrary, execute: @escaping Execute = { try await $0.execute() }) {
        self.library = library
        self.execute = execute
    }

    func open(_ item: DesktopRoutine? = nil) {
        if window == nil {
            let panel = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 500, height: 518),
                                 styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            panel.title = "Caelvyr Routines"
            panel.backgroundColor = .white
            panel.isReleasedWhenClosed = false
            panel.delegate = self
            panel.contentView = NSHostingView(rootView: RoutineWorkspace(session: self, library: library)
                .environment(\.colorScheme, .light))
            panel.center()
            window = panel
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        guard let item else { return }
        guard current == nil, page != .edit, page != .files else {
            issue = "Finish or close this routine before starting another."
            return
        }
        review(item, allowTrustedRun: true)
    }

    func windowWillClose(_ notification: Notification) {
        reset()
        window?.contentView = nil
        window = nil
    }

    func reset() {
        job?.cancel()
        job = nil
        current = nil
        results = []
        plan = nil
        issue = nil
        remember = false
        draft = DesktopRoutine()
        page = .library
    }

    func edit(_ routine: DesktopRoutine) {
        reset()
        draft = routine
        page = .edit
    }

    func review(_ routine: DesktopRoutine, allowTrustedRun: Bool = false) {
        reset()
        guard library.items.contains(routine) else { issue = "This routine changed. Choose it again."; return }
        draft = routine
        remember = routine.skipReview
        page = .review
        if allowTrustedRun && routine.skipReview { run() }
    }

    func run() {
        guard page == .review, current == nil, library.items.contains(draft) else {
            issue = "This routine changed. Review the current version."
            return
        }
        do {
            try draft.validate()
            if draft.trusted != remember {
                try library.setTrust(remember, for: draft)
                draft.trusted = remember
            }
        } catch { issue = error.localizedDescription; return }
        page = .activity
        issue = nil
        current = "Starting…"
        let steps = draft.steps
        job = Task {
            for step in steps {
                guard !Task.isCancelled else { return }
                current = step.title
                do {
                    if step.kind == .organize {
                        NSApp.activate(ignoringOtherApps: true)
                        guard let url = RoutineStep.chooseFolder("Choose Downloads or another folder. Review the list before moving any files.") else {
                            throw CancellationError()
                        }
                        try Task.checkCancellation()
                        let sort = try await Self.scan(url)
                        try Task.checkCancellation()
                        if sort.moves.isEmpty { results.append("No matching files to move. Existing files stay in place.") }
                        else { plan = sort; page = .files }
                    } else {
                        let result = try await execute(step)
                        try Task.checkCancellation()
                        results.append(result)
                    }
                } catch {
                    guard !Task.isCancelled else { return }
                    issue = error is CancellationError ? "Folder selection cancelled." : "Stopped at “\(step.title)”. \(error.localizedDescription)"
                    break
                }
            }
            guard !Task.isCancelled else { return }
            current = nil
            job = nil
            if window != nil && (page == .files || issue != nil || steps.contains(where: { $0.kind == .briefing })) {
                NSApp.activate(ignoringOtherApps: true)
                window?.makeKeyAndOrderFront(nil)
            }
        }
    }

    private nonisolated static func scan(_ url: URL) async throws -> RoutineSort { try RoutineSort(url) }
    private nonisolated static func move(_ plan: RoutineSort) async -> (moved: Int, failures: [String]) { plan.apply() }

    func approveMoves() {
        guard page == .files, let plan, current == nil else { return }
        page = .activity
        current = "Moving reviewed files…"
        self.plan = nil
        job = Task {
            let report = await Self.move(plan)
            guard !Task.isCancelled else { return }
            results.append("Moved \(report.moved) of \(plan.moves.count) files in \(plan.folder.path).")
            if !report.failures.isEmpty {
                results.append("Couldn’t move\n" + report.failures.joined(separator: "\n"))
                issue = "Some files changed or couldn’t be moved. Review again before retrying."
            }
            current = nil
            job = nil
        }
    }

    func stop() {
        job?.cancel()
        job = nil
        current = nil
        issue = "Stopped. Actions already started may have taken effect."
    }
}

@MainActor
struct RoutineWorkspace: View {
    @ObservedObject var session: RoutineSession
    @ObservedObject var library: RoutineLibrary
    @State private var deleting: DesktopRoutine?
    private var item: DesktopRoutine { session.draft }
    private var heading: String {
        switch session.page {
        case .library: return "Routines"
        case .edit: return library.items.contains(where: { $0.id == item.id }) ? "Edit routine" : "New routine"
        case .review: return "Review routine"
        case .activity: return item.name
        case .files: return "Review file moves"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "square.stack.3d.up.fill").foregroundStyle(.white)
                    .frame(width: 34, height: 34).background(CaelvyrTheme.action, in: Circle())
                Text(heading).font(.system(size: 20, weight: .bold, design: .rounded)).lineLimit(1).help(heading)
                Spacer()
                if session.page == .library {
                    Button { session.edit(DesktopRoutine()) } label: { Label("New routine", systemImage: "plus") }
                        .buttonStyle(LavenderButtonStyle())
                }
            }
            switch session.page {
            case .library: list
            case .edit: editor
            case .review: preview
            case .activity: activity
            case .files: if let plan = session.plan { fileReview(plan) }
            }
            if let issue = session.issue {
                Text(issue).font(.callout).foregroundStyle(.red).lineLimit(3).help(issue)
            }
        }
        .padding(20).frame(width: 500, height: 518).caelvyrPanel()
        .alert("Delete this routine?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
               presenting: deleting) { item in
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { attempt { try library.remove(item) } }
        } message: { item in Text("Remove “\(item.name)” from this Mac? Its apps and files stay in place.") }
    }

    private func attempt(_ work: () throws -> Void) {
        session.issue = nil
        do { try work() } catch { session.issue = error.localizedDescription }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Find a routine in ⌘K or say “Run meeting prep” in ⌃⇧M.")
                .font(.callout).foregroundStyle(.secondary)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(library.items) { routine in
                        HStack(spacing: 12) {
                            Image(systemName: routine.icon)
                                .foregroundStyle(CaelvyrTheme.violet).frame(width: 26).font(.title3)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: routine.name).font(.headline).lineLimit(1).help(routine.name)
                                Text(routine.steps.map { $0.summary }.joined(separator: "  →  "))
                                    .lineLimit(1).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 2)
                            Button(routine.skipReview ? "Run" : "Review") { session.review(routine, allowTrustedRun: true) }
                                .buttonStyle(LavenderButtonStyle())
                            Menu {
                                Button("Edit…") { session.edit(routine) }
                                if routine.skipReview {
                                    Button("Review every time") { attempt { try library.setTrust(false, for: routine) } }
                                }
                                Button("Delete…", role: .destructive) { deleting = routine }
                            } label: { Image(systemName: "ellipsis") }
                                .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 22)
                                .accessibilityLabel("Options for \(routine.name)")
                        }.padding(12).frame(height: 64).caelvyrCard(radius: 14)
                    }
                    if library.items.isEmpty { Text("Choose New routine to add your first action.").padding() }
                }
            }
            Label("Saved on this Mac · No AI credits used", systemImage: "lock")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Routine name", text: $session.draft.name).textFieldStyle(.roundedBorder)
            HStack {
                Text("Actions · \(item.steps.count)/10").font(.headline)
                Spacer()
                Menu("Add action") {
                    ForEach(RoutineStep.Kind.allCases, id: \.self) { kind in
                        Button {
                            let step = RoutineStep(kind, kind == .focus ? "Caelvyr Focus" : "")
                            let i = item.steps.firstIndex { $0.kind == .organize } ?? item.steps.count
                            session.draft.steps.insert(step, at: i)
                        } label: { Label(kind.rawValue, systemImage: kind.icon) }
                            .disabled(kind == .organize && item.steps.contains { $0.kind == .organize })
                    }
                }.fixedSize().disabled(item.steps.count >= 10)
            }
            ScrollView {
                VStack(spacing: 8) {
                    ForEach($session.draft.steps) { $step in
                        stepEditor($step)
                    }
                    if item.steps.isEmpty {
                        Text("Start with an app, a website or a project folder. Actions run from top to bottom.")
                            .font(.callout).foregroundStyle(.secondary).padding(16).caelvyrCard()
                    }
                }
            }
            if item.trusted { Text("Saving changes clears remembered approval.").font(.caption).foregroundStyle(.secondary) }
            HStack {
                Button("Cancel") { session.reset() }
                Spacer()
                Button("Save & review") { attempt { let stored = try library.save(item); session.review(stored) } }
                    .buttonStyle(LavenderButtonStyle()).disabled(item.steps.isEmpty)
            }
        }
    }

    private func stepEditor(_ binding: Binding<RoutineStep>) -> some View {
        let step = binding.wrappedValue
        let i = item.steps.firstIndex(where: { $0.id == step.id }) ?? 0
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Label(step.kind.rawValue, systemImage: step.kind.icon).font(.callout.bold())
                Spacer()
                Button { session.draft.steps.swapAt(i, i - 1) } label: { Image(systemName: "chevron.up") }
                    .disabled(i == 0 || step.kind == .organize).accessibilityLabel("Move up")
                Button { session.draft.steps.swapAt(i, i + 1) } label: { Image(systemName: "chevron.down") }
                    .disabled(i + 1 >= item.steps.count || item.steps[i + 1].kind == .organize).accessibilityLabel("Move down")
                Button { session.draft.steps.removeAll { $0.id == step.id } } label: { Image(systemName: "minus.circle") }
                    .accessibilityLabel("Remove action")
            }.buttonStyle(.plain)
            switch step.kind {
            case .app, .site, .focus:
                TextField(step.kind == .site ? "example.com" : (step.kind == .app ? "App name" : "Shortcut name"),
                          text: binding.value).textFieldStyle(.roundedBorder)
                if step.kind == .focus { focusHint }
            case .folder:
                HStack {
                    Text(step.value.isEmpty ? "Ask each time" : step.value).font(.caption).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Button("Choose…") {
                        guard let folder = RoutineStep.chooseFolder("Choose the folder to open with this routine.") else { return }
                        attempt {
                            try RoutineSort.checkFolder(folder)
                            let data = try folder.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                                                              includingResourceValuesForKeys: nil, relativeTo: nil)
                            binding.wrappedValue.value = folder.path
                            binding.wrappedValue.bookmark = data
                        }
                    }
                }
            case .organize, .briefing: Text(step.title).font(.caption).foregroundStyle(.secondary)
            }
        }.padding(10).caelvyrCard(radius: 12)
    }

    private var focusHint: some View {
        Text("Create a shortcut with Set Focus in Apple Shortcuts. Match the name exactly and check its actions before running it.")
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: item.name).font(.title3.bold())
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(item.steps) { step in
                        VStack(alignment: .leading, spacing: 6) {
                            Label(step.title, systemImage: step.kind.icon).font(.callout)
                                .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                            if step.kind == .focus { focusHint }
                            if step.kind == .briefing {
                                Text("Calendar and Reminders may ask for access. Your agenda stays on this Mac.").font(.caption)
                            }
                            if step.kind == .organize {
                                Text("Review up to 100 moves before anything changes. Existing files stay in place.").font(.caption)
                            }
                        }.padding(12).frame(maxWidth: .infinity, alignment: .leading).caelvyrCard(radius: 12)
                    }
                }
            }
            if item.allowsTrust {
                Toggle("Skip review when I launch this routine on this Mac", isOn: $session.remember)
                    .toggleStyle(.checkbox).font(.callout)
            } else {
                Text("This routine needs review on every run.").foregroundStyle(.secondary).font(.caption)
            }
            HStack {
                Button("All routines") { session.reset() }
                Button("Edit") { session.edit(item) }
                Spacer()
                Button("Run routine") { session.run() }.buttonStyle(LavenderButtonStyle())
            }
        }
    }

    private var activity: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(session.results.indices, id: \.self) { i in
                        Text(verbatim: session.results[i]).textSelection(.enabled).lineSpacing(4)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(12).caelvyrCard(radius: 12)
                    }
                    if let current = session.current {
                        HStack { ProgressView().controlSize(.small); Text(current) }
                    }
                }
            }
            if session.current == nil {
                HStack {
                    Button("All routines") { session.reset() }
                    Spacer()
                    Button("Edit routine") { session.edit(item) }
                }
            }
            else { Button("Stop") { session.stop() } }
        }
    }

    private func fileReview(_ plan: RoutineSort) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: plan.folder.path).font(.callout.bold()).textSelection(.enabled)
            Text("\(plan.moves.count) proposed moves · \(plan.skipped) other items left alone").font(.caption)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(plan.moves) { move in
                        Text(verbatim: move.file.url.lastPathComponent + " → " + move.target.deletingLastPathComponent().lastPathComponent + "/")
                            .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                        Divider()
                    }
                }.padding(12)
            }.caelvyrCard()
            HStack {
                Button("Cancel") { session.reset() }
                Spacer()
                Button(plan.moves.count == 1 ? "Move 1 file" : "Move \(plan.moves.count) files") { session.approveMoves() }.buttonStyle(LavenderButtonStyle())
            }
        }
    }
}
