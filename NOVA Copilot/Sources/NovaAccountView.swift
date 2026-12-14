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
                    Text("Sign-in is optional · guests get 25 daily credits")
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
                        store.isOwner ? "Owner profile · unlimited credits" : "Daily credits",
                        systemImage: store.isOwner ? "star.circle.fill" : "checkmark.seal.fill"
                    )
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(red: 0.15, green: 0.34, blue: 0.77))
                    if !store.isOwner {
                        HStack {
                            Text(store.creditServiceUnavailable
                                ? "Balance unavailable"
                                : "\(store.creditsRemaining) of \(store.dailyCreditLimit) remaining")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .monospacedDigit()
                            Spacer()
                            if store.isRefreshingCreditBalance {
                                ProgressView().controlSize(.small).scaleEffect(0.7)
                            }
                        }
                        ProgressView(
                            value: Double(store.creditsRemaining),
                            total: Double(max(1, store.dailyCreditLimit))
                        )
                        .tint(store.creditsRemaining == 0 ? .orange : Color(red: 0.15, green: 0.34, blue: 0.77))
                        Text(creditResetLabel)
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                        Text("One credit is used for each sent request.")
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                    } else {
                        Text("Your owner profile has unlimited daily credits.")
                            .font(.system(size: 10)).foregroundStyle(.secondary)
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

    private var creditResetLabel: String {
        guard let resetAt = store.creditResetAt else { return "Resets at 00:00 UTC" }
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "HH:mm 'UTC'"
        return "Resets at \(formatter.string(from: resetAt))"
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
