import SwiftUI

private struct OrbitAction: View {
    let title: String
    let action: () -> Void
    init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 12, weight: .semibold)).padding(.horizontal, 15).frame(height: 32)
        }.buttonStyle(SendActionStyle(shape: Capsule()))
    }
}

private extension View {
    func orbitCard() -> some View {
        padding(13).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(CaelvyrTheme.rule))
    }
}

struct OrbitView: View {
    @ObservedObject var center: OrbitCenter
    @State private var targeted = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let active = center.jobs.filter { $0.phase.active }.count
        let shape = RoundedRectangle(cornerRadius: 25, style: .continuous)
        VStack(spacing: 15) {
            HStack(spacing: 10) {
                NovaAvatarView(size: 33, isActive: active > 0 || center.reading)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Orbit").font(.system(size: 18, weight: .bold, design: .rounded))
                    Text(center.space.name).lineLimit(1).font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
                }
                Spacer()
                if active > 0 {
                    Button(center.approvals.isEmpty ? "\(active) active" : "Review \(center.approvals.count)") {
                        center.page = .tasks
                        center.selected = center.approvals.keys.first
                    }.buttonStyle(LavenderButtonStyle())
                }
                Button(action: center.close) { Image(systemName: "xmark").frame(width: 27,height: 27).background(.white,in: Circle()) }
                    .buttonStyle(.plain).accessibilityLabel("Close Orbit")
            }
            HStack(spacing: 1) {
                ForEach(OrbitCenter.Page.allCases, id: \.self) { page in
                    let current = page == center.page
                    Button {
                        if page == .tasks { center.selected = nil }
                        center.page = page
                    } label: {
                        Text(page.rawValue).font(.system(size: 12,weight: .semibold))
                            .foregroundStyle(current ? CaelvyrTheme.deepViolet : CaelvyrTheme.secondaryInk)
                            .frame(maxWidth: .infinity).frame(height: 29)
                            .background(current ? Color.white : .clear, in: Capsule())
                            .contentShape(Capsule())
                    }.buttonStyle(.plain).accessibilityAddTraits(current ? .isSelected : [])
                }
            }.padding(3).background(CaelvyrTheme.lavender.opacity(0.85), in: Capsule())
            if let notice = center.notice {
                HStack {
                    Text(notice).font(.caption).lineLimit(3)
                    Spacer()
                    Button("OK") { center.notice = nil }.buttonStyle(.plain)
                }.foregroundStyle(CaelvyrTheme.deepViolet)
            }
            Group {
                switch center.page {
                case .compose: OrbitComposer(center: center)
                case .tasks: OrbitTasks(center: center)
                case .schedules: OrbitSchedules(center: center)
                case .spaces: OrbitSpaces(center: center)
                case .privacy: OrbitPrivacy(center: center)
                }
            }.id(center.space.id).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .font(.system(size: 13)).foregroundStyle(CaelvyrTheme.ink).tint(CaelvyrTheme.violet)
        .padding(20).frame(width: 478, height: 496)
        .background(LinearGradient(colors: [CaelvyrTheme.lavender.opacity(0.83),.white.opacity(0.94),.white.opacity(0.9)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing), in: shape)
        .background(.ultraThinMaterial, in: shape)
        .overlay(shape.strokeBorder(CaelvyrTheme.violet.opacity(targeted ? 1 : 0.26), lineWidth: targeted ? 3 : 1))
        .background(shape.fill(.white.opacity(0.5)).shadow(color: CaelvyrTheme.deepViolet.opacity(0.18),radius: 12,y: 4))
        .padding(18)
        .onDrop(of: OrbitCenter.types, isTargeted: $targeted) { center.drop($0) }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: center.page)
    }
}

private struct OrbitComposer: View {
    @ObservedObject var center: OrbitCenter
    @State private var preview: OrbitInput?
    @ObservedObject private var account = NovaAccountStore.shared
    @ObservedObject private var personal = Personalization.shared
    private struct SearchReview {
        let question: String
        let provider: AIProviderConfiguration
    }
    @State private var review: SearchReview?

