import SwiftUI

// Parse only the user's editable command. Never parse assistant replies or selected text.
enum VoiceCommand: Equatable {
    case capture(CaptureKind, String)
    case routine(DesktopRoutine)
    case launch(QuickLaunch)
    case screen
    case selection(QuickAction)
    case ask(String)
    case write(String)

    static func parse(_ input: String, routines: [DesktopRoutine] = []) -> Self? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 2000,
              !text.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else { return nil }
        var command = text
        if let last = command.last, ".?!".contains(last) { command.removeLast() }
        command = command.trimmingCharacters(in: .whitespaces)
        let lower = command.lowercased()
        if lower.hasPrefix("run "), let item = routines.first(where: {
            DesktopRoutine.key($0.name) == DesktopRoutine.key(String(command.dropFirst(4)))
        }) { return .routine(item) }
        switch lower {
        case "ask screen", "ask about my screen", "ask about the screen", "capture screen": return .screen
        case "summarize this", "summarise this", "summarize selection", "summarize the selection": return .selection(.summarize)
        case "explain this", "explain selection", "explain the selection": return .selection(.explain)
        case "rewrite this", "rewrite selection", "rewrite the selection": return .selection(.rewrite)
        case "fix grammar", "fix the grammar": return .selection(.grammar)
        case "make this shorter", "shorten this": return .selection(.shorten)
        case "reply to this", "reply to selection": return .selection(.reply)
        case "write a message", "draft a message": return .write("")
        default: break
        }
        for (prefix, kind) in [("remind me to ", CaptureKind.reminder), ("create reminder ", .reminder),
                               ("create event ", .event), ("schedule event ", .event)] where lower.hasPrefix(prefix) {
            let body = command.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
            guard !body.isEmpty else { return nil }
            return .capture(kind, body)
        }
        for prefix in ["write a message ", "draft a message ", "ask "] where lower.hasPrefix(prefix) {
            let body = text.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
            guard !body.isEmpty else { return nil }
            return prefix == "ask " ? .ask(body) : .write(body)
        }
        if ["why ", "what ", "how ", "where ", "when ", "who ", "can you "].contains(where: lower.hasPrefix) {
            return .ask(text)
        }
        let normalized = command.replacingOccurrences(of: " dot ", with: ".", options: .caseInsensitive)
        guard let target = QuickLaunch.parse(normalized) else {
            if let item = routines.first(where: { DesktopRoutine.key($0.name) == DesktopRoutine.key(command) }) {
                return .routine(item)
            }
            return nil
        }
        switch target {
        case .application(let name):
            guard !name.lowercased().contains(" and ") else { return nil }
        case .site(let url):
            // Show one complete HTTPS host. Never open a path, query, port or custom scheme by voice.
            guard url.scheme?.lowercased() == "https", let host = url.host, host.count <= 80,
                  url.port == nil, url.query == nil, url.fragment == nil, url.path.isEmpty || url.path == "/",
                  host.split(separator: ".", omittingEmptySubsequences: false).allSatisfy({ part in
                      !part.isEmpty && part.first != "-" && part.last != "-" &&
                      part.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
                  }) else { return nil }
            guard let site = URL(string: "https://" + host) else { return nil }
            return .launch(.site(site))
        case .document: return nil
        }
        return .launch(target)
    }

    var title: String {
        switch self {
        case .capture(let kind, _): return "Quick Capture · " + kind.rawValue
        case .routine(let item): return item.name
        case .screen: return "Ask Screen"
        case .launch(let target): return target.title
        case .selection(let action): return action.title + " selected text"
        case .ask: return "Ask Caelvyr"
        case .write: return "Write a message"
        }
    }

    var button: String {
        switch self {
        case .capture: return "Review"
        case .routine(let item): return item.skipReview ? "Run" : "Review"
        case .launch: return "Open"
        case .screen: return "Choose region"
        case .selection: return "Review text"
        case .ask: return "Ask"
        case .write: return "Review notes"
        }
    }
}

@MainActor
struct VoiceCommandsView: View {
    @ObservedObject var speech: SpeechDictationController
    let provider: AIProviderConfiguration
    let source: NSRunningApplication?
    let dismiss: () -> Void
    let openScreen: () -> Void
    let save: (ChatThread) -> Bool

