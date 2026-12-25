import Foundation

/// A sign-out's result without Amplify's types, and what it means to its caller. A partial one (tokens not
/// revoked at the pool) still ended the session on the device, which is all a sign-out of this device needs; one
/// meant to end every session failed unless the pool's own sign-out of them went through, and a result that
/// cannot be read is no proof that it did.
nonisolated enum SignOutVerdict: Equatable, Sendable {
    case complete
    /// `globalRefusal` is the pool's refusal to sign the account out everywhere, when it refused.
    case partial(globalRefusal: CognitoClientError?)
    case failed(CognitoClientError)
    /// Not one of Cognito's results.
    case unreadable

    func failure(everywhere: Bool) -> CognitoClientError? {
        switch self {
        case .failed(let error): error
        case .partial(let refusal?) where everywhere: refusal
        case .unreadable where everywhere: .other("The sign-out's result could not be read")
        case .complete, .partial, .unreadable: nil
        }
    }
}
