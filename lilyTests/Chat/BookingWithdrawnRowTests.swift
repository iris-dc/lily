import Foundation
import Testing
@testable import lily

/// The `booking_update` row of a request its author took back while it still waited: the contract's JSON decoded
/// with and without its optional key, the card's words for each side, which say a withdrawal and no cancelled
/// session, and whose post it is: the booker's own, where a lapse's row is nobody's.
@MainActor
struct BookingWithdrawnRowTests {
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
        let taken = try row(Samples.bookingWithdrawnRow)
        #expect(taken.kind == .bookingUpdate && taken.isSystem && taken.text == nil && taken.clientMessageId == nil)
        #expect(taken.senderUserId == Self.booker && taken.senderName == "Piotr", "sent as the person who asked")
        let card = try #require(taken.booking)
        #expect(card.event == .withdrawn && card.bookingId == "b00c1e00-0000-4000-8000-000000000001")
        #expect(card.offerName == "Private lesson" && card.minutes == 60)
        #expect(card.startsAt == Self.start && card.endsAt == Self.start + .hour)
        #expect(card.place == nil && card.locationName == nil && card.meetingPoint == nil)
        #expect(card.cancelledBy == nil && card.proposedStartsAt == nil && card.proposedTime == nil)

        let received = try Samples.jsonObject(from: Samples.bookingWithdrawnRow)
        let wire = try #require(received["booking"] as? [String: AnyHashable])
        var sent = try #require(try Samples.jsonObject(of: taken)["booking"] as? [String: AnyHashable])
        #expect(sent["endsAt"] == nil, "the end is derived from the length and not sent")
        sent["endsAt"] = wire["endsAt"]
        #expect(sent == wire)

        #expect(BookingEvent(wireName: "withdrawn") == .withdrawn && BookingEvent.known.last == .withdrawn)
        #expect(BookingEvent.known.count == 10 && !BookingEvent.withdrawn.settlesTheSession)
        #expect(BookingEvent(wireName: "time_withdrawn") == .timeWithdrawn, "a new time taken back is another event")
    }

    /// A row of a backend that leaves the end out is the same card, and one that names the side all the same
    /// still decodes and stands on the booker's side.
    @Test func theRowReadsWithoutItsEndAndWithASideItNeedNotName() throws {
        let end = #","endsAt":"2026-09-26T17:00:00Z""#
        let noEnd = try booking(Samples.bookingWithdrawnRow.replacingOccurrences(of: end, with: ""))
        #expect(noEnd.event == .withdrawn && noEnd.endsAt == Self.start + .hour && noEnd.updateTitle != nil)

        let sided = #""event":"withdrawn","cancelledBy":"booker""#
        let named = try row(Samples.bookingWithdrawnRow.replacingOccurrences(of: #""event":"withdrawn""#, with: sided))
        #expect(named.booking?.event == .withdrawn && named.booking?.cancelledBy == .booker)
        #expect(named.bookingActor == .booker)
    }

    /// No session was called off: the caption is a pack request's "Request withdrawn", the person who asked
    /// reads that they withdrew their request, the coach that the person withdraws theirs, and neither line
    /// speaks of a cancellation.
    @Test func theCardSaysAWithdrawalToEachSideAndNoCancellation() throws {
        let card = try booking(Samples.bookingWithdrawnRow)
        let title = try #require(card.updateTitle)
        #expect(title == BookingEvent.withdrawn.title && title.contains("withdrawn") && title.contains("Request"))
        #expect(title == PackEvent.cancelled.title, "captioned as a pack request taken back is")
        #expect(title != BookingEvent.cancelled.title && title != BookingEvent.timeWithdrawn.title)

        let mine = card.updateSentence(isOwn: true, sender: "Piotr")
        #expect(mine.contains("You withdrew") && mine.contains("Private lesson") && !mine.contains("Piotr"), "\(mine)")
        let theirs = card.updateSentence(isOwn: false, sender: "Piotr")
        #expect(theirs.contains("Piotr") && theirs.contains("withdraws") && theirs.contains("Private lesson"), "\(theirs)")
        #expect(!theirs.contains("You"), "\(theirs)")
        for line in [mine, theirs] {
            #expect(line.contains("request") && !line.contains("cancel"), "\(line)")
        }
        #expect(card.updateSentence(isOwn: true, person: "<1>", offer: "<2>").contains("<2>"), "stand-ins stay whole")
        let marked = card.updateSentence(isOwn: false, person: "<1>", offer: "<2>")
        #expect(marked.contains("<1>") && marked.contains("<2>"), "\(marked)")

        #expect(!card.keepsTheSessionAsItWas, "said in the card's own voice")
        #expect(card.placeLine == nil && card.wayThere(at: Self.start - .day) == nil && card.replacedTimeLine() == nil)
        #expect(card.cardTime == DateInterval(start: Self.start, duration: .hour), "the time that was asked for")
    }

    /// The person who asked did it themselves: the row is their post, read by them as the booker and by the
    /// other one as the coach, and no news in their own name, which only a lapse's row is.
    @Test func theRowIsTheBookersOwnPostAndNotNobodys() throws {
        let taken = try row(Samples.bookingWithdrawnRow)
        #expect(taken.bookingActor == .booker && !taken.isUnprompted)
        #expect(taken.bookingSide(of: Self.booker) == .booker && taken.bookingSide(of: Self.coach) == .coach)
        #expect([taken].bookingSide(of: Self.coach, reading: taken) == .coach)
        #expect(try row(Samples.bookingExpiredRow).isUnprompted, "the premise: a lapse's row is")

        let approved = try row(Samples.bookingApprovedRow)
        #expect(![approved, taken].supersede(approved), "a withdrawal calls no confirmed session off")
    }

    /// The card is a row of the transcript for both readers and goes with the feature; arriving live it marks
    /// the coaches' lists stale, as every row about a session does.
    @Test func theCardIsARowOfTheTranscriptAndItsArrivalMarksTheCoachesListsStale() throws {
        let taken = try row(Samples.bookingWithdrawnRow)
        for reader in [Self.booker, Self.coach] {
            let rows = ChatTimeline.rows(ChatTimeline.Input(messages: [taken], currentUserID: reader, showsBookings: true))
            #expect(rows.count == 2 && rows.last == .system(taken), "the day and the card, for \(reader)")
        }
        let hidden = ChatTimeline.rows(ChatTimeline.Input(messages: [taken], currentUserID: Self.coach, showsBookings: false))
        #expect(hidden.isEmpty, "a build without coaches draws no card")

        let coaches = ChangeTracker()
        let links = SystemRowLinks(events: FakeEventRepository(),
                                   tournaments: FakeTournamentRepository(),
                                   eventChanges: ChangeTracker(),
                                   tournamentChanges: ChangeTracker(),
                                   coachChanges: coaches)
        links.recordChange(for: taken.kind)
        #expect(coaches.version == 1)
    }
}
