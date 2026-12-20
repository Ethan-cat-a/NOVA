import SwiftUI

struct QuickActionEditor: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: QuickActionStore
    let provider: AIProviderConfiguration
    @State private var draft: QuickActionSettings
    @State private var editing: CustomQuickAction?
    @State private var confirmDestination = false
    @State private var deletion: CustomQuickAction?
    @State private var error: String?

    init(store: QuickActionStore, provider: AIProviderConfiguration) {
        self.store = store
        self.provider = provider
        _draft = State(initialValue: store.settings)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let editing {
                QuickPromptForm(item: editing, settings: draft, onCancel: { self.editing = nil }) { item in
                    if let index = draft.custom.firstIndex(where: { $0.id == item.id }) {
                        draft.custom[index] = item
                    } else {
                        draft.custom.append(item)
                    }
                    self.editing = nil
                }
            } else {
                header
                slots
                customActions
                CaelvyrRule()
                HStack {
                    Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button {
                        if destinationChanged { confirmDestination = true } else { save() }
                    } label: {
                        Text("Save").fontWeight(.semibold).frame(width: 78, height: 31)
                    }
                    .buttonStyle(SendActionStyle(shape: Capsule()))
                    .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(20)
        .frame(width: 430, height: 526, alignment: .topLeading)
        .caelvyrPanel()
        .onChange(of: draft) { _ in error = nil }
        .alert("Use shortcuts with \(destination)?", isPresented: $confirmDestination) {
            Button("Cancel", role: .cancel) {}
            Button("Enable and save") { save() }
        } message: {
            Text("Your provider settings changed. Using a number shortcut will send selected text directly to \(destination). Turn shortcuts off to save without enabling them.")
        }
        .confirmationDialog("Remove this action and its shortcut?", isPresented: Binding(
            get: { deletion != nil }, set: { if !$0 { deletion = nil } }
        ), titleVisibility: .visible, presenting: deletion) { item in
            Button("Remove", role: .destructive) { draft.remove(item) }
            Button("Cancel", role: .cancel) {}
        } message: { item in Text(verbatim: item.name) }
    }

    private func save() {
        error = store.save(draft, provider: provider)
        if error == nil { dismiss() }
    }

    private var destinationChanged: Bool {
        !draft.digits.isEmpty && draft.shortcutProvider != nil && draft.shortcutProvider != provider
    }

    private var destination: String {
        if provider.provider == .openAICompatible, let host = URL(string: provider.baseURL)?.host {
            return host
        }
        return provider.provider.badgeTitle
    }

    private var header: some View {
        HStack(spacing: 11) {
            Image(systemName: "bolt.fill").font(.system(size: 18))
                .frame(width: 40, height: 40).caelvyrPill()
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("Quick Actions").font(.system(size: 20, weight: .bold, design: .rounded))
                Text("Pin favorites or let Caelvyr fill each spot.")
                    .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
        }
    }

    private var slots: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Selection bar")
                Spacer()
                Text("Shortcut").frame(width: 85)
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(CaelvyrTheme.deepViolet)
            ForEach(draft.slots.indices, id: \.self) { index in
                let slot = draft.slots[index]
                HStack(spacing: 8) {
                    Text("\(index + 1)").font(.system(size: 12, weight: .bold, design: .rounded))
                        .frame(width: 25, height: 25).caelvyrPill()
                    Picker("Action \(index + 1)", selection: Binding(
                        get: { draft.slots[index].actionID },
                        set: { draft.setAction($0, at: index) }
                    )) {
                        Label("Automatic", systemImage: "sparkles").tag(String?.none)
                        Divider()
                        ForEach(draft.actions) { action in
                            Label(action.title, systemImage: action.icon).tag(Optional(action.id))
                        }
                    }
                    .labelsHidden().frame(maxWidth: .infinity, alignment: .leading).accessibilityLabel("Action \(index + 1)")
                    Picker("Shortcut \(index + 1)", selection: $draft.slots[index].digit) {
                        Text("Off").tag(Int?.none)
                        ForEach(1...9, id: \.self) { digit in
                            Text("⌃⇧\(digit)").tag(Optional(digit))
                                .disabled(slot.digit != digit && draft.digits.contains(digit))
                        }
                    }
                    .labelsHidden().frame(width: 95, alignment: .trailing)
                    .disabled(slot.actionID == nil)
                    .accessibilityLabel("Shortcut for action \(index + 1)")
                }
            }
            if let error {
                Text(error).font(.caption).foregroundStyle(.red)
            } else if destinationChanged {
                Text("Shortcuts now show a preview. Save to review your new provider.")
                    .font(.caption).foregroundStyle(CaelvyrTheme.deepViolet)
            } else if !draft.digits.isEmpty {
                Text("Using a shortcut sends selected text directly to \(destination). ⌃⇧Space still shows a preview.")
                    .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Pin an action to assign a shortcut. Automatic suggestions stay local.")
                    .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
            }
        }
        .padding(13)
        .caelvyrCard()
    }

    private var customActions: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("My actions").font(.system(size: 14, weight: .semibold))
                Spacer()
                Menu {
                    Button("Blank action") { editing = CustomQuickAction() }
                    Divider()
                    Section("Start from a template") {
                        ForEach(CustomQuickAction.templates) { template in
                            Button(template.name) {
                                editing = CustomQuickAction(name: template.name, instruction: template.instruction,
                                                            context: template.context)
                            }
                        }
                    }
                } label: {
                    Label("New", systemImage: "plus").font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 12).frame(height: 28).caelvyrPill()
                }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
            }
            if draft.custom.isEmpty {
                Button { editing = CustomQuickAction() } label: {
                    VStack(spacing: 6) {
                        Image(systemName: "wand.and.stars").font(.title2)
                        Text("Create a reusable prompt").font(.body.weight(.semibold))
                        Text("Or choose New for study, writing and code templates.")
                            .font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
                    }
                    .foregroundStyle(CaelvyrTheme.deepViolet)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .caelvyrCard()
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(draft.custom) { item in
                            HStack {
                                Button { editing = item } label: {
                                    HStack(spacing: 9) {
                                        Image(systemName: "wand.and.stars").foregroundStyle(CaelvyrTheme.violet)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(verbatim: item.name).font(.body.weight(.semibold))
                                            Text(verbatim: item.instruction).font(.caption).foregroundStyle(CaelvyrTheme.secondaryInk)
                                        }
                                        .lineLimit(1)
                                        Spacer(minLength: 0)
                                        Image(systemName: "pencil").foregroundStyle(CaelvyrTheme.deepViolet)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .accessibilityLabel("Edit \(item.name)")
                                Button { deletion = item } label: {
                                    Image(systemName: "trash").frame(width: 24, height: 24)
                                }.accessibilityLabel("Remove \(item.name)")
                            }
                            .buttonStyle(.plain)
                            .padding(10)
                            .caelvyrCard(radius: 13)
                        }
                    }
                }
            }
        }
    }
}

