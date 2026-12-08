import Foundation
import Testing
@testable import lily

/// The one way a direct conversation is opened, for a profile's "Message" and a coach's chat circle.
@MainActor
struct ConversationStarterTests {
    private let harness = GroupHarness()
    private let users = FakeUserRepository()

    private var starter: ConversationStarter {
        ConversationStarter(repository: users,
                            myGroups: harness.store,
                            errorCenter: harness.errorCenter,
                            logger: harness.logger,
                            tryAgainDelay: .zero)
    }

    /// In Mine before it is answered, so the Chats tab lists the conversation by the time its chat opens.
    @Test func theConversationIsInMineWhenItIsAnswered() async {
        let conversation = SportGroup.conversationFixture()

        let started = await starter.start(with: "u-2")

        #expect(started == conversation && harness.store.groups == [conversation])
        #expect(users.conversationRequests == ["u-2"])
        #expect(harness.logs(.info).mentioning("Conversation", conversation.id, "u-2").count == 1)
    }

    @Test func aLostRaceIsRepeatedOnce() async {
        users.transientConversationErrors = [.tryAgain]

        let started = await starter.start(with: "u-2")

        #expect(started != nil && users.conversationRequests == ["u-2", "u-2"] && harness.presentedError == nil)
    }

    @Test func aFailureReachesThePopupAndAnswersNothing() async {
        users.conversationResult = .failure(.conversationLimit)

        let started = await starter.start(with: "u-2")

        #expect(started == nil && harness.store.groups.isEmpty && harness.presentedError == .conversationLimit)
    }

    @Test func aCancellationIsQuiet() async {
        users.thrownError = CancellationError()

        let started = await starter.start(with: "u-2")

        #expect(started == nil && harness.presentedError == nil && harness.logs(.error).isEmpty)
    }
}
