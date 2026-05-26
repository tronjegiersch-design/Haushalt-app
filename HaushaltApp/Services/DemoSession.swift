import Foundation

// Static demo data – no Firebase needed.
enum DemoSession {
    static let userId = "demo-user-alex"
    static let partnerId = "demo-user-julia"
    static let mamaId = "demo-user-mama"
    static let papaId = "demo-user-papa"

    static let user = HouseholdUser(
        id: userId,
        name: "Alex",
        householdIds: ["demo-household-wohnung", "demo-household-elternhaus"],
        fcmToken: nil,
        createdAt: Date()
    )

    static let households: [Household] = [
        Household(
            id: "demo-household-wohnung",
            name: "Unsere Wohnung",
            memberIds: [userId, partnerId],
            memberNames: [userId: "Alex", partnerId: "Julia"],
            inviteCode: "DEMO01",
            createdAt: Date()
        ),
        Household(
            id: "demo-household-elternhaus",
            name: "Elternhaus",
            memberIds: [userId, mamaId, papaId],
            memberNames: [userId: "Alex", mamaId: "Mama", papaId: "Papa"],
            inviteCode: "DEMO02",
            createdAt: Date()
        )
    ]

    static let requests: [String: [TaskRequest]] = [
        "demo-household-wohnung": [
            // Pending – Julia wartet auf Alex' Antwort
            TaskRequest(
                id: "demo-req-1",
                householdId: "demo-household-wohnung",
                requesterId: partnerId,
                requesterName: "Julia",
                recipientIds: [userId],
                title: "Geschirrspüler ausräumen",
                description: "Er ist schon seit gestern fertig…",
                category: .putzen,
                urgency: .hoch,
                responses: [:],
                funnySayings: [:],
                readBy: [],
                createdAt: Date().addingTimeInterval(-3600)
            ),
            // Pending – zweite Anfrage von Julia
            TaskRequest(
                id: "demo-req-2",
                householdId: "demo-household-wohnung",
                requesterId: partnerId,
                requesterName: "Julia",
                recipientIds: [userId],
                title: "Einkaufen: Milch & Brot",
                description: "",
                category: .einkaufen,
                urgency: .mittel,
                responses: [:],
                funnySayings: [:],
                readBy: [],
                createdAt: Date().addingTimeInterval(-7200)
            ),
            // Von Alex gesendet – beantwortet, aber noch nicht gelesen
            TaskRequest(
                id: "demo-req-3",
                householdId: "demo-household-wohnung",
                requesterId: userId,
                requesterName: "Alex",
                recipientIds: [partnerId],
                title: "Wäsche in die Maschine",
                description: "Die liegt schon seit Tagen auf dem Haufen.",
                category: .waschen,
                urgency: .sofort,
                responses: [partnerId: ResponseOption.macheIchVielleicht.rawValue],
                funnySayings: [
                    partnerId: "Nach reiflicher Überlegung zwischen 'Mache ich nicht', 'Mache ich vielleicht' und 'Mache ich' habe ich mich für die philosophisch tiefgründigste Option entschieden. 'Wäsche in die Maschine'? Vielleicht. Das Vielleicht ist mein Kunstwerk."
                ],
                readBy: [],
                createdAt: Date().addingTimeInterval(-86400)
            ),
            // Bereits beantwortet und gelesen
            TaskRequest(
                id: "demo-req-4",
                householdId: "demo-household-wohnung",
                requesterId: userId,
                requesterName: "Alex",
                recipientIds: [partnerId],
                title: "Kühlschrank aufräumen",
                description: "",
                category: .putzen,
                urgency: .niedrig,
                responses: [partnerId: ResponseOption.macheIch.rawValue],
                funnySayings: [
                    partnerId: "Historischer Moment! Von allen Optionen – 'Mache ich nicht', 'Mache ich vielleicht' oder 'Mache ich' – wählte ich die heroische Variante. 'Kühlschrank aufräumen' wird erledigt. Bitte in die Geschichtsbücher eintragen."
                ],
                readBy: [userId],
                createdAt: Date().addingTimeInterval(-172800)
            ),
        ],
        "demo-household-elternhaus": [
            TaskRequest(
                id: "demo-req-5",
                householdId: "demo-household-elternhaus",
                requesterId: userId,
                requesterName: "Alex",
                recipientIds: [mamaId, papaId],
                title: "Garten mähen",
                description: "Für das Sommerfest am Wochenende.",
                category: .garten,
                urgency: .hoch,
                responses: [mamaId: ResponseOption.macheIchNicht.rawValue],
                funnySayings: [
                    mamaId: "Drei Optionen lagen vor mir: 'Mache ich' (heroisch, aber anstrengend), 'Mache ich vielleicht' (diplomatisch, aber lügnerisch), 'Mache ich nicht' (ehrlich!). Ich wähle die Ehrlichkeit. 'Garten mähen' – nicht ich."
                ],
                readBy: [],
                createdAt: Date().addingTimeInterval(-43200)
            ),
        ]
    ]
}
