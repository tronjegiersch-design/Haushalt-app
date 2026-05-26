import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authVM: AuthViewModel

    var body: some View {
        Group {
            switch authVM.appState {
            case .loading:
                SplashView()
            case .unauthenticated:
                LoginView()
            case .needsHousehold:
                HouseholdSetupView()
            case .ready, .demo:
                HomeView()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: authVM.appState)
    }
}

struct SplashView: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            AnimeTheme.skyGradient.ignoresSafeArea()
            SparkleView(count: 8)
            VStack(spacing: 16) {
                Text("🏠")
                    .font(.system(size: 80))
                    .scaleEffect(pulse ? 1.08 : 1.0)
                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: pulse)
                    .shadow(color: AnimeTheme.pink.opacity(0.6), radius: 20)
                AnimeLoadingView(message: "Lädt…")
            }
        }
        .onAppear { pulse = true }
    }
}
