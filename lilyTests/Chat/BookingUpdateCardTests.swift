import Foundation
import Testing
@testable import lily

/// What a booking's row tells its card: which side the reader is on, the card's words for each event and side,
/// where a confirmed session meets, and how long the way there and the calendar are offered.
@MainActor
struct BookingUpdateCardTests {
    private typealias Samples = ContractSamples

    private static let coach = "sub-7"
    private static let booker = "sub-2"
    private static let before = Date(timeIntervalSince1970: 1_790_000_000)

    private func row(_ json: String) throws -> ChatMessage {
        try Samples.decode(ChatMessage.self, from: json)
    }

    private func booking(_ json: String) throws -> BookingRef {
        try #require(try row(json).booking)
    }

    /// A row of someone whose account is gone names them as every row does, on the request's card and on an
    /// update's: the localized name, never the placeholder the backend stored in its place.
    @Test func aDeletedSendersCardNamesThemAsADeletedUser() throws {
        let stored = try row(Samples.bookingCancelledByCoachRow)
        #expect(stored.shownSenderName == stored.senderName)
        let gone = ChatMessage(id: stored.id,
                               groupId: stored.groupId,
                               senderUserId: stored.senderUserId,
                               senderName: "stored placeholder",
                               deleted: true,
                               kind: stored.kind,
                               sentAt: stored.sentAt,
                               booking: stored.booking)
        let booking = try #require(gone.booking)
        let line = booking.updateSentence(isOwn: false, sender: gone.shownSenderName)
        #expect(line.contains(AppBranding.DeletedUser.name) && !line.contains("placeholder"), "\(line)")
    }

    /// The booker asks, the coach approves, declines and writes the notes, a cancellation names its side: the
    /// poster reads the row from that side and the other person from the other one.
    @Test func theReadersSideFollowsFromWhoPostedTheRowAndWhatHappened() throws {
        let request = try row(Samples.bookingRequestedRow)
        #expect(request.bookingActor == .booker)
        #expect(request.bookingSide(of: Self.booker) == .booker && request.bookingSide(of: Self.coach) == .coach)

        for answer in try [Samples.bookingApprovedRow, Samples.bookingDeclinedRow, Samples.bookingNotesRow].map(row) {
            #expect(answer.bookingActor == .coach, "\(answer.id)")
            #expect(answer.bookingSide(of: Self.coach) == .coach && answer.bookingSide(of: Self.booker) == .booker)
        }

        let byBooker = try row(Samples.bookingCancelledRow)
        #expect(byBooker.bookingActor == .booker)
        #expect(byBooker.bookingSide(of: Self.booker) == .booker && byBooker.bookingSide(of: Self.coach) == .coach)

        let byCoach = try row(Samples.bookingCancelledByCoachRow)
        #expect(byCoach.bookingActor == .coach)
        #expect(byCoach.bookingSide(of: Self.coach) == .coach && byCoach.bookingSide(of: Self.booker) == .booker)
    }

    /// Where the row does not say who acted it places nobody, neither its poster nor the other person: the
    /// booking's other rows, or what the app holds, say which pane the session opens over.
    @Test func aRowThatDoesNotSayWhoActedPlacesNobody() throws {
        let samples = [Samples.bookingNewerUpdateRow, Samples.bookingCancelledByOperatorRow, Samples.bookingCancelledBySomeoneRow]
        let silent = try samples.map(row) + [try row(Samples.bookingApprovedRow).markingDeleted()]
        for message in silent {
            #expect(message.bookingActor == nil, "\(message.id)")
            #expect(message.bookingSide(of: message.senderUserId) == nil && message.bookingSide(of: "sub-9") == nil)
            #expect([message].bookingSide(of: message.senderUserId, reading: message) == nil, "\(message.id)")
        }
        let line = ChatMessage.fixture(id: "m1")
        #expect(line.bookingActor == nil && line.bookingSide(of: nil) == nil)
        #expect(try row(Samples.bookingApprovedRow).bookingSide(of: nil) == .booker, "a guest posted nothing")
    }

    /// The caption says what happened; the line under it is the offer, and on a cancellation who called the
    /// session off, as the reader sees it.
    @Test func theCardSaysWhatHappenedAndOnACancellationWhoCalledItOff() throws {
        let approved = try booking(Samples.bookingApprovedRow)
        #expect(approved.updateTitle == "Session confirmed")
        #expect(approved.updateSentence(isOwn: false, sender: "Marta Kowalska") == "Private lesson")
        #expect(approved.updateSentence(isOwn: true, sender: "Marta Kowalska") == "Private lesson", "the coach reads the same")

        let declined = try booking(Samples.bookingDeclinedRow)
        #expect(declined.updateTitle == "Request declined")
        #expect(declined.updateSentence(isOwn: false, sender: "Marta Kowalska") == "Private lesson")
        #expect(declined.updateSentence(isOwn: true, sender: "Marta Kowalska") == "Private lesson")

        let cancelled = try booking(Samples.bookingCancelledRow)
        #expect(cancelled.updateTitle == "Session cancelled")
        #expect(cancelled.updateSentence(isOwn: true, sender: "Piotr") == "You cancelled Private lesson")
        #expect(cancelled.updateSentence(isOwn: false, sender: "Piotr") == "Piotr cancels Private lesson")
        #expect(cancelled.updateSentence(isOwn: false, person: "<1>", offer: "<2>") == "<1> cancels <2>", "stand-ins stay whole")
        #expect(cancelled.updateSentence(isOwn: true, person: "<1>", offer: "<2>") == "You cancelled <2>")

        #expect(try booking(Samples.bookingNewerUpdateRow).updateTitle == nil, "an update this build cannot name is no card")
    }

