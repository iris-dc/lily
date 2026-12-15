import Foundation
import Testing
@testable import lily

/// A request that reached its start unanswered is told by a row in the name of the person who asked, who did
/// nothing. Arriving for a conversation that is not open, that row is news to them as to the coach: the room's
/// dot lights and the coaches' lists are read again, where any other row in the caller's own name does neither.
/// A request the caller took back themselves is such another row; arriving from the other person it is news.
/// Each test ends on the lapse, so each fails where a row in the caller's name is never news, and the two that
/// begin with the caller's own act fail where every row is.
@MainActor
struct RealtimeUnpromptedRowRoutingTests {
    private static let roomID = "d1"
    private let conversation = SportGroup.conversationFixture(id: Self.roomID, name: "Marta", counterpartID: "u-2")
    private let room = RealtimeChannel.room(groupID: Self.roomID, epoch: 1)

    /// A session's update in the conversation, in the caller's own name unless another sender is given.
    private func row(_ id: String, _ event: BookingEvent, by sender: String = TestFixtures.user.id) -> ChatMessage {
        let stamp = Date(timeIntervalSince1970: 1_800_000_000)
        let booking = BookingRef(bookingId: "b1", offerName: "Lesson", minutes: 60, startsAt: stamp, event: event)
        return ChatMessage(id: id,
                           groupId: Self.roomID,
                           senderUserId: sender,
                           senderName: "Me",
                           kind: .bookingUpdate,
                           sentAt: stamp,
                           booking: booking)
    }

    /// The conversation in Mine and subscribed, its chat not on screen.
    private func connected() async -> RealtimeHarness {
        let harness = RealtimeHarness()
        harness.groups.result = .success([conversation])
        await harness.connect()
        return harness
    }

    /// Posts `row` on the room's channel and waits until it was routed.
    private func route(_ row: ChatMessage, through harness: RealtimeHarness, _ sink: EnvelopeSink) async {
        harness.transport.post(.message(row), to: room)
        await settle(until: { sink.messageIDs.last == row.id })
        await harness.yield()
    }

    @Test func aLapsesRowInTheCallersNameIsUnreadAndMarksTheCoachesListsStale() async {
        let harness = await connected()

        await route(row("m1", .expired), through: harness, harness.sink(for: Self.roomID))

        #expect(harness.unread.hasUnread(groupID: Self.roomID), "nobody acted, so nobody has read it")
        #expect(harness.coachChanges.version == 1, "the request no longer waits")
    }

    /// What the caller did themselves is still no news when its row comes back; the lapse of another request
    /// that follows in their name is.
    @Test func whatTheCallerDidIsNoNewsWhereTheLapseInTheirNameIs() async {
        let harness = await connected()
        let sink = harness.sink(for: Self.roomID)

        await route(row("m1", .cancelled), through: harness, sink)
        #expect(harness.coachChanges.version == 0 && !harness.unread.hasUnread(groupID: Self.roomID), "their own act")

        await route(row("m2", .expired), through: harness, sink)
        #expect(harness.unread.hasUnread(groupID: Self.roomID) && harness.coachChanges.version == 1, "nobody's act")
    }

    /// Taking a request back is the caller's own act: its row is news to the coach, who gets it from the other
    /// person, and none to the one who took it back; a lapse in that person's name is news to them as well.
    @Test func aWithdrawalIsNewsToTheCoachAloneWhereTheLapseIsNewsToBoth() async {
        let coachs = await connected()
        await route(row("m1", .withdrawn, by: "u-2"), through: coachs, coachs.sink(for: Self.roomID))
        #expect(coachs.unread.hasUnread(groupID: Self.roomID) && coachs.coachChanges.version == 1, "news to the coach")

        let bookers = await connected()
        let sink = bookers.sink(for: Self.roomID)
        await route(row("m1", .withdrawn), through: bookers, sink)
        #expect(bookers.coachChanges.version == 0 && !bookers.unread.hasUnread(groupID: Self.roomID), "their own act")

        await route(row("m2", .expired), through: bookers, sink)
        #expect(bookers.unread.hasUnread(groupID: Self.roomID) && bookers.coachChanges.version == 1, "nobody's act")
    }
}
