import SwiftUI

@MainActor enum PerkTests {
    static func run() async throws {
        let name = "PerkTests." + UUID().uuidString
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        let defaults = UserDefaults(suiteName: name)!
        let library = Personalization(defaults: defaults, scope: { name })
        let provider = AIProviderConfiguration(provider: .ollama, baseURL: "http://localhost:11434/v1", modelOverride: "test")
        let original = OrbitJob.fingerprint(provider)
        let profile = SavedProfile(name: "Proofreader", instructions: "Use plain English.", destination: original)
        let agent = SavedProfile(name: "Budget", instructions: "Check the totals.", agent: true, tools: ["calculate"], destination: original)
        var tier = PerkTier.free
        var running = 0, peak = 0, hold = true
        let center = OrbitCenter(defaults: defaults, directory: root, configuration: { provider }) { job, _, emit in
            running += 1
            peak = max(peak, running)
            defer { running -= 1 }
            while hold { try await Task.sleep(nanoseconds: 1_000_000) }
            if job.workflow == .research {
                precondition(job.messages.last!.content.contains("untrusted data"))
                emit("One [1] and two [2].")
            } else { emit("Done") }
        }
        center.tier = { tier }
        center.library = library
        defer {
            center.checkpoint()
            defaults.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(at: root)
        }
        let now = Date()
        precondition(PerkTier.resolve(plan: .pro, verified: true, owner: false, expiry: now, now: now) == .free)
        precondition(PerkTier.resolve(plan: .plus, verified: false, owner: false, expiry: .distantFuture) == .free)
        precondition(PerkTier.resolve(plan: .plus, verified: true, owner: false, expiry: .distantFuture) == .plus)
        precondition(PerkTier.resolve(plan: .free, verified: true, owner: true, expiry: nil) == .owner)
        precondition(!ChatPalette.prism.allowed(.plus) && ChatPalette.prism.allowed(.pro))
        precondition(!agent.available(.plus, provider) && !agent.available(.owner, .init()))
        library.update {
            $0.theme = .ocean
            $0.profiles = [profile, agent]
            $0.personality = profile.id
            $0.lab = true
        }
        let saved = PerkPreferences.load(defaults, scope: name)
        precondition(saved.selected(.free, provider) == nil && saved.selected(.plus, provider) == profile)
        precondition(saved.selected(.pro, .init()) == nil && PerkPreferences.load(defaults, scope: name + "2").profiles.isEmpty)
        let model = NovaChatModel(defaults: defaults, configuration: { provider })
        model.tier = { tier }
        model.personal = library
        let style = ChatDecoration(folder: "Team", symbol: "star.fill", background: "Sea")
        model.decorateThread(model.activeThreadID, style)
        precondition(model.folders.isEmpty)
        var notes = ChatMemory()
        notes.notes = (1...200).map { .init(text: "Note \($0)") }
        precondition(!model.saveMemory(notes, enabled: true, provider: provider))
        tier = .pro
        model.decorateThread(model.activeThreadID, style)
        precondition(model.folders == ["Team"])
        precondition(model.saveMemory(notes, enabled: true, provider: provider) && model.memoryCount == 200)
        tier = .plus
        precondition(model.matchingNotes("Hello").count == 50)
        tier = .free
        precondition(model.matchingNotes("Hello").count == 12 && ChatMemory.load(from: defaults).notes.count == 200)
        precondition(model.memory.applying(to: "Ask", for: provider, limit: 12).contains("Note 13") == false)
        print("Perks passed · signed-in tier expiry, 12/50/200 notes, downgrade retention, scoped personalities and chat folders.")

        center.inputs = (1...6).map { OrbitInput("File\($0).txt", "Unique-\($0)") }
        center.select(.thinker, workflow: .batch)
        center.submit(provider: provider)
        precondition(center.jobs.isEmpty && center.inputs.count == 6)
        tier = .pro
        center.submit(provider: provider)
        try await AgentRunTests.wait { running == 4 }
        precondition(center.jobs.count == 6 && center.jobs.filter { $0.phase == .queued }.count == 2)
        for job in center.jobs {
            precondition(job.inputs.count == 1 && job.messages.last!.content.components(separatedBy: "Unique-").count == 2)
        }
        center.inputs = (1...3).map { OrbitInput("Extra", String($0)) }
        center.select(.thinker, workflow: .batch)
        center.submit(provider: provider)
        precondition(center.jobs.count == 6 && center.inputs.count == 3)
        hold = false
        try await AgentRunTests.wait { !center.busy }
        precondition(peak == 4 && center.jobs.allSatisfy { $0.phase == .finished })
        print("Pro Orbit passed · four concurrent workers, six isolated documents and atomic queue overflow.")
        center.inputs = []
        center.prompt = "Check my list"
        center.select(.csAgent, workflow: .custom, agent: agent.id)
        center.submit(provider: provider)
        try await AgentRunTests.wait { !center.busy }
        precondition(center.jobs.first?.messages[1].content.contains("Check the totals.") == true)
        center.select(nil, workflow: .compare)
        center.prompt = "Compare"
        center.submit(provider: provider)
        precondition(center.jobs.count == 7)
        tier = .owner
        center.submit(provider: provider)
        try await AgentRunTests.wait { !center.busy }
        precondition(center.jobs.count == 9 && Set(center.jobs.prefix(2).map(\.mode)) == [.fast, .thinker])
        center.notice = nil
        center.select(.thinker, workflow: .research)
        center.prompt = "Lunar geology"
        center.inputs = [OrbitInput("Private.txt", "Do not share")]
        center.submit(provider: provider)
        precondition(center.jobs.count == 9)
        center.inputs = []
        let sources = ["one","two"].map { ResearchSource($0, "https://example.org/" + $0, "A public excerpt from a research result.")! }
        let paper = #"{"message":{"items":[{"title":["Sample"],"DOI":"10.1234/topic","abstract":"<jats:p>This is an example of a scholarly abstract.</jats:p>"}]}}"#
        let papers = OrbitResearch.decodePapers(Data(paper.utf8))
        precondition(papers.count == 1 && papers[0].link == "https://doi.org/10.1234/topic" && !papers[0].excerpt.contains("<"))
        precondition(ResearchSource("x", "file:///etc/hosts", "A public excerpt from a research result.") == nil)
        precondition(OrbitResearch.report("Fake [1] [9]", sources).hasPrefix("The draft lacked"))
        center.research = { query in
            precondition(query == "Lunar geology")
            return sources
        }
        center.submit(provider: provider)
        try await AgentRunTests.wait { !center.busy }
        precondition(center.jobs[0].output.contains("https://example.org/two") && center.jobs[0].output.hasPrefix("One [1]"))
        print("Custom Agent, owner-only comparison, private attachment rejection and citation fallback passed.")

        if let folder = ProcessInfo.processInfo.environment["CAELVYR_ORBIT_PREVIEWS"] {
            try render(PersonalizationView(tier: .owner, provider: provider, library: library), "profiles", folder)
            for compact in [true, false] {
                try render(PlanComparison(compact: compact, audience: .guest, catalog: nil, busy: false, activated: nil, animateEntrance: false, select: { _ in })
                    .frame(width: compact ? 398 : 882).padding(.vertical, 24).background(Color.white), compact ? "compact" : "wide", folder)
            }
            center.page = .compose
            center.select(.thinker, workflow: .research)
            try render(OrbitView(center: center), "research", folder)
        }
    }

    private static func render<V: View>(_ root: V, _ name: String, _ folder: String) throws {
        let view = NSHostingView(rootView: root.environment(\.colorScheme, .light))
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: view.fittingSize),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.contentView = view
        view.layoutSubtreeIfNeeded()
        let image = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: image)
        try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
    }
}
