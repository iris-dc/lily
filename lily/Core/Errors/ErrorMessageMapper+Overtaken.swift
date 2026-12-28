import Foundation

/// Copy for the writes a change overtook (`AppError.overtaken`); `eventRemovalMessage(for:)` hands them on to here.
nonisolated extension ErrorMessageMapper {
    static func overtakenMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .overtaken(.personOutOfReach):
            personOutOfReachMessage
        case .overtaken(.reportChanged):
            ErrorMessage(title: localized("The score changed"),
                         body: localized("A different score was reported meanwhile. Check it before you confirm."))
        case .overtaken(.laterMatchPlayed):
            ErrorMessage(title: localized("The winner can't change"),
                         body: localized("The next match was already played on this result."))
        case .overtaken(.eventBegan):
            ErrorMessage(title: localized("This event has already started"),
                         body: localized("Its start can't change any more."))
        default:
            unknownMessage
        }
    }

    /// True of somebody who left what the two shared and of an account that is gone: the app is not told which.
    private static var personOutOfReachMessage: ErrorMessage {
        let body = localized("You no longer share a group, a tournament, a chat or an event with them, or their account is gone.")
        return ErrorMessage(title: localized("You can't reach this person"), body: body)
    }
}
