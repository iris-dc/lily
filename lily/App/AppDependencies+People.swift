import Foundation

extension AppDependencies {
    var userRepository: any UserRepository { groups.repositories.users }

    /// What opens a direct conversation, for a profile's "Message" and a coach's chat circle.
    func makeConversationStarter() -> any ConversationStarting {
        ConversationStarter(repository: userRepository, myGroups: myGroups, errorCenter: errorCenter, logger: logger)
    }

    /// A person's profile screen; the name in `destination` shows until the profile answers.
    func makeUserProfileViewModel(for destination: UserProfileDestination) -> UserProfileViewModel {
        UserProfileViewModel(destination: destination,
                             repository: userRepository,
                             identity: identity,
                             conversations: makeConversationStarter(),
                             errorCenter: errorCenter,
                             logger: logger)
    }
}
