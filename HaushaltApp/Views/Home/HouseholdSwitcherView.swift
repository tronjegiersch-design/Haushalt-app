import SwiftUI

struct HouseholdSwitcherView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var requestVM: RequestViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showAdd = false
    @State private var showCreate = false
    @State private var showJoin = false
    @State private var householdName = ""
    @State private var inviteCode = ""
    @State private var confirmLeave: Household?

    var body: some View {
        NavigationStack {
            ZStack {
                AnimeTheme.skyGradient.ignoresSafeArea()
                SparkleView(count: 6)

                ScrollView {
                    VStack(spacing: 14) {
                        sectionHeader("MEINE HAUSHALTE")

                        ForEach(authVM.households) { household in
                            HouseholdRow(
                                household: household,
                                isActive: authVM.activeHousehold?.id == household.id,
                                onSelect: {
                                    authVM.switchHousehold(to: household)
                                    requestVM.stopListening()
                                    if let id = household.id {
                                        requestVM.startListening(householdId: id)
                                    }
                                    dismiss()
                                },
                                onLeave: { confirmLeave = household }
                            )
                        }

                        // Add household section
                        if !showAdd {
                            Button {
                                withAnimation(.spring(response: 0.35)) { showAdd = true }
                            } label: {
                                HStack(spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(AnimeTheme.midCard)
                                            .frame(width: 48, height: 48)
                                        Image(systemName: "plus")
                                            .font(.title2.bold())
                                            .foregroundStyle(AnimeTheme.pinkPurple)
                                    }
                                    Text("Haushalt hinzufügen")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundColor(.white.opacity(0.7))
                                    Spacer()
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 18)
                                        .fill(AnimeTheme.darkCard)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18)
                                                .stroke(AnimeTheme.pink.opacity(0.25), lineWidth: 1.5)
                                                .strokeStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            AnimeCard {
                                VStack(spacing: 14) {
                                    if !showCreate && !showJoin {
                                        HStack(spacing: 12) {
                                            addOptionButton(label: "Neu erstellen", icon: "plus.circle.fill", color: AnimeTheme.pink) {
                                                showCreate = true
                                            }
                                            addOptionButton(label: "Beitreten", icon: "arrow.right.circle.fill", color: AnimeTheme.cyan) {
                                                showJoin = true
                                            }
                                        }
                                    } else if showCreate {
                                        animeField("Name des Haushalts", text: $householdName)
                                        AnimeButton(label: "Erstellen ✦", gradient: AnimeTheme.pinkPurple, glowColor: AnimeTheme.pink) {
                                            Task { await authVM.createHousehold(name: householdName); dismiss() }
                                        }
                                        cancelButton
                                    } else {
                                        animeField("6-stelliger Code", text: $inviteCode)
                                            .textInputAutocapitalization(.characters)
                                        AnimeButton(label: "Beitreten ✦", gradient: AnimeTheme.cyanPurple, glowColor: AnimeTheme.cyan) {
                                            Task { await authVM.joinHousehold(inviteCode: inviteCode); dismiss() }
                                        }
                                        cancelButton
                                    }
                                }
                                .padding(18)
                            }
                            .transition(.scale(scale: 0.95).combined(with: .opacity))
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Haushalte")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") { dismiss() }
                        .foregroundColor(AnimeTheme.pink)
                        .font(.system(size: 15, weight: .bold))
                }
            }
        }
        .overlay {
            if authVM.isLoading { Color.black.opacity(0.5).ignoresSafeArea(); AnimeLoadingView(message: "Lädt…") }
        }
        .alert("Haushalt verlassen?", isPresented: .constant(confirmLeave != nil), presenting: confirmLeave) { h in
            Button("Verlassen", role: .destructive) {
                Task { await authVM.leaveHousehold(h); confirmLeave = nil }
            }
            Button("Abbrechen", role: .cancel) { confirmLeave = nil }
        } message: { h in
            Text("Du verlässt \"\(h.name)\" und siehst dessen Anfragen nicht mehr.")
        }
    }

    private func addOptionButton(label: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title).foregroundColor(color)
                Text(label).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(14)
            .background(AnimeTheme.midCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private func animeField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField("", text: text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.3)))
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .foregroundColor(.white)
            .padding(12)
            .background(AnimeTheme.midCard)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AnimeTheme.purple.opacity(0.4), lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var cancelButton: some View {
        Button("← Zurück") {
            showCreate = false; showJoin = false
            withAnimation { showAdd = false }
        }
        .font(.subheadline.bold())
        .foregroundColor(.white.opacity(0.4))
    }
}

struct HouseholdRow: View {
    let household: Household
    let isActive: Bool
    let onSelect: () -> Void
    let onLeave: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isActive ? AnimeTheme.pink.opacity(0.2) : AnimeTheme.midCard)
                        .frame(width: 48, height: 48)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isActive ? AnimeTheme.pink : Color.clear, lineWidth: 2)
                        )
                    Text("🏠").font(.title2)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(household.name)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("\(household.memberIds.count) Mitglied\(household.memberIds.count == 1 ? "" : "er")")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.4))
                }

                Spacer()

                if isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AnimeTheme.pinkPurple)
                        .font(.title3)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(AnimeTheme.darkCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(isActive ? AnimeTheme.pink.opacity(0.5) : AnimeTheme.purple.opacity(0.2), lineWidth: 1.5)
                    )
            )
            .shadow(color: isActive ? AnimeTheme.pink.opacity(0.2) : .clear, radius: 10)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) { onLeave() } label: {
                Label("Haushalt verlassen", systemImage: "rectangle.portrait.and.arrow.right")
            }
        }
    }
}

private func sectionHeader(_ text: String) -> some View {
    HStack {
        Text(text)
            .font(.system(size: 11, weight: .black, design: .rounded))
            .foregroundColor(.white.opacity(0.4))
            .tracking(2)
        Spacer()
    }
}
