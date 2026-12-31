import SwiftUI

struct PerkSettingsRow: View {
    @State private var opened = false
    @ObservedObject private var account = NovaAccountStore.shared

    var body: some View {
        HStack {
            Label("Personalization", systemImage: "paintpalette")
            Spacer()
            Button("Customize…") { opened = true }
                .buttonStyle(LavenderButtonStyle())
        }
        .sheet(isPresented: $opened) {
            PersonalizationView(tier: account.perks, provider: account.aiProviderConfiguration, library: .shared)
                .id(Personalization.shared.key)
                .task {
                    if !account.usesCaelvyrCloud {
                        account.restoreSessionIfNeeded()
                        await account.refreshCreditBalance()
                    } else { await account.refreshOverviewIfNeeded() }
                }
        }
    }
}

struct PersonalizationView: View {
    let tier: PerkTier
    let provider: AIProviderConfiguration
    @ObservedObject var library: Personalization
    @Environment(\.dismiss) private var dismiss
    @State private var editor: SavedProfile?
    @State private var deleting: SavedProfile?
    private var settings: PerkPreferences { library.value }
    private var palette: ChatPalette { settings.theme.allowed(tier) ? settings.theme : .classic }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Personalization").font(.system(size: 23, weight: .bold, design: .rounded))
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction).buttonStyle(LavenderButtonStyle())
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    Text("Chat theme").font(.headline)
                    HStack(spacing: 6) {
                        ForEach(ChatPalette.allCases, id: \.self) { option in
                            Button {
                                guard option.allowed(tier) else { return }
                                library.update { $0.theme = option }
                            } label: {
                                VStack(spacing: 6) {
                                    Circle().fill(LinearGradient(colors: option.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 39, height: 39)
                                        .overlay {
                                            if palette == option { Image(systemName: "checkmark").bold().foregroundStyle(.white) }
                                            else if !option.allowed(tier) { Image(systemName: "lock.fill").foregroundStyle(.white) }
                                        }
                                    Text(option.rawValue).font(.system(size: 11, weight: .medium))
                                }.frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain).disabled(!option.allowed(tier))
                            .accessibilityLabel(option.rawValue + (option.allowed(tier) ? "" : option == .prism ? " requires Pro" : " requires Plus"))
                            .accessibilityAddTraits(option == palette ? .isSelected : [])
                        }
                    }
                    Text("Use the chat menu to choose a folder, icon or background. Prismatic requires Pro.")
                        .font(.caption).foregroundStyle(.secondary)
                    profileSection(agent: false)
                    profileSection(agent: true)
                    if tier == .owner {
                        Divider()
                        Toggle("Early access · Compare Rapid and Precision", isOn: Binding(
                            get: { settings.lab }, set: { enabled in library.update { $0.lab = enabled } }
                        ))
                        Text("Adds a two-response experiment to Orbit’s mode menu.").font(.caption).foregroundStyle(.secondary)
                    }
                    if tier < .pro {
                        Text("Explore upgrades in Plans & billing. Existing profiles stay saved on this Mac when your plan ends.")
                            .foregroundStyle(.secondary).font(.caption)
                    }
                }.padding(.trailing, 5).padding(.bottom, 6)
            }
        }
        .padding(22).frame(width: 470, height: 465).caelvyrPanel()
        .sheet(item: $editor) { profile in
            ProfileEditor(original: profile, provider: provider, tier: tier, library: library)
        }
        .alert("Delete this profile?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
               presenting: deleting) { entry in
            Button("Delete", role: .destructive) {
                library.update {
                    $0.profiles.removeAll { $0.id == entry.id }
                    if $0.personality == entry.id { $0.personality = nil }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func profileSection(agent: Bool) -> some View {
        let unlocked = tier >= (agent ? .pro : .plus)
        let active = settings.selected(tier, provider)
        return VStack(alignment: .leading, spacing: 9) {
            Divider()
            HStack {
                Text(agent ? "Custom Agents" : "Personalities").font(.headline)
                Spacer()
                if unlocked {
                    Button("New…") { editor = SavedProfile(agent: agent) }.buttonStyle(LavenderButtonStyle())
                } else { Text(agent ? "Pro" : "Plus").font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 3).caelvyrPill() }
            }
            Text(agent ? "Give an Orbit Agent instructions and choose which tools it can request. Each call needs your approval." :
                 "Select a writing style for text chats with \(provider.destination). Select it again to switch it off.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            ForEach(settings.profiles.filter { $0.agent == agent }) { entry in
                HStack {
                    if agent {
                        Label(entry.name, systemImage: "sparkle.magnifyingglass")
                    } else {
                        Button {
                            library.update { $0.personality = active?.id == entry.id ? nil : entry.id }
                        } label: {
                            Label(entry.name, systemImage: active?.id == entry.id ? "checkmark.circle.fill" : "circle")
                        }.buttonStyle(.plain).disabled(!entry.available(tier, provider))
                    }
                    Spacer()
                    if unlocked && !entry.available(tier, provider) { Text("Review provider").font(.caption) }
                    Button("Edit") { editor = entry }.disabled(!unlocked)
                    Button { deleting = entry } label: { Image(systemName: "trash") }.accessibilityLabel("Delete " + entry.name)
                }.lineLimit(1)
            }
        }
    }
}

private struct ProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: SavedProfile
    let provider: AIProviderConfiguration
    let tier: PerkTier
    let library: Personalization
    private let scope: String

    init(original: SavedProfile, provider: AIProviderConfiguration, tier: PerkTier, library: Personalization) {
        var entry = original
        entry.tools.formIntersection(SavedProfile.tools(for: provider).map(\.id))
        _draft = State(initialValue: entry)
        self.provider = provider
        self.tier = tier
        self.library = library
        scope = library.key
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(draft.agent ? "Custom Agent" : "Writing personality").font(.title2.bold())
            TextField("Name", text: $draft.name).onChange(of: draft.name) { draft.name = String($0.prefix(30)) }
            Text(draft.agent ? "What should this Agent do?" : "Describe the tone and writing style.").font(.headline)
            TextEditor(text: $draft.instructions).font(.body).frame(height: 92)
                .onChange(of: draft.instructions) { draft.instructions = String($0.prefix(1000)) }
            if draft.agent {
                Text("Available on approval").font(.headline)
                LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], alignment: .leading) {
                    ForEach(SavedProfile.tools(for: provider), id: \.id) { tool in
                        Toggle(tool.title, isOn: Binding(get: { draft.tools.contains(tool.id) }, set: { enabled in
                            if enabled { draft.tools.insert(tool.id) } else { draft.tools.remove(tool.id) }
                        })).toggleStyle(.checkbox)
                    }
                }
            }
            Text("Saved locally. Instructions go to \(provider.destination) when used. Keep secrets out of profiles.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") {
                    guard scope == library.key else { dismiss(); return }
                    draft.destination = OrbitJob.fingerprint(provider)
                    draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard draft.available(tier, provider) else { return }
                    library.update {
                        $0.profiles.removeAll { $0.id == draft.id }
                        $0.profiles.append(draft)
                    }
                    dismiss()
                }.keyboardShortcut(.defaultAction).disabled(!draft.valid || library.value.profiles.contains {
                    $0.id != draft.id && $0.agent == draft.agent &&
                    $0.name.localizedCaseInsensitiveCompare(draft.name.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
                })
            }
        }.padding(22).frame(width: 426).caelvyrPanel()
    }
}

