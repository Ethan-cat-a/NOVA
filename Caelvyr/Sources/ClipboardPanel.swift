import SwiftUI
import Carbon

@MainActor
final class ClipboardSession: ObservableObject {
    static let shared = ClipboardSession()
    let library = ClipLibrary(board: .general, defaults: .standard, storage: .keychain)
    private var panel: SelectionBubblePanel?
    private var shortcut: EventHotKeyRef?
    private let preference = "caelvyr.smartPaste.shortcut"
    @Published private(set) var registered = false
    @Published private(set) var conflict = false

    func start() {
        library.start()
        if UserDefaults.standard.bool(forKey: preference) { setShortcut(true) }
    }

    func stop() {
        close()
        library.stop()
        unregister()
    }

    private func unregister() {
        if let shortcut { UnregisterEventHotKey(shortcut) }
        shortcut = nil
        registered = false
    }

    func setShortcut(_ enabled: Bool) {
        unregister()
        conflict = false
        if enabled {
            let id = EventHotKeyID(signature: OSType(0x4E4F5641), id: 5)
            let status = RegisterEventHotKey(UInt32(kVK_ANSI_V), UInt32(cmdKey | shiftKey), id,
                                             GetApplicationEventTarget(), 0, &shortcut)
            registered = status == noErr
            conflict = !registered
        }
        UserDefaults.standard.set(registered, forKey: preference)
    }

    func open() {
        if let panel { panel.makeKeyAndOrderFront(nil); return }
        library.open()
        let view = ClipboardPanel(library: library, session: self)
        panel = SelectionBubblePanel.present(view, title: "Smart Clipboard") { [weak self] in self?.close() }
        panel?.sharingType = .none
        panel?.isMovableByWindowBackground = true
    }

    func close() {
        panel?.orderOut(nil)
        panel?.contentView = nil
        panel = nil
        library.close()
    }
}

struct ClipboardPanel: View {
    @ObservedObject var library: ClipLibrary
    @ObservedObject var session: ClipboardSession
    @State private var settings = false
    @State private var search = ""
    @State private var combining = false
    @State private var chosen: [UUID] = []
    @State private var transformed = false
    @State private var picking = false
    @State private var insertion: QuickEdit?
    @State private var appName = ""
    @FocusState private var focused: Bool

    init(library: ClipLibrary, session: ClipboardSession, selection: [UUID] = [], showSettings: Bool = false) {
        self.library = library
        self.session = session
        _settings = State(initialValue: showSettings)
        _chosen = State(initialValue: selection)
        _combining = State(initialValue: selection.count > 1)
    }

