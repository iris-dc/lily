import Foundation
import Testing
@testable import lily

/// A message sent into a room from outside its chat: where the stored message goes, what an answer that never
/// came costs, and what a refusal does. The rules are the open chat's own (`ChatViewModelSendTests`), without
/// its bubble; where the read marker goes is `RoomMessageSenderReadMarkerTests`'.
@MainActor
struct RoomMessageSenderTests {
    private let harness = RealtimeHarness()
    private let conversation = SportGroup.conversationFixture(id: "c")
    private let sender: RoomMessageSender

    init() {
        sender = RoomMessageSender(repository: harness.chat,
                                   identity: harness.identity,
                                   cache: harness.cache,
                                   activity: harness.store,
                                   catchUp: harness.catchUp,
                                   realtime: harness.controller,
                                   unread: harness.unread,
                                   errorCenter: harness.errorCenter,
                                   logger: harness.logger,
                                   tryAgainDelay: .zero)
    }

    private var presentedError: AppError? { harness.errorCenter.current?.error }

    /// Mine holds the conversation, as whoever started it left it there.
    private func seedMine() async {
        harness.groups.result = .success([conversation])
        await harness.store.reload()
    }

    private func draft(_ text: String = "Hello") -> MessageDraft {
        var draft = MessageDraft(clientMessageID: "c-1")
        draft.text = text
        return draft
    }

    /// The message as the backend stored it under the draft's id.
    private var stored: ChatMessage {
        .fixture(id: "m9", groupID: "c", senderUserID: TestFixtures.user.id, text: "Hello", clientMessageID: "c-1")
    }

    /// A room nobody opened holds no rows to add to: Mine hears of the message and moves the room, and the
    /// room's first open will read it with its first page. The room held nothing unread, so the read marker
    /// follows the caller's own message, once.
    @Test func aMessageIntoARoomNeverOpenedMovesItUpMineAndTheReadMarkerFollowsIt() async {
        await seedMine()

        #expect(await sender.send(draft(), to: conversation).isSent)
        await drain()

        #expect(harness.chat.sentDrafts.map(\.text) == ["Hello"] && harness.chat.sentDrafts.first?.clientMessageID == "c-1")
        #expect(harness.cache.room(for: "c") == nil && harness.store.groups.first?.lastMessageId == "sent-1")
        #expect(harness.chat.readMarks.map(\.messageID) == ["sent-1"] && !harness.unread.hasUnread(groupID: "c"))
        #expect(harness.chatLogs(.info).mentioning("Message sent sent-1", "group c").count == 1)
        #expect(presentedError == nil && !harness.logger.entries.contains { $0.message.contains("Hello") })
    }

    /// A room the cache holds takes the message into its rows, where its chat finds it on the next open; the
    /// watermark is the pages' alone to move.
    @Test func aMessageIntoACachedRoomStandsInItsRows() async {
        await seedMine()
        harness.cache.store(.fixture(groupID: "c", messages: [.fixture(id: "m1", groupID: "c")]), for: "c")

        #expect(await sender.send(draft(), to: conversation).isSent)

        let room = harness.cache.room(for: "c")
        #expect(room?.messages.map(\.id) == ["m1", "sent-1"] && room?.restWatermark == "m1")
        #expect(harness.store.groups.first?.lastMessageId == "sent-1")
    }

    /// A send that lost a race on the backend is repeated once, under the same id.
    @Test func aLostRaceIsRepeatedOnce() async {
        harness.chat.sendErrors = [AppError.tryAgain]

        #expect(await sender.send(draft(), to: conversation).isSent)

        #expect(harness.chat.sentDrafts.map(\.clientMessageID) == ["c-1", "c-1"] && presentedError == nil)
    }

    /// The backend commits before it answers. A room never opened is read by its first page, and the message
    /// there under the draft's id is the one this send stored: nothing is reported.
    @Test func anAnswerThatNeverCameIsSettledByTheFirstPageOfARoomNeverOpened() async {
        await seedMine()
        harness.chat.sendErrors = [AppError.network]
        harness.chat.newestPages = [.fixture([stored])]

        #expect(await sender.send(draft(), to: conversation).isSent)

        #expect(harness.chat.newestGroupIDs == ["c"] && harness.chat.sentDrafts.count == 1 && presentedError == nil)
        #expect(harness.cache.room(for: "c")?.message(clientMessageID: "c-1", from: TestFixtures.user.id)?.id == "m9")
        #expect(harness.chatLogs(.info).mentioning("c-1", "landed despite").count == 1)
    }

