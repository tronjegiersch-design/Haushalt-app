import Foundation
import FirebaseFirestore

enum TaskCategory: String, CaseIterable, Codable {
    case kochen = "Kochen"
    case putzen = "Putzen"
    case einkaufen = "Einkaufen"
    case reparatur = "Reparatur"
    case garten = "Garten"
    case waschen = "Waschen"
    case sonstiges = "Sonstiges"

    var emoji: String {
        switch self {
        case .kochen: return "🍳"
        case .putzen: return "🧹"
        case .einkaufen: return "🛒"
        case .reparatur: return "🔧"
        case .garten: return "🌱"
        case .waschen: return "👕"
        case .sonstiges: return "📋"
        }
    }
}

enum Urgency: String, CaseIterable, Codable {
    case niedrig = "Irgendwann mal"
    case mittel = "Diese Woche"
    case hoch = "Heute noch"
    case sofort = "JETZT SOFORT"

    var emoji: String {
        switch self {
        case .niedrig: return "🐢"
        case .mittel: return "🚶"
        case .hoch: return "🏃"
        case .sofort: return "🚨"
        }
    }
}

enum ResponseOption: String, Codable {
    case macheIch = "Mache ich"
    case macheIchNicht = "Mache ich nicht"
    case macheIchVielleicht = "Mache ich vielleicht"

    var emoji: String {
        switch self {
        case .macheIch: return "✅"
        case .macheIchNicht: return "❌"
        case .macheIchVielleicht: return "🤔"
        }
    }
}

struct TaskRequest: Identifiable, Codable {
    @DocumentID var id: String?
    var householdId: String
    var requesterId: String
    var requesterName: String
    var recipientIds: [String]          // gezielt ausgewählte Empfänger
    var title: String
    var description: String
    var category: TaskCategory
    var urgency: Urgency
    // Antworten pro Empfänger: userId → ResponseOption
    var responses: [String: String]
    var funnySayings: [String: String]  // userId → Spruch
    var readBy: [String]                // userIds die es gelesen haben
    var createdAt: Date

    var isPending: Bool { responses.isEmpty }
    var isAnswered: Bool { !responses.isEmpty }

    func response(for userId: String) -> ResponseOption? {
        guard let raw = responses[userId] else { return nil }
        return ResponseOption(rawValue: raw)
    }

    func hasRead(_ userId: String) -> Bool { readBy.contains(userId) }
}
