import AppKit
import SwiftUI

@MainActor
private final class NovaAccountForm: ObservableObject {
    @Published var email: String
    @Published var password = ""
    @Published var ownerCode = ""
    @Published var errorMessage: String?

    init(email: String) {
        self.email = email
    }
}

@MainActor
struct NovaAccountView: View {
    @ObservedObject var store: NovaAccountStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var form: NovaAccountForm
    @State private var showsExistingAccountOptions = true
    @State private var ownerBarShimmers = false

    init(store: NovaAccountStore) {
        self.store = store
        _form = StateObject(wrappedValue: NovaAccountForm(email: store.email ?? ""))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: store.hasSession ? "person.crop.circle.badge.checkmark" : "person.crop.circle")
                    .font(.system(size: 26))
                    .foregroundStyle(Color(red: 0.15, green: 0.34, blue: 0.77))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Caelvyr Account").font(.system(size: 17, weight: .bold, design: .rounded))
                    Text("Rolling token limits · owner unlimited")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
            }

            if store.hasSession {
                VStack(alignment: .leading, spacing: 8) {
                    Text(store.isGuest ? "GUEST PROFILE" : "SIGNED IN")
                        .font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
                    Text(store.isGuest ? "This device’s guest profile" : (store.email ?? "Caelvyr account"))
                        .font(.system(size: 13, weight: .medium))
                    Label(
                        store.isOwner ? "Owner profile · unlimited usage" : "Usage windows",
                        systemImage: store.isOwner ? "star.circle.fill" : "checkmark.seal.fill"
                    )
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(red: 0.15, green: 0.34, blue: 0.77))
                    if !store.isOwner {
                        if store.creditServiceUnavailable {
                            Text("Usage status unavailable. Sign-in and the server connection may need a moment to recover.")
                                .font(.system(size: 10)).foregroundStyle(.orange)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            usageWindowRow(
                                title: "5-hour usage",
                                percentage: store.fiveHourUsagePercent,
                                resetAt: store.fiveHourResetAt
                            )
                            usageWindowRow(
                                title: "Weekly usage",
                                percentage: store.weeklyUsagePercent,
                                resetAt: store.weeklyResetAt
                            )
                            if store.isRefreshingCreditBalance {
                                ProgressView().controlSize(.small).scaleEffect(0.7)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            }
                            Text("Usage is estimated from text length because NOVA V8 doesn’t report token counts. Rapid is 1×, Precision is 1.5× and Agent is 2×. Each window rolls forward as older requests expire.")
                                .font(.system(size: 9)).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } else {
                        ownerUsageMeter
                    }
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))

                if !store.isOwner {
                    ownerCodeSection
                    if store.isGuest {
                        DisclosureGroup("Restore owner access across devices", isExpanded: $showsExistingAccountOptions) {
                            existingAccountSection
                                .padding(.top, 8)
                        }
                        .font(.system(size: 11, weight: .medium))
                    }
                }

                if let message = store.statusMessage {
                    Label(message, systemImage: store.isOwner ? "checkmark.seal.fill" : "info.circle")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(store.isOwner ? Color.blue : Color.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let errorMessage = form.errorMessage {
                    Text(errorMessage).font(.system(size: 10)).foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack {
                    Spacer()
                    Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
                    if !store.isGuest {
                        Button("Sign out", role: .destructive) {
                            Task { await store.signOut(); dismiss() }
                        }
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Use Caelvyr as a guest without creating an account. Your guest profile is created automatically when you chat.")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    ownerCodeSection
                    Divider()
                    existingAccountSection
                }

                if let errorMessage = form.errorMessage {
                    Text(errorMessage).font(.system(size: 10)).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                }

                HStack {
                    Spacer()
                    Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                }
            }
        }
        .padding(20)
        .frame(width: 340)
        .task {
            await store.refreshOwnerStatus()
            await store.refreshCreditBalance()
        }
        .onChange(of: store.hasSession) { signedIn in
            if signedIn && !store.isGuest { dismiss() }
        }
        .onChange(of: store.isGuest) { isGuest in
            if store.hasSession && !isGuest { dismiss() }
        }
    }

    private var existingAccountSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            Button {
                form.errorMessage = nil
                do {
                    try store.beginGoogleSignIn()
                } catch {
                    form.errorMessage = error.localizedDescription
                }
            } label: {
                Label("Continue with Google", systemImage: "globe")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(store.isWorking || store.isGoogleSignInInProgress)

            Text("If your one-time owner code was used on another device, sign in with the Google account registered as the Caelvyr owner. Owner access follows that account across Macs and app updates.")
                .font(.system(size: 10)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            TextField("Email address", text: $form.email)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
            SecureField("Password", text: $form.password)
                .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("Sign in") { Task { await submit() } }
                    .keyboardShortcut(.defaultAction)
                    .disabled(store.isWorking || store.isGoogleSignInInProgress || form.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || form.password.isEmpty)
            }
        }
    }

    private func usageWindowRow(title: String, percentage: Int, resetAt: Date?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.system(size: 10, weight: .medium))
                Spacer()
                Text("\(percentage)% used")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            ProgressView(value: Double(percentage), total: 100)
                .tint(percentage >= 90 ? .orange : Color(red: 0.15, green: 0.34, blue: 0.77))
            Text(resetAt.map { "Next usage expires \(relativeResetText($0))" } ?? "No recent usage")
                .font(.system(size: 9)).foregroundStyle(.secondary)
        }
    }

    private var ownerUsageMeter: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: .white.opacity(0.95), radius: ownerBarShimmers ? 8 : 3)
                    .scaleEffect(ownerBarShimmers ? 1.18 : 0.92)
                    .rotationEffect(.degrees(ownerBarShimmers ? -5 : 5))
                    .animation(.easeInOut(duration: 0.38).repeatForever(autoreverses: true), value: ownerBarShimmers)
                Text("OWNER POWER")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.0)
                    .foregroundStyle(Color(red: 0.38, green: 0.22, blue: 0.65))
                Spacer()
                Text("∞")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.47, green: 0.23, blue: 0.82))
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.91, green: 0.85, blue: 0.99))
                    Capsule()
                        .fill(LinearGradient(
                            colors: [
                                Color(red: 0.48, green: 0.25, blue: 0.84),
                                Color(red: 0.66, green: 0.40, blue: 0.96),
                                Color(red: 0.46, green: 0.23, blue: 0.82)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                        .shadow(color: Color.purple.opacity(ownerBarShimmers ? 0.48 : 0.24), radius: ownerBarShimmers ? 10 : 5)
                    LinearGradient(
                        colors: [.clear, .white.opacity(0.95), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 42)
                    .offset(x: ownerBarShimmers ? geometry.size.width : -42)
                    .blendMode(.screen)
                    .animation(.linear(duration: 2.2).repeatForever(autoreverses: false), value: ownerBarShimmers)
                }
                .clipShape(Capsule())
            }
            .frame(height: 9)

            Text("Unlimited usage · requests still have a brief anti-spam limit")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color(red: 0.43, green: 0.39, blue: 0.49))
        }
        .padding(11)
        .background {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(LinearGradient(
                    colors: [.white, Color(red: 0.98, green: 0.96, blue: 1.0)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .overlay {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(Color(red: 0.72, green: 0.60, blue: 0.88).opacity(0.26), lineWidth: 1)
                }
                .shadow(color: .white.opacity(0.78), radius: ownerBarShimmers ? 10 : 5, y: 1)
                .shadow(color: .purple.opacity(0.12), radius: 11, y: 3)
        }
        .onAppear { ownerBarShimmers = true }
        .onDisappear { ownerBarShimmers = false }
    }

    private func relativeResetText(_ date: Date) -> String {
        RelativeDateTimeFormatter().localizedString(for: date, relativeTo: Date())
    }

    private var ownerCodeSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("OWNER PROFILE")
                .font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                SecureField("One-time owner access code", text: $form.ownerCode)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.oneTimeCode)
                    .autocorrectionDisabled()
                Button("Paste", systemImage: "doc.on.clipboard") {
                    pasteOwnerCode()
                }
                .buttonStyle(.bordered)
                .help("Paste the owner access code from the clipboard")
                .accessibilityLabel("Paste owner access code")
            }
            Button {
                Task { await redeemOwnerCode() }
            } label: {
                Label("Activate owner profile", systemImage: "star.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(store.isWorking || form.ownerCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private func pasteOwnerCode() {
        form.errorMessage = nil
        guard let pastedCode = NSPasteboard.general.string(forType: .string) else {
            form.errorMessage = "The clipboard does not contain plain text."
            return
        }
        form.ownerCode = pastedCode.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @MainActor
    private func submit() async {
        form.errorMessage = nil
        do {
            try await store.signIn(email: form.email, password: form.password)
            dismiss()
        } catch {
            form.errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func redeemOwnerCode() async {
        form.errorMessage = nil
        do {
            try await store.redeemOwnerCode(form.ownerCode)
            form.ownerCode = ""
            await store.refreshOwnerStatus()
            await store.refreshCreditBalance()
        } catch {
            form.errorMessage = error.localizedDescription
        }
    }
}
