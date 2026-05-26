import Foundation
import FirebaseCore
import FirebaseFirestore
import FirebaseAuth
import FirebaseMessaging

@MainActor
class FirebaseManager: ObservableObject {
    static let shared = FirebaseManager()
    let db = Firestore.firestore()
    let auth = Auth.auth()

    private init() {}

    var currentUserId: String? { auth.currentUser?.uid }

    // MARK: - Auth

    func signInAnonymously() async throws -> FirebaseAuth.User {
        try await auth.signInAnonymously().user
    }

    // MARK: - Users

    func createUser(id: String, name: String) async throws {
        let user = HouseholdUser(id: id, name: name, householdIds: [], fcmToken: nil, createdAt: Date())
        try db.collection("users").document(id).setData(from: user)
    }

    func getUser(id: String) async throws -> HouseholdUser? {
        let doc = try await db.collection("users").document(id).getDocument()
        return try? doc.data(as: HouseholdUser.self)
    }

    func updateFCMToken(_ token: String, for userId: String) async throws {
        try await db.collection("users").document(userId).updateData(["fcmToken": token])
    }

    // MARK: - Households

    func createHousehold(name: String, creatorId: String, creatorName: String) async throws -> Household {
        let household = Household(
            name: name,
            memberIds: [creatorId],
            memberNames: [creatorId: creatorName],
            inviteCode: generateInviteCode(),
            createdAt: Date()
        )
        let ref = try db.collection("households").addDocument(from: household)
        // Append new householdId to user's array
        try await db.collection("users").document(creatorId).updateData([
            "householdIds": FieldValue.arrayUnion([ref.documentID])
        ])
        var created = household
        created.id = ref.documentID
        return created
    }

    func joinHousehold(inviteCode: String, userId: String, userName: String) async throws -> Household {
        let query = try await db.collection("households")
            .whereField("inviteCode", isEqualTo: inviteCode)
            .getDocuments()

        guard let doc = query.documents.first else { throw HaushaltError.householdNotFound }
        var household = try doc.data(as: Household.self)
        guard !household.memberIds.contains(userId) else { throw HaushaltError.alreadyMember }

        let hid = doc.documentID
        try await db.collection("households").document(hid).updateData([
            "memberIds": FieldValue.arrayUnion([userId]),
            "memberNames.\(userId)": userName
        ])
        try await db.collection("users").document(userId).updateData([
            "householdIds": FieldValue.arrayUnion([hid])
        ])

        household.memberIds.append(userId)
        household.memberNames[userId] = userName
        return household
    }

    func getHousehold(id: String) async throws -> Household? {
        let doc = try await db.collection("households").document(id).getDocument()
        return try? doc.data(as: Household.self)
    }

    func getHouseholds(ids: [String]) async throws -> [Household] {
        guard !ids.isEmpty else { return [] }
        // Firestore whereIn supports up to 30 items
        let chunks = stride(from: 0, to: ids.count, by: 30).map { Array(ids[$0..<min($0+30, ids.count)]) }
        var results: [Household] = []
        for chunk in chunks {
            let snap = try await db.collection("households")
                .whereField(FieldPath.documentID(), in: chunk)
                .getDocuments()
            results += snap.documents.compactMap { try? $0.data(as: Household.self) }
        }
        return results
    }

    func leaveHousehold(householdId: String, userId: String) async throws {
        try await db.collection("households").document(householdId).updateData([
            "memberIds": FieldValue.arrayRemove([userId]),
            "memberNames.\(userId)": FieldValue.delete()
        ])
        try await db.collection("users").document(userId).updateData([
            "householdIds": FieldValue.arrayRemove([householdId])
        ])
    }

    // MARK: - Requests

    func createRequest(_ request: TaskRequest) async throws -> String {
        let ref = try db.collection("requests").addDocument(from: request)
        return ref.documentID
    }

    func respondToRequest(id: String, responderId: String, response: ResponseOption, funnySaying: String) async throws {
        try await db.collection("requests").document(id).updateData([
            "responses.\(responderId)": response.rawValue,
            "funnySayings.\(responderId)": funnySaying
        ])
    }

    func markAsRead(requestId: String, userId: String) async throws {
        try await db.collection("requests").document(requestId).updateData([
            "readBy": FieldValue.arrayUnion([userId])
        ])
    }

    func listenToRequests(householdId: String, completion: @escaping ([TaskRequest]) -> Void) -> ListenerRegistration {
        db.collection("requests")
            .whereField("householdId", isEqualTo: householdId)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, _ in
                let requests = snapshot?.documents.compactMap { try? $0.data(as: TaskRequest.self) } ?? []
                completion(requests)
            }
    }

    // MARK: - Helpers

    private func generateInviteCode() -> String {
        let chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }
}

enum HaushaltError: LocalizedError {
    case householdNotFound
    case alreadyMember

    var errorDescription: String? {
        switch self {
        case .householdNotFound: return "Kein Haushalt mit diesem Code gefunden."
        case .alreadyMember: return "Du bist bereits Mitglied dieses Haushalts."
        }
    }
}
