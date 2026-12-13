import Foundation
import Testing
@testable import lily

/// A session's or a pack's row that arrives on a conversation's room: for a room that is not open the controller
/// marks the coaches' lists stale, since of a pack request taken back the row is the only word that arrives; for
/// the open room its chat does, so a row counts once wherever it lands.
@MainActor
struct RealtimeCoachingRowRoutingTests {
    private static let roomID = "d1"
    private let conversation = SportGroup.conversationFixture(id: Self.roomID, name: "Piotr", counterpartID: "u-2")
    private let room = RealtimeChannel.room(groupID: Self.roomID, epoch: 1)

    /// A row of the conversation; by default the request for a pack that Piotr took back, the caller its coach.
    private func row(_ id: String, _ kind: MessageKind = .packUpdate, by sender: String = "u-2") -> ChatMessage {
        let pack = PackRef(packId: "p1", coachId: TestFixtures.user.id, offerName: "Lesson", sessions: 5, event: .cancelled)
        return ChatMessage(id: id,
                           groupId: Self.roomID,
                           senderUserId: sender,
                           senderName: "Piotr",
                           kind: kind,
                           text: kind == .text ? "hello" : nil,
                           sentAt: Date(timeIntervalSince1970: 1_800_000_000),
                           pack: kind == .packUpdate ? pack : nil)
    }

    /// The conversation in Mine and subscribed, its chat not on screen.
    private func connected() async -> RealtimeHarness {
        let harness = RealtimeHarness()
        harness.groups.result = .success([conversation])
        await harness.connect()
        return harness
    }

    @Test func aPacksRowForARoomThatIsNotOpenMarksTheCoachesListsStaleOnce() async {
        let harness = await connected()
        let sink = harness.sink(for: Self.roomID)

        harness.transport.post(.message(row("m1")), to: room)
        await settle(until: { sink.messageIDs == ["m1"] })
        await harness.yield()

        #expect(harness.coachChanges.version == 1, "the row is the only word of a request taken back")
        #expect(harness.unread.hasUnread(groupID: Self.roomID) && harness.tournamentChanges.version == 0)
        #expect(harness.chatLogs(.debug).mentioning("pack_update", "group d1", "coaches").count == 1)
    }

    /// A session's rows are news of the coaches' lists as a pack's are; words are not.
    @Test func aSessionsRowsCountAsAPacksAndAMessageDoesNot() async {
        let harness = await connected()
        let sink = harness.sink(for: Self.roomID)

        harness.transport.post(.message(row("m1", .text)), to: room)
        harness.transport.post(.message(row("m2", .bookingRequested)), to: room)
        harness.transport.post(.message(row("m3", .bookingUpdate)), to: room)
        harness.transport.post(.message(row("m4", .text)), to: room)
        await settle(until: { sink.messageIDs.count == 4 })

        #expect(harness.coachChanges.version == 2, "one for each of the session's rows")
        #expect(harness.chatLogs(.debug).mentioning("marked the coaches' lists stale").count == 2)
    }

    /// The caller's own write told the lists when it was answered: its row, arriving after, is no news.
    @Test func theCallersOwnRowMarksNothingStale() async {
        let harness = await connected()
        let sink = harness.sink(for: Self.roomID)

        harness.transport.post(.message(row("m1", by: TestFixtures.user.id)), to: room)
        await settle(until: { sink.messageIDs == ["m1"] })
        await harness.yield()

        #expect(harness.coachChanges.version == 0 && !harness.unread.hasUnread(groupID: Self.roomID))
    }

    /// The open room's chat records the row (`SystemRowLinks`); the controller leaves it to the chat, so the
    /// lists reload once.
    @Test func aPacksRowForTheOpenRoomIsCountedByItsChatAlone() async {
        let harness = RealtimeHarness()
        let cached = ChatRoomState.fixture(groupID: Self.roomID, messages: [row("m0", .text)])
        let viewModel = await harness.openChat(for: conversation, room: cached)
        #expect(harness.controller.openRoom?.groupID == Self.roomID)

        harness.transport.post(.message(row("m1")), to: room)
        await settle(until: { harness.coachChanges.version >= 1 })
        await harness.yield()

        #expect(harness.coachChanges.version == 1, "once, not twice")
        let fromTheController = harness.chatLogs(.debug).mentioning("marked the coaches' lists stale")
        #expect(fromTheController.isEmpty, "the chat's word, not the controller's")
        await viewModel.cancel()
    }

    /// A controller that was handed no counter (the coaches' collaborators are built after it) drops nothing else.
    @Test func withoutACounterTheRowStillLandsAndLightsItsDot() async {
        let harness = await connected()
        harness.controller.coachChanges = nil
        let sink = harness.sink(for: Self.roomID)

        harness.transport.post(.message(row("m1")), to: room)
        await settle(until: { sink.messageIDs == ["m1"] })

        #expect(harness.unread.hasUnread(groupID: Self.roomID) && harness.coachChanges.version == 0)
        #expect(harness.chatLogs(.debug).mentioning("marked the coaches' lists stale").isEmpty)
    }
}
