import SwiftUI

struct HomeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var requestVM: RequestViewModel
    @State private var selectedTab = 0
    @State private var showCreateRequest = false
    @State private var showSwitcher = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            AnimeTheme.skyGradient.ignoresSafeArea()

            TabView(selection: $selectedTab) {
                InboxView()
                    .tabItem { Label("Eingang", systemImage: "tray.fill") }
                    .badge(requestVM.pendingIncoming.count)
                    .tag(0)

                OutboxView()
                    .tabItem { Label("Gesendet", systemImage: "paperplane.fill") }
                    .badge(requestVM.unreadCount)
                    .tag(1)

                HouseholdInfoView()
                    .tabItem { Label("Haushalt", systemImage: "house.fill") }
                    .tag(2)
            }
            .tint(AnimeTheme.pink)
            .safeAreaInset(edge: .top) {
                HouseholdBanner(showSwitcher: $showSwitcher)
            }

            Button { showCreateRequest = true } label: {
                ZStack {
                    Circle()
                        .fill(AnimeTheme.pinkPurple)
                        .frame(width: 62, height: 62)
                        .shadow(color: AnimeTheme.pink.opacity(0.7), radius: 14)
                    Image(systemName: "plus")
                        .font(.system(size: 26, weight: .black))
                        .foregroundColor(.white)
                }
            }
            .padding(.trailing, 24)
            .padding(.bottom, 90)
        }
        .sheet(isPresented: $showCreateRequest) { CreateRequestView() }
        .sheet(isPresented: $showSwitcher) { HouseholdSwitcherView() }
        .safeAreaInset(edge: .bottom) {
            if authVM.isDemoMode { DemoBanner() }
        }
        .onAppear {
            styleTabBar()
            if let id = authVM.activeHousehold?.id {
                requestVM.startListening(householdId: id)
            }
        }
        .onChange(of: authVM.activeHousehold?.id) { _, newId in
            requestVM.stopListening()
            if let id = newId { requestVM.startListening(householdId: id) }
        }
    }

    private func styleTabBar() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(AnimeTheme.darkCard)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}

// MARK: - Household banner (top of screen)