    var body: some View {
        let provider = center.configuration()
        VStack(spacing: 12) {
            if center.inputs.isEmpty && center.workflow == .research {
                VStack(spacing: 9) {
                    Image(systemName: "books.vertical").font(.title).foregroundStyle(CaelvyrTheme.violet)
                    Text("Deep Research").font(.headline)
                    Text("Compare public excerpts in a cited report. Use a short topic without personal information.")
                        .font(.callout).multilineTextAlignment(.center).foregroundStyle(.secondary)
                }.padding(22).frame(maxWidth: .infinity, maxHeight: .infinity).orbitCard()
            } else if center.inputs.isEmpty { dropArea } else { sourceList }
            if center.workflow != .research || !center.inputs.isEmpty { sourceControls }
            promptEditor(provider)
            Text(disclosure(provider))
                .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk).lineLimit(2)
        }
        .popover(item: $preview) { OrbitPreview(item: $0) }
        .confirmationDialog("Search public sources?", isPresented: Binding(get: { review != nil },
                            set: { if !$0 { review = nil } }), presenting: review) { proposed in
            Button("Search and prepare report") {
                guard center.question == proposed.question, center.workflow == .research else {
                    center.notice = "The query changed. Review it again."; return
                }
                center.submit(provider: proposed.provider)
            }
            Button("Cancel", role: .cancel) {}
        } message: { proposed in
            Text("Send this query to Vaeltrio, Crossref and English Wikipedia, then send it and the public excerpts to \(proposed.provider.destination)?\n\n\(proposed.question)")
        }
        .task { await account.refreshOverviewIfNeeded() }
    }

    private func disclosure(_ provider: AIProviderConfiguration) -> String {
        if center.workflow == .research { return "Query to Vaeltrio, Crossref and Wikipedia · Excerpts to " + provider.destination }
        var text = "Sends prompt"
        if center.workflow == .batch { text = "One request per file" }
        if center.workflow == .compare { text = "Two requests" }
        if center.workflow == .custom { text += " + Agent instructions" }
        if !center.inputs.isEmpty { text += " + names and text" }
        if !center.preferences.isEmpty { text += " + instructions" }
        return text + " to " + provider.destination + " · Saved on this Mac"
    }

    private var dropArea: some View {
        Button(action: center.choose) {
            VStack(spacing: 8) {
                Image(systemName: "square.and.arrow.down.on.square").font(.system(size: 25, weight: .medium))
                    .foregroundStyle(CaelvyrTheme.action).frame(width: 51, height: 51)
                    .background(.white,in: Circle()).shadow(color: CaelvyrTheme.rule,radius: 7,y: 3)
                Text("Drop files here").font(.system(size: 18,weight: .semibold,design: .rounded))
                Text("Compare PDFs, read screenshots or organize a folder.").foregroundStyle(CaelvyrTheme.secondaryInk)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(CaelvyrTheme.wash, in: RoundedRectangle(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(CaelvyrTheme.violet.opacity(0.38),
                                                                         style: StrokeStyle(lineWidth: 1,dash: [5,4])))
        }.buttonStyle(.plain)
    }

    private var sourceList: some View {
        ScrollView {
            VStack(spacing: 6) {
                ForEach(center.inputs) { item in sourceRow(item) }
            }
        }
    }

    private func sourceRow(_ item: OrbitInput) -> some View {
        HStack {
            Button { preview = item } label: {
                HStack {
                    Image(systemName: item.icon).foregroundStyle(CaelvyrTheme.deepViolet).frame(width: 24)
                    Text(item.name).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Text(item.clipped ? "Excerpt" : "Preview").font(.caption).foregroundStyle(.secondary)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button { center.inputs.removeAll { $0.id == item.id } } label: {
                Image(systemName: "minus.circle").foregroundStyle(.secondary)
            }.buttonStyle(.plain).accessibilityLabel("Remove " + item.name)
        }.orbitCard()
    }

    private var sourceControls: some View {
        HStack {
            Button("Add files", action: center.choose)
            Button("Paste", action: center.paste)
            if center.reading { ProgressView().controlSize(.small) }
            else if !center.inputs.isEmpty {
                Text(center.inputs.count == 1 ? "1 source" : "\(center.inputs.count) sources")
                    .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
            Spacer()
            if !center.inputs.isEmpty || !center.prompt.isEmpty {
                Button("Clear") { center.inputs = []; center.prompt = "" }.buttonStyle(.plain)
            }
        }.buttonStyle(LavenderButtonStyle()).disabled(center.reading)
    }

    private var routingMenu: some View {
        return Menu {
            Button("Auto") { center.select(nil) }
            ForEach(NovaMode.allCases) { mode in Button(mode.title) { center.select(mode) } }
            if center.tier() >= .pro {
                Divider()
                Button("Deep Research") { center.select(.thinker, workflow: .research) }
                Button("Batch documents") { center.select(.thinker, workflow: .batch) }
                if center.canCompare { Button("Compare Rapid and Precision") { center.select(nil, workflow: .compare) } }
                Divider()
                Text("Custom Agents")
                if center.agents.isEmpty { Text("Create in Preferences → Personalization") }
                ForEach(center.agents) { agent in
                    Button(agent.name) { center.select(.csAgent, workflow: .custom, agent: agent.id) }
                }
            }
        } label: {
            Text(selectedLabel).lineLimit(1)
        }.frame(maxWidth: 175, alignment: .leading).menuStyle(.borderlessButton)
    }

    private var selectedLabel: String {
        if center.workflow == .custom, let agent = center.agents.first(where: { $0.id == center.agentID }) { return agent.name }
        return center.workflow?.rawValue ?? ((center.mode == nil ? "Auto · " : "") + center.route.providerModelKey.capitalized)
    }

    private var runTitle: String {
        switch center.workflow {
        case .research: return "Review search…"
        case .batch: return "Run \(center.inputs.count) tasks"
        case .compare: return "Run 2 tasks"
        default: return "Run in background"
        }
    }

    private func promptEditor(_ provider: AIProviderConfiguration) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            TextField(center.workflow == .research ? "Public topic, e.g. Olympus Mons on Mars" : center.suggestion.isEmpty ? "What should I do?" : center.suggestion, text: $center.prompt, axis: .vertical)
                .textFieldStyle(.plain).font(.system(size: 14)).lineLimit(2...4)
                .onChange(of: center.prompt) { if $0.count > 3000 { center.prompt = String($0.prefix(3000)) } }
            HStack {
                routingMenu
                Spacer()
                OrbitAction(runTitle) {
                    if center.workflow == .research && center.inputs.isEmpty { review = SearchReview(question: center.question, provider: provider) }
                    else { center.submit(provider: provider) }
                }
                    .disabled(center.question.isEmpty || center.reading)
            }
        }.orbitCard()
    }
}

private struct OrbitPreview: View {
    let item: OrbitInput
    @State private var search = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(item.name).bold().lineLimit(1)
            TextField("Find lines",text: $search)
            let lines = item.text.components(separatedBy: "\n").filter { search.isEmpty || $0.localizedCaseInsensitiveContains(search) }
            ScrollView {
                Text(lines.isEmpty ? "No matching lines" : lines.joined(separator: "\n"))
                    .font(.system(size: 12,design: item.code ? .monospaced : .default))
                    .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            }
            Text("\(item.text.count) characters" + (item.clipped ? " · Excerpt only" : "") + " · Search only filters the preview")
                .font(.caption).foregroundStyle(.secondary)
        }.padding(16).frame(width: 365,height: 330)
    }
}

