import Foundation
import Testing
@testable import lily

/// What each screen says of a session's place, with a venue and without one, as pure rules over a coach, a
/// booking and a notice: a card's place line, the page's actions, the calendar's event, the coach's line of
/// today's hours, the request's summary, the invitation and the inbox's card.
@MainActor
struct SessionVenueTests {
    /// The fixture session's start; it runs for an hour.
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private static let before = start - .day
    private static let end = start + .hour

    private let named = Booking.fixture(startsAt: start).approving(at: before)
    private let freeRequest = Booking.fixture(coach: .fixture(venueName: nil), startsAt: start)
    private var free: Booking { freeRequest.approving(at: Self.before) }

    /// A card's place line: the venue for good, or that the place is to be agreed while the session can still
    /// take place.
    @Test func aCardNamesTheVenueOrSaysThePlaceIsToBeAgreedUntilTheSessionIsOver() {
        let toBeAgreed = AppBranding.Coaches.Place.toBeAgreed
        #expect(named.placeLine(now: Self.before) == "Tennis Club Tiergarten" && !named.awaitsPlace(now: Self.before))
        #expect(named.placeLine(now: Self.end) == "Tennis Club Tiergarten", "a venue stays on a finished session")

        #expect(free.venue == nil && free.awaitsPlace(now: Self.before) && toBeAgreed.contains("to be agreed"))
        #expect(free.placeLine(now: Self.before) == toBeAgreed && freeRequest.placeLine(now: Self.before) == toBeAgreed)
        #expect(free.placeLine(now: Self.start + 30 * .minute) == toBeAgreed, "one under way is not over")
        #expect(free.placeLine(now: Self.end) == nil && !free.awaitsPlace(now: Self.end), "over: nothing is left to agree")
        #expect(free.cancelling(by: .coach).placeLine(now: Self.before) == nil)
        #expect(freeRequest.placeLine(now: Self.start) == nil, "an expired request")
    }

    /// The page offers the way there only to a venue; the conversation, the calendar and a new time stay.
    @Test func thePageOffersNoWayThereWithoutAVenue() {
        #expect(freeRequest.sessionActions(as: .booker, now: Self.before, offersChat: true) == [.message, .calendar])
        #expect(free.sessionActions(as: .coach, now: Self.before, offersChat: false) == [.calendar, .newTime])
        #expect(free.sessionActions(as: .booker, now: Self.end, offersChat: true) == [.message])
        #expect(named.sessionActions(as: .coach, now: Self.before, offersChat: false) == [.directions, .calendar, .newTime])
    }

    /// The calendar's event of a session without a venue has no place: its spot is the centre of an area.
    @Test func theCalendarEventOfASessionWithoutAVenueHasNoPlace() {
        let draft = free.calendarDraft(for: .booker)
        #expect(draft.locationName == nil && draft.coordinate == nil)
        #expect(draft.title == "Private lesson with Marta Kowalska" && draft.start == Self.start && draft.end == Self.end)

        let placed = named.calendarDraft(for: .booker)
        #expect(placed.locationName == "Tennis Club Tiergarten" && placed.coordinate == AppConfig.Location.mockCenter)
    }

    /// The coach's line of today's hours is built from parts: a missing venue leaves no dot behind.
    @Test func todaysLineLeavesAMissingVenueOut() {
        let separator = AppBranding.Events.captionSeparator
        let line = CoachingTodayRow(booking: free, hasEnded: false).facts
        #expect(line == [TestFixtures.displayName, "Private lesson"].joined(separator: separator))
        #expect(CoachingTodayRow(booking: named, hasEnded: false).facts == line + separator + "Tennis Club Tiergarten")
    }

    /// Before a request is sent its summary names the venue, or says that the place is to be agreed, in the
    /// words the session's card and page say it in once the request is sent: one wording for one fact.
    @Test func aRequestsSummaryNamesTheVenueOrSaysThePlaceIsToBeAgreedAsTheSessionDoes() {
        let toBeAgreed = AppBranding.Coaches.Place.toBeAgreed
        #expect(Coach.fixture().placeLine == "Tennis Club Tiergarten")
        #expect(Coach.fixture(venueName: nil).placeLine == toBeAgreed && Coach.fixture(venueName: " ").placeLine == toBeAgreed)
        let asked = Booking.fixture(coach: .fixture(venueName: nil))
        #expect(asked.placeLine(now: asked.startsAt - .day) == Coach.fixture(venueName: nil).placeLine)
        #expect(toBeAgreed.contains("to be agreed"))
    }

    /// The invitation's first line names the venue only where the session has one, and the sheet's note then
    /// asks the coach to say where the two meet.
    @Test func theInvitationNamesAPlaceOnlyWhereTheSessionHasAVenue() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
        let saturday = CoachTime.instant("2026-12-12", "10:00")
        let request = Booking.fixture(coach: .fixture(venueName: nil), bookerName: "Piotr Nowak", startsAt: saturday)

        let line = ApproveInvitation(booking: request, usualText: nil, format: format).greeting
        #expect(line.hasPrefix("Hi Piotr, see you on ") && line.hasSuffix(" at 10:00."), "\(line)")
        #expect(!line.contains(" at  ") && !line.contains("nil"))

        let withVenue = AppBranding.Coaches.ApproveInvite.confirmationNote(hasVenue: true)
        let without = AppBranding.Coaches.ApproveInvite.confirmationNote(hasVenue: false)
        #expect(withVenue.contains("directions") && !without.contains("directions") && without.contains("where you meet"))
    }

    /// The inbox's card draws the venue's line only for a notice that names one.
    @Test func aNoticeNamesTheVenueOnlyWhereThereIsOne() {
        func notice(_ locationName: String?) -> BookingNoticePayload {
            BookingNoticePayload(bookingId: "b1",
                                 coachId: "coach-1",
                                 coachName: "Marta Kowalska",
                                 bookerId: "u-1",
                                 bookerName: "Piotr",
                                 offerName: "Private lesson",
                                 minutes: 60,
                                 startsAt: Self.start,
                                 locationName: locationName,
                                 recipientRole: .booker)
        }
        #expect(notice("Tennis Club Tiergarten").venueName == "Tennis Club Tiergarten")
        #expect(notice(nil).venueName == nil && notice("  ").venueName == nil)
    }
}
