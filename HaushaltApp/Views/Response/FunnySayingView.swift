import SwiftUI

struct FunnySayingView: View {
    let request: TaskRequest
    let selectedOption: ResponseOption
    let funnySaying: String

    @Environment(\.dismiss) var dismiss
    @State private var appeared = false

    private var accentColor: Color {
        switch selectedOption {
        case .macheIch: return AnimeTheme.yesGreen
        case .macheIchNicht: return AnimeTheme.noRed
        case .macheIchVielleicht: return AnimeTheme.maybeAmber
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AnimeTheme.navy, accentColor.opacity(0.18)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()
            SparkleView(count: 12)

            ScrollView {
                VStack(spacing: 32) {
                    Spacer(minLength: 50)

                    // Emoji + glow ring
                    ZStack {
                        Circle().stroke(accentColor.opacity(0.35), lineWidth: 2)
                            .frame(width: 120, height: 120).blur(radius: 4)
                        Circle().fill(accentColor.opacity(0.12)).frame(width: 110, height: 110)
                        Text(selectedOption.emoji).font(.system(size: 60))
                            .offset(y: appeared ? 0 : 60)
                            .animation(.spring(response: 0.6, dampingFraction: 0.55).delay(0.1), value: appeared)
                    }

                    VStack(spacing: 4) {
                        Text(selectedOption.rawValue.uppercased())
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .foregroundColor(accentColor)
                            .shadow(color: accentColor.opacity(0.8), radius: 10)
                            .tracking(2)
                        Text("hat gewonnen!")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeIn(duration: 0.4).delay(0.35), value: appeared)

                    MangaSpeechBubble(text: funnySaying)
                        .scaleEffect(appeared ? 1 : 0.5)
                        .opacity(appeared ? 1 : 0)
                        .animation(.spring(response: 0.55, dampingFraction: 0.65).delay(0.55), value: appeared)
                        .padding(.horizontal, 24)

                    HStack(spacing: 8) {
                        Text(request.category.emoji)
                        Text(request.title)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.7)).lineLimit(1)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(AnimeTheme.darkCard)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(AnimeTheme.purple.opacity(0.3), lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeIn.delay(0.7), value: appeared)

                    Spacer(minLength: 16)

                    AnimeButton(label: "Fertig ✦", gradient: AnimeTheme.pinkPurple, glowColor: AnimeTheme.pink) {
                        dismiss()
                    }
                    .padding(.horizontal, 28)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeIn.delay(0.85), value: appeared)

                    Spacer(minLength: 30)
                }
            }
        }
        .onAppear { appeared = true }
        .navigationBarBackButtonHidden(true)
    }
}

// MARK: - RequestDetailView (outbox detail with per-member responses)

struct RequestDetailView: View {
    let request: TaskRequest
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var requestVM: RequestViewModel

    var body: some View {
        ZStack {
            AnimeTheme.skyGradient.ignoresSafeArea()
            SparkleView(count: request.isAnswered ? 10 : 4)

            ScrollView {
                VStack(spacing: 22) {
                    // Task header
                    AnimeCard {
                        VStack(spacing: 10) {
                            Text(request.category.emoji).font(.system(size: 52))
                            Text(request.title)
                                .font(.system(size: 22, weight: .black, design: .rounded))
                                .foregroundColor(.white).multilineTextAlignment(.center)
                            if !request.description.isEmpty {
                                Text(request.description)
                                    .font(.subheadline).foregroundColor(.white.opacity(0.55))
                                    .multilineTextAlignment(.center)
                            }
                            Label(request.urgency.rawValue, systemImage: "clock")
                                .font(.caption).foregroundColor(.white.opacity(0.4))
                        }
                        .padding(22)
                    }

                    // Per-member responses
                    AnimeCard {
                        VStack(spacing: 14) {
                            Text("ANTWORTEN")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .foregroundColor(AnimeTheme.pink).tracking(3)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            ForEach(request.recipientIds, id: \.self) { recipientId in
                                let name = authVM.activeHousehold?.memberNames[recipientId] ?? "Unbekannt"
                                let response = request.response(for: recipientId)
                                let saying = request.funnySayings[recipientId]

                                MemberResponseRow(name: name, response: response, saying: saying)
                            }
                        }
                        .padding(20)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Anfrage")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .onAppear {
            if request.isAnswered, let me = FirebaseManager.shared.currentUserId, !request.hasRead(me) {
                Task { await requestVM.markRead(request) }
            }
        }
    }
}

struct MemberResponseRow: View {
    let name: String
    let response: ResponseOption?
    let saying: String?

    @State private var expanded = false

    private var accentColor: Color {
        switch response {
        case .macheIch: return AnimeTheme.yesGreen
        case .macheIchNicht: return AnimeTheme.noRed
        case .macheIchVielleicht: return AnimeTheme.maybeAmber
        case nil: return .white.opacity(0.3)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                if saying != nil { withAnimation(.spring(response: 0.4)) { expanded.toggle() } }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(accentColor.opacity(0.2)).frame(width: 38, height: 38)
                            .overlay(Circle().stroke(accentColor.opacity(0.5), lineWidth: 1.5))
                        Text(String(name.prefix(1)).uppercased())
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundColor(accentColor)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        if let r = response {
                            Text(r.emoji + " " + r.rawValue)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(accentColor)
                        } else {
                            Text("Noch keine Antwort…")
                                .font(.system(size: 13, design: .rounded))
                                .foregroundColor(.white.opacity(0.35))
                        }
                    }
                    Spacer()
                    if saying != nil {
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white.opacity(0.3))
                    }
                }
            }
            .buttonStyle(.plain)

            if expanded, let saying {
                MangaSpeechBubble(text: saying)
                    .padding(.top, 14)
                    .transition(.scale(scale: 0.95, anchor: .top).combined(with: .opacity))
            }
        }
        .padding(14)
        .background(AnimeTheme.midCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(accentColor.opacity(0.25), lineWidth: 1.5))
    }
}
