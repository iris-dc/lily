import Foundation

/// Copy for profile photos and coach photos; `premiumMessage(for:)` chains here, and what is not a photo's goes on
/// to `eventRemovalMessage(for:)`, the last of the failures told apart by a type of their own.
nonisolated extension ErrorMessageMapper {
    static func photoMessage(for error: AppError) -> ErrorMessage {
        guard case .photo(let failure) = error else { return eventRemovalMessage(for: error) }
        return message(for: failure)
    }

    /// Exhaustive on purpose: a new failure does not compile until it has copy.
    private static func message(for failure: PhotoFailure) -> ErrorMessage {
        switch failure {
        case .disabled:
            ErrorMessage(title: localized("Photos aren't available right now"), body: localized("Please try again later."))
        case .tooLarge:
            ErrorMessage(title: localized("This photo is too large"), body: localized("Please choose another one."))
        case .notAPicture:
            ErrorMessage(title: localized("Couldn't read this photo"), body: localized("Please choose another one."))
        case .notFound:
            ErrorMessage(title: localized("Couldn't add your photo"),
                         body: localized("The upload didn't arrive. Please try again."))
        case .gone:
            ErrorMessage(title: localized("This photo is no longer here"), body: localized("It was removed or replaced."))
        case .limitReached:
            ErrorMessage(title: localized("That's the most photos you can have"),
                         body: localized("Remove one to add another."))
        case .uploadFailed:
            ErrorMessage(title: localized("Couldn't upload your photo"), body: localized("Please try again in a moment."))
        case .updateFailed:
            ErrorMessage(title: localized("Couldn't update your photos"), body: localized("Please try again in a moment."))
        case .notAllAdded:
            ErrorMessage(title: localized("Some photos weren't added"),
                         body: localized("You can add them from your coach profile."))
        }
    }
}
