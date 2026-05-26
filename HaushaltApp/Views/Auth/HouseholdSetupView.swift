import SwiftUI

// Shown after login/registration when the user has no household yet.
struct HouseholdSetupView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var mode: Mode? = nil
    @State private var householdName = ""
    @State private var inviteCode = ""

    enum Mode { case create, join }

    var body: some View {
        ZStack {
            AnimeTheme.skyGradient.ignoresSafeArea()
            SparkleView(count: 8)

            VStack(spacing: 28) {
                Spacer()

                VStack(spacing: 8) {
                    Text("🏘️").font(.system(size: 64))
                    Text("Willkommen,")
                        .font(.system(size: 18, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                    Text(authVM.currentUser?.name ?? "")
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(AnimeTheme.pinkPurple)
                    Text("Erstelle deinen ersten Haushalt\noder tritt einem bei.")
                        .font(.subheadline).foregroundColor(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                }

                AnimeCard {
                    VStack(spacing: 14) {
                        if mode == nil {
                            AnimeButton(label: "＋  Haushalt erstellen",
                                        gradient: AnimeTheme.pinkPurple, glowColor: AnimeTheme.pink) { mode = .create }
                            AnimeButton(label: "⤵  Haushalt beitreten",
                                        gradient: AnimeTheme.cyanPurple, glowColor: AnimeTheme.cyan) { mode = .join }
                        } else if mode == .create {
                            inputField("Name des Haushalts (z.B. \"Unsere WG\")", text: $householdName)
                            AnimeButton(label: "Erstellen ✦",
                                        gradient: AnimeTheme.pinkPurple, glowColor: AnimeTheme.pink) {
                                Task { await authVM.createHousehold(name: householdName) }
                            }
                            .disabled(householdName.trimmingCharacters(in: .whitespaces).isEmpty)
                            backButton
                        } else {
                            inputField("6-stelliger Einladungscode", text: $inviteCode)
                                .textInputAutocapitalization(.characters)
                            AnimeButton(label: "Beitreten ✦",
                                        gradient: AnimeTheme.cyanPurple, glowColor: AnimeTheme.cyan) {
                                Task { await authVM.joinHousehold(inviteCode: inviteCode) }
                            }
                            .disabled(inviteCode.count < 6)
                            backButton
                        }
                    }
                    .padding(20)
                    .animation(.spring(response: 0.35), value: mode)
                }
                .padding(.horizontal, 20)

                Button("Abmelden") { authVM.signOut() }
                    .font(.system(size: 13, design: .rounded))
                    .foregroundColor(.white.opacity(0.25))

                Spacer()
            }
        }
        .overlay {
            if authVM.isLoading {
                Color.black.opacity(0.5).ignoresSafeArea()
                AnimeLoadingView(message: "Einen Moment…")
            }
        }
        .alert("Fehler", isPresented: .constant(authVM.error != nil)) {
            Button("OK") { authVM.error = nil }
        } message: { Text(authVM.error ?? "") }
    }

    private func inputField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField("", text: text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.3)))
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .foregroundColor(.white).multilineTextAlignment(.center)
            .padding(14)
            .background(AnimeTheme.midCard)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AnimeTheme.purple.opacity(0.4), lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var backButton: some View {
        Button("← Zurück") { withAnimation { mode = nil } }
            .font(.subheadline.bold()).foregroundColor(.white.opacity(0.4))
    }
}
