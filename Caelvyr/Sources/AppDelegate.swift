import AppKit
import Carbon
import QuartzCore
import Sparkle
import SwiftUI
import UniformTypeIdentifiers

private func novaCopilotHotKeyHandler(
    _ nextHandler: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event, let userData else { return noErr }
    var pressedID = EventHotKeyID()
    let result = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &pressedID
    )
    guard result == noErr, pressedID.signature == OSType(0x4E4F5641), ([1, 2, 3, 4, 5].contains(pressedID.id) || (101...109).contains(pressedID.id)) else { return noErr }
    let delegate = Unmanaged<AppDelegate>.fromOpaque(userData).takeUnretainedValue()
    let hotKey = Int(pressedID.id)
    DispatchQueue.main.async {
        if hotKey == 5 { delegate.smartClipboard(); return }
        if hotKey == 4 { delegate.voiceCommands(); return }
        if hotKey == 3 { delegate.askAboutScreen(); return }
        if hotKey == 2 { delegate.quickActionsForSelection(); return }
        if hotKey > 100 { delegate.quickActionsForSelection(shortcut: hotKey - 100); return }
        if !VaeltrioRequest.requestFrontmostTab() { delegate.togglePanel() }
    }
    return noErr
}

@MainActor
final class FloatingPanel: NSPanel {
    var onEscape: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onEscape?()
            return
        }
        super.keyDown(with: event)
    }
}

@MainActor
final class SelectionBubblePanel: NSPanel {
    var onEscape: (() -> Void)?
    override func cancelOperation(_ sender: Any?) { onEscape?() }
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

extension SelectionBubblePanel {
    static func present<V: View>(_ view: V, title: String, reusing panel: SelectionBubblePanel? = nil,
                                 close: @escaping () -> Void) -> SelectionBubblePanel {
        let host = NSHostingView(rootView: view.environment(\.colorScheme, .light))
        let size = host.fittingSize
        let window = panel ?? SelectionBubblePanel(contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        if panel == nil {
            window.title = title
            window.isFloatingPanel = true
            window.isReleasedWhenClosed = false
            window.hidesOnDeactivate = false
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.level = .floating
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            window.onEscape = close
        }
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? window.frame
        window.contentView = nil
        window.setFrame(NSRect(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2,
                               width: size.width, height: size.height).integral, display: false)
        window.contentView = host
        window.makeKeyAndOrderFront(nil)
        return window
    }
}

struct NovaAvatarView: View {
    let size: CGFloat
    var isActive = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBreathing = false
    @State private var blinking = false

    var body: some View {
        CaelvyrLogo(size: size, active: isActive, blinking: isActive && blinking && !reduceMotion)
            .task(id: isActive && !reduceMotion) {
                blinking = false
                guard isActive && !reduceMotion else { return }
                do {
                    try await Task.sleep(nanoseconds: 1_200_000_000)
                    while !Task.isCancelled {
                        withAnimation(.easeIn(duration: 0.08)) { blinking = true }
                        try await Task.sleep(nanoseconds: 110_000_000)
                        withAnimation(.easeOut(duration: 0.12)) { blinking = false }
                        try await Task.sleep(nanoseconds: 4_300_000_000)
                    }
                } catch { return }
            }
            .scaleEffect(isActive && isBreathing && !reduceMotion ? 1.045 : 1)
            .shadow(
                color: isActive ? CaelvyrTheme.violet.opacity(isBreathing ? 0.28 : 0.17) : .black.opacity(0.08),
                radius: isActive && isBreathing && !reduceMotion ? size * 0.19 : size * 0.07
            )
            .onAppear { updateBreathing(isActive) }
            .onChange(of: isActive) { updateBreathing($0) }
            .onChange(of: reduceMotion) { _ in updateBreathing(isActive) }
            .accessibilityLabel("Caelvyr")
    }

    private func updateBreathing(_ active: Bool) {
        guard active, !reduceMotion else {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { isBreathing = false }
            return
        }
        withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) {
            isBreathing = true
        }
    }
}

@MainActor
private final class EdgeHandleViewState: ObservableObject {
    @Published var isDragging = false
    @Published var isDrawerOpen = false
}

private struct DrawerGripView: View {
    @ObservedObject var state: EdgeHandleViewState
    let onToggle: () -> Void
    let onDragChanged: (Bool) -> Void
    let onDragEnded: () -> Void
    @State private var receiving = false
    @State private var hovering = false

    var body: some View {
        ZStack(alignment: .trailing) {
            Capsule()
                .fill(LinearGradient(
                    colors: [CaelvyrTheme.glow, CaelvyrTheme.violet, CaelvyrTheme.deepViolet],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.68), lineWidth: 1))
                .shadow(color: CaelvyrTheme.violet.opacity(hovering || state.isDragging ? 0.45 : 0.22),
                        radius: 5, x: -2, y: 0)
                .frame(width: receiving ? 27 : 20, height: receiving ? 106 : 92)
                .animation(.easeOut(duration: 0.14), value: receiving)

            VStack(spacing: 10) {
                Image(systemName: receiving ? "plus" : state.isDrawerOpen ? "chevron.right" : "chevron.left")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.96))
                    .shadow(color: CaelvyrTheme.ink.opacity(0.5), radius: 3)
                    .accessibilityHidden(true)

                VStack(spacing: 3) {
                    ForEach(0..<3) { _ in
                        Capsule()
                            .fill(Color.white.opacity(0.92))
                            .frame(width: 8, height: 1.7)
                    }
                }
                .accessibilityHidden(true)

                Circle()
                    .fill(Color.white)
                    .frame(width: 3.5, height: 3.5)
                    .shadow(color: Color.white.opacity(0.82), radius: 3)
            }
            .frame(width: 20, height: 92)
        }
        .frame(width: 28, height: 108, alignment: .trailing)
        .contentShape(Rectangle())
        .onDrop(of: OrbitCenter.types, isTargeted: $receiving) { OrbitCenter.shared.drop($0) }
        .onHover { hovering = $0 }
        .onTapGesture(perform: onToggle)
        .simultaneousGesture(
            DragGesture(minimumDistance: 5)
                .onChanged { _ in
                    let began = !state.isDragging
                    if began { state.isDragging = true }
                    onDragChanged(began)
                }
                .onEnded { _ in
                    onDragEnded()
                    state.isDragging = false
                }
        )
        .help(state.isDrawerOpen ? "Push right to tuck Caelvyr away" : "Pull left to open Caelvyr or drop files here for Orbit")
        .accessibilityLabel(state.isDrawerOpen ? "Close Caelvyr drawer" : "Open Caelvyr drawer")
        .accessibilityAddTraits(.isButton)
    }
}

private struct DrawerSurfaceShape: Shape {
    var radius: CGFloat = 18

