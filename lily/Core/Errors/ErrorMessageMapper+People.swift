import Foundation

/// Copy for profiles (a person's, and the caller's own name, bio and interests) and direct conversations;
/// `message(for:)` routes those cases here with the group chat and delete-account ones, which fall through to
/// `groupChatMessage(for:)`.
nonisolated extension ErrorMessageMapper {
    static func peopleMessage(for error: AppError) -> ErrorMessage {
        switch error {
        case .profileUnavailable:
            ErrorMessage(title: localized("Couldn't load this profile"), body: localized("Please try again in a moment."))
        case .profileUpdateFailed:
            ErrorMessage(title: localized("Couldn't save your name"), body: localized("Please try again in a moment."))
        case .displayNameRequired:
            ErrorMessage(title: localized("Your name is missing"),
                         body: localized("Coaches are listed under their name. Add yours and save again."))
        case .aboutUpdateFailed:
            ErrorMessage(title: localized("Couldn't save your description"), body: localized("Please try again in a moment."))
        case .interestsUpdateFailed:
            ErrorMessage(title: localized("Couldn't save your interests"), body: localized("Please try again in a moment."))
        case .conversationFailed:
            ErrorMessage(title: localized("Couldn't start the conversation"), body: localized("Please try again in a moment."))
        case .conversationLimit:
            // The cap counts the conversations the caller started, never the ones other people opened with them.
            ErrorMessage(title: localized("You can't start more conversations"),
                         body: startedConversationsBody)
        default:
            groupChatMessage(for: error)
        }
    }

    private static var startedConversationsBody: String {
        localized("You've started \(AppConfig.People.maxConversations) conversations, the most an account can start.")
    }
}
