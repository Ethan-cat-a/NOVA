import AppKit
import Carbon
import QuartzCore
import Sparkle
import SwiftUI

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
    guard result == noErr, pressedID.signature == OSType(0x4E4F5641), pressedID.id == 1 else { return noErr }
    let delegate = Unmanaged<AppDelegate>.fromOpaque(userData).takeUnretainedValue()
    DispatchQueue.main.async {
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
private final class SelectionBubblePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

struct NovaAvatarView: View {
    let size: CGFloat
    var isActive = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBreathing = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.08, green: 0.27, blue: 0.58),
                            Color(red: 0.015, green: 0.045, blue: 0.14)
                        ],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: size * 0.95
                    )
                )

            Image("MenuBarIcon")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .padding(size * 0.16)
                .shadow(color: Color.cyan.opacity(0.72), radius: size * 0.12)

            HStack(spacing: size * 0.11) {
                avatarEye
                avatarEye
            }
            .offset(y: size * 0.16)

            Circle()
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.72), Color.cyan.opacity(0.24), Color.white.opacity(0.5)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(0.8, size * 0.035)
                )

            Circle()
                .fill(Color.white.opacity(0.88))
                .frame(width: size * 0.075, height: size * 0.075)
                .shadow(color: Color.cyan.opacity(0.9), radius: size * 0.09)
                .offset(x: size * 0.27, y: -size * 0.25)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: max(0.6, size * 0.025)))
        .shadow(
            color: Color.cyan.opacity(isActive && isBreathing ? 0.48 : 0.16),
            radius: isActive && isBreathing ? size * 0.34 : size * 0.14
        )
        .scaleEffect(isActive && isBreathing ? 1.045 : 1)
        .onAppear { updateBreathing(isActive) }
        .onChange(of: isActive) { updateBreathing($0) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Caelvyr avatar")
    }

    private var avatarEye: some View {
        Capsule()
            .fill(Color.white)
            .frame(width: max(2, size * 0.1), height: max(3.5, size * 0.18))
            .overlay(Capsule().stroke(Color.blue.opacity(0.65), lineWidth: max(0.45, size * 0.018)))
            .shadow(color: Color.cyan.opacity(0.85), radius: max(0.8, size * 0.04))
    }

    private func updateBreathing(_ active: Bool) {
        guard active, !reduceMotion else {
            withAnimation(.easeOut(duration: 0.18)) { isBreathing = false }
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

    var body: some View {
        ZStack(alignment: .trailing) {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(Capsule().fill(Color.black.opacity(0.14)))
                .overlay(Capsule().fill(LinearGradient(
                    colors: [Color.cyan.opacity(0.2), Color.blue.opacity(0.18), Color.purple.opacity(0.13)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )))
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(LinearGradient(
                            colors: [Color.cyan, Color.blue.opacity(0.85)],
                            startPoint: .top,
                            endPoint: .bottom
                        ))
                        .frame(width: 1.8, height: 30)
                }
                .overlay(Capsule().stroke(LinearGradient(
                    colors: [Color.cyan.opacity(0.72), Color.blue.opacity(0.48), Color.white.opacity(0.34)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ), lineWidth: 0.9))
                .shadow(color: Color.black.opacity(0.14), radius: 5, x: -2, y: 0)
                .frame(width: 20, height: 92)

            VStack(spacing: 10) {
                Image(systemName: state.isDrawerOpen ? "chevron.right" : "chevron.left")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color.cyan.opacity(0.96))
                    .shadow(color: Color.blue.opacity(0.5), radius: 3)
                    .accessibilityHidden(true)

                VStack(spacing: 3) {
                    ForEach(0..<3) { _ in
                        Capsule()
                            .fill(Color.cyan.opacity(0.92))
                            .frame(width: 8, height: 1.7)
                    }
                }
                .accessibilityHidden(true)

                Circle()
                    .fill(Color.cyan)
                    .frame(width: 3.5, height: 3.5)
                    .shadow(color: Color.cyan.opacity(0.82), radius: 3)
            }
            .frame(width: 20, height: 92)
        }
        .frame(width: 28, height: 108, alignment: .trailing)
        .contentShape(Rectangle())
        .onTapGesture(perform: onToggle)
        .simultaneousGesture(
            DragGesture(minimumDistance: 5)
                .onChanged { _ in
                    let began = !state.isDragging
                    state.isDragging = true
                    onDragChanged(began)
                }
                .onEnded { _ in
                    onDragEnded()
                    state.isDragging = false
                }
        )
        .help(state.isDrawerOpen ? "Push right to tuck Caelvyr away" : "Pull left to open Caelvyr")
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
    let assistant: AssistantView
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
                if state.isDrawerOpen {
                    assistant
                        .clipShape(DrawerSurfaceShape())
                        .overlay(DrawerSurfaceShape().stroke(Color.white.opacity(0.42), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.14), radius: 12, x: -5, y: 0)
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
    private let chatModel = NovaChatModel()
    private let panelState = PanelState()
    private let updateStatus = UpdaterStatus()
    private var panel: FloatingPanel!
    private var statusItem: NSStatusItem!
    private var updaterController: SPUStandardUpdaterController!
    private var hotKeyReference: EventHotKeyRef?
    private var eventHandlerReference: EventHandlerRef?
    private var isPanelAnimating = false
    private var preferencesWindow: NSWindow?
    private var standardWindow: NSWindow?
    private var quickStartWindow: NSWindow?
    private var selectionAnswerPanel: NSPanel?
    private let selectionAnswerModel = SelectionAnswerModel()
    private let edgeHandleViewState = EdgeHandleViewState()
    private var edgeHandleScreen: NSScreen?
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
        NSApp.setActivationPolicy(.regular)
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: self,
            userDriverDelegate: nil
        )
        createPanel()
        chatModel.revealAgentApproval = { [weak self] in
            guard let self else { return }
            NSApp.activate(ignoringOtherApps: true)
            if let window = self.standardWindow, window.isVisible || window.isMiniaturized {
                window.deminiaturize(nil)
                window.makeKeyAndOrderFront(nil)
            } else {
                self.setDrawerOpen(true, animated: true)
            }
        }
        createApplicationMenu()
        createMenuBarItem()
        registerGlobalHotKey()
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
    }

    @objc private func restoreDrawer(_ notification: Notification?) {
        guard standardWindow?.isVisible != true,
              !isEdgeLauncherHidden,
              !edgeHandleViewState.isDragging,
              let screen = screenContainingPanel() ?? primaryScreen() else { return }
        positionDrawer(on: screen, open: edgeHandleViewState.isDrawerOpen)
        panel.orderFrontRegardless()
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
            alert.messageText = "Ask Caelvyr about this excerpt?"
            alert.informativeText = "Ask sends this text to your selected AI provider."
            let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 410, height: 180))
            scroll.hasVerticalScroller = true
            let preview = NSTextView(frame: scroll.contentView.bounds)
            preview.isEditable = false
            preview.isVerticallyResizable = true
            preview.textContainer?.widthTracksTextView = true
            preview.string = request.text
            scroll.documentView = preview
            alert.accessoryView = scroll
            alert.addButton(withTitle: "Ask")
            alert.addButton(withTitle: "Cancel")
            if alert.runModal() == .alertFirstButtonReturn { showSelectionAnswerBubble(for: request.text) }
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
            self.showSelectionAnswerBubble(for: selectedText)
        }
    }

    @objc private func askAboutCopiedText() {
        guard let copiedText = NSPasteboard.general.string(forType: .string)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !copiedText.isEmpty else {
            showQuickStartGuide()
            return
        }
        showSelectionAnswerBubble(for: copiedText)
    }

    private func showSelectionAnswerBubble(for selectedText: String) {
        let cleaned = selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        let width: CGFloat = 410
        let height: CGFloat = 376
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
            panel.title = "Caelvyr Answer"
            panel.isFloatingPanel = true
            panel.isReleasedWhenClosed = false
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.hidesOnDeactivate = false
            panel.becomesKeyOnlyIfNeeded = true
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            panel.contentView = NSHostingView(rootView: SelectionAnswerBubbleView(
                model: selectionAnswerModel,
                tailOnLeft: tailOnLeft,
                onDismiss: { [weak self] in self?.dismissSelectionAnswerBubble() },
                onCopy: { [weak self] in self?.copySelectionAnswer() }
            ))
            selectionAnswerPanel = panel
        }

        if let panel = selectionAnswerPanel {
            panel.setFrame(NSRect(origin: origin, size: NSSize(width: width, height: height)), display: true)
            if let hostingView = panel.contentView as? NSHostingView<SelectionAnswerBubbleView> {
                hostingView.rootView = SelectionAnswerBubbleView(
                    model: selectionAnswerModel,
                    tailOnLeft: tailOnLeft,
                    onDismiss: { [weak self] in self?.dismissSelectionAnswerBubble() },
                    onCopy: { [weak self] in self?.copySelectionAnswer() }
                )
            }
            selectionAnswerModel.ask(about: cleaned, mode: chatModel.currentMode)
            panel.orderFrontRegardless()
        }
    }

    private func dismissSelectionAnswerBubble() {
        selectionAnswerModel.cancel()
        selectionAnswerPanel?.orderOut(nil)
    }

    private func copySelectionAnswer() {
        guard !selectionAnswerModel.response.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(selectionAnswerModel.response, forType: .string)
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
        window.backgroundColor = .textBackgroundColor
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

    private func createApplicationMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "Caelvyr")

        let aboutItem = NSMenuItem(
            title: "About Caelvyr",
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        aboutItem.target = NSApp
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
        window.contentView = NSHostingView(rootView: UpdaterPreferencesView(
            panelState: panelState,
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
        guard updateStatus.isChecking else { return }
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
        guard userInitiated else { return }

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

    func updater(_ updater: SPUUpdater, didAbortWithError error: Error) {
        guard updateStatus.isChecking else { return }
        updateStatus.finish("Update check stopped. Try again.", isError: true)
    }

    private func createMenuBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.isVisible = true
        if let button = statusItem.button {
            let menuBarImage = makeMenuBarAvatarImage()
            button.image = menuBarImage
            button.title = "C"
            button.imagePosition = .imageLeading
            button.toolTip = "Open Caelvyr · ⌘⇧Space"
            button.target = self
            button.action = #selector(menuBarButtonPressed)
        }
    }

    private func makeMenuBarAvatarImage() -> NSImage? {
        guard let orbitalMark = NSImage(named: NSImage.Name("MenuBarIcon")) else { return nil }
        let imageSize = NSSize(width: 18, height: 18)
        let avatar = NSImage(size: imageSize, flipped: false) { bounds in
            orbitalMark.draw(
                in: bounds,
                from: .zero,
                operation: .sourceOver,
                fraction: 1,
                respectFlipped: false,
                hints: nil
            )

            let eyeSize = NSSize(width: 1.9, height: 2.8)
            let eyeSpacing: CGFloat = 2.3
            let eyeY = bounds.midY - 2.8
            let eyeOrigins = [
                bounds.midX - eyeSpacing / 2 - eyeSize.width,
                bounds.midX + eyeSpacing / 2
            ]
            for x in eyeOrigins {
                let eye = NSBezierPath(ovalIn: NSRect(origin: NSPoint(x: x, y: eyeY), size: eyeSize))
                NSColor.white.setFill()
                eye.fill()
                NSColor(calibratedRed: 0.02, green: 0.08, blue: 0.2, alpha: 0.78).setStroke()
                eye.lineWidth = 0.45
                eye.stroke()
            }
            return true
        }
        avatar.isTemplate = false
        return avatar
    }

    @objc private func menuBarButtonPressed() {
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
        guard animated else {
            edgeHandleViewState.isDrawerOpen = open
            panel.level = .floating
            panel.setFrameOrigin(target)
            panel.orderFrontRegardless()
            return
        }

        isPanelAnimating = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = open ? 0.32 : 0.25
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
        guard let screen = screenContainingPanel() ?? edgeHandleScreen ?? screenUnderPointer() else { return }
        if began {
            drawerDragStartOrigin = panel.frame.origin
            drawerDragStartPointer = NSEvent.mouseLocation
            if !edgeHandleViewState.isDrawerOpen {
                edgeHandleViewState.isDrawerOpen = true
                panel.level = .floating
            }
        }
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
        panel.setFrameOrigin(NSPoint(x: x, y: y))
        panel.orderFrontRegardless()
    }

    private func finishDrawerDrag() {
        guard let screen = screenContainingPanel() ?? edgeHandleScreen ?? screenUnderPointer() else { return }
        let visible = screen.visibleFrame
        let openX = visible.maxX - drawerWidth
        let closedX = visible.maxX - drawerGripWidth
        let midpointX = openX + (closedX - openX) / 2
        // At halfway, choose open so a partial pull does not make the drawer disappear.
        let shouldOpen = panel.frame.origin.x <= midpointX
        let minimumY = visible.minY + 12
        let maximumY = max(minimumY, visible.maxY - drawerHeight - 12)
        let y = min(max(panel.frame.origin.y, minimumY), maximumY)
        let range = max(1, maximumY - minimumY)
        saveVerticalPosition(y, for: screen, visibleFrame: visible)
        let target = drawerOrigin(on: screen, open: shouldOpen, y: y)
        isPanelAnimating = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.22
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.24, 1.0)
            panel.animator().setFrameOrigin(target)
        } completionHandler: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.panel.level = .floating
                if self.isEdgeLauncherHidden {
                    self.edgeHandleViewState.isDrawerOpen = false
                    self.panel.orderOut(nil)
                } else {
                    self.edgeHandleViewState.isDrawerOpen = shouldOpen
                    self.panel.orderFrontRegardless()
                    if shouldOpen {
                        NSApp.activate(ignoringOtherApps: true)
                        self.panel.makeKeyAndOrderFront(nil)
                    }
                }
                self.isPanelAnimating = false
            }
        }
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
        let assistant = makeAssistantView(isWindowPresentation: false)
        panel.contentView = NSHostingView(rootView: DrawerPanelContent(
            state: edgeHandleViewState,
            assistant: assistant,
            onToggle: { [weak self] in self?.togglePanel() },
            onDragChanged: { [weak self] began in self?.updateDrawerDrag(began: began) },
            onDragEnded: { [weak self] in self?.finishDrawerDrag() }
        ))
        panel.setFrameOrigin(NSPoint(x: 0, y: 0))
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
        window.backgroundColor = .textBackgroundColor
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
            onAskAboutText: { [weak self] text in self?.showSelectionAnswerBubble(for: text) },
            onShowGuide: { [weak self] in self?.showQuickStartGuide() },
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
        ollamaModelStatus = "Looking for models on this Mac…"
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
    @ObservedObject var updateSettings: UpdaterPreferencesState
    @ObservedObject var aiProviderSettings: AIProviderPreferencesState
    let onCheckForUpdates: () -> Void

    var body: some View {
        Form {
            Section("General") {
                Toggle("Launch Caelvyr at login", isOn: Binding(
                    get: { panelState.launchAtLogin },
                    set: { panelState.setLaunchAtLogin($0) }
                ))
                if let error = panelState.launchLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            Section("Updates") {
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
                        .controlSize(.small)
                }
            }

            Section("AI Provider") {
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
                        Text("Caelvyr reads installed models from Ollama running locally on this Mac.")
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
                    Text("Direct requests go to this endpoint using the selected mode’s model. Caelvyr Cloud quotas and refill credits do not apply; hosted providers may bill your account. Choose computer access under Caelvyr Agent. Terminal and dedicated browser tools require approval every time. Pointer access is opt-in for one selected app.")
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
                        .controlSize(.small)
                        .disabled(aiProviderSettings.isTestingConnection)
                }
            }

            Section("Keyboard") {
                LabeledContent("Open or hide Caelvyr", value: "⌘⇧Space")
            }
        }
        .formStyle(.grouped)
        .padding(.top, 8)
        .frame(width: 430, height: 560)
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
