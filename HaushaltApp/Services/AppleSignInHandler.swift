import Foundation
import AuthenticationServices
import CryptoKit
import FirebaseAuth

// Handles the Apple Sign-In flow and Firebase credential exchange.
@MainActor
class AppleSignInHandler: NSObject, ObservableObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {

    private var continuation: CheckedContinuation<ASAuthorization, Error>?
    private var currentNonce: String?

    func signIn() async throws -> (uid: String, name: String?) {
        let nonce = randomNonceString()
        currentNonce = nonce

        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)

        let auth = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<ASAuthorization, Error>) in
            self.continuation = cont
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
        }

        guard let appleCredential = auth.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = appleCredential.identityToken,
              let tokenString = String(data: tokenData, encoding: .utf8)
        else { throw AuthError.appleCredentialInvalid }

        let credential = OAuthProvider.appleCredential(
            withIDToken: tokenString,
            rawNonce: nonce,
            fullName: appleCredential.fullName
        )
        let result = try await Auth.auth().signIn(with: credential)

        // Apple only sends the name on first sign-in
        let name: String?
        if let first = appleCredential.fullName?.givenName {
            name = [first, appleCredential.fullName?.familyName].compactMap { $0 }.joined(separator: " ")
        } else {
            name = nil
        }

        return (uid: result.user.uid, name: name)
    }

    // MARK: - ASAuthorizationControllerDelegate

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        continuation?.resume(returning: authorization)
        continuation = nil
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        continuation?.resume(throwing: error)
        continuation = nil
    }

    // MARK: - ASAuthorizationControllerPresentationContextProviding

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }

    // MARK: - Crypto helpers

    private func randomNonceString(length: Int = 32) -> String {
        var randomBytes = [UInt8](repeating: 0, count: length)
        _ = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)
        return randomBytes.map { String(format: "%02x", $0) }.joined()
    }

    private func sha256(_ input: String) -> String {
        let data = Data(input.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}

enum AuthError: LocalizedError {
    case appleCredentialInvalid
    case noDisplayName

    var errorDescription: String? {
        switch self {
        case .appleCredentialInvalid: return "Apple Sign-In fehlgeschlagen. Bitte erneut versuchen."
        case .noDisplayName: return "Kein Name vorhanden."
        }
    }
}
