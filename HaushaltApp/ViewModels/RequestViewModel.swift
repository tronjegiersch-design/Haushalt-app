import Foundation
import FirebaseFirestore

@MainActor
class RequestViewModel: ObservableObject {
    @Published var requests: [TaskRequest] = []
    @Published var isLoading = false
    @Published var isGeneratingSaying = false
    @Published var error: String?

    private let firebase = FirebaseManager.shared
    private var listener: ListenerRegistration?

    private var isDemoMode: Bool { authVM?.isDemoMode ?? false }
    private var currentUserId: String? {
        isDemoMode ? DemoSession.userId : firebase.currentUserId
    }

    weak var authVM: AuthViewModel?

    var pendingIncoming: [TaskRequest] {
        guard let me = currentUserId else { return [] }
        return requests.filter { $0.recipientIds.contains(me) && $0.response(for: me) == nil && $0.requesterId != me }
    }

    var answeredIncoming: [TaskRequest] {
        guard let me = currentUserId else { return [] }
        return requests.filter { $0.recipientIds.contains(me) && $0.response(for: me) != nil && $0.requesterId != me }
    }

    var outgoing: [TaskRequest] {
        guard let me = currentUserId else { return [] }
        return requests.filter { $0.requesterId == me }
    }

    var unreadCount: Int {
        guard let me = currentUserId else { return 0 }
        return outgoing.filter { $0.isAnswered && !$0.hasRead(me) }.count
    }

    // MARK: - Listener

    func startListening(householdId: String) {
        if isDemoMode {
            requests = DemoSession.requests[householdId] ?? []
            return
        }
        listener?.remove()
        listener = firebase.listenToRequests(householdId: householdId) { [weak self] reqs in
            self?.requests = reqs
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
        requests = []
    }

    // MARK: - Create

    func createRequest(
        title: String,
        description: String,
        category: TaskCategory,
        urgency: Urgency,
        recipientIds: [String],
        householdId: String,
        requesterName: String
    ) async {
        if isDemoMode {
            let req = TaskRequest(
                id: "demo-new-\(UUID().uuidString.prefix(6))",
                householdId: householdId,
                requesterId: DemoSession.userId,
                requesterName: requesterName,
                recipientIds: recipientIds,
                title: title,
                description: description,
                category: category,
                urgency: urgency,
                responses: [:],
                funnySayings: [:],
                readBy: [],
                createdAt: Date()
            )
            requests.insert(req, at: 0)
            return
        }
        guard let userId = currentUserId else { return }
        isLoading = true
        defer { isLoading = false }
        let request = TaskRequest(
            householdId: householdId,
            requesterId: userId,
            requesterName: requesterName,
            recipientIds: recipientIds,
            title: title,
            description: description,
            category: category,
            urgency: urgency,
            responses: [:],
            funnySayings: [:],
            readBy: [],
            createdAt: Date()
        )
        do {
            _ = try await firebase.createRequest(request)
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Respond

    func respond(to request: TaskRequest, with option: ResponseOption) async -> String? {
        if isDemoMode {
            isGeneratingSaying = true
            // Simulate network delay
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            isGeneratingSaying = false
            let saying = demoSaying(for: option, taskTitle: request.title)
            updateLocalRequest(id: request.id, responderId: DemoSession.userId, option: option, saying: saying)
            return saying
        }
        guard let id = request.id, let me = currentUserId else { return nil }
        isGeneratingSaying = true
        defer { isGeneratingSaying = false }
        do {
            let saying = try await FunnySayingService.generate(
                for: option, taskTitle: request.title, requesterName: request.requesterName
            )
            try await firebase.respondToRequest(id: id, responderId: me, response: option, funnySaying: saying)
            return saying
        } catch {
            self.error = error.localizedDescription
            return nil
        }
    }

    func markRead(_ request: TaskRequest) async {
        guard let me = currentUserId else { return }
        if isDemoMode {
            if let i = requests.firstIndex(where: { $0.id == request.id }) {
                var updated = requests[i]
                if !updated.readBy.contains(me) { updated.readBy.append(me) }
                requests[i] = updated
            }
            return
        }
        guard let id = request.id else { return }
        try? await firebase.markAsRead(requestId: id, userId: me)
    }

    // MARK: - Demo helpers

    private func demoSaying(for option: ResponseOption, taskTitle: String) -> String {
        switch option {
        case .macheIch:
            return "Nach reiflicher Überlegung zwischen 'Mache ich nicht', 'Mache ich vielleicht' und 'Mache ich' habe ich mich für die radikalste Option entschieden: Ich mache '\(taskTitle)'. Bitte keine Zeugen."
        case .macheIchNicht:
            return "Ich habe alle Optionen abgewogen: 'Mache ich' (nein), 'Mache ich vielleicht' (auch nein), 'Mache ich nicht' (Gewinner!). '\(taskTitle)' ist wunderbar so wie es ist – unerledigt."
        case .macheIchVielleicht:
            return "'Mache ich' war zu eindeutig. 'Mache ich nicht' war zu mutig. Also: 'Mache ich vielleicht'. '\(taskTitle)' schwebt nun zwischen erledigt und nicht erledigt. Schrödingers Haushaltsaufgabe."
        }
    }

    private func updateLocalRequest(id: String?, responderId: String, option: ResponseOption, saying: String) {
        guard let id, let i = requests.firstIndex(where: { $0.id == id }) else { return }
        var updated = requests[i]
        updated.responses[responderId] = option.rawValue
        updated.funnySayings[responderId] = saying
        requests[i] = updated
    }
}
