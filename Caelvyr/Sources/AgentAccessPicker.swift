import SwiftUI
import AppKit

struct AgentAccessPicker: View {
    @ObservedObject var model: NovaChatModel
    @State private var expanded = false

    var body: some View {
        Button {
            if model.isSending { model.stop() }
            else { expanded = true }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: model.isSending ? "stop.circle.fill" : model.agentAccess.icon)
                Text(model.isSending ? "Stop" : model.agentAccess.rawValue)
                    .fontWeight(.semibold)
                if model.pointerAllApps {
                    Text("· All apps").foregroundStyle(.secondary)
                } else if let app = model.pointerTarget?.localizedName {
                    Text("· \(app)").foregroundStyle(.secondary).truncationMode(.tail)
                }
                if !model.isSending { Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold)) }
            }
            .font(.system(size: 11)).lineLimit(1)
            .foregroundColor(model.isSending || model.agentAccess == .unrestricted ? .orange : .primary)
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(Color.primary.opacity(0.055), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.isSending ? "Stop Agent" : "Computer access, \(model.agentAccess.rawValue)")
        .help(model.isSending ? "Stop and disconnect" : "Computer access and pointer")
        .popover(isPresented: $expanded, arrowEdge: .bottom) {
            ComputerAccessForm(model: model, access: model.agentAccess, target: model.pointerTarget, allApps: model.pointerAllApps)
        }
        .onChange(of: model.activeThreadID) { _ in expanded = false }
        .onChange(of: model.isSending) { if $0 { expanded = false } }
    }
}

private struct ComputerAccessForm: View {
    @ObservedObject var model: NovaChatModel
    @Environment(\.dismiss) private var dismiss
    @State var access: AgentAccess
    @State var target: NSRunningApplication?
    @State var allApps: Bool

    private var scopeDescription: String {
        if access == .unrestricted {
            let scope = allApps ? "Control labels from supported running apps can go to your model." :
                target == nil ? "Pointer off. Web search still works." : "Only this app’s control labels can go to your model."
            return scope + " Vaeltrio receives web queries, even with local AI. Stop or Reset ends access."
        }
        return target == nil ? "Choose a running app to enable the Caelvyr pointer. Your mouse stays free." :
            "Only this app’s named controls are available. Labels can contain personal information and go to your model. Press Stop to disconnect."
    }
    @State private var apps: [NSRunningApplication] = []
    @State private var problem: String?
    @State private var permissionMissing = false
    @State private var requestedAccess = false
    @State private var connecting = false
    @State private var visible = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Computer access").font(.headline)
                Spacer()
                Button("Reset") { model.resetAgentPermissions(); dismiss() }
                    .buttonStyle(.plain).foregroundColor(CaelvyrTheme.ink)
            }
            ForEach(AgentAccess.allCases) { level in
                Button {
                    if access != level {
                        allApps = false
                        target = nil
                        problem = nil
                        access = level
                    }
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: level.icon).frame(width: 18).foregroundColor(CaelvyrTheme.ink)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(level.rawValue).font(.system(size: 13, weight: .semibold))
                            Text(level.detail).font(.system(size: 11)).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: level == access ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(level == access ? CaelvyrTheme.ink : .secondary)
                    }.padding(9).contentShape(Rectangle())
                        .background(level == access ? CaelvyrTheme.ink.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain)
            }
            Divider()
            Menu {
                Button("Off") { target = nil; allApps = false; problem = nil }
                if access == .unrestricted {
                    Button("All supported running apps") { target = nil; allApps = true; problem = nil }
                }
                Divider()
                ForEach(apps, id: \.processIdentifier) { app in
                    Button(app.localizedName ?? "Application") { target = app; allApps = false; problem = nil }
                }
            } label: {
                Label("Pointer · " + (allApps ? "All running apps" : target?.localizedName ?? "Off"), systemImage: "cursorarrow.rays")
            }
            Text(scopeDescription)
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let problem {
                Text(problem).font(.caption).foregroundColor(.orange).fixedSize(horizontal: false, vertical: true)
            }
            if permissionMissing && (allApps || target != nil) {
                HStack {
                    Button(requestedAccess ? "Open Accessibility Settings…" : "Request Accessibility Access…") {
                        if requestedAccess, let settings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                            NSWorkspace.shared.open(settings)
                        } else {
                            checkAccess(requestIfMissing: true)
                        }
                    }
                    Button("Recheck") { checkAccess() }
                }
                .controlSize(.small)
            }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if connecting { ProgressView().controlSize(.small) }
                Button(access == .unrestricted ? "Enable for this chat" : "Apply") {
                    let thread = model.activeThreadID
                    connecting = true
                    Task { @MainActor in
                        defer { connecting = false }
                        do {
                            if allApps || target != nil { try await ComputerUse.checkPermission() }
                            guard visible, !model.isSending, thread == model.activeThreadID else { return }
                            model.configureAgent(access, target: target, allApps: allApps)
                            dismiss()
                        } catch PointerPermissionError.accessRequired {
                            permissionMissing = true
                            problem = PointerPermissionError.accessRequired.localizedDescription
                        } catch { problem = error.localizedDescription }
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(CaelvyrTheme.ink)
            }
        }
        .disabled(connecting)
        .padding(16).frame(width: 328)
        .background(CaelvyrTheme.canvas)
        .tint(CaelvyrTheme.ink)
        .onAppear {
            visible = true
            apps = NSWorkspace.shared.runningApplications.filter { ComputerUse.eligible($0) }
                .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if visible, permissionMissing, allApps || target != nil { checkAccess() }
        }
        .onDisappear { visible = false }
    }

    private func checkAccess(requestIfMissing: Bool = false) {
        guard !connecting else { return }
        connecting = true
        Task { @MainActor in
            defer { connecting = false }
            guard visible else { return }
            do {
                try await ComputerUse.checkPermission(requestIfMissing: requestIfMissing)
                permissionMissing = false
                problem = nil
            } catch {
                if requestIfMissing && error is PointerPermissionError { requestedAccess = true }
                problem = error.localizedDescription
            }
        }
    }
}
