import Foundation

/// What `SessionController` answers to "Resend code" on a confirmation's step. `.alreadyConfirmed`: nothing is left
/// to confirm (an earlier confirmation landed and its answer was lost); the popup said so, and the form returns to
/// sign-in with its fields kept.
nonisolated enum CodeResendOutcome: Hashable, Sendable {
    case sent
    case alreadyConfirmed
    case failed
}
