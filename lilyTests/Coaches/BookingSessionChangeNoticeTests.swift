import Foundation
import Testing
@testable import lily

/// The four notices about a session's change in the inbox (a new time proposed, taken or turned down, the coach's
/// notes): Laurel's JSON decoded key for key, what each card says and which time it shows, where a tap leads (the
/// session's page on the reader's own side, read off the notice's two parties), and their pushes.
@MainActor
struct BookingSessionChangeNoticeTests {
    private typealias Samples = ContractSamples

    private static let samples: [(kind: InboxItemKind, json: String)] = [
        (.bookingTimeProposed, Samples.inboxBookingTimeProposed),
        (.bookingTimeAccepted, Samples.inboxBookingTimeAccepted),
        (.bookingTimeDeclined, Samples.inboxBookingTimeDeclined),
        (.bookingNotes, Samples.inboxBookingNotes),
    ]
    private static let bookingID = "b00c1e00-0000-4000-8000-000000000001"
    private static let start = CoachTime.utc("2026-09-26T16:00:00Z")
    private static let proposedStart = CoachTime.utc("2026-09-27T16:00:00Z")
    private static let hours = "18:00\u{2009}–\u{2009}19:00"

    private func item(_ json: String) throws -> InboxItem {
        try Samples.decode(InboxItem.self, from: json)
    }

    private func booking(_ json: String) throws -> BookingNoticePayload {
        try #require(try item(json).booking)
    }

    @Test func everyKindDecodesLaurelsItemAndGoesBackOutAsItCame() throws {
        for sample in Self.samples {
            let item = try item(sample.json)
            let booking = try #require(item.booking, "\(sample.kind.wireName)")
            #expect(item.kind == sample.kind && item.inviteAnswer == nil && item.isVisible)
            #expect(item.isVisible(coaches: true) && !item.isVisible(coaches: false), "hidden in a build without coaches")
            #expect(booking.bookingId == Self.bookingID && booking.coachId == "sub-7" && booking.bookerId == "sub-1")
            #expect(booking.coachName == "Marta Kowalska" && booking.bookerName == "Piotr" && booking.minutes == 60)
            #expect(booking.startsAt == Self.start && booking.endsAt == Self.start + .hour && booking.cancelledBy == nil)

            let wire = try Samples.jsonObject(from: sample.json)
            let encoded = try Samples.jsonObject(of: item)
            #expect(Set(encoded.keys) == Set(wire.keys) && encoded["kind"] as? String == sample.kind.wireName)
            let sent = try #require(encoded["booking"] as? [String: AnyHashable])
            #expect(sent == wire["booking"] as? [String: AnyHashable], "\(sample.kind.wireName)")
        }
        let wireNames = ["booking_time_proposed", "booking_time_accepted", "booking_time_declined", "booking_notes"]
        #expect(InboxItemKind.known.dropLast(8).suffix(4).map(\.wireName) == wireNames, "the four before the packs'")
        #expect(wireNames.map(InboxItemKind.init(wireName:)) == Self.samples.map(\.kind))
    }

    /// The three about a new time name the proposed start; a proposal goes to the side that answers, its answer
    /// to the side that proposed, the notes to the person who booked.
    @Test func eachNoticeSaysWhatWasProposedAndWhomItIsFor() throws {
        let proposed = try booking(Samples.inboxBookingTimeProposed)
        #expect(proposed.proposedStartsAt == Self.proposedStart && proposed.recipientRole == .coach)
        for json in [Samples.inboxBookingTimeAccepted, Samples.inboxBookingTimeDeclined] {
            let answer = try booking(json)
            #expect(answer.proposedStartsAt == Self.proposedStart && answer.recipientRole == .booker)
        }
        let notes = try booking(Samples.inboxBookingNotes)
        #expect(notes.proposedStartsAt == nil && notes.recipientRole == .booker)
        #expect(try booking(Samples.inboxBookingApproved).proposedStartsAt == nil, "a notice from before reads as before")
    }

