import SwiftUI
import AuthenticationServices

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var requestVM: RequestViewModel
    @State private var mode: Mode = .login
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var showReset = false

    enum Mode { case login, register }

    var canSubmit: Bool {
        let emailOk = email.contains("@") && email.contains(".")
        let passOk = password.count >= 6
        let nameOk = mode == .login || !name.trimmingCharacters(in: .whitespaces).isEmpty
        return emailOk && passOk && nameOk
    }

    var body: some View {
        ZStack {
            AnimeTheme.skyGradient.ignoresSafeArea()
            SparkleView(count: 10)

            ScrollView {
                VStack(spacing: 0) {
                    // Logo
                    VStack(spacing: 10) {
                        Text("🏠").font(.system(size: 72))
                            .shadow(color: AnimeTheme.pink.opacity(0.6), radius: 20)
                        Text("HAUSHALT QUEST")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundStyle(LinearGradient(
                                colors: [AnimeTheme.pink, AnimeTheme.cyan],
                                startPoint: .leading, endPoint: .trailing))
                            .shadow(color: AnimeTheme.pink.opacity(0.7), radius: 10)
                    }
                    .padding(.top, 60)
                    .padding(.bottom, 40)

                    // Card
                    AnimeCard {
                        VStack(spacing: 20) {
                            // Mode toggle
                            HStack(spacing: 0) {
                                modeTab("Einloggen", isActive: mode == .login) { mode = .login }
                                modeTab("Registrieren", isActive: mode == .register) { mode = .register }
                            }
                            .background(AnimeTheme.navy)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                            // Fields
                            VStack(spacing: 12) {
                                if mode == .register {
                                    AnimeField(icon: "person.fill", placeholder: "Dein Name", text: $name)
                                        .transition(.move(edge: .top).combined(with: .opacity))
                                }
                                AnimeField(icon: "envelope.fill", placeholder: "E-Mail", text: $email,
                                           keyboardType: .emailAddress, autocap: .never)
                                AnimeField(icon: "lock.fill", placeholder: "Passwort (min. 6 Zeichen)",
                                           text: $password, isSecure: !showPassword,
                                           trailingButton: {
                                    AnyView(
                                        Button { showPassword.toggle() } label: {
                                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                                .foregroundColor(.white.opacity(0.4))
                                        }
                                    )
                                })
                            }
                            .animation(.spring(response: 0.35), value: mode)

                            // Submit
                            AnimeButton(
                                label: authVM.isLoading ? "…" : (mode == .login ? "Einloggen ✦" : "Account erstellen ✦"),
                                gradient: canSubmit ? AnimeTheme.pinkPurple : LinearGradient(colors: [.gray.opacity(0.4)], startPoint: .leading, endPoint: .trailing),
                                glowColor: canSubmit ? AnimeTheme.pink : .clear,
                                action: submit
                            )
                            .disabled(!canSubmit || authVM.isLoading)

                            if mode == .login {
                                Button("Passwort vergessen?") { showReset = true }
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundColor(AnimeTheme.cyan.opacity(0.7))
                            }

                            // Divider
                            HStack {
                                line; Text("oder").font(.caption).foregroundColor(.white.opacity(0.3)); line
                            }

                            // Apple Sign-In
                            SignInWithAppleButton(
                                mode == .login ? .signIn : .signUp,
                                onRequest: { _ in },
                                onCompletion: { _ in }
                            )
                            .signInWithAppleButtonStyle(.white)
                            .frame(height: 50)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.15), lineWidth: 1))
                            .onTapGesture {
                                Task { await authVM.signInWithApple() }
                            }
                        }
                        .padding(22)
                    }
                    .padding(.horizontal, 20)

                    // Demo
                    Button(action: startDemo) {
                        HStack(spacing: 8) {
                            Image(systemName: "play.circle.fill").foregroundColor(AnimeTheme.gold)
                            Text("Demo ausprobieren")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(AnimeTheme.gold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AnimeTheme.gold.opacity(0.1))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AnimeTheme.gold.opacity(0.35), lineWidth: 1.5))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                    Text("Kein Account nötig · Keine echten Daten")
                        .font(.caption).foregroundColor(.white.opacity(0.25))
                        .padding(.top, 8)
                        .padding(.bottom, 40)
                }
            }
        }
        .overlay {
            if authVM.isLoading {
                Color.black.opacity(0.5).ignoresSafeArea()
                AnimeLoadingView(message: mode == .login ? "Einloggen…" : "Account erstellen…")
            }
        }
        .alert("Fehler", isPresented: .constant(authVM.error != nil)) {
            Button("OK") { authVM.error = nil }
        } message: { Text(authVM.error ?? "") }
        .sheet(isPresented: $showReset) { PasswordResetView() }
    }

    // MARK: - Actions

    private func submit() {
        Task {
            if mode == .login {
                await authVM.login(email: email, password: password)
            } else {
                await authVM.register(name: name.trimmingCharacters(in: .whitespaces), email: email, password: password)
            }
        }
    }

    private func startDemo() {
        authVM.startDemo()
        requestVM.authVM = authVM
        if let id = authVM.activeHousehold?.id { requestVM.startListening(householdId: id) }
    }

    // MARK: - Subviews

    private func modeTab(_ label: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(isActive ? .white : .white.opacity(0.35))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(isActive ? AnimeTheme.pinkPurple : LinearGradient(colors: [.clear], startPoint: .leading, endPoint: .trailing))
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .padding(2)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: isActive)
    }

    private var line: some View {
        Rectangle().fill(Color.white.opacity(0.1)).frame(height: 1)
    }
}

