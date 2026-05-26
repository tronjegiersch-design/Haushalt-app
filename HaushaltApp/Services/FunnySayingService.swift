import Foundation
import FirebaseFunctions

struct FunnySayingService {

    static func generate(
        for response: ResponseOption,
        taskTitle: String,
        requesterName: String
    ) async throws -> String {
        let functions = Functions.functions(region: "europe-west1")
        let callable = functions.httpsCallable("generateFunnySaying")

        let result = try await callable.call([
            "response": response.rawValue,
            "taskTitle": taskTitle,
            "requesterName": requesterName,
        ])

        guard let data = result.data as? [String: Any],
              let saying = data["saying"] as? String
        else {
            throw FunnySayingError.invalidResponse
        }

        return saying
    }
}

enum FunnySayingError: LocalizedError {
    case invalidResponse

    var errorDescription: String? {
        "Die KI hat keine Antwort geliefert. Bitte versuche es erneut."
    }
}
