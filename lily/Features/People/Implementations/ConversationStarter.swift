import Foundation

/// Starts a direct conversation through the user repository. A `TRY_AGAIN` is safe to repeat: the backend keeps
/// one conversation per pair, so a repeat answers the same room. The conversation goes into Mine before it is
/// answered, so the Chats tab lists it by the time its chat opens.
final class ConversationStarter: ConversationStarting {
    private let repository: any UserRepository
    private let myGroups: MyGroupsStore
    private let logger: any Logging
    private let gate: WriteGate

    init(repository: any UserRepository,
         myGroups: MyGroupsStore,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay) {
        self.repository = repository
        self.myGroups = myGroups
        self.logger = logger
        gate = WriteGate(category: .groups,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) })
    }

    func start(with userID: String) async -> SportGroup? {
        var started: SportGroup?
        await gate.run("Starting a conversation with \(userID)") {
            let conversation = try await repository.startConversation(with: userID)
            myGroups.add(conversation)
            logger.info(.groups, "Conversation \(conversation.id) started with \(userID)")
            started = conversation
        }
        return started
    }
}