    func path(in rect: CGRect) -> Path {
        let radius = min(radius, min(rect.width, rect.height) / 2)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + radius),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - radius, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct DrawerPanelContent: View {
    @ObservedObject var state: EdgeHandleViewState
    let assistant: () -> AssistantView?
    let onToggle: () -> Void
    let onDragChanged: (Bool) -> Void
    let onDragEnded: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            DrawerGripView(
                state: state,
                onToggle: onToggle,
                onDragChanged: onDragChanged,
                onDragEnded: onDragEnded
            )
                .frame(width: 28, height: 108, alignment: .trailing)

            Group {
                if state.isDrawerOpen, let content = assistant() {
                    content
                        .clipShape(DrawerSurfaceShape())
                        .overlay(DrawerSurfaceShape().stroke(CaelvyrTheme.violet.opacity(0.34), lineWidth: 1))
                        .shadow(color: CaelvyrTheme.deepViolet.opacity(0.16), radius: 12, x: -5, y: 0)
                } else {
                    Color.clear
                }
            }
            .frame(width: 425, height: 690)
        }
        .frame(width: 453, height: 690, alignment: .leading)
        .background(Color.clear)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, SPUUpdaterDelegate {
    private var pendingBrowserURLs: [URL] = []
    // A closed drawer only needs the grip. Load chat history on first use.
    private var preparedHistory: NovaChatModel.PreparedHistory?
    private var chatLoaded = false
    private var activeModel: NovaChatModel?
    private var chatModel: NovaChatModel {
        if let activeModel { return activeModel }
        chatLoaded = true
        let model = NovaChatModel(preparedHistory: preparedHistory, workspaceScope: OrbitCenter.shared.space.scope)
        preparedHistory = nil
        model.revealAgentApproval = { [weak self] in
            guard let self else { return }
            NSApp.activate(ignoringOtherApps: true)
            if let window = self.standardWindow, window.isVisible || window.isMiniaturized {
                window.deminiaturize(nil)
                window.makeKeyAndOrderFront(nil)
            } else {
                self.setDrawerOpen(true, animated: true)
            }
        }
        activeModel = model
        return model
    }
    private let panelState = PanelState()
    private let updateStatus = UpdaterStatus()
    private var panel: FloatingPanel!
    private var statusItem: NSStatusItem!
    private var updaterController: SPUStandardUpdaterController!
    private var hotKeyReference: EventHotKeyRef?
    private var voiceKeyReference: EventHotKeyRef?
    private var voicePanel: SelectionBubblePanel?
    private var voiceDictation: SpeechDictationController?

    @objc fileprivate func smartClipboard() { ClipboardSession.shared.open() }

    @objc fileprivate func voiceCommands() {
        if let voicePanel {
            voicePanel.makeKeyAndOrderFront(nil)
            voiceDictation?.stopRecording()
            return
        }
        let speech = SpeechDictationController()
        voiceDictation = speech
        let view = VoiceCommandsView(speech: speech, provider: NovaAccountStore.shared.aiProviderConfiguration,
            source: NSWorkspace.shared.frontmostApplication, dismiss: { [weak self] in self?.closeVoice() },
            openScreen: { [weak self] in self?.closeVoice(); self?.askAboutScreen() },
            save: { [weak self] thread in
                guard let self, self.saveAndOpenBubble(thread) else { return false }
                self.closeVoice()
                return true
            })
        voicePanel = SelectionBubblePanel.present(view, title: "Voice Commands") { [weak self] in self?.closeVoice() }
    }

    private func closeVoice() {
        voiceDictation?.cancel()
        voiceDictation = nil
        voicePanel?.orderOut(nil)
        voicePanel?.contentView = nil
        voicePanel = nil
    }

    private var screenKeyReference: EventHotKeyRef?
    private lazy var screenQuestions = AskScreenController { [weak self] thread in
        self?.saveAndOpenBubble(thread) ?? false
    }

    private func saveAndOpenBubble(_ thread: ChatThread) -> Bool {
        guard chatModel.saveBubbleChat(thread) else { return false }
        if self.standardWindow?.isVisible == true { self.showWindowPresentation() }
        else { self.showPanel() }
        return true
    }

    @objc fileprivate func askAboutScreen() { screenQuestions.start(agent: chatModel.currentMode == .csAgent) }

    private var quickKeyReference: EventHotKeyRef?
    private var selectionGeneration = UUID()
    private lazy var quickActions = QuickActionStore { [weak self] digit in
        guard self?.eventHandlerReference != nil, (1...9).contains(digit) else { return nil }
        let codes = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                     kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        var key: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x4E4F5641), id: UInt32(100 + digit))
        guard RegisterEventHotKey(UInt32(codes[digit - 1]), UInt32(controlKey | shiftKey), id,
                                  GetApplicationEventTarget(), 0, &key) == noErr, let key else { return nil }
        return { UnregisterEventHotKey(key) }
    }
    private var eventHandlerReference: EventHandlerRef?
    private var isPanelAnimating = false
    private let studyWindow = StudyWindow()
    private var preferencesWindow: NSWindow?
    private var standardWindow: NSWindow?
    private var quickStartWindow: NSWindow?
    private var selectionAnswerPanel: NSPanel?
    private lazy var selectionAnswerModel = SelectionAnswerModel()
    private let edgeHandleViewState = EdgeHandleViewState()
    private var edgeHandleScreen: NSScreen?
    private var drawerDragActive = false
    private var drawerDragStartOrigin = NSPoint.zero
    private var drawerDragStartPointer = NSPoint.zero
    private var isEdgeLauncherHidden = false

    private let edgeHandlePositionKey = "NOVAEdgeHandleVerticalPosition"
    private let edgeHandlePositionMigrationKey = "NOVAEdgeHandleVerticalPositionMigratedToDisplays"
    private let edgeHandleHiddenKey = "NOVAEdgeHandleHidden"
    private let drawerGripWidth: CGFloat = 28
    private let drawerWidth: CGFloat = 453
    private let drawerHeight: CGFloat = 690

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .aqua)
        NSApp.setActivationPolicy(.regular)
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: self,
            userDriverDelegate: nil
        )
        createPanel()
        createApplicationMenu()
        createMenuBarItem()
        configureOrbit()
        registerGlobalHotKey()
        ClipboardSession.shared.start()
        quickActions.start()
        isEdgeLauncherHidden = UserDefaults.standard.bool(forKey: edgeHandleHiddenKey)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(restoreDrawer(_:)),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(restoreDrawer(_:)),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        positionDrawer(on: primaryScreen() ?? screenUnderPointer(), open: false)
        if !isEdgeLauncherHidden { panel.orderFrontRegardless() }
        NSApp.servicesProvider = self
        let queued = pendingBrowserURLs
        pendingBrowserURLs.removeAll()
        for url in queued { receiveBrowserURL(url) }

        // Let the menu and grip appear before preparing history. Never start a
        // provider request or load an account just to warm the first drawer.
        Task { [weak self] in
            guard self?.chatLoaded == false else { return }
            let scope = OrbitCenter.shared.space.scope
            guard NovaChatModel.hasHistory(in: .standard, scope: scope) else { return }
            let history = await Task.detached(priority: .utility) {
                NovaChatModel.prepareHistory(in: .standard, scope: scope)
            }.value
            if self?.chatLoaded == false, OrbitCenter.shared.space.scope == scope { self?.preparedHistory = history }
        }
    }

    @objc private func restoreDrawer(_ notification: Notification?) {
        guard standardWindow?.isVisible != true,
              !isEdgeLauncherHidden,
              !isPanelAnimating, !edgeHandleViewState.isDragging,
              let screen = screenContainingPanel() ?? primaryScreen() else { return }
        positionDrawer(on: screen, open: edgeHandleViewState.isDrawerOpen)
        panel.orderFrontRegardless()
    }

    func applicationWillTerminate(_ notification: Notification) {
        OrbitCenter.shared.checkpoint()
        ClipboardSession.shared.stop()
        quickActions.stop()
        if let screenKeyReference { UnregisterEventHotKey(screenKeyReference) }
        if let voiceKeyReference { UnregisterEventHotKey(voiceKeyReference) }
        closeVoice()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            if url.host == "agent-reply" {
                DesktopAgent.receive(url)
            } else if VaeltrioRequest.matches(url) {
                if panel == nil { pendingBrowserURLs.append(url) }
                else { receiveBrowserURL(url) }
            } else {
                Task { await NovaAccountStore.shared.handleGoogleOAuthCallback(url) }
            }
        }
    }

    private func receiveBrowserURL(_ url: URL) {
        guard let request = VaeltrioRequest.take(url) else { return }
        // No deep link may start an AI request without confirmation in this app.
        if request.action == .ask {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "Open Quick Actions for this excerpt?"
            alert.informativeText = "Choose an action next to send this excerpt to your selected AI provider."
            let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 410, height: 180))
            scroll.hasVerticalScroller = true
            let preview = NSTextView(frame: scroll.contentView.bounds)
            preview.isEditable = false
            preview.isVerticallyResizable = true
            preview.textContainer?.widthTracksTextView = true
            preview.string = request.text
            scroll.documentView = preview
            alert.accessoryView = scroll
            alert.addButton(withTitle: "Continue")
            alert.addButton(withTitle: "Cancel")
            if alert.runModal() == .alertFirstButtonReturn { showQuickActions(request.text) }
            return
        }
        showPanel()
        panelState.pendingBrowserRequest = request
    }

    @objc func askAboutSelection(
        _ pasteboard: NSPasteboard,
        userData: String?,
        error: AutoreleasingUnsafeMutablePointer<NSString?>
    ) {
        guard let selectedText = pasteboard.string(forType: .string)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !selectedText.isEmpty else {
            error.pointee = "Caelvyr couldn’t read the selected text." as NSString
            return
        }

        Task { @MainActor [weak self] in
            guard let self else { return }
            self.showQuickActions(selectedText)
        }
    }

    @objc private func askAboutCopiedText() {
        guard let copiedText = NSPasteboard.general.string(forType: .string)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !copiedText.isEmpty else {
            showQuickStartGuide()
            return
        }
        showQuickActions(copiedText)
    }

    fileprivate func quickActionsForSelection(shortcut: Int? = nil) {
        if selectionAnswerPanel?.isVisible == true {
            if shortcut == nil { dismissSelectionAnswerBubble() }
            return
        }
        let settings = quickActions.settings
        if let shortcut, !settings.digits.contains(shortcut) { return }
        let generation = UUID()
        selectionGeneration = generation
        guard let app = NSWorkspace.shared.frontmostApplication, ComputerUse.eligible(app) else {
            showQuickActions(nil)
            return
        }
        let pid = app.processIdentifier
        let pointer = NSEvent.mouseLocation
        let panel = selectionPanel(at: pointer, size: QuickActionBar.size)
        let loading = QuickActionBar(
            preview: app.localizedName ?? "Selected text", provider: "Ask Caelvyr",
            suggestions: [], onChoose: { _ in }, onDismiss: { [weak self] in
                guard let self, self.selectionGeneration == generation else { return }
                self.dismissSelectionAnswerBubble()
            }, useClipboard: {}, isReading: true)
        panel.contentView = NSHostingView(rootView: loading)
        panel.hasShadow = true
        panel.orderFrontRegardless()
        // Read only the focused selection. Never send clipboard contents as a fallback.
        Task { [weak self] in
            let link = PointerLink()
            let result = try? await link.send(PointerRequest(operation: .selection, pid: pid))
            guard let self, self.selectionGeneration == generation else { return }
            guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else {
                self.dismissSelectionAnswerBubble()
                return
            }
            guard let text = result?.selection else { self.showQuickActions(nil, at: pointer); return }
            let edit = result?.editToken.map { token in
                QuickEdit(pid: pid, original: text, token: token, send: link.send)
            }
            if let shortcut, settings == self.quickActions.settings,
               let action = settings.directAction(digit: shortcut, provider: NovaAccountStore.shared.aiProviderConfiguration),
               !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               text.utf16.count <= ContextTextExtractor.maximumCharacters {
                self.showAnswer(text, action: action, edit: action.isEdit ? edit : nil, at: pointer)
            } else {
                self.showQuickActions(text, edit: edit, at: pointer)
            }
        }
    }

    private func showQuickActions(_ selectedText: String?, edit: QuickEdit? = nil, at pointer: NSPoint = NSEvent.mouseLocation) {
        selectionGeneration = UUID()
        if selectionAnswerPanel?.isVisible == true { selectionAnswerModel.cancel() }
        let generation = selectionGeneration
        let text = selectedText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let limited = String(text.prefix(ContextTextExtractor.maximumCharacters))
        let truncated = limited.utf8.count != text.utf8.count
        let provider = NovaAccountStore.shared.aiProviderConfiguration
        let label = truncated ? "First 15,000 characters" : "Ask Caelvyr"
        let preview = String(limited.prefix(140)).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let panel = selectionPanel(at: pointer, size: QuickActionBar.size)
        let settings = quickActions.settings
        let bar = QuickActionBar(
            preview: limited.isEmpty ? "Write a new message, or use text you’ve copied." : preview,
            provider: limited.isEmpty ? "No selection available" : label + "  ·  " + provider.destination,
            suggestions: settings.suggestions(for: limited, editable: edit != nil && !truncated),
            onChoose: { [weak self] action in
                guard let self, self.selectionGeneration == generation else { return }
                guard NovaAccountStore.shared.aiProviderConfiguration == provider, self.quickActions.settings == settings else {
                    self.showQuickActions(text, edit: edit, at: pointer)
                    return
                }
                self.showAnswer(limited, action: action, edit: action.isEdit && !truncated ? edit : nil, at: pointer)
            },
            onDismiss: { [weak self] in self?.dismissSelectionAnswerBubble() },
            useClipboard: { [weak self] in
                self?.dismissSelectionAnswerBubble()
                self?.askAboutCopiedText()
            },
            write: { [weak self] in self?.showQuickReply("", at: pointer) },
            actions: settings.actions,
            capture: { [weak self] in
                guard let self, self.selectionGeneration == generation else { return }
                self.dismissSelectionAnswerBubble()
                CaptureSession.shared.open(limited)
            },
            practice: { [weak self] in
                guard let self, self.selectionGeneration == generation else { return }
                self.dismissSelectionAnswerBubble()
                self.studyWindow.open(passage: limited)
            },
            customize: { [weak self] in
                guard let self, self.selectionGeneration == generation else { return }
                self.dismissSelectionAnswerBubble()
                self.showPreferencesWindow()
                self.quickActions.showEditor = true
            })
        panel.contentView = NSHostingView(rootView: bar)
        panel.hasShadow = true
        panel.orderFrontRegardless()
    }

    private func selectionPanel(at pointer: NSPoint, size: NSSize) -> NSPanel {
        let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        let width = size.width
        let height = size.height
        let visible = screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let tailOnLeft = pointer.x < visible.midX
        let minimumX = visible.minX + 8
        let maximumX = max(minimumX, visible.maxX - width - 8)
        let proposedX = tailOnLeft ? pointer.x - 4 : pointer.x - width + 4
        let minimumY = visible.minY + 8
        let maximumY = max(minimumY, visible.maxY - height - 8)
        let proposedY = pointer.y - height + 64
        let origin = NSPoint(
            x: min(max(proposedX, minimumX), maximumX),
            y: min(max(proposedY, minimumY), maximumY)
        )

        if selectionAnswerPanel == nil {
            let panel = SelectionBubblePanel(
                contentRect: NSRect(origin: origin, size: NSSize(width: width, height: height)),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.title = "Caelvyr Quick Actions"
            panel.onEscape = { [weak self] in self?.dismissSelectionAnswerBubble() }
            panel.isFloatingPanel = true
            panel.isReleasedWhenClosed = false
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.hidesOnDeactivate = false
            panel.becomesKeyOnlyIfNeeded = true
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            selectionAnswerPanel = panel
        }

        let panel = selectionAnswerPanel!
        panel.contentView = nil
        panel.setFrame(NSRect(origin: origin, size: size), display: false)
        return panel
    }

    private func showAnswer(_ text: String, action: QuickAction, edit: QuickEdit?, at pointer: NSPoint) {
        if action == .reply {
            showQuickReply(text, at: pointer)
            return
        }
        selectionGeneration = UUID()
        let panel = selectionPanel(at: pointer, size: NSSize(width: 410, height: 376))
        let tailOnLeft = pointer.x < (panel.screen?.visibleFrame.midX ?? panel.frame.midX)
        let bubble = SelectionAnswerBubbleView(
            model: selectionAnswerModel,
            tailOnLeft: tailOnLeft,
            onDismiss: { [weak self] in self?.dismissSelectionAnswerBubble() },
            onCopy: { [weak self] in self?.copySelectionAnswer() },
            onSave: { [weak self] thread in
                guard let self, self.chatModel.saveBubbleChat(thread) else { return false }
                self.dismissSelectionAnswerBubble()
                if self.standardWindow?.isVisible == true { self.showWindowPresentation() }
                else { self.showPanel() }
                return true
            },
            edit: edit
        )
        selectionAnswerModel.ask(about: text, mode: chatModel.currentMode, action: action)
        panel.hasShadow = false
        panel.contentView = NSHostingView(rootView: bubble.environment(\.colorScheme, .light))
        panel.orderFrontRegardless()
    }

    private func showQuickReply(_ text: String, at pointer: NSPoint = NSEvent.mouseLocation) {
        selectionGeneration = UUID()
        selectionAnswerModel.cancel()
        let panel = selectionPanel(at: pointer, size: NSSize(width: 410, height: 376))
        let reply = QuickReplyView(model: selectionAnswerModel, source: text,
                                   provider: NovaAccountStore.shared.aiProviderConfiguration,
                                   tailOnLeft: pointer.x < (panel.screen?.visibleFrame.midX ?? panel.frame.midX),
                                   onDismiss: { [weak self] in self?.dismissSelectionAnswerBubble() })
        panel.hasShadow = false
        panel.contentView = NSHostingView(rootView: reply.environment(\.colorScheme, .light))
        panel.orderFrontRegardless()
    }

    private func dismissSelectionAnswerBubble() {
        selectionGeneration = UUID()
        selectionAnswerModel.cancel()
        selectionAnswerPanel?.orderOut(nil)
        selectionAnswerPanel?.contentView = nil
    }

    private func copySelectionAnswer() {
        guard !selectionAnswerModel.response.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(selectionAnswerModel.copyText, forType: .string)
    }

    @objc private func showQuickStartGuide() {
        if let quickStartWindow, quickStartWindow.isVisible {
            NSApp.activate(ignoringOtherApps: true)
            quickStartWindow.makeKeyAndOrderFront(nil)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 670),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Caelvyr Quick Start"
        window.isReleasedWhenClosed = false
        window.backgroundColor = .white
        window.contentView = NSHostingView(rootView: QuickStartGuideView())
        window.center()
        quickStartWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showPanel()
        return true
    }

    func togglePanel() {
        guard !isPanelAnimating else { return }
        if standardWindow?.isVisible == true {
            showPanel()
            return
        }
        if isEdgeLauncherHidden {
            showPanel()
            return
        }
        setDrawerOpen(!edgeHandleViewState.isDrawerOpen, animated: true)
    }

    private func showPanel() {
        setEdgeLauncherHidden(false)
        hideWindowPresentation { [weak self] in
            self?.setDrawerOpen(true, animated: true)
        }
    }

    private func hidePanel() {
        setDrawerOpen(false, animated: true)
    }

    @objc private func showAboutCaelvyr() {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let credit = NSAttributedString(string: CaelvyrBrand.byline, attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: style
        ])
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credit])
    }

    private func createApplicationMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "Caelvyr")

        let aboutItem = NSMenuItem(
            title: "About Caelvyr",
            action: #selector(showAboutCaelvyr),
            keyEquivalent: ""
        )
        aboutItem.target = self
        appMenu.addItem(aboutItem)
        appMenu.addItem(.separator())

        let updatesItem = NSMenuItem(
            title: "Check for Updates…",
            action: #selector(checkForUpdates),
            keyEquivalent: ""
        )
        updatesItem.target = self
        appMenu.addItem(updatesItem)
        let preferencesItem = NSMenuItem(
            title: "Preferences…",
            action: #selector(showPreferencesWindow),
            keyEquivalent: ","
        )
        preferencesItem.target = self
        appMenu.addItem(preferencesItem)
        appMenu.addItem(.separator())

        let copiedTextItem = NSMenuItem(
            title: "Ask Caelvyr About Copied Text…",
            action: #selector(askAboutCopiedText),
            keyEquivalent: ""
        )
        copiedTextItem.target = self
        appMenu.addItem(copiedTextItem)
        let askScreen = NSMenuItem(title: "Ask Screen…", action: #selector(askAboutScreen), keyEquivalent: "")
        askScreen.target = self
        appMenu.addItem(askScreen)
        let voice = NSMenuItem(title: "Voice Commands…", action: #selector(voiceCommands), keyEquivalent: "")
        voice.target = self
        appMenu.addItem(voice)
        let clipboard = NSMenuItem(title: "Smart Clipboard…", action: #selector(smartClipboard), keyEquivalent: "")
        clipboard.target = self
        appMenu.addItem(clipboard)
        appMenu.addItem(.separator())

        let hideItem = NSMenuItem(
            title: "Hide Caelvyr",
            action: #selector(NSApplication.hide(_:)),
            keyEquivalent: "h"
        )
        hideItem.target = NSApp
        appMenu.addItem(hideItem)

        let quitItem = NSMenuItem(
            title: "Quit Caelvyr",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        quitItem.target = NSApp
        appMenu.addItem(quitItem)

        appMenuItem.title = "Caelvyr"
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"))
        editMenu.addItem(NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "Z"))
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "Cut", action: Selector(("cut:")), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "Copy", action: Selector(("copy:")), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "Paste", action: Selector(("paste:")), keyEquivalent: "v"))
        editMenu.addItem(NSMenuItem(title: "Select All", action: Selector(("selectAll:")), keyEquivalent: "a"))
        editMenuItem.title = "Edit"
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        let windowMenu = NSMenu(title: "Window")
        let showWindowItem = NSMenuItem(
            title: "Open Caelvyr Window",
            action: #selector(showWindowFromMenu),
            keyEquivalent: ""
        )
        showWindowItem.target = self
        windowMenu.addItem(showWindowItem)
        let showItem = NSMenuItem(title: "Open Caelvyr Drawer", action: #selector(showPanelFromMenu), keyEquivalent: "")
        showItem.target = self
        windowMenu.addItem(showItem)
        let showLauncherItem = NSMenuItem(
            title: "Show Caelvyr Drawer Handle",
            action: #selector(showEdgeLauncherFromMenu),
            keyEquivalent: ""
        )
        showLauncherItem.target = self
        windowMenu.addItem(showLauncherItem)
        let hideLauncherItem = NSMenuItem(
            title: "Hide Caelvyr Drawer Handle",
            action: #selector(hideEdgeLauncherFromMenu),
            keyEquivalent: ""
        )
        hideLauncherItem.target = self
        windowMenu.addItem(hideLauncherItem)

        let windowMenuItem = NSMenuItem()
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)
        NSApp.windowsMenu = windowMenu
        NSApp.mainMenu = mainMenu

        let helpMenuItem = NSMenuItem()
        let helpMenu = NSMenu(title: "Help")
        let guideItem = NSMenuItem(
            title: "Caelvyr Quick Start Guide",
            action: #selector(showQuickStartGuide),
            keyEquivalent: ""
        )
        guideItem.target = self
        helpMenu.addItem(guideItem)
        helpMenuItem.title = "Help"
        helpMenuItem.submenu = helpMenu
        mainMenu.addItem(helpMenuItem)
        NSApp.helpMenu = helpMenu
    }

    @objc private func showPanelFromMenu() { showPanel() }
    @objc private func showWindowFromMenu() { showWindowPresentation() }

    private func showWindowPresentation() {
        guard !isPanelAnimating else { return }
        if standardWindow == nil {
            createStandardWindow()
        }
        edgeHandleViewState.isDrawerOpen = false
        panel.orderOut(nil)
        NSApp.activate(ignoringOtherApps: true)
        standardWindow?.makeKeyAndOrderFront(nil)
    }

    private func hideWindowPresentation(completion: (() -> Void)? = nil) {
        guard let window = standardWindow else {
            completion?()
            return
        }
        if window.styleMask.contains(.fullScreen) {
            window.toggleFullScreen(nil)
            Task { @MainActor [weak self, weak window] in
                try? await Task.sleep(nanoseconds: 450_000_000)
                guard let self, let window else { return }
                window.orderOut(nil)
                completion?()
            }
        } else {
            window.orderOut(nil)
            completion?()
        }
    }

    @objc private func showEdgeLauncherFromMenu() {
        guard let screen = primaryScreen() ?? screenUnderPointer() else { return }
        setEdgeLauncherHidden(false)
        edgeHandleViewState.isDrawerOpen = false
        panel.level = .floating
        positionDrawer(on: screen, open: false)
        panel.orderFrontRegardless()
    }

    @objc private func hideEdgeLauncherFromMenu() {
        setEdgeLauncherHidden(true)
        edgeHandleViewState.isDrawerOpen = false
        panel.orderOut(nil)
    }

    private func setEdgeLauncherHidden(_ hidden: Bool) {
        isEdgeLauncherHidden = hidden
        UserDefaults.standard.set(hidden, forKey: edgeHandleHiddenKey)
    }

    @objc private func checkForUpdates() {
        guard !updateStatus.isChecking else { return }
        guard updaterController.updater.canCheckForUpdates else {
            if !updateStatus.hasAvailableUpdate {
                updateStatus.finish("Updates are busy. Try again in a moment.")
            }
            return
        }
        updateStatus.beginCheck()
        updaterController.checkForUpdates(nil)
    }

    @objc private func showPreferencesWindow() {
        if let preferencesWindow {
            NSApp.activate(ignoringOtherApps: true)
            preferencesWindow.makeKeyAndOrderFront(nil)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 430, height: 560),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Caelvyr Preferences"
        window.isReleasedWhenClosed = false
        window.backgroundColor = .white
        window.contentView = NSHostingView(rootView: UpdaterPreferencesView(
            panelState: panelState,
            quickActions: quickActions,
            updateSettings: UpdaterPreferencesState(updater: updaterController.updater),
            aiProviderSettings: AIProviderPreferencesState(onSettingsSaved: { [weak self] in
                self?.chatModel.providerSettingsDidChange()
            }),
            onCheckForUpdates: { [weak self] in self?.checkForUpdates() }
        ))
        window.center()
        preferencesWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        updateStatus.foundUpdate(
            version: item.displayVersionString,
            description: item.itemDescription,
            format: item.itemDescriptionFormat
        )
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: Error) {
        let nsError = error as NSError
        let userInfo = nsError.userInfo
        let userInitiated = userInfo[SPUNoUpdateFoundUserInitiatedKey] as? Bool == true
        guard userInitiated || updateStatus.isChecking else { return }

        let reason = (userInfo[SPUNoUpdateFoundReasonKey] as? NSNumber)?.intValue
        let latestVersionReasons = [
            Int(SPUNoUpdateFoundReason.onLatestVersion.rawValue),
            Int(SPUNoUpdateFoundReason.onNewerThanLatestVersion.rawValue)
        ]
        if let reason, latestVersionReasons.contains(reason) {
            updateStatus.finishUpToDate()
        } else {
            updateStatus.finish("Couldn’t check for updates. Try again shortly.", isError: true)
        }
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater) {
        guard updateStatus.isChecking else { return }
        updateStatus.finishUpToDate()
    }

    func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: Error?) {
        guard updateCheck == .updates || updateStatus.isChecking else { return }
        if let error {
            let failure = error as NSError
            if failure.domain == SUSparkleErrorDomain, failure.code == SUError.noUpdateError.rawValue {
                if updateStatus.isChecking { updaterDidNotFindUpdate(updater, error: error) }
                return
            }
            updateStatus.finishFailure(failure)
        } else if updateStatus.isChecking {
            updateStatus.dismiss()
        }
    }

    private func createMenuBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.isVisible = true
        if let button = statusItem.button {
            button.image = makeMenuBarAvatarImage() ?? NSImage(systemSymbolName: "sparkles", accessibilityDescription: "Caelvyr")
            button.title = ""
            button.imagePosition = .imageOnly
            button.setAccessibilityLabel("Open Caelvyr")
            button.toolTip = "Open Caelvyr \(CaelvyrBrand.byline) · ⌘⇧Space"
            button.target = self
            button.action = #selector(menuBarButtonPressed)
        }
    }

    private func makeMenuBarAvatarImage() -> NSImage? {
        // Let macOS tint the white mark for light, dark and highlighted menu bars.
        let mark = CaelvyrMark(size: 21, monochrome: true).frame(width: 18, height: 18)
        let renderer = ImageRenderer(content: mark)
        renderer.scale = 2
        guard let image = renderer.nsImage else { return nil }
        image.size = NSSize(width: 18, height: 18)
        image.isTemplate = true
        return image
    }

    private func configureOrbit() {
        let center = OrbitCenter.shared
        center.status = { [weak self] count, waiting in
            guard let button = self?.statusItem.button else { return }
            button.imagePosition = count == 0 ? .imageOnly : .imageLeading
            button.title = count == 0 ? "" : (waiting > 0 ? " ! \(waiting)" : " \(count)")
            button.toolTip = "Caelvyr · \(count) active · \(waiting) awaiting approval · Option-click for tasks"
        }
        center.checkSwitch = { [weak self] in
            guard let self else { return "Try again when the app is ready." }
            if self.activeModel?.isSending == true || self.activeModel?.input.isEmpty == false ||
               self.activeModel?.hasWorkspaceDraft?() == true || DocumentLibraryStore.shared.isSearching ||
               self.panelState.pendingBrowserRequest != nil || self.panelState.pendingSelectedText != nil {
                return "Finish the current chat and clear its draft and attachments first."
            }
            if RoutineSession.shared.isOpen || self.voicePanel != nil || self.selectionAnswerPanel?.isVisible == true ||
               self.panel.attachedSheet != nil || self.standardWindow?.attachedSheet != nil {
                return "Close open sheets, routines, voice or selection windows before switching."
            }
            return nil
        }
        center.didSwitch = { [weak self] space in
            guard let self else { return }
            self.activeModel?.resetAgentPermissions()
            self.activeModel = nil
            self.preparedHistory = nil
            self.chatLoaded = false
            RoutineLibrary.shared.selectSpace(space.scope)
            DocumentLibraryStore.shared.selectSpace(space.scope)
            self.installDrawer()
            if let window = self.standardWindow {
                window.contentView = NSHostingView(rootView: self.makeAssistantView(isWindowPresentation: true))
            }
        }
        // A due schedule must not delay the first draw of the menu or handle.
        DispatchQueue.main.async { center.start() }
    }

    @objc private func menuBarButtonPressed() {
        if NSApp.currentEvent?.modifierFlags.contains(.option) == true || !OrbitCenter.shared.approvals.isEmpty {
            OrbitCenter.shared.open(.tasks)
            return
        }
        togglePanel()
    }

    private func setDrawerOpen(_ open: Bool, animated: Bool) {
        guard !isPanelAnimating, let screen = screenContainingPanel() ?? screenUnderPointer() ?? primaryScreen() else { return }
        setEdgeLauncherHidden(false)
        edgeHandleScreen = screen
        if open {
            edgeHandleViewState.isDrawerOpen = true
            panel.level = .floating
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
        }
        let target = drawerOrigin(on: screen, open: open, y: panel.frame.origin.y)
        guard animated, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            edgeHandleViewState.isDrawerOpen = open
            panel.level = .floating
            panel.setFrameOrigin(target)
            panel.orderFrontRegardless()
            return
        }

        isPanelAnimating = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = open ? 0.23 : 0.19
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.18, 0.88, 0.22, 1.0)
            panel.animator().setFrameOrigin(target)
        } completionHandler: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.panel.level = .floating
                if self.isEdgeLauncherHidden {
                    self.edgeHandleViewState.isDrawerOpen = false
                    self.panel.orderOut(nil)
                } else {
                    self.edgeHandleViewState.isDrawerOpen = open
                    self.panel.orderFrontRegardless()
                    if open {
                        NSApp.activate(ignoringOtherApps: true)
                        self.panel.makeKeyAndOrderFront(nil)
                    }
                }
                self.isPanelAnimating = false
            }
        }
    }

    private func updateDrawerDrag(began: Bool) {
        guard !isPanelAnimating else { return }
        if began {
            guard let screen = screenContainingPanel() ?? edgeHandleScreen ?? screenUnderPointer() else { return }
            edgeHandleScreen = screen
            drawerDragActive = true
            drawerDragStartOrigin = panel.frame.origin
            drawerDragStartPointer = NSEvent.mouseLocation
            if !edgeHandleViewState.isDrawerOpen {
                edgeHandleViewState.isDrawerOpen = true
                panel.level = .floating
            }
        }
        guard drawerDragActive, let screen = edgeHandleScreen else { return }
        let visible = screen.visibleFrame
        let closedX = visible.maxX - drawerGripWidth
        let openX = visible.maxX - drawerWidth
        let pointer = NSEvent.mouseLocation
        let deltaX = pointer.x - drawerDragStartPointer.x
        let deltaY = pointer.y - drawerDragStartPointer.y
        let x = min(max(drawerDragStartOrigin.x + deltaX, openX), closedX)
        let minimumY = visible.minY + 12
        let maximumY = max(minimumY, visible.maxY - drawerHeight - 12)
        let y = min(max(drawerDragStartOrigin.y + deltaY, minimumY), maximumY)
        let origin = NSPoint(x: x.rounded(), y: y.rounded())
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
    }

    private func finishDrawerDrag() {
        guard drawerDragActive, let screen = edgeHandleScreen else { return }
        drawerDragActive = false
        let visible = screen.visibleFrame
        saveVerticalPosition(panel.frame.minY, for: screen, visibleFrame: visible)
        let exposed = visible.maxX - panel.frame.minX - drawerGripWidth
        setDrawerOpen(Self.snapOpen(exposed: exposed, travel: drawerWidth - drawerGripWidth), animated: true)
    }

    static func snapOpen(exposed: CGFloat, travel: CGFloat) -> Bool {
        exposed >= travel / 2
    }

    private func createPanel() {
        let rect = NSRect(x: 0, y: 0, width: drawerWidth, height: drawerHeight)
        panel = FloatingPanel(
            contentRect: rect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        panel.title = "Caelvyr"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isFloatingPanel = true
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isMovableByWindowBackground = false
        panel.setFrameAutosaveName("NOVACopilotDrawerPanel")
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.onEscape = { [weak self] in self?.hidePanel() }
        installDrawer()
        panel.setFrameOrigin(NSPoint(x: 0, y: 0))
    }

    private func installDrawer() {
        panel.contentView = NSHostingView(rootView: DrawerPanelContent(
            state: edgeHandleViewState,
            assistant: { [weak self] in self?.makeAssistantView(isWindowPresentation: false) },
            onToggle: { [weak self] in self?.togglePanel() },
            onDragChanged: { [weak self] began in self?.updateDrawerDrag(began: began) },
            onDragEnded: { [weak self] in self?.finishDrawerDrag() }
        ))
    }

    private func createStandardWindow() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1_140, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Caelvyr"
        window.titleVisibility = .visible
        window.isReleasedWhenClosed = false
        window.backgroundColor = .white
        window.contentMinSize = NSSize(width: 930, height: 600)
        window.collectionBehavior = [.fullScreenPrimary]
        window.setFrameAutosaveName("CaelvyrMainWindow")
        window.contentView = NSHostingView(rootView: makeAssistantView(isWindowPresentation: true))
        window.center()
        standardWindow = window
    }

    private func makeAssistantView(isWindowPresentation: Bool) -> AssistantView {
        AssistantView(
            model: chatModel,
            panelState: panelState,
            onHide: { [weak self] in
                guard let self else { return }
                if isWindowPresentation {
                    self.hideWindowPresentation()
                } else {
                    self.hidePanel()
                }
            },
            onTogglePresentation: { [weak self] in
                guard let self else { return }
                if isWindowPresentation {
                    self.showPanel()
                } else {
                    self.showWindowPresentation()
                }
            },
            isWindowPresentation: isWindowPresentation,
            onQuit: { NSApp.terminate(nil) },
            onCheckForUpdates: { [weak self] in self?.checkForUpdates() },
            onShowPreferences: { [weak self] in self?.showPreferencesWindow() },
            onStudy: { [weak self] in self?.studyWindow.open() },
            onAskAboutText: { [weak self] text in self?.showQuickActions(text) },
            onShowGuide: { [weak self] in self?.showQuickStartGuide() },
            onVoiceCommands: { [weak self] in self?.voiceCommands() },
            onAskScreen: { [weak self] in self?.askAboutScreen() },
            onWrite: { [weak self] in self?.showQuickReply("") },
            updateStatus: updateStatus
        )
    }

    private func positionDrawer(on screen: NSScreen?, open: Bool) {
        guard let screen else { return }
        edgeHandleScreen = screen
        panel.setFrameOrigin(drawerOrigin(on: screen, open: open, y: nil))
    }

    private func drawerOrigin(on screen: NSScreen, open: Bool, y requestedY: CGFloat?) -> NSPoint {
        let visible = screen.visibleFrame
        let minimumY = visible.minY + 12
        let maximumY = max(minimumY, visible.maxY - drawerHeight - 12)
        let normalized = normalizedVerticalPosition(on: screen)
        let y = min(max(requestedY ?? (minimumY + (maximumY - minimumY) * normalized), minimumY), maximumY)
        let x = open ? visible.maxX - drawerWidth : visible.maxX - drawerGripWidth
        return NSPoint(x: x, y: y)
    }

    private func normalizedVerticalPosition(on screen: NSScreen) -> Double {
        let defaults = UserDefaults.standard
        guard let positionKey = verticalPositionKey(for: screen) else {
            return min(max(defaults.object(forKey: edgeHandlePositionKey) as? Double ?? 0.5, 0), 1)
        }

        if let savedPosition = defaults.object(forKey: positionKey) as? Double {
            return min(max(savedPosition, 0), 1)
        }

        // Move the former one-position setting to the first display only. New displays
        // start centered, then remember their own position after the next drag.
        if !defaults.bool(forKey: edgeHandlePositionMigrationKey) {
            let legacyPosition = defaults.object(forKey: edgeHandlePositionKey) as? Double
            if let legacyPosition {
                defaults.set(legacyPosition, forKey: positionKey)
            }
            defaults.set(true, forKey: edgeHandlePositionMigrationKey)
            if let legacyPosition {
                return min(max(legacyPosition, 0), 1)
            }
        }

        return 0.5
    }

    private func saveVerticalPosition(_ y: CGFloat, for screen: NSScreen, visibleFrame: NSRect) {
        let minimumY = visibleFrame.minY + 12
        let maximumY = max(minimumY, visibleFrame.maxY - drawerHeight - 12)
        let normalized = Double((y - minimumY) / max(1, maximumY - minimumY))
        UserDefaults.standard.set(normalized, forKey: verticalPositionKey(for: screen) ?? edgeHandlePositionKey)
    }

    private func verticalPositionKey(for screen: NSScreen) -> String? {
        guard let displayNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        return "\(edgeHandlePositionKey).display.\(displayNumber.stringValue)"
    }

    private func primaryScreen() -> NSScreen? {
        NSScreen.main ?? NSScreen.screens.first
    }

    private func screenUnderPointer() -> NSScreen? {
        let pointer = NSEvent.mouseLocation
        return NSScreen.screens.first(where: { $0.frame.contains(pointer) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
    }

    private func screenContainingPanel() -> NSScreen? {
        let gripCenter = NSPoint(x: panel.frame.minX + drawerGripWidth / 2, y: panel.frame.midY)
        return NSScreen.screens.first(where: { $0.frame.contains(gripCenter) })
    }

    private func registerGlobalHotKey() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            novaCopilotHotKeyHandler,
            1,
            &type,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerReference
        )
        guard installStatus == noErr else { return }
        let hotKeyID = EventHotKeyID(signature: OSType(0x4E4F5641), id: 1)
        // Default shortcut: Command + Shift + Space.
        RegisterEventHotKey(
            UInt32(kVK_Space),
            UInt32(cmdKey | shiftKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyReference
        )
        let status = RegisterEventHotKey(UInt32(kVK_Space), UInt32(controlKey | shiftKey),
                                         EventHotKeyID(signature: hotKeyID.signature, id: 2),
                                         GetApplicationEventTarget(), 0, &quickKeyReference)
        if status == noErr { statusItem.button?.toolTip = "Open Caelvyr · ⌘⇧Space    Quick Actions · ⌃⇧Space" }
        let screenStatus = RegisterEventHotKey(UInt32(kVK_ANSI_S), UInt32(controlKey | shiftKey),
                                               EventHotKeyID(signature: hotKeyID.signature, id: 3),
                                               GetApplicationEventTarget(), 0, &screenKeyReference)
        if screenStatus == noErr, let button = statusItem.button {
            button.toolTip = (button.toolTip ?? "Caelvyr") + "    Ask Screen · ⌃⇧S"
        }
        let voiceStatus = RegisterEventHotKey(UInt32(kVK_ANSI_M), UInt32(controlKey | shiftKey),
                                              EventHotKeyID(signature: hotKeyID.signature, id: 4),
                                              GetApplicationEventTarget(), 0, &voiceKeyReference)
        if voiceStatus == noErr, let button = statusItem.button {
            button.toolTip = (button.toolTip ?? "Caelvyr") + "    Voice Commands · ⌃⇧M"
        }
    }
}

