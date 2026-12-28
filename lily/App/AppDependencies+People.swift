import Foundation

extension AppDependencies {
    var userRepository: any UserRepository { groups.repositories.users }

    /// What opens a direct conversation, one at a time: a profile's "Message", a coach's chat circle, a session's.
    func makeConversationStarter() -> any ConversationStarting {
        ConversationStarter(repository: userRepository,
                            myGroups: myGroups,
                            places: places,
                            errorCenter: errorCenter,
                            logger: logger)
    }

    /// A person's profile screen; the name in `destination` shows until the profile answers.
    func makeUserProfileViewModel(for destination: UserProfileDestination) -> UserProfileViewModel {
        UserProfileViewModel(destination: destination,
                             repository: userRepository,
                             identity: identity,
                             conversations: makeConversationStarter(),
                             blocks: blocks,
                             onBlocked: { [inbox] userID in inbox.dropItems(of: userID) },
                             errorCenter: errorCenter,
                             logger: logger)
    }
}
