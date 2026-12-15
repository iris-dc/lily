import Foundation
import Testing
@testable import lily

/// The notice of a request its author took back while it still waited, which goes to the coach in place of a
/// cancellation's: Laurel's JSON decoded key for key, with and without the side, what the card says, the event
/// of the conversation's row it is named by, where a tap leads, how its push routes, and a kind this build
/// cannot name still tolerated beside it.
@MainActor
struct BookingWithdrawnNoticeTests {
    private typealias Samples = ContractSamples

    private static let bookingID = "b00c1e00-0000-4000-8000-000000000001"
    private static let start = CoachTime.utc("2026-09-26T16:00:00Z")

    private func item(_ json: String) throws -> InboxItem {
        try Samples.decode(InboxItem.self, from: json)
    }

    @Test func theKindDecodesLaurelsItemAndGoesBackOutAsItCame() throws {
        let notice = try item(Samples.inboxBookingWithdrawn)
        #expect(notice.kind == .bookingWithdrawn && notice.inviteAnswer == nil && notice.isVisible)
        #expect(notice.isVisible(coaches: true) && !notice.isVisible(coaches: false), "hidden in a build without coaches")
        #expect(notice.createdAt == APIJSONCoding.parseInstant("2026-09-25T10:00:00Z"))

        let wire = try Samples.jsonObject(from: Samples.inboxBookingWithdrawn)
        let encoded = try Samples.jsonObject(of: notice)
        #expect(Set(encoded.keys) == Set(wire.keys) && encoded["kind"] as? String == "booking_withdrawn")
        let sent = try #require(encoded["booking"] as? [String: AnyHashable])
        #expect(sent == wire["booking"] as? [String: AnyHashable])

        #expect(InboxItemKind.known.last == .bookingWithdrawn && InboxItemKind.known.count == 24, "the newest, last")
        #expect(InboxItemKind(wireName: "booking_withdrawn") == .bookingWithdrawn)
        #expect(InboxItemKind(wireName: "booking_time_withdrawn") == .bookingTimeWithdrawn, "a new time's is another")

        let told = try #require(notice.booking)
        #expect(told.bookingId == Self.bookingID && told.coachId == "sub-7" && told.bookerId == "sub-1")
        #expect(told.startsAt == Self.start && told.endsAt == Self.start + .hour && told.minutes == 60)
        #expect(told.recipientRole == .coach && told.cancelledBy == .booker && told.proposedStartsAt == nil)
        #expect(told.venueName == "Tennis Club Tiergarten")
    }

    /// A notice that leaves the side out reads the same: only the person who asked can take a request back.
    @Test func theNoticeIsReadWithoutTheSide() throws {
        let bare = try item(Samples.inboxBookingWithdrawnBySomeone)
        let whole = try item(Samples.inboxBookingWithdrawn)
        let told = try #require(bare.booking)
        #expect(bare.isVisible && told.cancelledBy == nil && told.personName(for: bare.kind) == "Piotr")
        #expect(bare.caption == whole.caption && bare.caption != nil)
        let sent = try #require(try Samples.jsonObject(of: bare)["booking"] as? [String: Any])
        #expect(sent["cancelledBy"] == nil && sent["proposedStartsAt"] == nil)
    }

