import Foundation
import Testing
@testable import lily

/// The `booking_update` row of a request that reached its start unanswered: the contract's JSON decoded with and
/// without its optional key, the card's words for each side, whose name the row stands in though nobody posted
/// it, and what its arrival tells the lists.
@MainActor
struct BookingExpiredRowTests {
    private typealias Samples = ContractSamples

    private static let coach = "sub-7"
    private static let booker = "sub-2"
    private static let start = CoachTime.utc("2026-09-26T16:00:00Z")

    private func row(_ json: String) throws -> ChatMessage {
        try Samples.decode(ChatMessage.self, from: json)
    }

    private func booking(_ json: String) throws -> BookingRef {
        try #require(try row(json).booking)
    }

    @Test func theRowDecodesAndGoesBackOutAsItCame() throws {
        let lapsed = try row(Samples.bookingExpiredRow)
        #expect(lapsed.kind == .bookingUpdate && lapsed.isSystem && lapsed.text == nil && lapsed.clientMessageId == nil)
        #expect(lapsed.senderUserId == Self.booker && lapsed.senderName == "Piotr", "in the name of the person who asked")
        let card = try #require(lapsed.booking)
        #expect(card.event == .expired && card.bookingId == "b00c1e00-0000-4000-8000-000000000001")
        #expect(card.offerName == "Private lesson" && card.minutes == 60)
        #expect(card.startsAt == Self.start && card.endsAt == Self.start + .hour)
        #expect(card.place == nil && card.locationName == nil && card.meetingPoint == nil)
        #expect(card.cancelledBy == nil && card.proposedStartsAt == nil && card.proposedTime == nil)

        let received = try Samples.jsonObject(from: Samples.bookingExpiredRow)
        let wire = try #require(received["booking"] as? [String: AnyHashable])
        var sent = try #require(try Samples.jsonObject(of: lapsed)["booking"] as? [String: AnyHashable])
        #expect(sent["endsAt"] == nil, "the end is derived from the length and not sent")
        sent["endsAt"] = wire["endsAt"]
        #expect(sent == wire)

        #expect(BookingEvent(wireName: "expired") == .expired && BookingEvent.known.dropLast().last == .expired)
        #expect(BookingEvent.known.count == 10 && !BookingEvent.expired.settlesTheSession)
    }

    /// A row of a backend that leaves the end out is the same card; an event a newer backend names is still a
    /// plain line that says nothing of who it stands for.
    @Test func theRowReadsWithoutItsEndAndANewerEventIsStillTolerated() throws {
        let end = #""endsAt":"2026-09-26T17:00:00Z","#
        let noEnd = try booking(Samples.bookingExpiredRow.replacingOccurrences(of: end, with: ""))
        #expect(noEnd.event == .expired && noEnd.endsAt == Self.start + .hour && noEnd.updateTitle != nil)

        let lapsedEvent = #""event":"lapsed""#
        let newer = try row(Samples.bookingExpiredRow.replacingOccurrences(of: #""event":"expired""#, with: lapsedEvent))
        #expect(newer.booking?.event == .unknown("lapsed") && newer.booking?.updateTitle == nil)
        #expect(newer.bookingActor == nil && !newer.isUnprompted)
        let sent = try #require(try Samples.jsonObject(of: newer)["booking"] as? [String: Any])
        #expect(sent["event"] as? String == "lapsed")
    }

    /// Nobody acted, so the card says to neither side who did what: the person who asked reads of their
    /// request, the coach of that person's, and both that it was not answered in time.
    @Test func theCardIsWordedForEachSideAndBlamesNobody() throws {
        let card = try booking(Samples.bookingExpiredRow)
        #expect(card.updateTitle == BookingEvent.expired.title && card.updateTitle?.contains("expired") == true)

        let mine = card.updateSentence(isOwn: true, sender: "Piotr")
        #expect(mine.contains("Your request") && mine.contains("Private lesson") && !mine.contains("Piotr"), "\(mine)")
        let theirs = card.updateSentence(isOwn: false, sender: "Piotr")
        #expect(theirs.contains("Piotr") && theirs.contains("Private lesson") && !theirs.contains("You"), "\(theirs)")
        for line in [mine, theirs] {
            #expect(line.contains("not answered in time") && !line.contains("did not"), "\(line)")
        }
        #expect(card.updateSentence(isOwn: true, person: "<1>", offer: "<2>").contains("<2>"), "stand-ins stay whole")
        let marked = card.updateSentence(isOwn: false, person: "<1>", offer: "<2>")
        #expect(marked.contains("<1>") && marked.contains("<2>"), "\(marked)")

        #expect(!card.keepsTheSessionAsItWas, "said in the card's own voice")
        #expect(card.placeLine == nil && card.wayThere(at: Self.start - .day) == nil && card.replacedTimeLine() == nil)
        #expect(card.cardTime == DateInterval(start: Self.start, duration: .hour), "the time that was asked for")
    }

    /// The row stands in the booker's name, so whoever it is named for reads it as the person who asked and
    /// the other one as the coach; and it is nobody's post, which no other row of a booking is.
    @Test func theRowStandsInTheBookersNameAndIsNobodysPost() throws {
        let lapsed = try row(Samples.bookingExpiredRow)
        #expect(lapsed.bookingActor == .booker && lapsed.isUnprompted)
        #expect(lapsed.bookingSide(of: Self.booker) == .booker && lapsed.bookingSide(of: Self.coach) == .coach)
        #expect([lapsed].bookingSide(of: Self.coach, reading: lapsed) == .coach)

        let acted = [Samples.bookingRequestedRow, Samples.bookingApprovedRow, Samples.bookingDeclinedRow,
                     Samples.bookingCancelledRow, Samples.bookingTimeWithdrawnRow, Samples.bookingNotesRow,
                     Samples.bookingWithdrawnRow]
        for other in try acted.map(row) {
            #expect(!other.isUnprompted, "\(other.id)")
        }
        #expect(!ChatMessage.fixture(id: "m1").isUnprompted && !lapsed.markingDeleted().isUnprompted)
        let approved = try row(Samples.bookingApprovedRow)
        #expect(![approved, lapsed].supersede(approved), "a lapse calls no confirmed session off")
    }

    /// The card is a row of the transcript for both readers and goes with the feature; arriving live it marks
    /// the coaches' lists stale, as every row about a session does.
    @Test func theCardIsARowOfTheTranscriptAndItsArrivalMarksTheCoachesListsStale() throws {
        let lapsed = try row(Samples.bookingExpiredRow)
        for reader in [Self.booker, Self.coach] {
            let rows = ChatTimeline.rows(ChatTimeline.Input(messages: [lapsed], currentUserID: reader, showsBookings: true))
            #expect(rows.count == 2 && rows.last == .system(lapsed), "the day and the card, for \(reader)")
        }
        let hidden = ChatTimeline.rows(ChatTimeline.Input(messages: [lapsed], currentUserID: Self.coach, showsBookings: false))
        #expect(hidden.isEmpty, "a build without coaches draws no card")

        let coaches = ChangeTracker()
        let links = SystemRowLinks(events: FakeEventRepository(),
                                   tournaments: FakeTournamentRepository(),
                                   eventChanges: ChangeTracker(),
                                   tournamentChanges: ChangeTracker(),
                                   coachChanges: coaches)
        links.recordChange(for: lapsed.kind)
        #expect(coaches.version == 1)
    }
}
