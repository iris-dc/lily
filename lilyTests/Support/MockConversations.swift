import Foundation
@testable import lily

/// The mock chat over a coaches world on a held clock (`MockCoachWorld`), signed in as the test user: what a
/// conversation with one person carries for the sessions between the two.
@MainActor
struct MockConversations {
    let world: MockCoachWorld
    let groups: MockGroupRepository
    let chat: MockChatRepository

    init(callerIsCoach: Bool = false) {
        let world = MockCoachWorld(callerIsCoach: callerIsCoach)
        let clock = world.clock
        self.world = world
        groups = MockGroupRepository(identity: world.identity, logger: world.logger, now: { clock.now })
        chat = MockChatRepository(groups: groups,
                                  transport: MockRealtimeTransport(logger: world.logger),
                                  identity: world.identity,
                                  logger: world.logger,
                                  attachments: MockAttachmentStore(),
                                  autoReplies: false,
                                  bookings: world.mock,
                                  now: { clock.now })
    }

    /// The booking rows of the conversation with `userID` as a read leaves them: every card, in the room's order.
    func rows(with userID: String) async throws -> [ChatMessage] {
        let conversation = groups.startDirect(with: userID, name: "Someone")
        return try await chat.room(conversation.id).1.filter { $0.booking != nil }
    }
}