private struct OrbitTasks: View {
    @ObservedObject var center: OrbitCenter
    var body: some View {
        if let id = center.selected, let i = center.index(id) {
            OrbitDetail(center: center, job: center.jobs[i]).id(id)
        } else if center.jobs.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "checkmark.circle").font(.largeTitle).foregroundStyle(CaelvyrTheme.violet)
                Text("No background tasks yet").font(.headline)
                Text("Start one in Orbit. You can keep using chat while it runs.").foregroundStyle(.secondary)
            }.frame(maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(center.jobs) { job in
                        Button { center.selected = job.id } label: {
                            HStack {
                                Image(systemName: job.isLocal ? "folder" : "bubble.left")
                                    .foregroundStyle(CaelvyrTheme.deepViolet)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(job.title).lineLimit(1).fontWeight(.medium)
                                    Text(job.destination).lineLimit(1).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(job.phase.rawValue).font(.caption).foregroundStyle(CaelvyrTheme.deepViolet)
                                Image(systemName: "chevron.right").font(.caption)
                            }.orbitCard()
                        }.buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct OrbitDetail: View {
    @ObservedObject var center: OrbitCenter
    let job: OrbitJob
    @State private var confirmDelete = false
    @State private var confirmMove = false
    @State private var preview: OrbitInput?
    var body: some View {
        let provider = center.configuration()
        VStack(spacing: 10) {
            HStack {
                Button { center.selected = nil } label: { Label("Tasks",systemImage: "chevron.left") }
                Spacer()
                if job.phase == .working { ProgressView().controlSize(.small) }
                Text(job.phase == .working && !job.output.isEmpty ? "Writing…" : job.phase.rawValue).fontWeight(.medium).foregroundStyle(CaelvyrTheme.deepViolet)
                if !job.phase.active {
                    Button { confirmDelete = true } label: { Image(systemName: "trash") }.disabled(center.moving)
                }
            }.buttonStyle(.plain)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(job.prompt).font(.headline).textSelection(.enabled)
                    Text(job.destination + (job.isLocal ? "" : " · " + job.mode.title)).font(.caption).foregroundStyle(.secondary)
                    if let sources = job.sources {
                        DisclosureGroup("Public excerpts") {
                            ForEach(sources.indices, id: \.self) { n in
                                Text("[\(n + 1)] " + sources[n].title + "\n" + sources[n].excerpt)
                                    .font(.caption).textSelection(.enabled)
                            }
                        }
                    }
                    if !job.inputs.isEmpty || !job.instructions.isEmpty || job.profile != nil {
                        DisclosureGroup("Request details") {
                            if let profile = job.profile {
                                Text(profile.name + "\n" + profile.instructions).font(.caption)
                            }
                            ForEach(job.inputs) { item in Button(item.name) { preview = item } }
                            if !job.instructions.isEmpty { Text(job.instructions).font(.caption) }
                        }
                    }
                    ForEach(job.steps.indices, id: \.self) { i in Text(job.steps[i]).font(.caption) }
                    if let request = center.approvals[job.id] {
                        VStack(alignment: .leading,spacing: 8) {
                            Text(request.title).bold()
                            Text(request.summary)
                            Text(request.argumentsPreview).font(.system(size: 11,design: .monospaced)).textSelection(.enabled)
                            Text(request.providerName).font(.caption)
                            HStack {
                                Button("Deny") { center.decide(job.id,.deny) }.buttonStyle(LavenderButtonStyle())
                                OrbitAction("Allow once") { center.decide(job.id,.allowOnce) }
                            }
                        }.orbitCard()
                    }
                    if let issue = job.issue { Text(issue).foregroundStyle(.red).textSelection(.enabled) }
                    if !job.output.isEmpty { Text(job.output).lineSpacing(3).textSelection(.enabled).orbitCard() }
                    if let plan = center.plans[job.id], center.undo[job.id] == nil {
                        Text(plan.folder.path).font(.caption).textSelection(.enabled)
                        ForEach(plan.moves) { move in
                            Text(move.file.url.lastPathComponent + " → " + move.target.deletingLastPathComponent().lastPathComponent)
                        }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                if job.phase.active { Button("Pause") { center.pause(job.id) } }
                else if !job.isLocal && job.phase != .finished {
                    Button("Resume") { center.resume(job.id,provider: provider) }
                }
                if !job.output.isEmpty {
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(job.output, forType: .string)
                    }
                    if job.inputs.contains(where: \.email) {
                        Button("Follow up") { CaptureSession.shared.open("Follow up on email tomorrow at 9 am") }
                    }
                }
                Spacer()
                if center.undo[job.id] != nil {
                    Button("Keep moves") { center.finishMoves(job.id) }
                    Button("Undo") { center.move(job.id,reverse: true) }
                } else if let plan = center.plans[job.id] {
                    OrbitAction(plan.moves.count == 1 ? "Move file" : "Move \(plan.moves.count) files") { confirmMove = true }
                } else if job.isLocal && !job.phase.active {
                    Button("Scan again…") { center.refresh(job) }
                }
            }.buttonStyle(LavenderButtonStyle()).disabled(center.moving)
        }
        .popover(item: $preview) { OrbitPreview(item: $0) }
        .alert("Move the listed files?",isPresented: $confirmMove) {
            Button("Cancel",role: .cancel) {}
            Button("Move files") { center.move(job.id,reverse: false) }
        } message: { Text("Undo is available for unchanged files until you close Caelvyr or remove this task.") }
        .alert("Delete this task and its saved content?",isPresented: $confirmDelete) {
            Button("Cancel",role: .cancel) {}
            Button("Delete",role: .destructive) { center.remove(job.id) }
        } message: { Text("This also removes any remaining undo for this task.") }
    }
}

private struct OrbitSchedules: View {
    @ObservedObject var center: OrbitCenter
    @State private var request = ""
    @State private var draft: OrbitSchedule?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Automations").font(.headline)
                Text("Runs locally while Caelvyr is open in this space. A missed run catches up once. Moving files always needs review.")
                    .font(.callout).foregroundStyle(.secondary)
                if let draft {
                    VStack(alignment: .leading,spacing: 8) {
                        Text(draft.label).bold()
                        Text(draft.folder.path).font(.caption).textSelection(.enabled)
                        Text(draft.detail)
                        Text("Allow repeated access to this folder and save reports locally?").font(.callout)
                        HStack {
                            Button("Edit") { self.draft = nil }
                            Spacer()
                            OrbitAction("Allow and schedule") {
                                do { try center.approve(draft); self.draft = nil; request = "" }
                                catch { center.notice = error.localizedDescription }
                            }
                        }
                    }.orbitCard()
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Every Friday at 9 am, organize Downloads and summarize this week’s documents", text: $request,axis: .vertical)
                            .lineLimit(2...4).textFieldStyle(.plain)
                        Button("Choose folder and preview…") {
                            do {
                                _ = try OrbitSchedule(request, folder: URL(fileURLWithPath: "/"))
                                guard let folder = RoutineStep.chooseFolder("Choose the folder to review on this schedule.") else { return }
                                draft = try OrbitSchedule(request, folder: folder)
                            } catch { center.notice = error.localizedDescription }
                        }.buttonStyle(LavenderButtonStyle()).disabled(request.isEmpty)
                    }.orbitCard()
                }
                ForEach(center.schedules) { entry in
                    VStack(alignment: .leading, spacing: 7) {
                        Text(entry.label).bold()
                        Text(entry.detail)
                        Text(entry.enabled ? "Next · " + entry.due.formatted() : "Paused").font(.caption).foregroundStyle(.secondary)
                        HStack {
                            Button(entry.enabled ? "Pause" : "Enable") { center.toggle(entry.id) }
                            Button("Run now") { center.run(entry) }
                            Spacer()
                            Button("Remove") { center.removeSchedule(entry.id) }
                        }.buttonStyle(LavenderButtonStyle())
                    }.orbitCard()
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct OrbitSpaces: View {
    @ObservedObject var center: OrbitCenter
    @State private var name = ""
    @State private var instructions = ""
    @State private var provider: AIProviderConfiguration?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading,spacing: 11) {
                Text("Workspaces").font(.headline)
                Text("Each keeps separate chats, memory, document folders, routines and Orbit tasks. Your provider and clipboard are shared.")
                    .foregroundStyle(.secondary).font(.callout)
                HStack {
                    TextField("New space name",text: $name).textFieldStyle(.roundedBorder)
                    Button("Create") { center.create(name) }.buttonStyle(LavenderButtonStyle()).disabled(name.isEmpty)
                }
                VStack(spacing: 6) {
                    ForEach(center.spaces) { space in
                        Button { center.switchTo(space) } label: {
                            HStack {
                                Text(space.name)
                                Spacer()
                                Image(systemName: space == center.space ? "checkmark.circle.fill" : "chevron.right")
                                    .foregroundStyle(CaelvyrTheme.violet)
                            }.contentShape(Rectangle()).frame(minHeight: 22)
                        }.buttonStyle(.plain)
                    }
                }.orbitCard()
                Text("Instructions · " + center.space.name).bold()
                TextField("For example, keep replies short",text: $instructions,axis: .vertical)
                    .lineLimit(2...5).textFieldStyle(.roundedBorder)
                    .onChange(of: instructions) { if $0.count > 1000 { instructions = String($0.prefix(1000)) } }
                if let provider {
                    HStack {
                        Text("Included with chat and Orbit requests to " + provider.destination).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("Save") { center.savePreferences(instructions,provider: provider) }
                            .buttonStyle(LavenderButtonStyle()).disabled(instructions == center.preferences)
                    }
                }
            }
        }.onAppear { instructions = center.preferences; provider = center.configuration() }
    }
}

private struct OrbitPrivacy: View {
    @ObservedObject var center: OrbitCenter
    @State private var events: [OrbitEvent] = []
    var body: some View {
        VStack(alignment: .leading,spacing: 10) {
            HStack {
                Text("Recent activity").font(.headline)
                Spacer()
                Button("Clear log") { center.clearEvents(); events = [] }.disabled(events.isEmpty)
            }
            Text("Last 80 Orbit and chat events in this space. Requests show attempted destinations. Clearing this log keeps chats and task content.")
                .font(.callout).foregroundStyle(.secondary)
            ScrollView {
                LazyVStack(alignment: .leading,spacing: 8) {
                    if events.isEmpty { Text("No activity recorded.").foregroundStyle(.secondary) }
                    ForEach(events) { event in
                        VStack(alignment: .leading,spacing: 4) {
                            Text(event.detail)
                            Text(event.date.formatted()).font(.caption).foregroundStyle(.secondary)
                        }.orbitCard()
                    }
                }.frame(maxWidth: .infinity,alignment: .leading)
            }
        }
        .onAppear { events = center.events }
        .onReceive(NotificationCenter.default.publisher(for: .init(OrbitEvent.key))) { _ in events = center.events }
    }
}
