import SwiftUI

struct HouseholdInfoView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ZStack {
                AnimeTheme.skyGradient.ignoresSafeArea()
                SparkleView(count: 6)

                ScrollView {
                    VStack(spacing: 20) {
                        if let household = authVM.household {
                            // Household card
                            AnimeCard {
                                VStack(spacing: 16) {
                                    Text("🏘️").font(.system(size: 44))
                                    Text(household.name)
                                        .font(.system(size: 22, weight: .black, design: .rounded))
                                        .foregroundStyle(AnimeTheme.pinkPurple)
                                    Text("\(household.memberIds.count) / 2 Mitglieder")
                                        .font(.caption.bold())
                                        .foregroundColor(.white.opacity(0.4))
                                        .tracking(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(24)
                            }

                            if household.memberIds.count < 2 {
                                AnimeCard {
                                    VStack(spacing: 16) {
                                        Text("PARTNER EINLADEN")
                                            .font(.system(size: 11, weight: .black, design: .rounded))
                                            .foregroundColor(AnimeTheme.cyan)
                                            .tracking(3)

                                        Text(household.inviteCode)
                                            .font(.system(size: 40, weight: .black, design: .monospaced))
                                            .foregroundColor(.white)
                                            .tracking(10)
                                            .shadow(color: AnimeTheme.cyan.opacity(0.6), radius: 8)

                                        AnimeButton(
                                            label: copied ? "✓  Kopiert!" : "Code kopieren",
                                            gradient: copied
                                                ? LinearGradient(colors: [AnimeTheme.yesGreen], startPoint: .leading, endPoint: .trailing)
                                                : AnimeTheme.cyanPurple,
                                            glowColor: copied ? AnimeTheme.yesGreen : AnimeTheme.cyan,
                                            action: copyCode
                                        )
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(22)
                                }
                            }

                            AnimeCard {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle().fill(AnimeTheme.midCard).frame(width: 48, height: 48)
                                        Text("👤").font(.title2)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("DEIN PROFIL")
                                            .font(.system(size: 10, weight: .black, design: .rounded))
                                            .foregroundColor(AnimeTheme.pink)
                                            .tracking(2)
                                        Text(authVM.currentUser?.name ?? "–")
                                            .font(.system(size: 18, weight: .bold, design: .rounded))
                                            .foregroundColor(.white)
                                    }
                                    Spacer()
                                }
                                .padding(18)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Haushalt")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private func copyCode() {
        UIPasteboard.general.string = authVM.household?.inviteCode
        withAnimation { copied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { copied = false }
        }
    }
}
