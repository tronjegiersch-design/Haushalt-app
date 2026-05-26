import SwiftUI

struct ResponseView: View {
    let request: TaskRequest
    @EnvironmentObject var requestVM: RequestViewModel
    @State private var chosenOption: ResponseOption?
    @State private var generatedSaying: String?
    @State private var showSaying = false

    var body: some View {
        ZStack {
            AnimeTheme.skyGradient.ignoresSafeArea()
            SparkleView(count: 8)

            if showSaying, let option = chosenOption, let saying = generatedSaying {
                FunnySayingView(request: request, selectedOption: option, funnySaying: saying)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.8).combined(with: .opacity),
                        removal: .opacity
                    ))
            } else {
                chooseView
                    .transition(.opacity)
            }

            if requestVM.isGeneratingSaying {
                Color.black.opacity(0.6).ignoresSafeArea()
                VStack(spacing: 20) {
                    AnimeLoadingView(message: "KI denkt nach…")
                    Text("Generiere lustigen Spruch ✨")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
        }
        .animation(.spring(response: 0.5), value: showSaying)
        .navigationBarBackButtonHidden(showSaying)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private var chooseView: some View {
        ScrollView {
            VStack(spacing: 28) {
                // Task header card
                AnimeCard {
                    VStack(spacing: 10) {
                        Text(request.category.emoji).font(.system(size: 52))
                        Text(request.title)
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                        if !request.description.isEmpty {
                            Text(request.description)
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.55))
                                .multilineTextAlignment(.center)
                        }
                        HStack(spacing: 6) {
                            Text(request.urgency.emoji + " " + request.urgency.rawValue)
                            Text("·")
                            Text("von \(request.requesterName)")
                        }
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.4))
                    }
                    .padding(22)
                }

                VStack(spacing: 6) {
                    Text("✦  DEINE ANTWORT  ✦")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(AnimeTheme.pink.opacity(0.7))
                        .tracking(3)
                    Text("Was sagst du dazu?")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }

                VStack(spacing: 14) {
                    BigResponseButton(
                        option: .macheIch,
                        gradient: LinearGradient(colors: [AnimeTheme.yesGreen, Color(hex: "#00A86B")],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                        glow: AnimeTheme.yesGreen
                    ) { respond(with: .macheIch) }

                    BigResponseButton(
                        option: .macheIchVielleicht,
                        gradient: LinearGradient(colors: [AnimeTheme.maybeAmber, Color(hex: "#FF8C00")],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                        glow: AnimeTheme.maybeAmber
                    ) { respond(with: .macheIchVielleicht) }

                    BigResponseButton(
                        option: .macheIchNicht,
                        gradient: LinearGradient(colors: [AnimeTheme.noRed, Color(hex: "#C0000A")],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                        glow: AnimeTheme.noRed
                    ) { respond(with: .macheIchNicht) }
                }
            }
            .padding(20)
            .padding(.bottom, 40)
        }
    }

    private func respond(with option: ResponseOption) {
        chosenOption = option
        Task {
            let saying = await requestVM.respond(to: request, with: option)
            if let s = saying {
                generatedSaying = s
                withAnimation { showSaying = true }
            }
        }
    }
}

struct BigResponseButton: View {
    let option: ResponseOption
    let gradient: LinearGradient
    let glow: Color
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(.white.opacity(0.15))
                        .frame(width: 56, height: 56)
                    Text(option.emoji).font(.system(size: 30))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(option.rawValue)
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(gradient)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: glow.opacity(0.55), radius: pressed ? 6 : 16, x: 0, y: pressed ? 2 : 6)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(.white.opacity(0.2), lineWidth: 1)
            )
            .scaleEffect(pressed ? 0.96 : 1)
        }
        .buttonStyle(.plain)
        ._onButtonGesture(pressing: { pressed = $0 }, perform: {})
    }
}