    private enum Stage { case command, selection(QuickAction), compose(String, String), answer }
    @State private var stage = Stage.command
    @State private var transcript = ""
    @State private var selectedText = ""
    @State private var issue: String?
    @State private var pending: VoiceCommand?
    @ObservedObject private var routines = RoutineLibrary.shared
    @StateObject private var model = SelectionAnswerModel()
    @FocusState private var focused: Bool

    private var listening: Bool { speech.isStarting || speech.isRecording || speech.isFinishing }
    private var command: VoiceCommand? { VoiceCommand.parse(transcript, routines: routines.items) }
    private var eligibleSource: NSRunningApplication? {
        guard let source, ComputerUse.eligible(source) else { return nil }
        return source
    }

    var body: some View {
        ZStack {
            switch stage {
            case .answer:
                SelectionAnswerBubbleView(model: model, tailOnLeft: true, onDismiss: dismiss, onCopy: {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(model.copyText, forType: .string)
                }, onSave: save)
            case .compose(let message, let notes):
                QuickReplyView(model: model, source: message, provider: provider, tailOnLeft: true,
                               initialNotes: notes, onDismiss: dismiss)
            case .command:
                commandView.speechBubble(tailOnLeft: true)
            case .selection(let action):
                review(action).speechBubble(tailOnLeft: true)
            }
        }
        .tint(CaelvyrTheme.violet)
        .onDisappear { speech.cancel(); model.cancel() }
        .task(id: pending) {
            guard let pending else { return }
            await perform(pending)
        }
    }

