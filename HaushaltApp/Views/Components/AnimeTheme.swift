import SwiftUI

enum AnimeTheme {
    // MARK: - Palette
    static let pink      = Color(hex: "#FF6B9D")
    static let purple    = Color(hex: "#C44DFF")
    static let cyan      = Color(hex: "#00D4FF")
    static let gold      = Color(hex: "#FFD700")
    static let navy      = Color(hex: "#0D1B2A")
    static let darkCard  = Color(hex: "#1A1F3A")
    static let midCard   = Color(hex: "#252B4A")

    static let yesGreen  = Color(hex: "#39FF14")
    static let noRed     = Color(hex: "#FF3860")
    static let maybeAmber = Color(hex: "#FFB627")

    // MARK: - Gradients
    static var skyGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: "#1A0533"), Color(hex: "#0D1B2A")],
                       startPoint: .top, endPoint: .bottom)
    }

    static var pinkPurple: LinearGradient {
        LinearGradient(colors: [pink, purple], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var cyanPurple: LinearGradient {
        LinearGradient(colors: [cyan, purple], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // MARK: - Typography
    static func title(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 28, weight: .black, design: .rounded))
            .foregroundStyle(LinearGradient(colors: [pink, purple], startPoint: .leading, endPoint: .trailing))
    }

    // MARK: - Shadows / Glows
    static func pinkGlow(radius: CGFloat = 12) -> Shadow {
        Shadow(color: pink.opacity(0.6), radius: radius, x: 0, y: 0)
    }
}

struct Shadow {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

// MARK: - Reusable components

struct AnimeCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AnimeTheme.darkCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                LinearGradient(colors: [AnimeTheme.pink.opacity(0.5), AnimeTheme.purple.opacity(0.3)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 1.5
                            )
                    )
                    .shadow(color: AnimeTheme.purple.opacity(0.25), radius: 16, x: 0, y: 8)
            )
    }
}

struct AnimeButton: View {
    let label: String
    let gradient: LinearGradient
    let glowColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 17, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(gradient)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: glowColor.opacity(0.7), radius: 12, x: 0, y: 0)
        }
        .buttonStyle(.plain)
    }
}

struct SparkleView: View {
    @State private var phase = false
    let count: Int

    private let positions: [(CGFloat, CGFloat, CGFloat, Double)] = (0..<12).map { _ in
        (CGFloat.random(in: 0...1),
         CGFloat.random(in: 0...1),
         CGFloat.random(in: 6...14),
         Double.random(in: 0...2))
    }

    var body: some View {
        GeometryReader { geo in
            ForEach(0..<min(count, positions.count), id: \.self) { i in
                let (rx, ry, size, delay) = positions[i]
                Text("✦")
                    .font(.system(size: size))
                    .foregroundColor(i.isMultiple(of: 2) ? AnimeTheme.pink : AnimeTheme.gold)
                    .opacity(phase ? 0.9 : 0.2)
                    .position(x: rx * geo.size.width, y: ry * geo.size.height)
                    .animation(.easeInOut(duration: 1.4).repeatForever().delay(delay), value: phase)
            }
        }
        .onAppear { phase = true }
        .allowsHitTesting(false)
    }
}

struct MangaSpeechBubble: View {
    let text: String

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(AnimeTheme.navy, lineWidth: 3)
                    )
                Text(text)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(AnimeTheme.navy)
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .padding(20)
            }

            // Tail
            AnimeTheme.navy
                .frame(width: 3, height: 20)
            Circle()
                .fill(AnimeTheme.navy)
                .frame(width: 10, height: 10)
        }
    }
}

// MARK: - Hex color init
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