    /// Who and what in one line, by kind and by the side the notice was written for; the captions are the ones
    /// the conversation's cards carry.
    @Test func theCardSaysWhoAndWhat() throws {
        let expected: [(json: String, card: [String])] = [
            (Samples.inboxBookingTimeProposed, ["New time proposed", "Piotr proposes a new time for Private lesson"]),
            (Samples.inboxBookingTimeAccepted, ["New time confirmed", "Marta Kowalska accepts the new time for Private lesson"]),
            (Samples.inboxBookingTimeDeclined, ["New time declined", "Private lesson with Marta Kowalska keeps its time"]),
            (Samples.inboxBookingNotes, ["Session notes", "Marta Kowalska leaves notes on Private lesson"]),
        ]
        for (json, card) in expected {
            let item = try item(json)
            let booking = try #require(item.booking)
            #expect([BookingNoticePayload.title(for: item.kind), booking.sentence(for: item.kind)] == card)
            #expect(item.caption == card.last)
        }

        let roles = (coach: #""recipientRole":"coach""#, booker: #""recipientRole":"booker""#)
        let byCoach = try item(Samples.inboxBookingTimeProposed.replacingOccurrences(of: roles.coach, with: roles.booker))
        #expect(byCoach.caption == "Marta Kowalska proposes a new time for Private lesson", "the coach proposed")
        let toCoach = try item(Samples.inboxBookingTimeAccepted.replacingOccurrences(of: roles.booker, with: roles.coach))
        #expect(toCoach.caption == "Piotr accepts the new time for Private lesson", "the booker took the coach's time")

        let proposed = try booking(Samples.inboxBookingTimeProposed)
        #expect(proposed.sentence(for: .bookingTimeProposed, person: "P", offer: "O") == "P proposes a new time for O")
        #expect(proposed.sentence(for: .bookingTimeDeclined, person: "P", offer: "O") == "O with P keeps its time")
        #expect(proposed.personName(for: .bookingTimeProposed) == "Piotr")
        #expect(proposed.personName(for: .bookingNotes) == "Marta Kowalska", "the notes are the coach's")
        #expect(proposed.changeSentence(for: .bookingApproved, person: "P", offer: "O") == nil)
    }

    /// A notice of what a conversation's row also tells names it by that row's event; a request, a reminder and
    /// a kind that is no booking's or that this build does not know have none.
    @Test func aNoticeIsNamedByTheEventItsRowTells() {
        let events: [InboxItemKind: BookingEvent] = [
            .bookingApproved: .approved, .bookingDeclined: .declined, .bookingCancelled: .cancelled,
            .bookingTimeProposed: .timeProposed, .bookingTimeAccepted: .timeAccepted,
            .bookingTimeDeclined: .timeDeclined, .bookingNotes: .notes,
            .bookingExpired: .expired, .bookingTimeWithdrawn: .timeWithdrawn, .bookingWithdrawn: .withdrawn,
        ]
        for kind in InboxItemKind.known + [.unknown("booking_notes_edited")] {
            #expect(kind.bookingEvent == events[kind], "\(kind.wireName)")
        }
        #expect(BookingNoticePayload.title(for: .bookingApproved) == "Session confirmed", "the captions it had")
        #expect(BookingNoticePayload.title(for: .bookingRequested) == "Session request")
    }

    /// The clock line is the proposed time on a proposal, over the time it would replace with its date spelled;
    /// the new time once it was taken; the session's own on every other notice.
    @Test func eachNoticeShowsTheTimeItIsAbout() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
        let dayBefore = CoachTime.instant("2026-09-25", "12:00")
        let proposed = try booking(Samples.inboxBookingTimeProposed)
        #expect(proposed.shownStart(for: .bookingTimeProposed) == Self.proposedStart)
        let line = proposed.sessionLine(for: .bookingTimeProposed, now: dayBefore, format: format)
        #expect(line == format.session(from: Self.proposedStart, to: Self.proposedStart + .hour, relativeTo: dayBefore))
        #expect(line.contains("27") && line.hasSuffix(Self.hours), "the proposed day and hours: \(line)")
        let replaced = try #require(proposed.replacedTimeLine(for: .bookingTimeProposed, format: format))
        #expect(replaced == "Instead of \(format.session(from: Self.start, to: Self.start + .hour))")
        #expect(replaced.contains("26") && !replaced.contains("Tomorrow"), "the date, spelled: \(replaced)")

        let accepted = try booking(Samples.inboxBookingTimeAccepted)
        #expect(accepted.shownStart(for: .bookingTimeAccepted) == Self.proposedStart, "the session at its new time")
        #expect(accepted.replacedTimeLine(for: .bookingTimeAccepted, format: format) == nil)
        let declined = try booking(Samples.inboxBookingTimeDeclined)
        #expect(declined.shownStart(for: .bookingTimeDeclined) == Self.start, "the time it keeps")
        #expect(declined.sessionLine(for: .bookingTimeDeclined, now: dayBefore, format: format) == "Tomorrow, \(Self.hours)")
        #expect(declined.replacedTimeLine(for: .bookingTimeDeclined, format: format) == nil)
        let notes = try booking(Samples.inboxBookingNotes)
        #expect(notes.sessionLine(for: .bookingNotes, now: dayBefore, format: format) == "Tomorrow, \(Self.hours)")

        #expect(notes.shownStart(for: .bookingTimeProposed) == Self.start, "a proposal that names no time shows the session's")
        #expect(notes.replacedTimeLine(for: .bookingTimeProposed, format: format) == nil)
        #expect(proposed.shownStart(for: .bookingApproved) == Self.start)
        #expect(proposed.shownStart(for: .bookingReminder) == Self.start)
    }