    private func header(_ title: String, _ detail: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: "waveform").font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white).frame(width: 34, height: 34)
                .background(CaelvyrTheme.action, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(CaelvyrTheme.deepViolet)
                Text(detail).font(.caption).foregroundStyle(.secondary).lineLimit(2).help(detail)
            }
            Spacer(minLength: 4)
            Button(action: dismiss) {
                Image(systemName: "xmark").frame(width: 25, height: 25).background(CaelvyrTheme.lavender, in: Circle())
            }.buttonStyle(.plain).accessibilityLabel("Close Voice Commands")
        }
    }

    private var commandView: some View {
        VStack(alignment: .leading, spacing: 12) {
            header("Voice Commands", speech.statusText ?? "Tap the mic or type. Review before running.")
            HStack(alignment: .center, spacing: 10) {
                ZStack(alignment: .topLeading) {
                    if transcript.isEmpty {
                        Text(listening ? "Listening…" : "Try “Open Notes”").foregroundStyle(.secondary)
                            .padding(.leading, 5).allowsHitTesting(false)
                    }
                    TextEditor(text: $transcript).scrollContentBackground(.hidden).focused($focused)
                        .accessibilityLabel("Command transcript").disabled(listening || pending != nil)
                }.font(.system(size: 15))
                Button {
                    focused = false
                    issue = nil
                    if !speech.isRecording { transcript = "" }
                    speech.toggle(initialText: "")
                } label: {
                    Image(systemName: speech.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(speech.isRecording ? Color.red : CaelvyrTheme.violet, in: Circle())
                }.buttonStyle(.plain)
                    .disabled(speech.isStarting || speech.isFinishing || pending != nil)
                    .accessibilityLabel(speech.isRecording ? "Stop recording" : "Dictate a new command")
                    .help(speech.isRecording ? "Stop and review" : "Replace the transcript with a new command")
            }.padding(12).frame(height: 84).caelvyrCard()
            if let error = issue ?? speech.errorMessage {
                Text(error).foregroundStyle(.red).font(.caption).lineLimit(3).help(error)
            } else {
                Text("Apple may process audio online when on-device speech is unavailable.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if let command, !listening {
                VStack(alignment: .leading, spacing: 5) {
                    Text(command.title).font(.headline).lineLimit(4).help(command.title)
                    Text(detail(command)).font(.callout).foregroundStyle(.secondary).lineLimit(3).help(detail(command))
                }.padding(12).frame(maxWidth: .infinity, alignment: .leading).caelvyrCard()
            } else if !listening {
                Text(transcript.isEmpty ? "Try a command" : "Try one of these or start with “Ask…”")
                    .font(.callout.bold())
                HStack { example("Open Notes"); example("Summarize this"); example("Ask Screen") }
                HStack { example("Write a message"); example(routines.items.first.map { "Run " + $0.name } ?? "Ask why the sky is blue") }
            }
            Spacer(minLength: 0)
            HStack {
                Button("Clear") { transcript = ""; speech.cancel(); issue = nil; focused = true }
                    .disabled(pending != nil || listening || (transcript.isEmpty && speech.errorMessage == nil))
                Spacer()
                if pending != nil { ProgressView().controlSize(.small) }
                Button(listening ? "Confirm" : (command?.button ?? "Confirm")) {
                    guard !listening, pending == nil, let command else { return }
                    issue = nil
                    pending = command
                }.buttonStyle(LavenderButtonStyle()).disabled(command == nil || listening || pending != nil)
            }
        }
        .onChange(of: speech.recognizedText) { text in
            if !text.isEmpty { transcript = text }
        }
        .onChange(of: transcript) { _ in issue = nil }
        .onAppear { focused = true }
    }

    private func example(_ text: String) -> some View {
        Button(text) { transcript = text; focused = true }.controlSize(.small).lineLimit(1).help(text)
    }

    private func detail(_ command: VoiceCommand) -> String {
        switch command {
        case .capture(_, let text): return text
        case .routine(let item):
            return item.skipReview ? "Trusted routine · " + item.steps.map(\.title).joined(separator: " → ") : "Review the actions before they run."
        case .launch(.site): return "Opens this website in your default browser."
        case .launch: return "Opens the app on your Mac."
        case .screen: return "Choose what to capture and review before asking."
        case .selection:
            if let name = eligibleSource?.localizedName { return "Read the selection in \(name) for review on this Mac." }
            return "Paste text to review before sharing."
        case .ask: return "Send your question to \(provider.destination) · Rapid · No tools"
        case .write: return "Review your notes in the message composer before drafting."
        }
    }

    private func review(_ action: QuickAction) -> some View {
        let clean = selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        let limit = ContextTextExtractor.maximumCharacters
        return VStack(alignment: .leading, spacing: 12) {
            header(action.title, action == .reply ? "Review before opening Quick Reply" : "Rapid · \(provider.destination)")
            Text("Edit or paste the text to use").font(.callout.bold())
            TextEditor(text: $selectedText).scrollContentBackground(.hidden)
                .padding(10).caelvyrCard().accessibilityLabel("Review selected text")
            Text(issue ?? (clean.count > limit ? "Shorten the text to 15,000 characters." :
                (action == .reply ? "You can choose the tone in Quick Reply." : "Only the reviewed text and action go to your provider.")))
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Button("Back") { issue = nil; selectedText = ""; stage = .command }
                Spacer()
                Button(action == .reply ? "Open Quick Reply" : action.title) {
                    guard provider == NovaAccountStore.shared.aiProviderConfiguration else { issue = Self.providerError; return }
                    if action == .reply { stage = .compose(clean, "") }
                    else {
                        model.ask(about: clean, mode: .fast, action: action)
                        stage = .answer
                    }
                }.buttonStyle(LavenderButtonStyle()).disabled(clean.isEmpty || clean.count > limit)
            }
        }
    }

    private static let providerError = "Provider changed. Reopen Voice Commands to review the destination."

    private func perform(_ action: VoiceCommand) async {
        defer { pending = nil }
        guard !Task.isCancelled, !listening, command == action else { return }
        switch action {
        case .capture(let kind, let text):
            dismiss()
            CaptureSession.shared.open(text, kind: kind)
        case .routine(let item): dismiss(); RoutineSession.shared.open(item)
        case .screen: openScreen()
        case .write(let notes): stage = .compose("", notes)
        case .ask(let text):
            guard model.askVoice(text, for: provider) else { issue = Self.providerError; return }
            stage = .answer
        case .launch(let launch):
            do {
                try await launch.run()
                if !Task.isCancelled { dismiss() }
            } catch { issue = error.localizedDescription }
        case .selection(let quickAction):
            selectedText = ""
            if let app = eligibleSource {
                let pid = app.processIdentifier
                let link = PointerLink()
                if NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
                   let result = try? await link.send(.init(operation: .selection, pid: pid)),
                   !Task.isCancelled, !app.isTerminated,
                   NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
                   let text = result.selection, !text.isEmpty {
                    selectedText = text
                } else { issue = "Couldn’t read the selection. Paste text above or try again from the original app." }
            }
            if !Task.isCancelled { stage = .selection(quickAction) }
        }
    }
}
