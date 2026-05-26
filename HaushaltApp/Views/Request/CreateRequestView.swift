import SwiftUI

struct CreateRequestView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var requestVM: RequestViewModel
    @Environment(\.dismiss) var dismiss

    @State private var title = ""
    @State private var description = ""
    @State private var category: TaskCategory = .sonstiges
    @State private var urgency: Urgency = .mittel
    @State private var selectedRecipientIds: Set<String> = []

    private var members: [(id: String, name: String)] { authVM.otherMembers }

    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && !selectedRecipientIds.isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AnimeTheme.skyGradient.ignoresSafeArea()
                SparkleView(count: 6)

                ScrollView {
                    VStack(spacing: 22) {

                        AnimeInputSection(label: "WAS SOLL ERLEDIGT WERDEN?") {
                            VStack(spacing: 10) {
                                animeTextField("Aufgabe (z.B. Geschirrspüler ausräumen)", text: $title)
                                animeTextField("Beschreibung (optional)", text: $description, axis: .vertical)
                            }
                        }

                        // Recipient picker
                        AnimeInputSection(label: "AN WEN?") {
                            if members.isEmpty {
                                HStack {
                                    Image(systemName: "person.slash").foregroundColor(.white.opacity(0.3))
                                    Text("Noch keine anderen Mitglieder in diesem Haushalt.")
                                        .font(.system(size: 13, design: .rounded))
                                        .foregroundColor(.white.opacity(0.4))
                                }
                                .padding(.vertical, 4)
                            } else {
                                VStack(spacing: 8) {
                                    ForEach(members, id: \.id) { member in
                                        RecipientToggleRow(
                                            name: member.name,
                                            isSelected: selectedRecipientIds.contains(member.id),
                                            onToggle: {
                                                if selectedRecipientIds.contains(member.id) {
                                                    selectedRecipientIds.remove(member.id)
                                                } else {
                                                    selectedRecipientIds.insert(member.id)
                                                }
                                            }
                                        )
                                    }
                                    if members.count > 1 {
                                        Button(action: toggleAll) {
                                            Text(selectedRecipientIds.count == members.count ? "Alle abwählen" : "Alle auswählen")
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundColor(AnimeTheme.pink.opacity(0.8))
                                        }
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                    }
                                }
                            }
                        }

                        AnimeInputSection(label: "KATEGORIE") {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                                ForEach(TaskCategory.allCases, id: \.self) { cat in
                                    AnimeCategoryChip(cat: cat, selected: category == cat) { category = cat }
                                }
                            }
                        }

                        AnimeInputSection(label: "DRINGLICHKEIT") {
                            VStack(spacing: 8) {
                                ForEach(Urgency.allCases, id: \.self) { u in
                                    AnimeUrgencyRow(urgency: u, selected: urgency == u) { urgency = u }
                                }
                            }
                        }

                        AnimeButton(
                            label: requestVM.isLoading ? "Sende…" : "Anfrage abschicken ✦",
                            gradient: canSubmit
                                ? AnimeTheme.pinkPurple
                                : LinearGradient(colors: [.gray.opacity(0.4)], startPoint: .leading, endPoint: .trailing),
                            glowColor: canSubmit ? AnimeTheme.pink : .clear,
                            action: submit
                        )
                        .disabled(!canSubmit || requestVM.isLoading)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Neue Anfrage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("✕") { dismiss() }
                        .foregroundColor(.white.opacity(0.6))
                        .font(.system(size: 16, weight: .bold))
                }
            }
        }
        .onAppear {
            // Pre-select all members by default
            selectedRecipientIds = Set(members.map(\.id))
        }
    }

    private func toggleAll() {
        if selectedRecipientIds.count == members.count {
            selectedRecipientIds = []
        } else {
            selectedRecipientIds = Set(members.map(\.id))
        }
    }

    private func animeTextField(_ placeholder: String, text: Binding<String>, axis: Axis = .horizontal) -> some View {
        TextField("", text: text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.3)), axis: axis)
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .foregroundColor(.white)
            .lineLimit(axis == .vertical ? 3...5 : 1)
            .padding(14)
            .background(AnimeTheme.midCard)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AnimeTheme.purple.opacity(0.4), lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func submit() {
        guard let householdId = authVM.activeHousehold?.id,
              let name = authVM.currentUser?.name else { return }
        Task {
            await requestVM.createRequest(
                title: title.trimmingCharacters(in: .whitespaces),
                description: description.trimmingCharacters(in: .whitespaces),
                category: category,
                urgency: urgency,
                recipientIds: Array(selectedRecipientIds),
                householdId: householdId,
                requesterName: name
            )
            if requestVM.error == nil { dismiss() }
        }
    }
}

// MARK: - Recipient row

struct RecipientToggleRow: View {
    let name: String
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(isSelected ? AnimeTheme.pink.opacity(0.2) : AnimeTheme.midCard)
                        .frame(width: 38, height: 38)
                        .overlay(Circle().stroke(isSelected ? AnimeTheme.pink : Color.clear, lineWidth: 2))
                    Text(String(name.prefix(1)).uppercased())
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(isSelected ? AnimeTheme.pink : .white.opacity(0.5))
                }
                Text(name)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? AnimeTheme.pinkPurple : LinearGradient(colors: [.white.opacity(0.2)], startPoint: .leading, endPoint: .trailing))
                    .font(.title3)
            }
            .padding(12)
            .background(isSelected ? AnimeTheme.pink.opacity(0.1) : AnimeTheme.midCard)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(isSelected ? AnimeTheme.pink.opacity(0.4) : Color.clear, lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: isSelected ? AnimeTheme.pink.opacity(0.2) : .clear, radius: 6)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
}