    private var clips: [SmartClip] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return library.items.filter { $0.matches(query) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if settings {
                ClipboardSettings(library: library, session: session)
            } else {
                searchBar
                results
                review
            }
            if let message = library.issue {
                Text(message).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18).frame(width: 454, height: 486, alignment: .top)
        .caelvyrPanel()
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(CaelvyrTheme.rule))
        .shadow(color: .black.opacity(0.16), radius: 16, y: 5).padding(22)
        .onAppear { focused = true }
        .onChange(of: search) { _ in if !combining { select([]) } }
        .onChange(of: library.items.map(\.id)) { ids in
            if chosen.contains(where: { !ids.contains($0) }) { select([]) }
        }
        .task(id: picking) {
            guard picking else { return }
            defer { picking = false }
            do {
                let target = try await QuickEdit.prepareInsertion()
                guard !Task.isCancelled else { return }
                appName = target.name
                insertion = target.edit
            } catch {
                if !Task.isCancelled { library.issue = error.localizedDescription }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "doc.on.clipboard.fill")
                .foregroundStyle(.white).frame(width: 32, height: 32)
                .background(CaelvyrTheme.action, in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text("Smart Clipboard").font(.system(size: 16, weight: .bold, design: .rounded))
                Text(library.paused ? "History paused · Check settings" : library.enabled ? "On this Mac · \(library.recent.count) of 50 recent" : "On this Mac · History off")
                    .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
            Spacer()
            Button {
                select([])
                settings.toggle()
                focused = !settings
            } label: {
                if settings { Text("Done") }
                else { Image(systemName: "slider.horizontal.3").frame(width: 24, height: 24) }
            }.help(settings ? "Done" : "History, privacy and shortcut")
                .accessibilityLabel(settings ? "Done" : "History, privacy and shortcut")
            Button(action: session.close) {
                Image(systemName: "xmark").frame(width: 24, height: 24)
            }.help("Close Smart Clipboard").keyboardShortcut(.cancelAction)
        }.buttonStyle(.plain)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search clips or types", text: $search).textFieldStyle(.plain).focused($focused)
                .onSubmit {
                    if let first = clips.first { choose(first) }
                }
            if !search.isEmpty {
                Button { search = "" } label: { Image(systemName: "xmark.circle.fill") }.help("Clear search")
            }
            Button {
                select([])
                library.refresh()
            } label: { Image(systemName: "arrow.clockwise") }.help("Read current clipboard")
            Divider().frame(height: 16)
            Button(combining ? "Cancel" : "Combine") {
                select([])
                combining.toggle()
            }.foregroundStyle(CaelvyrTheme.deepViolet)
        }.buttonStyle(.plain).padding(10)
            .background(.white, in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(CaelvyrTheme.rule))
    }

    @ViewBuilder private var results: some View {
        if clips.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: search.isEmpty ? "doc.on.clipboard" : "magnifyingglass")
                    .font(.title).foregroundStyle(CaelvyrTheme.violet)
                Text(!search.isEmpty ? "No matches" : library.skipped ? "This item was skipped" : "No clips yet").font(.headline)
                Text(!search.isEmpty ? "Try another word or type." : library.skipped ?
                     "Only plain text up to 100 KB is supported. Some private items are excluded." :
                     library.enabled ? "Copy some text, then click Refresh if it doesn’t appear." :
                     "Copy text and refresh, or turn on recent history in settings.")
                    .multilineTextAlignment(.center).foregroundStyle(.secondary).frame(maxWidth: 300)
                if search.isEmpty && (!library.enabled || library.paused) {
                    Button("History settings") { settings = true }.buttonStyle(LavenderButtonStyle())
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(clips) { clip in
                        ClipRow(clip: clip, pinned: library.pins.contains { $0.id == clip.id },
                                order: chosen.firstIndex(of: clip.id), combining: combining,
                                choose: { choose(clip) },
                                pin: { update { try library.togglePin(clip) } },
                                remove: { update { try library.remove(clip) } })
                    }
                }
            }.frame(maxHeight: .infinity)
        }
    }

    private func update(_ action: () throws -> Void) {
        library.issue = nil
        do { try action() } catch { library.issue = error.localizedDescription }
    }

    private func choose(_ clip: SmartClip) {
        if !combining { select([clip.id]) }
        else if chosen.contains(clip.id) { select(chosen.filter { $0 != clip.id }) }
        else { select(chosen + [clip.id]) }
    }

    private func select(_ ids: [UUID]) {
        library.issue = nil
        picking = false
        insertion = nil
        transformed = false
        chosen = ids
    }

    @ViewBuilder private var review: some View {
        if chosen.isEmpty {
            if !clips.isEmpty {
                Text(combining ? "Choose clips in the order you want them joined." : "Choose a clip to preview, copy or insert.")
                    .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
        } else if let original = try? library.joined(chosen) {
            let suggestion = chosen.count == 1 ? ClipKind.detect(original).suggestion(original) : nil
            let result = transformed ? (suggestion?.result ?? original) : original
            VStack(alignment: .leading, spacing: 8) {
                ScrollView {
                    Text(verbatim: result).font(.callout).frame(maxWidth: .infinity, alignment: .leading)
                }.frame(height: 62)
                if let insertion {
                    ConfirmInsertion(edit: insertion, text: result, appName: appName) { self.insertion = nil }
                } else {
                    HStack {
                        if let suggestion, suggestion.result != original {
                            Button(transformed ? "Original" : suggestion.label) { transformed.toggle() }
                                .buttonStyle(LavenderButtonStyle()).disabled(picking)
                        } else {
                            Text(chosen.count > 1 ? "\(chosen.count) clips" : "Plain text").font(.caption)
                        }
                        Spacer()
                        Button {
                            session.close()
                            CaptureSession.shared.open(result)
                        } label: { Image(systemName: "calendar.badge.plus").frame(width: 22, height: 24) }
                            .buttonStyle(.plain).foregroundStyle(CaelvyrTheme.deepViolet)
                            .help("Quick Capture").accessibilityLabel("Quick Capture").disabled(picking)
                        if result.utf16.count <= 30000 {
                            Button(picking ? "Checking…" : "Insert…") {
                                library.issue = nil
                                picking = true
                            }.disabled(picking)
                        }
                        Button {
                            update { try library.copy(result); session.close() }
                        } label: {
                            Text("Copy").padding(.horizontal, 14).frame(height: 28)
                        }.buttonStyle(SendActionStyle(shape: Capsule())).keyboardShortcut("c", modifiers: [.command, .shift])
                    }
                }
            }.padding(10).caelvyrCard(radius: 13)
        } else {
            Text("Combine up to 100 KB. Deselect a clip to continue.").font(.callout).foregroundStyle(.secondary)
        }
    }
}