    /// The reader's side is read off the two parties the notice names, never off its kind: a new time is
    /// proposed and answered by either side. Where neither party is the reader it is the side it was written for.
    @Test func aTapOpensTheSessionOnTheReadersOwnSide() async throws {
        let harness = GroupHarness()
        let caller = TestFixtures.user.id
        let notices = [
            notice("n1", .bookingTimeProposed, coach: caller, booker: "sub-2", for: .coach),
            notice("n2", .bookingTimeProposed, coach: "sub-7", booker: caller, for: .booker),
            notice("n3", .bookingTimeAccepted, coach: caller, booker: "sub-2", for: .coach),
            notice("n4", .bookingTimeDeclined, coach: "sub-7", booker: caller, for: .booker),
            notice("n5", .bookingNotes, coach: "sub-7", booker: caller, for: .booker),
            notice("n6", .bookingNotes, coach: caller, booker: "sub-2", for: .unknown("operator")),
            notice("n7", .bookingTimeProposed, coach: "sub-7", booker: "sub-1", for: .coach),
        ]
        let viewModel = await harness.openInbox(notices)

        for notice in notices {
            await viewModel.openBooking(for: notice)
        }

        let opened = harness.bookingNotices.opened
        #expect(opened.map(\.role) == [.coach, .booker, .coach, .booker, .booker, .coach, .coach])
        #expect(opened.map(\.source) == notices.map { "notice \($0.id)" })
        #expect(opened.allSatisfy { $0.bookingID == "b1" && $0.tellingTheLists }, "a notice is news of its booking")
        #expect(harness.presentedError == nil && notices.allSatisfy { !viewModel.isBusy($0) })

        let payload = try #require(notices[0].booking)
        #expect(payload.side(of: nil) == .coach && payload.side(of: "sub-2") == .booker && payload.side(of: "sub-9") == .coach)
    }

    /// A kind a newer backend names is hidden as before, beside the four, and goes back out under its name; a
    /// known kind without its payload draws nothing.
    @Test func aKindThisBuildCannotNameIsStillTolerated() throws {
        let newer = try item(Samples.inboxBookingNotes.replacingOccurrences(of: "booking_notes", with: "booking_pack_approved"))
        #expect(newer.kind == .unknown("booking_pack_approved") && newer.booking != nil)
        #expect(!newer.isVisible && newer.caption == nil && BookingNoticePayload.title(for: newer.kind) == nil)
        #expect(try Samples.jsonObject(of: newer)["kind"] as? String == "booking_pack_approved")

        let bare = InboxItem(id: "i1", kind: .bookingTimeProposed, createdAt: .now)
        #expect(!bare.isVisible && bare.caption == nil)
        let known = try Self.samples.map { try item($0.json) }
        #expect(InboxTimeline.rows([bare, newer] + known).count == 5, "a day chip and the four cards")
    }

    /// The pushes of a new time and of the notes are booking updates: the same kind, id and role beside `aps`,
    /// so a tap goes where every booking notification goes and the same switch mutes them.
    @Test func theirPushesRouteAsEveryBookingUpdate() throws {
        for json in [Samples.pushBookingTimeProposed, Samples.pushBookingNotes] {
            let object = try Samples.jsonObject(from: json)
            let userInfo: [AnyHashable: Any] = Dictionary(uniqueKeysWithValues: object.map { (AnyHashable($0.key), $0.value) })
            #expect(PushPayload.tap(from: userInfo) == .booking(id: Self.bookingID, role: .booker))
            #expect(userInfo[AppConfig.Push.Payload.kind] as? String == NotificationKind.bookingUpdate.wireName)
        }
    }

    private func notice(_ id: String,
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
                                           locationName: "Tennis Club Tiergarten",
                                           recipientRole: role,
                                           proposedStartsAt: kind == .bookingNotes ? nil : Self.proposedStart)
        return InboxItem(id: id, kind: kind, createdAt: Self.start - .day, booking: payload)
    }
}