struct ChatStyleEditor: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var model: NovaChatModel
    let thread: ChatThread
    @State private var style: ChatDecoration
    init(model: NovaChatModel, thread: ChatThread) {
        self.model = model
        self.thread = thread
        _style = State(initialValue: thread.decoration ?? .init())
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(thread.title).font(.headline).lineLimit(1)
            HStack {
                TextField("Folder name (optional)", text: $style.folder)
                Menu("Choose") {
                    Button("No folder") { style.folder = "" }
                    ForEach(model.folders, id: \.self) { folder in Button(folder) { style.folder = folder } }
                }.fixedSize()
            }
            Picker("Background", selection: $style.background) {
                ForEach(ChatDecoration.backgrounds, id: \.self) { Text($0) }
            }
            HStack {
                ForEach(ChatDecoration.icons, id: \.self) { icon in
                    Button { style.symbol = icon } label: {
                        Image(systemName: icon).foregroundStyle(style.symbol == icon ? CaelvyrTheme.violet : .secondary)
                            .frame(width: 25, height: 28)
                    }.buttonStyle(.plain).accessibilityLabel(icon)
                }
            }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") {
                    style.folder = style.folder.trimmingCharacters(in: .whitespacesAndNewlines)
                    model.decorateThread(thread.id, style)
                    dismiss()
                }.keyboardShortcut(.defaultAction).disabled(style.folder.count > 32 || model.tier() < .plus)
            }
        }.padding(20).frame(width: 390).caelvyrPanel()
    }
}

struct PerkGradient: View {
    var palette: ChatPalette
    var animated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shifted = false
    var body: some View {
        LinearGradient(colors: palette.colors, startPoint: UnitPoint(x: shifted ? -0.6 : 0, y: 0.5),
                       endPoint: UnitPoint(x: shifted ? 1 : 1.6, y: 0.5))
            .task(id: animated && !reduceMotion) {
                shifted = false
                if animated && !reduceMotion {
                    withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { shifted = true }
                }
            }.accessibilityHidden(true)
    }
}

struct ConversationBackdrop: View {
    let palette: ChatPalette
    let background: String
    var body: some View {
        let selected: ChatPalette = ["Paper": .classic, "Dusk": .midnight, "Bloom": .sakura, "Sea": .ocean][background] ?? palette
        ZStack(alignment: .top) {
            Color.white
            if selected != .classic {
                LinearGradient(colors: [selected.accent.opacity(0.13), .white, selected.colors.last!.opacity(0.07)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            if palette == .prism { PerkGradient(palette: .prism, animated: true).frame(height: 2) }
        }
    }
}