private struct ClipRow: View {
    let clip: SmartClip
    let pinned: Bool
    let order: Int?
    let combining: Bool
    let choose: () -> Void
    let pin: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: choose) {
                HStack(spacing: 10) {
                    Group {
                        if combining, let order { Text(String(order + 1)).bold() }
                        else { Image(systemName: combining ? "circle" : clip.kind.symbol) }
                    }.frame(width: 22).foregroundStyle(CaelvyrTheme.deepViolet)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: clip.title).lineLimit(1)
                        Text(clip.kind.rawValue).font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }.contentShape(Rectangle())
            }.accessibilityAddTraits(order == nil ? [] : .isSelected)
            Button(action: pin) {
                Image(systemName: pinned ? "pin.fill" : "pin").frame(width: 22, height: 24)
                    .foregroundStyle(pinned ? CaelvyrTheme.violet : CaelvyrTheme.secondaryInk)
            }.help(pinned ? "Remove pin" : "Pin in this Mac’s Keychain")
                .accessibilityLabel(pinned ? "Remove pin" : "Pin in this Mac’s Keychain")
            if pinned { Color.clear.frame(width: 22, height: 24) }
            else {
                Button(action: remove) {
                    Image(systemName: "trash").frame(width: 22, height: 24).foregroundStyle(.secondary)
                }.help("Forget clip").accessibilityLabel("Forget clip")
            }
        }.buttonStyle(.plain).padding(.horizontal, 9).frame(height: 43)
            .background(order == nil ? Color.clear : CaelvyrTheme.lavender, in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct ClipboardSettings: View {
    @ObservedObject var library: ClipLibrary
    @ObservedObject var session: ClipboardSession
    @State private var confirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Keep recent clips", isOn: Binding(get: { library.enabled }, set: library.setEnabled))
                .accessibilityHint("Stores copied text in memory for 24 hours or until you quit")
            Text("Keep up to 50 copied texts in memory for 24 hours. Quitting or turning this off clears recent clips.")
            if library.paused {
                Text("Use Refresh or allow pasting in macOS System Settings for automatic history. Copy again after changing access.").foregroundStyle(CaelvyrTheme.deepViolet)
            }
            Text("Marked private items and some secrets are skipped. Detection can miss passwords and codes. Turn history off before copying sensitive text.")
            CaelvyrRule()
            Toggle("Smart Paste · ⌘⇧V", isOn: Binding(get: { session.registered }, set: session.setShortcut))
            Text(session.conflict ? "Shortcut unavailable. Try ⌘K → Smart Clipboard." : "Enabling this replaces ⌘⇧V in other apps while Caelvyr runs.")
            CaelvyrRule()
            Text("Pins stay in this Mac’s Keychain until you remove them. Clearing clips leaves the system clipboard alone.")
            HStack {
                Button("Clear history") { library.clearHistory() }
                    .disabled(library.recent.isEmpty && library.current == nil)
                if !library.pins.isEmpty {
                    Button("Clear pins…", role: .destructive) { confirm = true }
                        .confirmationDialog("Remove all pinned snippets?", isPresented: $confirm) {
                            Button("Remove pins", role: .destructive) {
                                do { try library.clearPins() } catch { library.issue = error.localizedDescription }
                            }
                        }
                }
            }
        }.font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
            .toggleStyle(.switch).controlSize(.small)
    }
}
