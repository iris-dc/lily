import Foundation
import Testing
@testable import lily

/// Where the read marker goes after a message sent into a room from outside its chat. The backend moves no
/// marker for a sender's own send and flags the room for it, so in a room that held nothing unread the marker
/// follows the message, here at once and on the backend by one request; a room with a line the caller has not
/// seen keeps its marker and its dot.
@MainActor
struct RoomMessageSenderReadMarkerTests {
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

    /// The read markers the backend was sent, as "room:message".
    private var readMarks: [String] { harness.chat.readMarks.map { "\($0.groupID):\($0.messageID)" } }

    private func draft() -> MessageDraft {
        var draft = MessageDraft(clientMessageID: "c-1")
        draft.text = "Hello"
        return draft
    }

    /// The conversation as the backend lists it with `newest` as its last line and the caller's marker at
    /// `marker`: flagged unread, whoever sent that line, since the backend's flag knows no sender.
    private func flagged(newest: String, readUpTo marker: String? = nil) -> SportGroup {
        .fixture(id: "c", lastMessageId: newest, role: .member, lastReadMessageId: marker, hasUnread: true, kind: .direct)
    }

    /// A load of Mine that answers `groups`, merged into the unread set as the root does after every load.
    private func loadMine(_ groups: [SportGroup]) async {
        harness.groups.result = .success(groups)
        await harness.store.reload()
        harness.unread.apply(groups: harness.store.groups)
    }

    /// A backend that moves the marker with the send is asked nothing more: the room reads as read here at once.
    @Test func aSendThatMovedTheMarkerAsksForNoMarkerOfItsOwn() async {
        await loadMine([conversation])
        harness.chat.sendMovesMarker = true

        #expect(await sender.send(draft(), to: conversation).isSent)
        await drain()

        #expect(readMarks.isEmpty, "the send's own transaction moved it")
        #expect(harness.chatLogs(.debug).mentioning("Read marker of group c moved with the send", "sent-1").count == 1)
        await loadMine([flagged(newest: "sent-1")])
        #expect(!harness.unread.hasUnread(groupID: "c"), "a list read before the marker landed puts no dot on it")
    }

    /// "Say hello" into a conversation with nothing unread: the hello is the room's one piece of news and its
    /// sender's own. The backend hears of the marker once, and a list read that still flags the room for that
    /// line puts no dot on it and nothing on the tab's badge.
    @Test func theSendersOwnMessageLeavesNoUnreadDot() async {
        await loadMine([conversation])

        #expect(await sender.send(draft(), to: conversation).isSent)
        await settle(until: { !harness.chat.readMarks.isEmpty })
        await drain()
        #expect(readMarks == ["c:sent-1"], "one request, for the one message")
        #expect(harness.chatLogs(.debug).mentioning("Read marker of group c follows", "sent-1").count == 1)

        await loadMine([flagged(newest: "sent-1")])
        #expect(!harness.unread.hasUnread(groupID: "c") && harness.unread.unreadGroupIDs.isEmpty, "no dot, no badge")
        #expect(harness.errorCenter.current == nil)
    }

    /// A line the caller has not seen is still unseen after their own message: the marker stays, by the word
    /// of the list and by the word of the conversation as it was handed in.
    @Test func aRoomWithALineTheCallerHasNotSeenKeepsItsMarkerAndItsDot() async {
        let unseen = flagged(newest: "m5", readUpTo: "m3")
        await loadMine([unseen])
        #expect(harness.unread.hasUnread(groupID: "c"))

        #expect(await sender.send(draft(), to: conversation).isSent, "the unread set knows of the line")
        await drain()
        #expect(readMarks.isEmpty && harness.unread.hasUnread(groupID: "c"))

        let fresh = RealtimeHarness()
        let other = RoomMessageSender(repository: fresh.chat,
                                      identity: fresh.identity,
                                      cache: fresh.cache,
                                      activity: fresh.store,
                                      catchUp: fresh.catchUp,
                                      realtime: fresh.controller,
                                      unread: fresh.unread,
                                      errorCenter: fresh.errorCenter,
                                      logger: fresh.logger,
                                      tryAgainDelay: .zero)
        #expect(await other.send(draft(), to: unseen).isSent, "no list was read yet: the conversation says so itself")
        await drain()
        #expect(fresh.chat.readMarks.isEmpty)
    }

    /// A line that reaches the room live while the message is on its way is one the caller has not seen: the
    /// dot it brought stays and the backend's marker is not moved past it.
    @Test func aLineThatArrivedWhileTheMessageWasOnItsWayKeepsTheRoomUnread() async {
        await loadMine([conversation])
        harness.chat.holdsRequests = true
        let sending = Task { await sender.send(draft(), to: conversation) }
        await settle(until: { harness.chat.hold.isHolding })

        harness.unread.markUnread(groupID: "c", messageID: "m5")
        harness.chat.releaseRequests()
        #expect(await sending.value.isSent)
        await drain()

        #expect(readMarks.isEmpty && harness.unread.hasUnread(groupID: "c"))
        #expect(harness.chatLogs(.debug).mentioning("Read marker kept for group c", "sent-1").count == 1)
    }

    /// A list read that answers while the message is on its way already flags the room for it: that flag is
    /// the caller's own line, and goes with it.
    @Test func aListReadWhileTheMessageWasOnItsWayFlagsNothing() async {
        await loadMine([conversation])
        harness.chat.holdsRequests = true
        let sending = Task { await sender.send(draft(), to: conversation) }
        await settle(until: { harness.chat.hold.isHolding })

        await loadMine([flagged(newest: "sent-1")])
        #expect(harness.unread.hasUnread(groupID: "c"), "the snapshot's word, before the answer")
        harness.chat.releaseRequests()
        #expect(await sending.value.isSent)
        await settle(until: { !harness.chat.readMarks.isEmpty })

        #expect(readMarks == ["c:sent-1"] && !harness.unread.hasUnread(groupID: "c"))
    }

    /// A message whose answer never came is found by the read of the room, under the draft's id: the marker
    /// follows that message.
    @Test func theMarkerFollowsAMessageSettledByAReadOfTheRoom() async {
        await loadMine([conversation])
        harness.chat.sendErrors = [AppError.network]
        let stored = ChatMessage.fixture(id: "m9", groupID: "c", senderUserID: TestFixtures.user.id, clientMessageID: "c-1")
        harness.chat.newestPages = [.fixture([stored])]

        #expect(await sender.send(draft(), to: conversation).isSent)
        await settle(until: { !harness.chat.readMarks.isEmpty })

        #expect(readMarks == ["c:m9"] && !harness.unread.hasUnread(groupID: "c"))
    }

    /// A marker the backend refused is a warning and never the popup: the message went, and the screen that
    /// sent it is told so.
    @Test func aRefusedMarkerIsAWarningAndTheMessageStillWent() async {
        await loadMine([conversation])
        harness.chat.readMarkerError = AppError.network

        #expect(await sender.send(draft(), to: conversation) == .sent)
        await settle(until: { !harness.chat.readMarks.isEmpty })
        await drain()

        #expect(harness.errorCenter.current == nil && !harness.unread.hasUnread(groupID: "c"))
        #expect(harness.chatLogs(.warning).mentioning("Read marker failed for group c").count == 1)
    }

    /// Nothing follows a message that did not go.
    @Test func aMessageThatDidNotGoMovesNoMarker() async {
        await loadMine([conversation])
        harness.chat.sendErrors = [AppError.accountSuspended]

        #expect(await sender.send(draft(), to: conversation).isSent == false)
        await drain()

        #expect(readMarks.isEmpty)
    }
}