    /// "Park Tennis Club · clubhouse door, court 3": the place, then the coach's word on where exactly, on a
    /// confirmed session alone.
    @Test func aConfirmedSessionSaysWhereTheTwoMeet() throws {
        let approved = try booking(Samples.bookingApprovedRow)
        #expect(approved.placeLine == "Tennis Club Tiergarten · clubhouse door, court 3")

        let point = #","meetingPoint":"clubhouse door, court 3""#
        let noPoint = try booking(Samples.bookingApprovedRow.replacingOccurrences(of: point, with: ""))
        #expect(noPoint.meetingPoint == nil && noPoint.placeLine == "Tennis Club Tiergarten")
        let blankPoint = try booking(Samples.bookingApprovedRow.replacingOccurrences(of: "clubhouse door, court 3", with: "  "))
        #expect(blankPoint.placeLine == "Tennis Club Tiergarten", "a blank point adds no dot")

        #expect(try booking(Samples.bookingDeclinedRow).placeLine == nil)
        #expect(try booking(Samples.bookingCancelledRow).placeLine == nil)
        let cancelledAtAPlace = BookingRef(bookingId: "b1",
                                           offerName: "Lesson",
                                           minutes: 60,
                                           startsAt: approved.startsAt,
                                           event: .cancelled,
                                           locationName: "Tennis Club Tiergarten",
                                           latitude: 52.5183,
                                           longitude: 13.3398,
                                           cancelledBy: .coach)
        #expect(cancelledAtAPlace.placeLine == nil && cancelledAtAPlace.wayThere(at: Self.before) == nil)
    }

    /// The way there and the calendar are offered on a confirmed session with its place, until the session ends.
    @Test func theWayThereAndTheCalendarAreOfferedUntilTheSessionEnds() throws {
        let approved = try booking(Samples.bookingApprovedRow)
        let place = try #require(approved.place)
        #expect(Self.before < approved.startsAt, "the premise: the moment is before the session")
        #expect(approved.wayThere(at: Self.before) == place)
        #expect(approved.wayThere(at: approved.endsAt - 1) == place, "one under way still has a way there")
        #expect(approved.wayThere(at: approved.endsAt) == nil, "a finished one has none")

        let noSpot = try booking(Samples.bookingApprovedRow.replacingOccurrences(of: #""latitude":52.5183,"#, with: ""))
        #expect(noSpot.place == nil && noSpot.wayThere(at: Self.before) == nil)
        #expect(noSpot.calendarDraft(with: "Marta Kowalska") == nil, "nothing to hand the calendar without the spot")
        #expect(noSpot.placeLine == "Tennis Club Tiergarten · clubhouse door, court 3", "the place is still named")
        #expect(try booking(Samples.bookingDeclinedRow).wayThere(at: Self.before) == nil)
    }

    /// A confirmation stays in the conversation after its session is called off: a later row of the room says
    /// so, and the card then offers nothing ahead of the session. Nothing else among the rows calls a session off.
    @Test func aLaterCancellationCallsTheConfirmedSessionOff() throws {
        let approved = try row(Samples.bookingApprovedRow)
        let cancelled = try row(Samples.bookingCancelledRow)
        #expect([approved, cancelled].supersede(approved))
        #expect(![approved].supersede(approved) && ![ChatMessage]().supersede(approved))

        let others = try [Samples.bookingRequestedRow, Samples.bookingDeclinedRow, Samples.bookingNewerUpdateRow].map(row)
        #expect(!(others + [approved]).supersede(approved), "a request, a decline and an unknown update call nothing off")
        let ofAnother = try row(Samples.bookingCancelledRow.replacingOccurrences(of: "000000000001", with: "000000000002"))
        #expect(ofAnother.booking?.event == .cancelled && ![approved, ofAnother].supersede(approved))
        #expect(![approved, cancelled.markingDeleted()].supersede(approved), "a row that lost its booking says nothing")
        #expect(![approved, cancelled].supersede(cancelled) && ![approved, cancelled].supersede(.fixture(id: "m1")))
    }

    /// The calendar's event is the session as the row tells it: the offer and the other person, the place and its
    /// spot, the start and the end, in the zone it is handed.
    @Test func theCalendarDraftIsTheSessionAsTheRowTellsIt() throws {
        let approved = try booking(Samples.bookingApprovedRow)
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let draft = try #require(approved.calendarDraft(with: "Marta Kowalska", in: berlin))
        #expect(draft.title == "Private lesson with Marta Kowalska" && draft.locationName == "Tennis Club Tiergarten")
        #expect(draft.coordinate == Coordinate(latitude: 52.5183, longitude: 13.3398) && draft.timeZone == berlin)
        #expect(draft.start == approved.startsAt && draft.end == approved.endsAt)

        #expect(approved.calendarDraft(with: nil, in: berlin)?.title == "Private lesson", "a conversation that names nobody")
        #expect(approved.calendarDraft(with: "  ", in: berlin)?.title == "Private lesson")
    }
}
