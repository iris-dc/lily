import Foundation

/// One thing asked of the pool: the step and what was typed for it. Two that are equal are one request, so a
/// repeat made while the first is still on its way waits for that answer instead of asking again.
nonisolated struct AuthRequest: Hashable, Sendable, CustomStringConvertible {
    enum Step: String, Sendable {
        case signIn = "sign-in"
        case signUp = "sign-up"
        case confirmation
        case resend
        case resetRequest = "reset request"
        case newPassword = "new password"
    }

    let step: Step
    let provider: AuthProvider.Kind
    /// The address as the pool reads it, then whatever else was typed (a password, a code).
    private let typed: [String]

    static func signIn(_ provider: AuthProvider) -> AuthRequest {
        guard case .email(let credentials) = provider else {
            return AuthRequest(step: .signIn, provider: provider.kind, typed: [])
        }
        return email(.signIn, credentials.email, credentials.password)
    }

    static func signUp(_ credentials: EmailCredentials) -> AuthRequest {
        email(.signUp, credentials.email, credentials.password)
    }

    static func confirmation(_ credentials: EmailCredentials, code: String) -> AuthRequest {
        email(.confirmation, credentials.email, code, credentials.password)
    }

    static func resend(email address: String) -> AuthRequest {
        email(.resend, address)
    }

    static func resetRequest(email address: String) -> AuthRequest {
        email(.resetRequest, address)
    }

    static func newPassword(_ credentials: EmailCredentials, code: String) -> AuthRequest {
        email(.newPassword, credentials.email, code, credentials.password)
    }

    /// The step alone, so that what was typed never reaches a log line.
    var description: String { step.rawValue }

    /// What the popup says when the step's deadline passes with no answer: a new password may have been taken
    /// all the same, and its popup says what to do then.
    var unansweredError: AppError {
        step == .newPassword ? .recovery(.resetUnanswered) : .authTimedOut
    }

    private static func email(_ step: Step, _ address: String, _ rest: String...) -> AuthRequest {
        AuthRequest(step: step, provider: .email, typed: [address.trimmed.lowercased()] + rest)
    }
}

/// A request that has not ended: on its way to the pool, or waiting behind the one that is. `work` is the
/// attempt's whole run and answers the step's own outcome; cancelled, its answer is dropped when it comes.
nonisolated struct AuthFlight: Sendable {
    let id: UUID
    let request: AuthRequest
    let work: Task<any Sendable, Never>
    /// Whether it was made behind a sign-out or an earlier request, whose end it waits for before it is sent.
    let waitsItsTurn: Bool
}
