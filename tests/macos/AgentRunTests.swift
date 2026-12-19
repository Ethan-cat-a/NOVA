import Foundation
import SwiftUI

// A private ephemeral session intercepts every request before it reaches the network.
private final class AgentFixture: URLProtocol {
    private static let lock = NSLock()
    private static var responses: [String] = []
    private static var bodies: [String] = []

    static func set(_ replies: String...) {
        lock.lock()
        defer { lock.unlock() }
        precondition(responses.isEmpty)
        responses = replies
        bodies = []
    }

    static var requests: [String] {
        lock.lock()
        defer { lock.unlock() }
        return bodies
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        var data = request.httpBody ?? Data()
        if let stream = request.httpBodyStream {
            stream.open()
            defer { stream.close() }
            var buffer = [UInt8](repeating: 0, count: 4096)
            while true {
                let count = stream.read(&buffer, maxLength: buffer.count)
                if count <= 0 { break }
                data.append(contentsOf: buffer.prefix(count))
            }
        }
        let body = String(decoding: data, as: UTF8.self)
        Self.lock.lock()
        Self.bodies.append(body)
        var response = Self.responses.removeFirst()
        Self.lock.unlock()
        if response == "cloud-tool" {
            let range = body.range(of: #"DESKTOP_[A-Fa-f0-9-]{36}"#, options: .regularExpression)!
            response = String(body[range]) + #"{"name":"vaeltrio_page","arguments":{}}"#
        }
        let http = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!
        client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(response.utf8))
        if response.contains("HOLD_OPEN") {
            // Flush URLSession's byte buffer without ending the response.
            client?.urlProtocol(self, didLoad: Data(String(repeating: ": padding\n", count: 10000).utf8))
        } else {
            client?.urlProtocolDidFinishLoading(self)
        }
    }
}

