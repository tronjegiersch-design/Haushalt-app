import Foundation
import FirebaseFirestore

struct HouseholdUser: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var householdIds: [String]      // mehrere Haushalte möglich
    var fcmToken: String?
    var createdAt: Date

    var isInAnyHousehold: Bool { !householdIds.isEmpty }
}

struct Household: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var memberIds: [String]         // kein Limit mehr
    var memberNames: [String: String] // userId → name (für Empfänger-Anzeige ohne Extra-Query)
    var inviteCode: String
    var createdAt: Date
}