@MainActor
private final class UpdaterPreferencesState: ObservableObject {
    @Published var automaticChecks: Bool {
        didSet { updater.automaticallyChecksForUpdates = automaticChecks }
    }
    @Published var checkInterval: TimeInterval {
        didSet { updater.updateCheckInterval = checkInterval }
    }

    private let updater: SPUUpdater

    init(updater: SPUUpdater) {
        self.updater = updater
        automaticChecks = updater.automaticallyChecksForUpdates
        checkInterval = updater.updateCheckInterval
    }
}

@MainActor
private final class AIProviderPreferencesState: ObservableObject {
    @Published var provider: AIProvider
    @Published var baseURL: String
    @Published var rapidModelOverride: String
    @Published var precisionModelOverride: String
    @Published var agentModelOverride: String
    @Published var apiKeyDraft = ""
    @Published var hasSavedAPIKey: Bool
    @Published var statusMessage: String?
    @Published var isTestingConnection = false
    @Published var ollamaModels: [String] = []
    @Published var isLoadingOllamaModels = false
    @Published var ollamaModelStatus: String?

    private let accountStore = NovaAccountStore.shared
    private let onSettingsSaved: () -> Void
    private var ollamaDiscoveryTask: Task<Void, Never>?

    init(onSettingsSaved: @escaping () -> Void) {
        self.onSettingsSaved = onSettingsSaved
        let configuration = NovaAccountStore.shared.aiProviderConfiguration
        provider = configuration.provider
        baseURL = configuration.baseURL
        rapidModelOverride = configuration.modelOverride(for: .fast)
        precisionModelOverride = configuration.modelOverride(for: .thinker)
        agentModelOverride = configuration.modelOverride(for: .csAgent)
        hasSavedAPIKey = NovaAccountStore.shared.savedProviderAPIKeyExists(for: configuration.provider)
    }