// MARK: - Reusable field

struct AnimeField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var autocap: TextInputAutocapitalization = .sentences
    var isSecure: Bool = false
    var trailingButton: (() -> AnyView)? = nil

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(AnimeTheme.pink.opacity(0.6))
                .frame(width: 20)
            Group {
                if isSecure {
                    SecureField("", text: $text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.3)))
                } else {
                    TextField("", text: $text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.3)))
                        .keyboardType(keyboardType)
                        .textInputAutocapitalization(autocap)
                        .autocorrectionDisabled()
                }
            }
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .foregroundColor(.white)

            if let trailing = trailingButton { trailing() }
        }
        .padding(14)
        .background(AnimeTheme.midCard)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AnimeTheme.purple.opacity(0.4), lineWidth: 1.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Password reset sheet

struct PasswordResetView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var email = ""
    @State private var sent = false

    var body: some View {
        NavigationStack {
            ZStack {
                AnimeTheme.skyGradient.ignoresSafeArea()
                VStack(spacing: 24) {
                    Spacer()
                    Text("🔑").font(.system(size: 56))
                    Text("Passwort zurücksetzen")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    if sent {
                        Text("E-Mail verschickt! Überprüfe dein Postfach.")
                            .font(.subheadline).foregroundColor(AnimeTheme.yesGreen)
                            .multilineTextAlignment(.center)
                        AnimeButton(label: "Fertig", gradient: AnimeTheme.pinkPurple, glowColor: AnimeTheme.pink) {
                            dismiss()
                        }
                    } else {
                        AnimeField(icon: "envelope.fill", placeholder: "E-Mail", text: $email,
                                   keyboardType: .emailAddress, autocap: .never)
                        AnimeButton(label: "Link senden ✦", gradient: AnimeTheme.pinkPurple, glowColor: AnimeTheme.pink) {
                            Task { await authVM.resetPassword(email: email); sent = true }
                        }
                        .disabled(email.isEmpty)
                    }
                    Spacer()
                }
                .padding(28)
            }
            .navigationTitle("Passwort vergessen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .cancellationAction) {
                Button("Schließen") { dismiss() }.foregroundColor(.white.opacity(0.6))
            }}
        }
    }
}
