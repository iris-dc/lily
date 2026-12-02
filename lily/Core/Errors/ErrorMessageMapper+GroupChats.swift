import Foundation

/// Copy for group chats; `peopleMessage(for:)` hands them here, and the delete-account cases fall through to
/// `accountMessage(for:)`.
nonisolated extension ErrorMessageMapper {
    static func groupChatMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .groupChatCreationFailed:
            ErrorMessage(title: localized("Couldn't create the chat"), body: localized("Please try again in a moment."))
        case .groupChatUpdateFailed:
            ErrorMessage(title: localized("Couldn't update the chat"), body: localized("Please try again in a moment."))
        case .groupChatPeopleUnavailable:
            ErrorMessage(title: localized("Couldn't load people"), body: localized("Please try again in a moment."))
        case .groupChatLimit:
            groupChatLimitMessage
        case .groupChatFull:
            ErrorMessage(title: localized("This chat is full"), body: AppBranding.GroupChats.hint(for: .tooManyPeople))
        default:
            accountMessage(for: error)
        }
    }

    /// The body names a value from the config.
    private static var groupChatLimitMessage: ErrorMessage {
        let limit = AppConfig.GroupChats.maxChats
        return ErrorMessage(title: localized("Too many group chats"),
                            body: localized("You can own at most \(limit) group chats. Delete one to start another."))
    }
}