    /// The coach reads that the person withdraws the request, under the caption its card in the conversation
    /// carries; nothing says that a session was cancelled.
    @Test func theCoachReadsAWithdrawalAndNoCancellation() throws {
        let notice = try item(Samples.inboxBookingWithdrawn)
        let payload = try #require(notice.booking)
        let title = try #require(BookingNoticePayload.title(for: notice.kind))
        #expect(title == BookingEvent.withdrawn.title && title.contains("withdrawn"))
        #expect(title != BookingNoticePayload.title(for: .bookingCancelled))

        let sentence = try #require(payload.sentence(for: notice.kind))
        #expect(notice.caption == sentence, "\(sentence)")
        #expect(sentence.hasPrefix("Piotr ") && sentence.contains("withdraws") && sentence.contains("Private lesson"))
        #expect(sentence.contains("request") && !sentence.contains("cancel") && !sentence.contains("Marta"), "\(sentence)")
        #expect(sentence == payload.changeSentence(for: notice.kind, person: "Piotr", offer: "Private lesson"))
        #expect(payload.personName(for: notice.kind) == "Piotr", "whoever acted")
        let marked = try #require(payload.sentence(for: notice.kind, person: "<1>", offer: "<2>"))
        #expect(marked.contains("<1>") && marked.contains("<2>"), "stand-ins stay whole: \(marked)")

        #expect(payload.shownStart(for: notice.kind) == Self.start && payload.replacedTimeLine(for: notice.kind) == nil)
    }

    /// Named by the event its conversation's row tells, and no pack's.
    @Test func theKindIsNamedByTheEventItsRowTells() {
        #expect(InboxItemKind.bookingWithdrawn.bookingEvent == .withdrawn && InboxItemKind.bookingWithdrawn.packEvent == nil)
        #expect(InboxItemKind.bookingCancelled.bookingEvent == .cancelled, "a cancellation stays one")
        #expect(PackNoticePayload.title(for: .bookingWithdrawn) == nil)
    }

    /// A tap opens the session's page over the Coaching pane, as news of the booking; the push is a coaching
    /// update like the others, and a notice that arrives live is unread and handed on.
    @Test func aTapOpensTheSessionForTheCoachAndThePushRoutesAsEveryCoachingUpdate() async throws {
        let harness = GroupHarness()
        let notice = try item(Samples.inboxBookingWithdrawn)
        let viewModel = await harness.openInbox([notice])

        await viewModel.openBooking(for: notice)

        let opened = harness.bookingNotices.opened
        #expect(opened.map { $0.role } == [.coach] && opened.map { $0.bookingID } == [Self.bookingID])
        #expect(opened.map { $0.source } == ["notice \(notice.id)"] && opened.allSatisfy { $0.tellingTheLists })
        #expect(harness.presentedError == nil && !viewModel.isBusy(notice))

        let object = try Samples.jsonObject(from: Samples.pushBookingWithdrawn)
        let push = Dictionary(uniqueKeysWithValues: object.map { (AnyHashable($0.key), $0.value) })
        #expect(PushPayload.tap(from: push) == .booking(id: Self.bookingID, role: .coach))
        #expect(push[AppConfig.Push.Payload.kind] as? String == NotificationKind.bookingUpdate.wireName)
        #expect(PushPayload.tap(from: push, coaches: false) == nil, "nothing to open in a build without coaches")

        var arrived: [String] = []
        let live = GroupHarness()
        live.inbox.onLiveItem = { arrived.append($0.id) }
        live.inbox.apply(notice)
        #expect(live.inbox.hasUnread && live.inbox.newestVisible == notice && arrived == [notice.id])
    }

    /// A kind a newer backend names is hidden as before, beside this one, and a known kind without its payload
    /// draws nothing.
    @Test func aKindThisBuildCannotNameIsStillTolerated() throws {
        let renamed = Samples.inboxBookingWithdrawn.replacingOccurrences(of: "booking_withdrawn", with: "booking_recalled")
        let newer = try item(renamed)
        #expect(newer.kind == .unknown("booking_recalled") && newer.booking != nil)
        #expect(!newer.isVisible && newer.caption == nil && BookingNoticePayload.title(for: newer.kind) == nil)
        #expect(try Samples.jsonObject(of: newer)["kind"] as? String == "booking_recalled")

        let bare = InboxItem(id: "i1", kind: .bookingWithdrawn, createdAt: .now)
        #expect(!bare.isVisible && bare.caption == nil)
        let known = try item(Samples.inboxBookingWithdrawn)
        #expect(InboxTimeline.rows([bare, newer, known]).count == 2, "a day chip and the one card")
    }
}
