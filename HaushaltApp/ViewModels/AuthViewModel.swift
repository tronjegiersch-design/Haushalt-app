import Foundation
import SwiftUI
import FirebaseAuth

// Describes where in the app flow the user currently is.
enum AppState {
    case loading
    case unauthenticated        // Not logged in → show LoginView
    case needsHousehold         // Logged in, no household yet → show HouseholdSetupView
    case ready                  // Logged in + at least one household → show HomeView
    case demo                   // Demo mode
}

@MainActor
class AuthViewModel: ObservableObject {
    @Published var appState: AppState = .loading
    @Published var currentUser: HouseholdUser?
    @Published var households: [Household] = []
    @Published var activeHousehold: Household?
    @Published var isLoading = false
    @Published var error: String?

    var isDemoMode: Bool { appState == .demo }

    private let firebase = FirebaseManager.shared
    private let appleHandler = AppleSignInHandler()

    var otherMembers: [(id: String, name: String)] {
        guard let h = activeHousehold,
              let me = isDemoMode ? DemoSession.userId : firebase.currentUserId else { return [] }
        return h.memberIds.filter { $0 != me }.map { (id: $0, name: h.memberNames[$0] ?? "Unbekannt") }
    }

    // MARK: - Session restore

    func loadSession() async {
        guard let uid = firebase.currentUserId else {
            appState = .unauthenticated
            return
        }
        do {
            if let user = try await firebase.getUser(id: uid) {
                currentUser = user
                if user.householdIds.isEmpty {
                    appState = .needsHousehold
                } else {
                    households = try await firebase.getHouseholds(ids: user.householdIds)
                    activeHousehold = households.first
                    appState = .ready
                }
            } else {
                // Firebase user exists but no Firestore profile → needs name
                appState = .needsHousehold
            }
        } catch {
            self.error = error.localizedDescription
            appState = .unauthenticated
        }
    }

    // MARK: - E-Mail auth

    func register(name: String, email: String, password: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await firebase.auth.createUser(withEmail: email, password: password)
            try await firebase.createUser(id: result.user.uid, name: name)
            currentUser = HouseholdUser(id: result.user.uid, name: name, householdIds: [], fcmToken: nil, createdAt: Date())
            appState = .needsHousehold
        } catch {
            self.error = friendlyAuthError(error)
        }
    }

    func login(email: String, password: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await firebase.auth.signIn(withEmail: email, password: password)
            if let user = try await firebase.getUser(id: result.user.uid) {
                currentUser = user
                if user.householdIds.isEmpty {
                    appState = .needsHousehold
                } else {
                    households = try await firebase.getHouseholds(ids: user.householdIds)
                    activeHousehold = households.first
                    appState = .ready
                }
            }
        } catch {
            self.error = friendlyAuthError(error)
        }
    }

    func resetPassword(email: String) async {
        do {
            try await firebase.auth.sendPasswordReset(withEmail: email)
        } catch {
            self.error = friendlyAuthError(error)
        }
    }

    // MARK: - Apple Sign-In

    func signInWithApple() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let (uid, appleDisplayName) = try await appleHandler.signIn()
            if let existingUser = try await firebase.getUser(id: uid) {
                // Returning Apple user
                currentUser = existingUser
                if existingUser.householdIds.isEmpty {
                    appState = .needsHousehold
                } else {
                    households = try await firebase.getHouseholds(ids: existingUser.householdIds)
                    activeHousehold = households.first
                    appState = .ready
                }
            } else {
                // First Apple Sign-In – name from Apple or placeholder
                let name = appleDisplayName ?? "Neu"
                try await firebase.createUser(id: uid, name: name)
                currentUser = HouseholdUser(id: uid, name: name, householdIds: [], fcmToken: nil, createdAt: Date())
                appState = .needsHousehold
            }
        } catch {
            if (error as NSError).code == ASAuthorizationError.canceled.rawValue { return }
            self.error = error.localizedDescription
        }
    }

    // MARK: - Household management

    func switchHousehold(to household: Household) { activeHousehold = household }

    func createHousehold(name: String) async {
        if isDemoMode {
            let fakeId = "demo-new-\(UUID().uuidString.prefix(8))"
            let h = Household(id: fakeId, name: name, memberIds: [DemoSession.userId],
                              memberNames: [DemoSession.userId: currentUser?.name ?? "Alex"],
                              inviteCode: "DEMO99", createdAt: Date())
            households.append(h)
            activeHousehold = h
            appState = .ready
            return
        }
        guard let userId = firebase.currentUserId, let userName = currentUser?.name else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let h = try await firebase.createHousehold(name: name, creatorId: userId, creatorName: userName)
            households.append(h)
            activeHousehold = h
            currentUser?.householdIds.append(h.id ?? "")
            appState = .ready
        } catch { self.error = error.localizedDescription }
    }

    func joinHousehold(inviteCode: String) async {
        if isDemoMode { error = "Im Demo-Modus nicht möglich."; return }
        guard let userId = firebase.currentUserId, let userName = currentUser?.name else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let h = try await firebase.joinHousehold(inviteCode: inviteCode.uppercased(), userId: userId, userName: userName)
            if !households.contains(where: { $0.id == h.id }) { households.append(h) }
            activeHousehold = h
            currentUser?.householdIds.append(h.id ?? "")
            appState = .ready
        } catch { self.error = error.localizedDescription }
    }

    func leaveHousehold(_ household: Household) async {
        if isDemoMode {
            households.removeAll { $0.id == household.id }
            if activeHousehold?.id == household.id { activeHousehold = households.first }
            if households.isEmpty { appState = .needsHousehold }
            return
        }
        guard let userId = firebase.currentUserId, let hid = household.id else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            try await firebase.leaveHousehold(householdId: hid, userId: userId)
            households.removeAll { $0.id == hid }
            currentUser?.householdIds.removeAll { $0 == hid }
            if activeHousehold?.id == hid { activeHousehold = households.first }
            if households.isEmpty { appState = .needsHousehold }
        } catch { self.error = error.localizedDescription }
    }

    func signOut() {
        try? firebase.auth.signOut()
        currentUser = nil
        households = []
        activeHousehold = nil
        appState = .unauthenticated
    }

    // MARK: - Demo

    func startDemo() {
        currentUser = DemoSession.user
        households = DemoSession.households
        activeHousehold = DemoSession.households.first
        appState = .demo
    }

    // MARK: - Helper

    private func friendlyAuthError(_ error: Error) -> String {
        let code = (error as NSError).code
        switch code {
        case 17007: return "Diese E-Mail-Adresse ist bereits registriert."
        case 17008: return "Bitte gib eine gültige E-Mail-Adresse ein."
        case 17009: return "Falsches Passwort. Bitte erneut versuchen."
        case 17011: return "Kein Account mit dieser E-Mail-Adresse gefunden."
        case 17026: return "Das Passwort muss mindestens 6 Zeichen lang sein."
        default: return error.localizedDescription
        }
    }
}

// Import needed for Apple error code check
import AuthenticationServices
