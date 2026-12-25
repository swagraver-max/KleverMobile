import Foundation
import Combine
import AuthenticationServices
import UIKit

struct AppleAccountInfo {
    let userID: String
    let name: String
    let email: String
}

/// Runs the native "Sign in with Apple" sheet (Face ID / Touch ID / Apple ID password).
final class AppleSignInCoordinator: NSObject, ObservableObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private var completion: ((Result<AppleAccountInfo, Error>) -> Void)?
    private var controller: ASAuthorizationController?

    func start(completion: @escaping (Result<AppleAccountInfo, Error>) -> Void) {
        self.completion = completion
        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        self.controller = controller
        controller.performRequests()
    }

    func refreshCredentialState(userID: String, completion: @escaping (ASAuthorizationAppleIDProvider.CredentialState) -> Void) {
        let provider = ASAuthorizationAppleIDProvider()
        provider.getCredentialState(forUserID: userID) { state, _ in
            DispatchQueue.main.async {
                completion(state)
            }
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            let error = NSError(
                domain: "KleverAppleSignIn",
                code: -2,
                userInfo: [NSLocalizedDescriptionKey: "Неизвестный ответ Apple"]
            )
            finish(.failure(error))
            return
        }
        let formatter = PersonNameComponentsFormatter()
        let name = credential.fullName.map { formatter.string(from: $0) } ?? ""
        let info = AppleAccountInfo(userID: credential.user, name: name, email: credential.email ?? "")
        finish(.success(info))
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        finish(.failure(error))
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let keyWindow = scenes.flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) {
            return keyWindow
        }
        if let anyWindow = scenes.flatMap({ $0.windows }).first {
            return anyWindow
        }
        return UIWindow()
    }

    private func finish(_ result: Result<AppleAccountInfo, Error>) {
        DispatchQueue.main.async {
            let callback = self.completion
            self.completion = nil
            self.controller = nil
            callback?(result)
        }
    }
}
