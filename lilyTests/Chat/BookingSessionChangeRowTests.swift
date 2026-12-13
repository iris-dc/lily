import Foundation
import Testing
@testable import lily

/// The `booking_update` rows about a new time and about the notes: the contract's JSON decoded for each event,
/// the reader's side read off the booking's other rows, the card's words for each event and side, the time a
/// proposal's card shows, and how long a session that moved offers the way there and the calendar.
@MainActor
struct BookingSessionChangeRowTests {
    private typealias Samples = ContractSamples

    private static let coach = "sub-7"
    private static let booker = "sub-2"
    private static let start = CoachTime.utc("2026-09-26T16:00:00Z")
    private static let proposedStart = CoachTime.utc("2026-09-27T16:00:00Z")
    private static let all = [Samples.bookingTimeProposedRow, Samples.bookingTimeAcceptedRow, Samples.bookingTimeDeclinedRow,
                              Samples.bookingTimeWithdrawnRow, Samples.bookingNotesRow]

    private func row(_ json: String) throws -> ChatMessage {
        try Samples.decode(ChatMessage.self, from: json)
    }

    private func booking(_ json: String) throws -> BookingRef {
        try #require(try row(json).booking)
    }

    @Test func eachEventDecodesWithWhatItCarries() throws {
        let proposed = try row(Samples.bookingTimeProposedRow)
        #expect(proposed.kind == .bookingUpdate && proposed.isSystem && proposed.text == nil)
        #expect(proposed.senderUserId == Self.booker && proposed.senderName == "Piotr")
        let card = try #require(proposed.booking)
        #expect(card.event == .timeProposed && card.startsAt == Self.start && card.endsAt == Self.start + .hour)
        #expect(card.proposedStartsAt == Self.proposedStart && card.proposedEndsAt == Self.proposedStart + .hour)
        #expect(card.proposedTime == DateInterval(start: Self.proposedStart, duration: .hour))
        #expect(card.place == nil && card.locationName == nil && card.meetingPoint == nil && card.cancelledBy == nil)

        for kept in try [Samples.bookingTimeDeclinedRow, Samples.bookingTimeWithdrawnRow].map(booking) {
            #expect(kept.startsAt == Self.start && kept.proposedStartsAt == Self.proposedStart && kept.place == nil)
        }
        #expect(try booking(Samples.bookingTimeDeclinedRow).event == .timeDeclined)
        #expect(try booking(Samples.bookingTimeWithdrawnRow).event == .timeWithdrawn)

        let accepted = try booking(Samples.bookingTimeAcceptedRow)
        #expect(accepted.event == .timeAccepted && accepted.startsAt == Self.proposedStart, "the session at its new time")
        #expect(accepted.endsAt == Self.proposedStart + .hour && accepted.proposedStartsAt == nil && accepted.proposedTime == nil)
        let spot = Coordinate(latitude: 52.5183, longitude: 13.3398)
        #expect(accepted.place == EventLocation(name: "Tennis Club Tiergarten", coordinate: spot))
        #expect(accepted.meetingPoint == "clubhouse door, court 3")

        let notes = try row(Samples.bookingNotesRow)
        #expect(notes.booking?.event == .notes && notes.text == nil, "the row carries none of the notes")
        #expect(notes.booking?.startsAt == Self.start && notes.booking?.proposedStartsAt == nil && notes.booking?.place == nil)
    }

    /// Each goes back out as it came, but for the end, which the app derives from the length and does not send.
    @Test func eachRowGoesBackOutAsItCame() throws {
        for json in Self.all {
            let received = try Samples.jsonObject(from: json)
            let wire = try #require(received["booking"] as? [String: AnyHashable])
            let encoded = try Samples.jsonObject(of: try row(json))
            var sent = try #require(encoded["booking"] as? [String: AnyHashable])
            #expect(sent["endsAt"] == nil)
            sent["endsAt"] = wire["endsAt"]
            #expect(sent == wire, "\(json)")
        }
    }