private struct QuickPromptForm: View {
    @State var item: CustomQuickAction
    let settings: QuickActionSettings
    let onCancel: () -> Void
    let onApply: (CustomQuickAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(settings.custom.contains(where: { $0.id == item.id }) ? "Edit action" : "New action")
                .font(.system(size: 20, weight: .bold, design: .rounded))
            Text("Give it a short name").font(.callout.weight(.semibold))
            TextField("e.g. Exam notes", text: $item.name)
                .textFieldStyle(.plain).padding(10).caelvyrCard(radius: 12)
            HStack {
                Text("Prompt").font(.callout.weight(.semibold))
                Spacer()
                Text("\(item.instruction.count)/2000").font(.caption).foregroundStyle(.secondary)
            }
            TextEditor(text: $item.instruction)
                .font(.body).scrollContentBackground(.hidden)
                .padding(8).caelvyrCard(radius: 14)
                .accessibilityLabel("Prompt for the selected passage")
            Text("Caelvyr adds the selection for you. Your prompt goes to the provider when you run this action. Leave out private details.")
                .font(.callout).foregroundStyle(CaelvyrTheme.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
            Picker("Suggest for", selection: $item.context) {
                ForEach(CustomQuickAction.Context.allCases, id: \.self) { context in
                    Text(context.rawValue).tag(context)
                }
            }
            if settings.nameTaken(item) {
                Text("This name is already in use. Choose another.").font(.caption).foregroundStyle(.red)
            } else if !item.valid {
                Text("Enter a name (1–24 characters) and a prompt (1–2,000).")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Save Quick Actions to use this prompt from the selection bar.").font(.caption).foregroundStyle(.secondary)
            }
            CaelvyrRule()
            HStack {
                Button("Back", action: onCancel).keyboardShortcut(.cancelAction)
                Spacer()
                Button { onApply(item.trimmed) } label: {
                    Text("Done").fontWeight(.semibold).frame(width: 78, height: 31)
                }
                .buttonStyle(SendActionStyle(shape: Capsule()))
                .disabled(!item.valid || settings.nameTaken(item))
                .keyboardShortcut(.defaultAction)
            }
        }
    }
}
