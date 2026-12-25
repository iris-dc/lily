import Foundation
import Testing
@testable import lily

/// A failed bubble stands for a message. Once that message is in the room, whichever path brought it (a catch-up
/// this screen never ran, a history load, the page a reconnect read), the bubble is retired: left only hidden, it
/// would come back as "Not sent" when its row leaves the cache, and a tap would send the message again.
@MainActor
struct ChatViewModelLandedBubbleTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)

    /// A chat with one failed bubble: the send was refused as far as this device knows.
    private func makeFailedBubble() async -> (RealtimeHarness, ChatViewModel) {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m1")]))
        viewModel.draft.text = "hello"
        harness.chat.sendErrors = [AppError.unknown]
        await viewModel.send()
        #expect(viewModel.pending.map(\.state) == [.failed] && viewModel.landedBubbleIDs.isEmpty)
        return (harness, viewModel)
    }

    /// The message the bubble's send did store, as a page or an event carries it.
    private func stored(for bubble: PendingMessage, from sender: String = TestFixtures.user.id) -> ChatMessage {
        .fixture(id: "m2", senderUserID: sender, clientMessageID: bubble.clientMessageID)
    }

    /// A catch-up nobody on this screen ran put the message into the room: the bubble is named as landed, retired,
    /// and does not come back when the row leaves the cache.
    @Test func aBubbleWhoseMessageACatchUpBroughtIsRetiredForGood() async throws {
        let (harness, viewModel) = await makeFailedBubble()
        let bubble = try #require(viewModel.pending.first)
        harness.cache.update(groupID: "g") { $0.insert(stored(for: bubble)) }
        #expect(viewModel.landedBubbleIDs == [bubble.clientMessageID])

        await viewModel.retireLandedBubbles()

        #expect(viewModel.pending.isEmpty && viewModel.landedBubbleIDs.isEmpty)
        #expect(harness.chatLogs(.info).mentioning("Unsent message", "retired in group g", "m2").count == 1)
        harness.cache.store(.fixture(messages: [.fixture(id: "m1")]), for: "g")
        #expect(harness.outbox.messages(in: "g").isEmpty, "no bubble returns as Not sent")
        #expect(harness.errorCenter.current?.error == .unknown, "nothing new was reported")
    }

    /// The history load ends by retiring what its page brought.
    @Test func aHistoryLoadRetiresTheBubbleItsPageAnswers() async throws {
        let (harness, viewModel) = await makeFailedBubble()
        let bubble = try #require(viewModel.pending.first)
        harness.chat.newerPages = [.fixture([stored(for: bubble)])]

        await viewModel.loadHistory()

        #expect(viewModel.room.contains(id: "m2") && viewModel.pending.isEmpty)
    }

    /// A tap on a bubble whose message is already stored sends nothing: the bubble goes instead.
    @Test func aTapOnALandedBubbleSendsNothing() async throws {
        let (harness, viewModel) = await makeFailedBubble()
        let bubble = try #require(viewModel.pending.first)
        let sends = harness.chat.sentDrafts.count
        harness.cache.update(groupID: "g") { $0.insert(stored(for: bubble)) }

        await viewModel.retry(bubble)

        #expect(harness.chat.sentDrafts.count == sends && viewModel.pending.isEmpty)
    }

    /// Only the caller's own stored message retires the bubble: a client id is the sender's to choose, and another
    /// member's message under the same one answers nothing here.
    @Test func anotherSendersMessageUnderTheSameIdRetiresNothing() async throws {
        let (harness, viewModel) = await makeFailedBubble()
        let bubble = try #require(viewModel.pending.first)
        harness.cache.update(groupID: "g") { $0.insert(stored(for: bubble, from: "u-2")) }

        await viewModel.retireLandedBubbles()

        #expect(viewModel.landedBubbleIDs.isEmpty && viewModel.pending.map(\.id) == [bubble.id])
    }
}