    /// A proposal that names its start alone ends the session's length later; one that names no time is still
    /// a proposal, shown at the session's own time.
    @Test func aProposalReadsWithoutItsEndAndWithoutItsTime() throws {
        let noEnd = try booking(Samples.bookingTimeProposedWithoutItsEndRow)
        #expect(noEnd.proposedEndsAt == nil && noEnd.proposedTime == DateInterval(start: Self.proposedStart, duration: .hour))
        #expect(noEnd.cardTime.start == Self.proposedStart)

        let bare = try booking(Samples.bookingTimeProposedBareRow)
        #expect(bare.event == .timeProposed && bare.proposedTime == nil && bare.updateTitle == "New time proposed")
        #expect(bare.cardTime == DateInterval(start: Self.start, duration: .hour) && bare.replacedTimeLine() == nil)
    }

    /// A row about a new time does not say which side posted it: either may propose and answer. The booking's
    /// other rows place the reader, and with none to go by the room places nobody.
    @Test func theReadersSideOfANewTimeFollowsFromTheBookingsOtherRows() throws {
        let request = try row(Samples.bookingRequestedRow)
        let approved = try row(Samples.bookingApprovedRow)
        let ofAnother = try row(Samples.bookingRequestedRow.replacingOccurrences(of: "000000000001", with: "000000000002"))
        let samples = [Samples.bookingTimeProposedRow, Samples.bookingTimeProposedByCoachRow, Samples.bookingTimeAcceptedRow,
                       Samples.bookingTimeDeclinedRow, Samples.bookingTimeWithdrawnRow]
        for time in try samples.map(row) {
            #expect(time.bookingActor == nil, "\(time.id)")
            #expect(time.bookingSide(of: Self.coach) == nil && time.bookingSide(of: Self.booker) == nil)
            for room in [[request, time], [time, approved], [ofAnother, request, approved, time]] {
                #expect(room.bookingSide(of: Self.booker, reading: time) == .booker, "\(time.id)")
                #expect(room.bookingSide(of: Self.coach, reading: time) == .coach, "\(time.id)")
            }
            #expect([time].bookingSide(of: Self.coach, reading: time) == nil, "nothing to go by")
            #expect([ofAnother, time].bookingSide(of: Self.coach, reading: time) == nil, "another booking's row says nothing")
        }
    }

    /// The notes are the coach's, and a row that names its side is read by itself, whatever the room holds.
    @Test func aRowThatNamesItsSideIsReadByItself() throws {
        let notes = try row(Samples.bookingNotesRow)
        #expect(notes.bookingActor == .coach)
        #expect(notes.bookingSide(of: Self.coach) == .coach && notes.bookingSide(of: Self.booker) == .booker)
        let request = try row(Samples.bookingRequestedRow)
        let rows = [request, notes]
        #expect(rows.bookingSide(of: Self.coach, reading: notes) == .coach)
        #expect(rows.bookingSide(of: Self.booker, reading: notes) == .booker)
        #expect([ChatMessage]().bookingSide(of: Self.coach, reading: request) == .coach)
        #expect(rows.bookingSide(of: Self.booker, reading: .fixture(id: "m1")) == nil, "a row that is no booking's")
    }

