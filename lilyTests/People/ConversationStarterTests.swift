import Foundation
import Testing
@testable import lily

/// The one way a direct conversation is opened, for a profile's "Message", a coach's chat circle and a session's
/// card or page, and the one place a second tap while one is opening is dropped.
@MainActor
struct ConversationStarterTests {
    private let harness = GroupHarness()
    private let users = FakeUserRepository()

    private var starter: ConversationStarter {
        ConversationStarter(repository: users,
                            myGroups: harness.store,
                            places: harness.places,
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

    /// One start at a time: a start asked for while another is out, for the same person or anyone else, sends
    /// nothing, answers nothing and shows no popup, since the screen is about to open the first one's chat. The
    /// starter is free again once the first has answered.
    @Test func aStartAskedForWhileAnotherIsOutIsDropped() async {
        let starter = starter
        let users = users
        users.holdsRequests = true

        let first = Task { await starter.start(with: "u-2") }
        await settle(until: { users.isHolding })
        let again = await starter.start(with: "u-2")
        let another = await starter.start(with: "u-3")
        #expect(again == nil && another == nil && users.conversationRequests == ["u-2"])
        #expect(harness.presentedError == nil && harness.store.groups.isEmpty)
        #expect(harness.logs(.debug).mentioning("dropped").count == 2)

        users.releaseRequests()
        let started = await first.value
        let later = await starter.start(with: "u-3")
        #expect(started == .conversationFixture() && later != nil)
        #expect(users.conversationRequests == ["u-2", "u-3"])
    }

    /// A start that failed or was cancelled leaves the starter free for the next tap.
    @Test func aStartThatDidNotAnswerFreesTheStarter() async {
        let starter = starter
        users.conversationResult = .failure(.conversationLimit)
        let failed = await starter.start(with: "u-2")
        users.conversationResult = .success(.conversationFixture())
        users.thrownError = CancellationError()
        let cancelled = await starter.start(with: "u-2")
        users.thrownError = nil

        let started = await starter.start(with: "u-2")

        #expect(failed == nil && cancelled == nil && started == .conversationFixture())
        #expect(users.conversationRequests.count == 3)
    }
}
