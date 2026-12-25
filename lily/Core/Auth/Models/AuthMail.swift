import Foundation

/// The mails the pool sends for the email form, told apart because each has its own pause
/// (`AppConfig.Auth.mailPause`): a confirmation's code, and a password reset's.
nonisolated enum AuthMail: Hashable, Sendable {
    case confirmation
    case passwordReset
}

/// A mail the pool was asked for: which, and to which address as the pool reads it. Each has its own pause.
nonisolated struct SentAuthMail: Hashable, Sendable {
    let kind: AuthMail
    let address: String
}