    /// The caption says what happened; the line under it who proposes or who left the notes, as the reader sees
    /// it, and for a proposal that came to nothing that the session keeps its time.
    @Test func theCardSaysWhatHappenedFromTheReadersSide() throws {
        let proposed = try booking(Samples.bookingTimeProposedRow)
        #expect(proposed.updateTitle == "New time proposed" && !proposed.keepsTheSessionAsItWas)
        #expect(proposed.updateSentence(isOwn: false, sender: "Piotr") == "Piotr proposes a new time for Private lesson")
        #expect(proposed.updateSentence(isOwn: true, sender: "Piotr") == "You proposed a new time for Private lesson")
        #expect(proposed.updateSentence(isOwn: false, person: "<1>", offer: "<2>") == "<1> proposes a new time for <2>")

        let accepted = try booking(Samples.bookingTimeAcceptedRow)
        #expect(accepted.updateTitle == "New time confirmed" && !accepted.keepsTheSessionAsItWas)
        #expect(accepted.updateSentence(isOwn: false, sender: "Marta Kowalska") == "Private lesson")
        #expect(accepted.updateSentence(isOwn: true, sender: "Marta Kowalska") == "Private lesson")

        let titles = [Samples.bookingTimeDeclinedRow: "New time declined", Samples.bookingTimeWithdrawnRow: "New time withdrawn"]
        for (json, title) in titles {
            let kept = try booking(json)
            #expect(kept.updateTitle == title && kept.keepsTheSessionAsItWas)
            #expect(kept.updateSentence(isOwn: false, sender: "Someone") == "Private lesson keeps its time")
            #expect(kept.updateSentence(isOwn: true, sender: "Someone") == "Private lesson keeps its time")
        }

        let notes = try booking(Samples.bookingNotesRow)
        #expect(notes.updateTitle == "Session notes" && !notes.keepsTheSessionAsItWas)
        #expect(notes.updateSentence(isOwn: false, sender: "Marta Kowalska") == "Marta Kowalska leaves notes on Private lesson")
        #expect(notes.updateSentence(isOwn: true, sender: "Marta Kowalska") == "You left notes on Private lesson")
    }

    /// A proposal's clock line is the proposed time, over the time it would replace with its date spelled; every
    /// other card shows the session as the row has it.
    @Test func aProposalShowsTheProposedTimeOverTheOneItWouldReplace() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
        let proposed = try booking(Samples.bookingTimeProposedRow)
        #expect(proposed.cardTime == DateInterval(start: Self.proposedStart, duration: .hour))
        let replaced = try #require(proposed.replacedTimeLine(format: format))
        #expect(replaced == "Instead of \(format.session(from: Self.start, to: Self.start + .hour))")
        #expect(replaced.contains("26") && replaced.hasSuffix("18:00\u{2009}–\u{2009}19:00"), "the date and the hours it has")

