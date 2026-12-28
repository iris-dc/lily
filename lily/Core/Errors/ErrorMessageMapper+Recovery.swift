import Foundation

/// Copy for the way back into an account: a forgotten password's reset, and an address that needs no confirming;
/// `authMessage(for:)` chains here, and what is not recovery's goes on to the transport's copy.
nonisolated extension ErrorMessageMapper {
    static func recoveryMessage(for error: AppError) -> ErrorMessage {
        guard case .recovery(let failure) = error else { return transportMessage(for: error) }
        return message(for: failure)
    }

    /// Exhaustive on purpose: a new failure does not compile until it has copy.
    private static func message(for failure: RecoveryFailure) -> ErrorMessage {
        switch failure {
        case .codeExpired:
            ErrorMessage(title: localized("That code has expired"), body: localized("Ask for a new code and enter that one."))
        case .alreadyConfirmed:
            ErrorMessage(title: localized("Email already confirmed"),
                         body: localized("Sign in with your password, or reset it if you've forgotten it."))
        case .passwordNotAccepted:
            ErrorMessage(title: localized("Choose another password"),
                         body: localized("That password can't be used. Try a different one."))
        case .emailNeeded:
            ErrorMessage(title: localized("Enter your email first"),
                         body: localized("Type the email of your account, then ask for the reset again."))
        case .resetFailed:
            ErrorMessage(title: localized("Couldn't reset your password"), body: localized("Please try again in a moment."))
        case .accountDisabled:
            ErrorMessage(title: localized("This account can't sign in"), body: accountDisabledBody)
        case .resetUnanswered:
            // The pool may have taken the password before its answer was lost: the way in is then the sign-in.
            ErrorMessage(title: unansweredTitle, body: [
                unansweredBody,
                localized("If it went through, sign in with your new password.")
            ].joined(separator: " "))
        }
    }

    /// Reads true of both accounts the pool holds switched off, a suspended one and one being deleted; the
    /// address is where a suspension is appealed, the contact form being out of reach without a session.
    private static var accountDisabledBody: String {
        let support = AppConfig.Moderation.supportEmail
        return localized("It was suspended or is being deleted. To appeal a suspension, write to \(support).")
    }

    /// A step that had no answer within its deadline: said as it is, the request may still be on its way.
    static var unansweredTitle: String { localized("Taking longer than usual") }
    static var unansweredBody: String { localized("There's no answer yet. Wait a moment and try again, or go back.") }
}
