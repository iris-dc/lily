import Foundation

/// What a token read answers: the token, or why there is none. A signed-in caller's request is sent only with a
/// token, so the reason is what the caller is told.
nonisolated enum AccessToken: Hashable, Sendable, CustomStringConvertible {
    case token(String)
    /// The pool could not be asked, or did not answer as itself (no route to it, a limit, a fault of its own or
    /// of Amplify's): nothing says the session is over, and a later read may bring a token.
    case unavailable
    /// The pool holds no session it will give a token for: nobody is signed in there, or it refused to refresh.
    /// For a signed-in user that is the session's end.
    case noSession

    /// The token to send, `nil` where there is none.
    var value: String? {
        guard case .token(let token) = self else { return nil }
        return token
    }

    /// Never the token itself, so an answer written into a log line gives nothing away.
    var description: String {
        switch self {
        case .token: "a token"
        case .unavailable: "unavailable"
        case .noSession: "no session"
        }
    }
}
