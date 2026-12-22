import Foundation

/// Copy for Premium; `accountMessage(for:)` chains here, and what is not Premium's goes on to `photoMessage(for:)`.
/// A purchase the caller closed is no error and never arrives.
nonisolated extension ErrorMessageMapper {
    static func premiumMessage(for error: AppError) -> ErrorMessage {
        guard case .premium(let failure) = error else { return photoMessage(for: error) }
        return message(for: failure)
    }

    /// Exhaustive on purpose: a new failure does not compile until it has copy.
    private static func message(for failure: PremiumFailure) -> ErrorMessage {
        switch failure {
        case .unavailable:
            ErrorMessage(title: localized("Premium isn't available right now"), body: localized("Please try again in a moment."))
        case .purchaseFailed:
            ErrorMessage(title: localized("Couldn't complete your purchase"),
                         body: localized("Nothing was charged. Please try again."))
        case .activationFailed:
            ErrorMessage(title: localized("Premium isn't active yet"),
                         body: localized("""
                         Your purchase went through. We'll finish activating it automatically, \
                         and you won't be charged again.
                         """))
        case .notVerified:
            ErrorMessage(title: localized("We couldn't confirm your purchase"),
                         body: localized("Please try again in a moment, or contact us from Profile."))
        case .notYours:
            ErrorMessage(title: localized("This subscription belongs to another account"),
                         body: localized("It was bought for a different account. Sign in to that account to use it."))
        case .nothingToRestore:
            ErrorMessage(title: localized("Nothing to restore"),
                         body: localized("This Apple account holds no Premium bought for this iskra account."))
        }
    }
}