struct HouseholdBanner: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Binding var showSwitcher: Bool

    var body: some View {
        Button { showSwitcher = true } label: {
            HStack(spacing: 8) {
                Text("🏠")
                Text(authVM.activeHousehold?.name ?? "Kein Haushalt")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AnimeTheme.pink)
                Spacer()
                if authVM.households.count > 1 {
                    Text("\(authVM.households.count) Haushalte")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(AnimeTheme.darkCard.opacity(0.95))
            .overlay(
                Rectangle()
                    .frame(height: 1)
                    .foregroundStyle(
                        LinearGradient(colors: [AnimeTheme.pink.opacity(0.5), AnimeTheme.purple.opacity(0.3)],
                                       startPoint: .leading, endPoint: .trailing)
                    ),
                alignment: .bottom
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Inbox

struct InboxView: View {
    @EnvironmentObject var requestVM: RequestViewModel

    var body: some View {
        NavigationStack {
            ZStack {
                AnimeTheme.skyGradient.ignoresSafeArea()
                if requestVM.pendingIncoming.isEmpty && requestVM.answeredIncoming.isEmpty {
                    AnimeEmptyState(icon: "✨", title: "Alles ruhig", subtitle: "Noch keine Aufgaben für dich.")
                } else {
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            if !requestVM.pendingIncoming.isEmpty {
                                sectionLabel("Warten auf dich 🔔")
                                ForEach(requestVM.pendingIncoming) { req in
                                    NavigationLink(destination: ResponseView(request: req)) {
                                        AnimeRequestCard(request: req)
                                    }.buttonStyle(.plain)
                                }
                            }
                            if !requestVM.answeredIncoming.isEmpty {
                                sectionLabel("Beantwortet")
                                ForEach(requestVM.answeredIncoming) { req in
                                    AnimeRequestCard(request: req).opacity(0.55)
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 8)
                        .padding(.bottom, 100)
                    }
                }
            }
            .navigationTitle("Eingang")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

// MARK: - Outbox

struct OutboxView: View {
    @EnvironmentObject var requestVM: RequestViewModel

    var body: some View {
        NavigationStack {
            ZStack {
                AnimeTheme.skyGradient.ignoresSafeArea()
                if requestVM.outgoing.isEmpty {
                    AnimeEmptyState(icon: "📭", title: "Noch nichts gesendet", subtitle: "Tippe auf ＋ um eine Aufgabe zu schicken.")
                } else {
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(requestVM.outgoing) { req in
                                NavigationLink(destination: RequestDetailView(request: req)) {
                                    AnimeRequestCard(request: req, highlightUnread: true)
                                }.buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 8)
                        .padding(.bottom, 100)
                    }
                }
            }
            .navigationTitle("Meine Anfragen")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

// MARK: - Shared

struct AnimeRequestCard: View {
    let request: TaskRequest
    var highlightUnread: Bool = false
    @EnvironmentObject var requestVM: RequestViewModel

    private var me: String? { FirebaseManager.shared.currentUserId }
    private var hasNewAnswer: Bool {
        guard highlightUnread, let me else { return false }
        return request.isAnswered && !request.hasRead(me)
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(AnimeTheme.midCard).frame(width: 52, height: 52)
                Text(request.category.emoji).font(.title2)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(request.title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white).lineLimit(1)
                HStack(spacing: 6) {
                    Text(request.urgency.emoji + " " + request.urgency.rawValue)
                        .font(.caption).foregroundColor(.white.opacity(0.5))
                    if let me, let r = request.response(for: me) {
                        Text("·").foregroundColor(.white.opacity(0.3))
                        Text(r.emoji + " " + r.rawValue)
                            .font(.caption.bold()).foregroundColor(responseColor(r))
                    } else if !highlightUnread {
                        // incoming pending
                        Text("· \(request.recipientIds.count) Empfänger")
                            .font(.caption).foregroundColor(.white.opacity(0.4))
                    }
                }
            }
            Spacer()
            if request.isPending && !highlightUnread {
                Circle().fill(AnimeTheme.pink).frame(width: 10, height: 10)
                    .shadow(color: AnimeTheme.pink, radius: 4)
            } else if hasNewAnswer {
                Image(systemName: "sparkles").foregroundColor(AnimeTheme.gold).font(.title3)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(hasNewAnswer ? AnimeTheme.purple.opacity(0.18) : AnimeTheme.darkCard)
                .overlay(RoundedRectangle(cornerRadius: 18)
                    .stroke(hasNewAnswer ? AnimeTheme.gold.opacity(0.5) : AnimeTheme.purple.opacity(0.2), lineWidth: 1.5))
        )
        .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
    }

    private func responseColor(_ r: ResponseOption) -> Color {
        switch r {
        case .macheIch: return AnimeTheme.yesGreen
        case .macheIchNicht: return AnimeTheme.noRed
        case .macheIchVielleicht: return AnimeTheme.maybeAmber
        }
    }
}

struct AnimeEmptyState: View {
    let icon: String; let title: String; let subtitle: String
    var body: some View {
        VStack(spacing: 16) {
            Text(icon).font(.system(size: 56))
            Text(title).font(.system(size: 20, weight: .black, design: .rounded)).foregroundColor(.white)
            Text(subtitle).font(.subheadline).foregroundColor(.white.opacity(0.45)).multilineTextAlignment(.center)
        }.padding()
    }
}

// MARK: - Demo banner

struct DemoBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "play.circle.fill").foregroundColor(AnimeTheme.gold)
            Text("DEMO-MODUS")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundColor(AnimeTheme.gold)
                .tracking(2)
            Text("· Keine echten Daten")
                .font(.system(size: 11, design: .rounded))
                .foregroundColor(AnimeTheme.gold.opacity(0.6))
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background(AnimeTheme.gold.opacity(0.12))
        .overlay(Rectangle().frame(height: 1).foregroundColor(AnimeTheme.gold.opacity(0.3)), alignment: .top)
    }
}

private func sectionLabel(_ text: String) -> some View {
    HStack {
        Text(text)
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundColor(.white.opacity(0.45)).textCase(.uppercase).tracking(1.5)
        Spacer()
    }.padding(.top, 8)
}