    func selectProvider(_ value: AIProvider) {
        guard provider != value else { return }
        ollamaDiscoveryTask?.cancel()
        isLoadingOllamaModels = false
        provider = value
        baseURL = value.defaultBaseURL
        apiKeyDraft = ""
        hasSavedAPIKey = accountStore.savedProviderAPIKeyExists(for: value)
        statusMessage = nil
        ollamaModelStatus = nil
        if value == .ollama { refreshOllamaModels() }
    }

    func refreshOllamaModels() {
        guard provider == .ollama, !isLoadingOllamaModels else { return }
        let configuration = AIProviderConfiguration(provider: .ollama, baseURL: baseURL, modelOverride: rapidModelOverride)
        isLoadingOllamaModels = true
        ollamaModelStatus = "Looking for models on the configured Ollama server…"
        ollamaDiscoveryTask = Task { [weak self] in
            guard let self else { return }
            do {
                let models = try await NovaAPIClient.shared.fetchOllamaModels(configuration: configuration)
                guard !Task.isCancelled else { return }
                guard self.provider == .ollama, self.baseURL == configuration.baseURL else {
                    self.isLoadingOllamaModels = false
                    self.ollamaDiscoveryTask = nil
                    self.ollamaModelStatus = "Provider URL changed. Refresh to load its models."
                    return
                }
                self.ollamaModels = models
                if models.count == 1 {
                    if self.rapidModelOverride.isEmpty { self.rapidModelOverride = models[0] }
                    if self.precisionModelOverride.isEmpty { self.precisionModelOverride = models[0] }
                    if self.agentModelOverride.isEmpty { self.agentModelOverride = models[0] }
                }
                self.ollamaModelStatus = models.isEmpty
                    ? "No models found. Install one with Ollama, then refresh."
                    : "Found \(models.count) installed Ollama model\(models.count == 1 ? "" : "s")."
            } catch {
                guard !Task.isCancelled else { return }
                guard self.provider == .ollama, self.baseURL == configuration.baseURL else {
                    self.isLoadingOllamaModels = false
                    self.ollamaDiscoveryTask = nil
                    return
                }
                self.ollamaModelStatus = error.localizedDescription
            }
            self.isLoadingOllamaModels = false
            self.ollamaDiscoveryTask = nil
        }
    }

