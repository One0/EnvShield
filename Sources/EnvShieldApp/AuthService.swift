import Foundation
import LocalAuthentication

public enum AuthError: Error, LocalizedError {
    case unavailable(String)
    case failed(String)

    public var errorDescription: String? {
        switch self {
        case .unavailable(let reason):
            return "Autoryzacja systemowa jest niedostępna: \(reason)"
        case .failed(let reason):
            return "Nie udało się potwierdzić tożsamości: \(reason)"
        }
    }
}

public struct AuthService: Sendable {
    public init() {}

    public func authenticate(reason: String = "Odblokuj sekrety w EnvShield") async throws -> Bool {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            throw AuthError.unavailable(error?.localizedDescription ?? "Brak obsługiwanej metody logowania.")
        }

        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch {
            throw AuthError.failed(error.localizedDescription)
        }
    }
}