        for json in Self.all.dropFirst() {
            let other = try booking(json)
            #expect(other.cardTime == DateInterval(start: other.startsAt, duration: .hour), "\(json)")
            #expect(other.replacedTimeLine(format: format) == nil)
        }
        #expect(try booking(Samples.bookingTimeAcceptedRow).cardTime.start == Self.proposedStart, "the new time is the session's")
        #expect(try booking(Samples.bookingTimeDeclinedRow).cardTime.start == Self.start, "the time it keeps")
    }

    /// A proposal's card names both its days by the date: "Tomorrow" over "Instead of Sat 26 Sep" would be two
    /// ways to say a day on one card. A card with one time, a proposal that names none among them, says the day
    /// as an agenda does.
    @Test func aProposalsCardNamesBothItsDaysByTheDate() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
        let hours = "18:00\u{2009}–\u{2009}19:00"
        let dayOfTheSession = CoachTime.instant("2026-09-26", "12:00")
        let proposed = try booking(Samples.bookingTimeProposedRow)
        let line = proposed.timeLine(now: dayOfTheSession, format: format)
        #expect(line == format.session(from: Self.proposedStart, to: Self.proposedStart + .hour))
        #expect(line.contains("27") && !line.contains("Tomorrow"), "the proposed day by its date: \(line)")
        let replaced = try #require(proposed.replacedTimeLine(format: format))
        #expect(replaced.contains("26") && !replaced.contains("Today"), "as the day it would replace: \(replaced)")

        let dayBefore = CoachTime.instant("2026-09-25", "12:00")
        let bare = try booking(Samples.bookingTimeProposedBareRow)
        #expect(bare.timeLine(now: dayBefore, format: format) == "Tomorrow, \(hours)", "one time, one line")
        let accepted = try booking(Samples.bookingTimeAcceptedRow)
        #expect(accepted.timeLine(now: dayOfTheSession, format: format) == "Tomorrow, \(hours)")
        for json in [Samples.bookingTimeDeclinedRow, Samples.bookingRequestedRow] {
            #expect(try booking(json).timeLine(now: dayBefore, format: format) == "Tomorrow, \(hours)", "\(json)")
        }
    }

    /// A new time accepted settles the session as an approval does: the card says where the two meet and offers
    /// the way there and the calendar until the session at that time has ended.
    @Test func aSessionMovedToANewTimeOffersTheWayThereUntilThatTimeEnds() throws {
        let accepted = try booking(Samples.bookingTimeAcceptedRow)
        let place = try #require(accepted.place)
        #expect(accepted.placeLine == "Tennis Club Tiergarten · clubhouse door, court 3")
        #expect(accepted.wayThere(at: Self.start + .hour) == place, "the hour it had is over, the one it has is not")
        #expect(accepted.wayThere(at: accepted.endsAt - 1) == place && accepted.wayThere(at: accepted.endsAt) == nil)
        let draft = try #require(accepted.calendarDraft(with: "Piotr", in: CoachTime.berlin))
        #expect(draft.start == Self.proposedStart && draft.end == Self.proposedStart + .hour)

        for json in Self.all where json != Samples.bookingTimeAcceptedRow {
            let other = try booking(json)
            #expect(other.placeLine == nil && other.wayThere(at: Self.start - .day) == nil, "\(json)")
        }
    }

    /// A confirmation's controls leave once a later row moved its session, and the card of the new time has
    /// them until a later row moves or calls off that one. A proposal that came to nothing moves nothing.
    @Test func aLaterMoveTakesTheControlsOffTheCardBeforeIt() throws {
        let approved = try row(Samples.bookingApprovedRow)
        let proposed = try row(Samples.bookingTimeProposedRow)
        let accepted = try row(Samples.bookingTimeAcceptedRow)
        let unmoved = try [Samples.bookingTimeDeclinedRow, Samples.bookingTimeWithdrawnRow, Samples.bookingNotesRow].map(row)
        #expect([approved, proposed, accepted].supersede(approved), "the session moved")
        #expect(![approved, proposed, accepted].supersede(accepted), "the new time's own card keeps them")
        #expect(![approved, proposed].supersede(approved) && !([approved, proposed] + unmoved).supersede(approved))

        let movedAgain = try row(Samples.bookingTimeAcceptedRow.replacingOccurrences(of: "G5FB4", with: "G5FB8"))
        #expect([accepted, movedAgain].supersede(accepted) && ![accepted, movedAgain].supersede(movedAgain))
        let calledOff = try row(Samples.bookingCancelledRow.replacingOccurrences(of: "G5FB2", with: "G5FB9"))
        #expect([accepted, calledOff].supersede(accepted) && [approved, accepted, calledOff].supersede(approved))
        let earlier = try row(Samples.bookingCancelledRow)
        #expect(earlier.id < accepted.id && ![earlier, accepted].supersede(accepted), "only a row after it")
    }

    /// Each is a card with a caption, a system row of the timeline, hidden in a build without coaches.
    @Test func theTimelineShowsEachAsASystemRow() throws {
        for update in try Self.all.map(row) {
            #expect(update.booking?.updateTitle != nil, "\(update.id)")
            let shown = ChatTimeline.rows(ChatTimeline.Input(messages: [update], currentUserID: "sub-9", showsBookings: true))
            #expect(shown.count == 2 && shown.last == .system(update), "the day and the card")
            let hidden = ChatTimeline.rows(ChatTimeline.Input(messages: [update], currentUserID: "sub-9", showsBookings: false))
            #expect(hidden.isEmpty)
        }
    }
}
