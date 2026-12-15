import Foundation
import Testing
@testable import lily

/// Where the three notices of a change that used to be told to nobody lead: a tap on a booking's opens the
/// session's page and on the pack's its pane, each on the reader's own side; their pushes route as every
/// coaching update's; and one that arrives live is handed on.
@MainActor
struct UntoldChangeNoticeOpeningTests {
    private typealias Samples = ContractSamples

    private static let bookingID = "b00c1e00-0000-4000-8000-000000000001"
    private static let start = CoachTime.utc("2026-09-26T16:00:00Z")
    private static let proposedStart = CoachTime.utc("2026-09-27T16:00:00Z")

    private func userInfo(_ json: String) throws -> [AnyHashable: Any] {
        let object = try Samples.jsonObject(from: json)
        return Dictionary(uniqueKeysWithValues: object.map { (AnyHashable($0.key), $0.value) })
    }

    /// The booking kinds open the session's page and the pack kind its pane, each on the reader's own side,
    /// and each is news of what it speaks of.
    @Test func aTapLeadsToTheSessionOrThePaneOnTheReadersSide() async throws {
        let harness = GroupHarness()
        let caller = TestFixtures.user.id
        let lapses = [
            bookingNotice("n1", .bookingExpired, coach: caller, booker: "sub-2", for: .coach),
            bookingNotice("n2", .bookingExpired, coach: "sub-7", booker: caller, for: .booker),
            bookingNotice("n3", .bookingTimeWithdrawn, coach: caller, booker: "sub-2", for: .coach),
            bookingNotice("n4", .bookingTimeWithdrawn, coach: "sub-7", booker: caller, for: .booker),
        ]
        let withdrawn = packNotice("n5", coach: caller, booker: "sub-2")
        let viewModel = await harness.openInbox(lapses + [withdrawn])

        for notice in lapses {
            await viewModel.openBooking(for: notice)
        }
        await viewModel.openPack(for: withdrawn)

        let sessions = harness.bookingNotices.opened
        #expect(sessions.map { $0.role } == [.coach, .booker, .coach, .booker])
        #expect(sessions.map { $0.source } == lapses.map { "notice \($0.id)" })
        #expect(sessions.allSatisfy { $0.bookingID == "b1" && $0.tellingTheLists }, "a notice is news of its booking")
        let panes = harness.packNotices.opened
        #expect(panes.map { $0.role } == [.coach] && panes.map { $0.packID } == ["p1"])
        #expect(panes.map { $0.source } == ["notice n5"] && panes.allSatisfy { $0.tellingTheLists })
        let told = try #require(withdrawn.pack)
        #expect(viewModel.pane(for: told) == .coaching, "the pane the request stood on")
        #expect(harness.presentedError == nil && !viewModel.isBusy(withdrawn))
    }

    /// The three pushes are coaching updates: the bookings' kind, with the booking or the pack and the side
    /// beside `aps`, so a tap goes where every such notification goes and the one switch mutes them.
    @Test func theirPushesRouteAsEveryCoachingUpdate() throws {
        let expired = try userInfo(Samples.pushBookingExpired)
        let takenBack = try userInfo(Samples.pushBookingTimeWithdrawn)
        let withdrawn = try userInfo(Samples.pushPackCancelled)
        #expect(PushPayload.tap(from: expired) == .booking(id: Self.bookingID, role: .coach))
        #expect(PushPayload.tap(from: takenBack) == .booking(id: Self.bookingID, role: .booker))
        #expect(PushPayload.tap(from: withdrawn) == .pack(id: Samples.packID, role: .coach))
        for payload in [expired, takenBack, withdrawn] {
            #expect(payload[AppConfig.Push.Payload.kind] as? String == NotificationKind.bookingUpdate.wireName)
            #expect(PushPayload.tap(from: payload, coaches: false) == nil, "nothing to open in a build without coaches")
        }
    }

    /// A notice counts as unread like any item, and one that arrives live is handed on, so the coaches' lists
    /// read again: a request that lapsed is one the pane still shows as waiting.
    @Test func aLiveNoticeIsUnreadAndIsHandedOn() async throws {
        let harness = GroupHarness()
        var arrived: [String] = []
        harness.inbox.onLiveItem = { arrived.append($0.id) }
        let notice = try Samples.decode(InboxItem.self, from: Samples.inboxBookingExpiredToCoach)

        harness.inbox.apply(notice)
        #expect(harness.inbox.hasUnread && harness.inbox.newestVisible == notice && arrived == [notice.id])
    }

    private func bookingNotice(_ id: String,
                               _ kind: InboxItemKind,
                               coach: String,
                               booker: String,
                               for role: BookingRole) -> InboxItem {
        let payload = BookingNoticePayload(bookingId: "b1",
                                           coachId: coach,
                                           coachName: "Marta Kowalska",
                                           bookerId: booker,
                                           bookerName: "Piotr",
                                           offerName: "Private lesson",
                                           minutes: 60,
                                           startsAt: Self.start,
                                           recipientRole: role,
                                           proposedStartsAt: kind == .bookingTimeWithdrawn ? Self.proposedStart : nil)
        return InboxItem(id: id, kind: kind, createdAt: Self.start - .day, booking: payload)
    }

    private func packNotice(_ id: String, coach: String, booker: String) -> InboxItem {
        let payload = PackNoticePayload(packId: "p1",
                                        coachId: coach,
                                        bookerId: booker,
                                        coachName: "Marta Kowalska",
                                        bookerName: "Piotr",
                                        offerName: "Private lesson",
                                        sessions: 5,
                                        price: Price(amount: 200, currencyCode: "EUR"),
                                        recipientRole: .coach)
        return InboxItem(id: id, kind: .packCancelled, createdAt: Self.start - .day, pack: payload)
    }
}
