import Foundation

/// What can go wrong on the way back into an account (`AppError.recovery`): the password reset's failures, the
/// two an emailed confirmation code meets as well, and the account the pool lets nobody into; copy in
/// `ErrorMessageMapper+Recovery.swift`.
nonisolated enum RecoveryFailure: Equatable, Sendable, CaseIterable {
    /// The emailed code is past its time, used already or replaced by a newer one: only a new code helps.
    case codeExpired
    /// A confirm or a resend for an account whose address is confirmed already: nothing is left to confirm, the way
    /// in is the password or its reset.
    case alreadyConfirmed
    /// The pool refused the new password although the form's own rule let it through.
    case passwordNotAccepted
    /// A reset asked for with no valid address typed: judged on the device, nothing is sent.
    case emailNeeded
    /// Asking for a reset or confirming one failed for a reason without copy of its own.
    case resetFailed
    /// The pool refuses the account itself, at a sign-in or a reset, whatever is typed: it holds it switched
    /// off, which is a suspension or a deletion under way, and does not say which.
    case accountDisabled
    /// The new password had no answer within the step's deadline (`AppConfig.Auth.stepDeadline`): the request is
    /// still out, and the pool may have taken the password all the same.
    case resetUnanswered
}