@MainActor
enum AgentRunTests {
    static func wait(_ condition: () -> Bool, line: UInt = #line) async throws {
        for _ in 0..<400 {
            if condition() { return }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        fatalError("Timeout waiting for Agent at line \(line)")
    }

    static func run() async throws {
        let suite = "test.caelvyr." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [AgentFixture.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let client = NovaAPIClient(session: session, providerKey: { _ in nil })
        let model = NovaChatModel(defaults: defaults, client: client) {
            AIProviderConfiguration(provider: .ollama, baseURL: "http://localhost:11434/v1", modelOverride: "fixture")
        }
        let tool = #"data: {"choices":[{"delta":{"tool_calls":[{"index":0,"id":"call1","function":{"name":"calculate","arguments":"{\"expression\":\"12+34\"}"}}]}}]}"# + "\n"
        let reply = #"data: {"choices":[{"delta":{"content":"Answer"}}]}"# + "\n"
        let plan = #"CAELVYR_PLAN [["calculate","Check the total"],["reply","Explain the result"]]"# + "\n"
        for split in 0...plan.count {
            var reader = AgentPlanReader()
            var plans = [[AgentRun.TaskItem]]()
            let head = reader.consume(String(plan.prefix(split))) { plans.append($0) }
            let body = reader.consume(String(plan.dropFirst(split)) + "Answer 👋") { plans.append($0) }
            precondition(head + body == "Answer 👋" && plans.count == 1 && plans[0].count == 2)
        }
        for text in ["CAELVYR", "CAELVYR_PLAN invalid\nKeep this", String(repeating: "a", count: 3000), "好"] {
            var reader = AgentPlanReader()
            precondition(reader.consume(text, final: true) { _ in fatalError("Invalid plan") } == text)
        }
        let event = try JSONSerialization.data(withJSONObject: ["choices": [["delta": ["content": plan]]]])
        let streamedPlan = "data: " + String(decoding: event, as: UTF8.self) + "\n"
        model.setMode(.csAgent)
        AgentFixture.set(tool, reply)
        model.input = "Calculate 12+34, then explain the result"
        model.send()
        try await wait { model.pendingAgentToolApproval != nil }
        let first = model.activeRun!
        precondition(first.tasks.map(\.title) == ["Calculate 12+34", "explain the result"])
        precondition(first.title.contains("Needs approval"))
        model.input = "   "
        model.steer(first.id)
        precondition(model.pendingAgentToolApproval != nil)
        model.input = "Skip the calculation"
        model.steer(first.id)
        precondition(model.pendingAgentToolApproval == nil && model.agentAccess == .safe)
        try await wait { !model.isSending }
        precondition(model.agentRuns[first.id]?.end == .redirected)
        precondition(model.currentThread.messages.suffix(2).map(\.content) == ["Skip the calculation", "Answer"])
        precondition(AgentFixture.requests.count == 2)
        precondition(AgentFixture.requests.last!.contains("Skip the calculation"))
        precondition(model.agentToolActivities(for: first.id).isEmpty)
        precondition(AgentFixture.requests.last!.contains("did not run"))

        AgentFixture.set(streamedPlan + tool, reply)
        model.input = "Calculate 12+34"
        model.send()
        try await wait { model.pendingAgentToolApproval != nil }
        let second = model.activeRun!
        precondition(second.suggested && second.tasks.first?.progress == "Waiting for approval")
        model.resolveAgentToolApproval(.allowOnce)
        try await wait { !model.isSending }
        let result = model.agentRuns[second.id]!
        precondition(result.tasks.map(\.progress) == ["Result received", "Reply finished"])
        precondition(model.currentThread.messages.last?.content == "Answer")
        precondition(result.completedTools == 1 && result.end == .finished)
        precondition(result.events.contains { $0.title.hasPrefix("Running") })
        precondition(result.events.filter { $0.title == "Writing reply" }.count == 1)
        let activity = model.agentToolActivities(for: second.id)
        precondition(activity.count == 1 && activity[0].wasSentToProvider && activity[0].outcome == .returned)
        model.toggleTask(result.tasks[0].id, in: second.id)
        precondition(model.agentRuns[second.id]!.tasks[0].checked)
        precondition(!model.agentRuns[first.id]!.tasks[0].checked)

        AgentFixture.set(tool, reply)
        model.input = "Calculate again"
        model.send()
        try await wait { model.pendingAgentToolApproval != nil }
        let denied = model.activeRun!.id
        model.resolveAgentToolApproval(.deny)
        try await wait { !model.isSending }
        precondition(model.agentRuns[denied]?.completedTools == 0)
        precondition(model.agentToolActivities(for: denied).first?.outcome == .declined)

        AgentFixture.set(reply + ": HOLD_OPEN\n", reply)
        model.configureAgent(.medium, target: nil, allApps: false)
        model.input = "Start a long answer"
        model.send()
        try await wait { model.activeRun?.isWriting == true }
        let streamed = model.activeRun!.id
        model.input = "Make it shorter"
        model.steer(first.id)
        precondition(model.agentAccess == .medium)
        model.steer(streamed)
        try await wait { !model.isSending }
        precondition(model.agentAccess == .safe && model.agentRuns[streamed]?.end == .redirected)
        precondition(model.currentThread.messages.suffix(3).map(\.content) == ["Answer", "Make it shorter", "Answer"])
        precondition(model.lastError == nil)

        AgentFixture.set(reply + ": HOLD_OPEN\n")
        model.input = "Stop while streaming"
        model.send()
        try await wait { model.activeRun?.isWriting == true }
        let stopped = model.activeRun!.id
        model.stop()
        try await wait { !model.isSending }
        precondition(model.agentRuns[stopped]?.end == .stopped && model.lastError == nil)
        precondition(AgentFixture.requests.count == 1)

        AgentFixture.set(tool.replacingOccurrences(of: "12+34", with: "invalid"), reply)
        model.configureAgent(.medium, target: nil, allApps: false)
        model.input = "Calculate"
        model.send()
        let failed = model.activeRun!.id
        try await wait { !model.isSending }
        let failure = model.agentToolActivities(for: failed).first
        precondition(failure?.outcome == .failed && failure?.decision == .automatic(.medium))
        precondition(model.agentRuns[failed]?.completedTools == 0)
        model.resetAgentPermissions()

        AgentFixture.set(tool)
        model.input = "Check this"
        model.send()
        try await wait { model.pendingAgentToolApproval != nil }
        model.input = "Do not transfer this to another thread"
        model.steer(model.activeRun!.id)
        model.newChat()
        try await wait { !model.isSending }
        precondition(AgentFixture.requests.count == 1 && model.currentThread.messages.isEmpty)
        AgentFixture.set(reply)
        model.input = "Rapid"
        model.send()
        precondition(model.activeRun == nil)
        try await wait { !model.isSending }
        model.deleteThread(first.threadID)
        precondition(model.agentRuns.isEmpty && model.agentToolActivitiesByMessage.isEmpty)
        print("Agent checklist, tool approval, denial, steering, streaming cancellation, chat isolation and cleanup passed.")

        AgentFixture.set("cloud-tool", plan + "Cloud answer")
        var cloudPlan = [AgentRun.TaskItem]()
        var results = [AgentToolActivity]()
        var text = ""
        try await client.stream(messages: [.init(role: "assistant", content: "Agent"), .init(role: "user", content: "Read tab")],
                                accessToken: "fixture", configuration: .init(), mode: .csAgent,
                                onPlan: { cloudPlan = $0 }, onToolApproval: { _ in .deny }, onToolActivity: { results.append($0) }) { text += $0 }
        precondition(cloudPlan.count == 2)
        precondition(text == "Cloud answer" && results.count == 2 && results[0].id == results[1].id)
        precondition(results.last?.outcome == .declined && results.last?.wasSentToProvider == true)
        print("Cloud tool marker, denial and follow-up passed without external requests.")
        try await memoryAndStudy(client: client, reply: reply)
    }

    private static func memoryAndStudy(client: NovaAPIClient, reply: String) async throws {
        let suite = "test.caelvyr.memory." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let local = AIProviderConfiguration(provider: .ollama, baseURL: "http://localhost:11434/v1", modelOverride: "fixture")
        let other = AIProviderConfiguration(provider: .ollama, baseURL: "http://127.0.0.1:11434/v1", modelOverride: "fixture")
        let model = NovaChatModel(defaults: defaults, client: client) { local }
        let shared = "Prefer metric units 427"
        let privateText = "Unselected note 938"
        var memory = ChatMemory()
        memory.notes = [.init(text: shared), .init(text: privateText, included: false)]
        precondition(model.memoryCount == 0)
        precondition(model.saveMemory(memory, enabled: false, provider: local))
        precondition(model.memory.applying(to: "Hello", for: local) == "Hello")
        precondition(!model.saveMemory(memory, enabled: true, provider: other))
        precondition(model.saveMemory(memory, enabled: true, provider: local))
        precondition(ChatMemory.load(from: defaults) == model.memory && model.memoryCount == 1)
        precondition(model.memory.applying(to: "Hello", for: other) == "Hello")

        AgentFixture.set(reply)
        model.input = "How tall?"
        model.send()
        try await wait { !model.isSending }
        let first = AgentFixture.requests[0]
        precondition(first.contains(shared) && !first.contains(privateText))
        let stored = try JSONEncoder().encode(model.threads)
        precondition(!String(decoding: stored, as: UTF8.self).contains(shared))
        AgentFixture.set(reply, reply)
        model.skipNextMemory = true
        model.input = "With no notes"
        model.send()
        try await wait { !model.isSending }
        precondition(!model.skipNextMemory)
        model.retryResponse(model.currentThread.messages.last!.id)
        try await wait { !model.isSending }
        precondition(AgentFixture.requests.count == 2 && AgentFixture.requests.allSatisfy { !$0.contains(shared) })
        model.input = "Draft to keep"
        model.setMode(.csAgent)
        AgentFixture.set(reply, reply)
        model.followUp(.shorten, on: model.currentThread.messages.last!.id)
        try await wait { !model.isSending }
        model.followUp(.resume, on: model.currentThread.messages.last!.id)
        try await wait { !model.isSending }
        precondition(AgentFixture.requests.count == 2)
        precondition(AgentFixture.requests[0].contains("fewer words") && AgentFixture.requests[1].contains("Continue this answer"))
        precondition(AgentFixture.requests.allSatisfy { $0.contains(shared) && !$0.contains("\"tools\"") && !$0.contains("Draft to keep") })
        precondition(model.input == "Draft to keep" && model.currentMode == .csAgent)
        memory.notes[0].text = "Edited note"
        precondition(model.saveMemory(memory, enabled: true, provider: local))
        precondition(ChatMemory.load(from: defaults).selected == ["Edited note"])
        print("Memory selection, persistence, provider isolation, skip, retry and tool-free follow-ups passed.")

        let bubble = SelectionAnswerModel(client: client) { local }
        let originalID = model.activeThreadID
        AgentFixture.set(reply, reply, reply, reply)
        bubble.ask(about: "  Sample passage  ", mode: .csAgent)
        precondition(bubble.chatSnapshot() == nil)
        try await wait { !bubble.isThinking }
        bubble.askFollowUp("Explain simpler", action: .simplify)
        try await wait { !bubble.isThinking }
        bubble.askFollowUp("Quiz me", action: .quiz)
        try await wait { !bubble.isThinking }
        bubble.askFollowUp("My answer")
        try await wait { !bubble.isThinking }
        precondition(AgentFixture.requests.count == 4)
        precondition(AgentFixture.requests[1].contains("everyday example"))
        precondition(AgentFixture.requests[2].contains("Wait for my attempt"))
        precondition(AgentFixture.requests[3].contains("My answer"))
        precondition(AgentFixture.requests.allSatisfy { $0.contains("Sample passage") && !$0.contains("Edited note") && !$0.contains("\"tools\"") })
        precondition(!bubble.copyText.contains("Sample passage") && bubble.copyText.contains("Quiz me"))
        precondition(model.threads.count == 1)
        let snapshot = bubble.chatSnapshot()!
        precondition(snapshot.messages.count == 8 && snapshot.mode == .fast)
        precondition(!model.saveBubbleChat(snapshot))
        precondition(model.activeThreadID == originalID && model.input == "Draft to keep")
        let restored = NovaChatModel(defaults: defaults, client: client) { local }
        precondition(restored.currentThread.id == snapshot.id && restored.currentThread.messages[6].content == "My answer")
        bubble.cancel()
        precondition(bubble.history.isEmpty && bubble.copyText.isEmpty && bubble.chatSnapshot() == nil)
        model.input = ""
        AgentFixture.set(reply)
        bubble.ask(about: "Another passage", mode: .thinker)
        try await wait { !bubble.isThinking }
        precondition(model.saveBubbleChat(bubble.chatSnapshot()!))
        precondition(model.currentMode == .thinker && model.currentThread.title == "Another passage")
        // A failed quiz turn should retry exactly once, without duplicating the question.
        AgentFixture.set("data: [DONE]\n", reply)
        bubble.askFollowUp("Quiz me", action: .quiz)
        try await wait { !bubble.isThinking }
        precondition(bubble.errorMessage != nil && bubble.chatSnapshot() == nil)
        bubble.retry()
        try await wait { !bubble.isThinking }
        precondition(bubble.chatSnapshot()?.messages.count == 4 && AgentFixture.requests.count == 2)
        for _ in 0..<40 { model.newChat() }
        let oldest = model.threads.last!.id
        model.switchThread(oldest)
        model.input = "Keep the oldest draft"
        precondition(!model.saveBubbleChat(bubble.chatSnapshot()!))
        precondition(model.currentThread.id == oldest && model.threads.count == 40 && model.input == "Keep the oldest draft")
        precondition(model.saveMemory(ChatMemory(), enabled: false, provider: local))
        precondition(ChatMemory.load(from: defaults).notes.isEmpty)
        print("Bubble simplification, quiz, copy, save with and without a draft, cancellation and memory deletion passed.")
    }
}