    func save(removeSavedAPIKey: Bool = false) throws {
        try accountStore.saveAIProviderSettings(
            provider: provider,
            baseURL: baseURL,
            modelOverride: rapidModelOverride,
            modeModelOverrides: [
                "rapid": rapidModelOverride,
                "precision": precisionModelOverride,
                "agent": agentModelOverride
            ],
            apiKey: apiKeyDraft,
            removeSavedAPIKey: removeSavedAPIKey
        )
        apiKeyDraft = ""
        hasSavedAPIKey = removeSavedAPIKey ? false : (hasSavedAPIKey || accountStore.savedProviderAPIKeyExists(for: provider))
        onSettingsSaved()
    }

    func testConnection() async {
        isTestingConnection = true
        defer { isTestingConnection = false }
        do {
            try save()
            if provider == .caelvyrCloud {
                let health = try await NovaAPIClient.shared.healthCheck()
                guard health.ok == true, health.keyConfigured == true else {
                    throw NovaAPIError.providerConfiguration("Caelvyr Cloud is reachable, but its model service is not ready.")
                }
                statusMessage = "Connected to Caelvyr Cloud."
            } else {
                statusMessage = try await NovaAPIClient.shared.testDirectProviderConnection()
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func forgetSavedAPIKey() {
        do {
            try save(removeSavedAPIKey: true)
            statusMessage = "Saved API key removed from Keychain."
        } catch {
            statusMessage = error.localizedDescription
        }
    }
}

private struct UpdaterPreferencesView: View {
    @ObservedObject var panelState: PanelState
    @ObservedObject var quickActions: QuickActionStore
    @ObservedObject var updateSettings: UpdaterPreferencesState
    @ObservedObject var aiProviderSettings: AIProviderPreferencesState
    let onCheckForUpdates: () -> Void

    var body: some View {
        Form {
            Section(header: Label("General", systemImage: "gearshape").foregroundStyle(CaelvyrTheme.deepViolet)) {
                Toggle("Launch Caelvyr at login", isOn: Binding(
                    get: { panelState.launchAtLogin },
                    set: { panelState.setLaunchAtLogin($0) }
                ))
                PerformanceDetails(stats: .shared)
                PerkSettingsRow()
                if let error = panelState.launchLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            Section(header: Label("Quick Actions", systemImage: "bolt.fill").foregroundStyle(CaelvyrTheme.deepViolet)) {
                HStack {
                    Text("Prompts, favorites and shortcuts").font(.callout)
                    Spacer()
                    Button("Customize…") { quickActions.showEditor = true }
                        .buttonStyle(LavenderButtonStyle())
                }
                if !quickActions.unavailable.isEmpty {
                    Text("A shortcut is in use. Choose another in Customize.")
                        .font(.caption).foregroundStyle(.orange)
                }
            }

            Section(header: Label("Updates", systemImage: "arrow.down.circle").foregroundStyle(CaelvyrTheme.deepViolet)) {
                Toggle("Check for updates automatically", isOn: $updateSettings.automaticChecks)
                Picker("Check frequency", selection: $updateSettings.checkInterval) {
                    Text("Daily").tag(TimeInterval(86_400))
                    Text("Weekly").tag(TimeInterval(604_800))
                }
                .disabled(!updateSettings.automaticChecks)
                HStack {
                    Text("You approve each update before it installs.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    Button("Check Now", action: onCheckForUpdates)
                        .buttonStyle(LavenderButtonStyle())
                }
            }

            Section(header: Label("AI Provider", systemImage: "sparkles").foregroundStyle(CaelvyrTheme.deepViolet)) {
                Picker("Provider", selection: Binding(
                    get: { aiProviderSettings.provider },
                    set: { aiProviderSettings.selectProvider($0) }
                )) {
                    ForEach(AIProvider.allCases) { provider in
                        Text(provider.title).tag(provider)
                    }
                }

                if aiProviderSettings.provider == .caelvyrCloud {
                    Text("Uses Caelvyr Cloud, your account, and its usage limits.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    TextField("Base URL", text: $aiProviderSettings.baseURL)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                    if aiProviderSettings.provider == .ollama {
                        VStack(alignment: .leading, spacing: 7) {
                            ollamaModelPicker("Rapid", selection: $aiProviderSettings.rapidModelOverride)
                            ollamaModelPicker("Precision", selection: $aiProviderSettings.precisionModelOverride)
                            ollamaModelPicker("Agent", selection: $aiProviderSettings.agentModelOverride)
                        }
                        HStack(spacing: 8) {
                            Spacer(minLength: 0)
                            Button {
                                aiProviderSettings.refreshOllamaModels()
                            } label: {
                                if aiProviderSettings.isLoadingOllamaModels {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                }
                            }
                            .help("Refresh installed Ollama models")
                            .disabled(aiProviderSettings.isLoadingOllamaModels)
                        }
                        if let message = aiProviderSettings.ollamaModelStatus {
                            Text(message)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                        Text("The base URL determines where requests go. Use localhost for Ollama on this Mac.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else {
                        LabeledContent("Rapid") {
                            TextField("Model ID", text: $aiProviderSettings.rapidModelOverride)
                                .textFieldStyle(.roundedBorder).autocorrectionDisabled()
                        }
                        LabeledContent("Precision") {
                            TextField("Model ID", text: $aiProviderSettings.precisionModelOverride)
                                .textFieldStyle(.roundedBorder).autocorrectionDisabled()
                        }
                        LabeledContent("Agent") {
                            TextField("Model ID", text: $aiProviderSettings.agentModelOverride)
                                .textFieldStyle(.roundedBorder).autocorrectionDisabled()
                        }
                    }
                    Text("Choose a model for each mode. Leave Precision or Agent blank to reuse the Rapid model.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    SecureField("API key (optional for Ollama)", text: $aiProviderSettings.apiKeyDraft)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.password)
                    if aiProviderSettings.hasSavedAPIKey {
                        Text("An API key is saved in Keychain. Leave this blank to keep it.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Text("Direct requests go to this endpoint using the selected mode’s model. Caelvyr Cloud quotas and refill credits do not apply; hosted providers may bill your account. Choose computer access under Caelvyr Agent. Terminal and dedicated browser tools require approval every time. Unrestricted can use all supported running apps and send search queries to Vaeltrio Search, even with a local model.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button("Save Provider") {
                            do {
                                try aiProviderSettings.save()
                                aiProviderSettings.statusMessage = "Provider settings saved."
                            } catch {
                                aiProviderSettings.statusMessage = error.localizedDescription
                            }
                        }
                        if aiProviderSettings.hasSavedAPIKey {
                            Button("Forget Key", role: .destructive) { aiProviderSettings.forgetSavedAPIKey() }
                        }
                    }
                }

                HStack(spacing: 10) {
                    if aiProviderSettings.isTestingConnection { ProgressView().controlSize(.small) }
                    if let message = aiProviderSettings.statusMessage {
                        Text(message).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    Button("Test Connection") { Task { await aiProviderSettings.testConnection() } }
                        .buttonStyle(LavenderButtonStyle())
                        .disabled(aiProviderSettings.isTestingConnection)
                }
            }

            Section(header: Label("Keyboard", systemImage: "keyboard").foregroundStyle(CaelvyrTheme.deepViolet)) {
                LabeledContent("Open or hide Caelvyr", value: "⌘⇧Space")
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .caelvyrPanel()
        .padding(.top, 8)
        .frame(width: 430, height: 560)
        .sheet(isPresented: $quickActions.showEditor) {
            QuickActionEditor(store: quickActions, provider: NovaAccountStore.shared.aiProviderConfiguration)
        }
        .onAppear {
            if aiProviderSettings.provider == .ollama {
                aiProviderSettings.refreshOllamaModels()
            }
        }
    }

    @ViewBuilder
    private func ollamaModelPicker(_ title: String, selection: Binding<String>) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .frame(width: 68, alignment: .leading)
            if aiProviderSettings.ollamaModels.isEmpty {
                TextField("Model ID", text: selection)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
            } else {
                Picker(title, selection: selection) {
                    Text("Choose a model").tag("")
                    let current = selection.wrappedValue
                    if !current.isEmpty, !aiProviderSettings.ollamaModels.contains(current) {
                        Text("\(current) · not detected").tag(current)
                    }
                    ForEach(aiProviderSettings.ollamaModels, id: \.self) { model in
                        Text(model).tag(model)
                    }
                }
                .labelsHidden()
            }
        }
    }
}