    /// A room the cache holds is caught up from its watermark instead.
    @Test func anAnswerThatNeverCameIsSettledByACatchUpOfACachedRoom() async {
        harness.cache.store(.fixture(groupID: "c", messages: [.fixture(id: "m1", groupID: "c")]), for: "c")
        harness.chat.sendErrors = [AppError.messageSendFailed]
        harness.chat.newerPages = [.fixture([stored])]

        #expect(await sender.send(draft(), to: conversation).isSent)

        #expect(harness.chat.newerRequests.map(\.after) == ["m1"] && harness.chat.newestGroupIDs.isEmpty)
        #expect(harness.cache.room(for: "c")?.messages.map(\.id) == ["m1", "m9"] && presentedError == nil)
    }

    /// A read that does not show the message leaves the failure standing: the popup says so, and the line is a
    /// fault's.
    @Test func anAnswerThatNeverCameForAMessageThatIsNotThereIsReported() async {
        harness.chat.sendErrors = [AppError.network]

        #expect(await sender.send(draft(), to: conversation).isSent == false)

        #expect(harness.chat.newestGroupIDs == ["c"] && presentedError == .network)
        #expect(harness.chatLogs(.error).mentioning("Sending message c-1 in group c failed").count == 1)
    }

    /// A client id is deduplicated per sender, so the other side's row under the draft's id is theirs: it
    /// settles nothing, and the send that never answered is reported.
    @Test func anotherMembersRowUnderTheDraftsIDIsNotThisSendsMessage() async {
        harness.chat.sendErrors = [AppError.network]
        harness.chat.newestPages = [.fixture([.fixture(id: "m9", groupID: "c", senderUserID: "u-2", clientMessageID: "c-1")])]

        #expect(await sender.send(draft(), to: conversation).isSent == false)

        #expect(harness.chat.newestGroupIDs == ["c"] && presentedError == .network)
        #expect(harness.chatLogs(.info).mentioning("landed despite").isEmpty)
    }

    /// A refusal is an answer: nothing is read back, the popup tells it, the line is a warning, as in a chat,
    /// and the room stays the caller's.
    @Test func aRefusalReachesThePopupAndIsNoFault() async {
        await seedMine()
        harness.chat.sendErrors = [AppError.tryAgainLater(retryAfter: 60)]

        #expect(await sender.send(draft(), to: conversation).isSent == false)

        #expect(presentedError == .tryAgainLater(retryAfter: 60) && harness.chat.newestGroupIDs.isEmpty)
        #expect(harness.chatLogs(.warning).mentioning("Sending message c-1 in group c failed").count == 1)
        #expect(harness.chatLogs(.error).isEmpty && harness.store.groups.map(\.id) == ["c"])
        #expect(harness.store.groups.first?.lastMessageId == nil, "nothing was stored, so nothing moved")
    }

    /// One message too many is a refusal like any other here; how long the backend asked the caller to wait is
    /// answered to the screen that sent, whose pause it is.
    @Test func aSendThatFailedAnswersWhatFailedIt() async {
        harness.chat.sendErrors = [AppError.rateLimited(retryAfter: 30)]

        let refused = await sender.send(draft(), to: conversation)

        #expect(refused == .failed(.rateLimited(retryAfter: 30)) && presentedError == .rateLimited(retryAfter: 30))
        #expect(harness.chat.newestGroupIDs.isEmpty && harness.chat.sentDrafts.count == 1, "nothing is read back or repeated")
        #expect(harness.chatLogs(.warning).mentioning("Sending message c-1 in group c failed").count == 1)

        let next = await sender.send(draft(), to: conversation)
        #expect(next == .sent)
    }

    /// A room that turns out to be no longer the caller's is dropped everywhere, as an open chat drops it.
    @Test func aRoomTheCallerLostIsDroppedEverywhere() async {
        await seedMine()
        harness.cache.store(.fixture(groupID: "c"), for: "c")
        harness.chat.sendErrors = [AppError.notAMember]

        #expect(await sender.send(draft(), to: conversation).isSent == false)

        #expect(harness.store.groups.isEmpty && harness.cache.room(for: "c") == nil && presentedError == .notAMember)
    }

    /// An answer that carries a newer epoch than the one subscribed moves the subscription there.
    @Test func aNewerEpochInTheAnswerIsFollowed() async {
        await seedMine()
        await harness.connect()
        harness.controller.syncRooms()
        #expect(harness.controller.subscribedRooms["c"] == 1)
        harness.chat.responseEpoch = 2

        #expect(await sender.send(draft(), to: conversation).isSent)

        #expect(harness.controller.subscribedRooms["c"] == 2)
        #expect(harness.chatLogs(.info).mentioning("group c", "1 -> 2").count == 1)
    }
}
