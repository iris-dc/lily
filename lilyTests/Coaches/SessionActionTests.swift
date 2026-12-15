import Foundation
import Testing
@testable import lily

/// What a session's page offers and names, as pure rules over a booking: the grid's actions and its rows, who is
/// offered a new time, the way out at the foot, the coach's answers, the other person, the calendar's event, and
/// the chip of how the booking stands.
@MainActor
struct SessionActionTests {
    /// The fixture session's start; it runs for an hour.
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private static let before = start - .day

    private let request = Booking.fixture(startsAt: start)
    private var session: Booking { request.approving(at: Self.before) }

    /// The way there and the calendar make sense only while the session can still take place; the conversation
    /// stays whenever one can be offered.
    @Test func theGridOffersTheWayThereAndTheCalendarOnlyWhileTheSessionIsAhead() {
        let ahead: [SessionAction] = [.message, .directions, .calendar]
        #expect(request.sessionActions(as: .booker, now: Self.before, offersChat: true) == ahead)
        #expect(session.sessionActions(as: .booker, now: Self.start + 30 * .minute, offersChat: true) == ahead,
                "one under way is not over")
        #expect(session.sessionActions(as: .unknown("operator"), now: Self.before, offersChat: false) == [.directions, .calendar])

        let over = [session.cancelling(by: .coach), request.declining(at: Self.before)]
        for booking in over {
            #expect(booking.sessionActions(as: .booker, now: Self.before, offersChat: true) == [.message],
                    "\(booking.status.wireName)")
        }
        #expect(request.sessionActions(as: .booker, now: Self.start, offersChat: true) == [.message], "an expired request")
        let end = Self.start + .hour
        #expect(session.sessionActions(as: .booker, now: end, offersChat: true) == [.message], "a finished session")
        #expect(session.sessionActions(as: .booker, now: end, offersChat: false).isEmpty)
    }

    /// Either side of a confirmed session and the coach of a request may ask for another time: before the start,
    /// and while no proposal stands.
    @Test func aNewTimeIsOfferedToWhoeverMayProposeOne() {
        let before = Self.before
        func isOffered(_ booking: Booking, _ role: BookingRole, at moment: Date? = nil) -> Bool {
            booking.sessionActions(as: role, now: moment ?? before, offersChat: true).contains(.newTime)
        }
        #expect(isOffered(session, .booker) && isOffered(session, .coach), "either side of a confirmed session")
        #expect(isOffered(request, .coach) && !isOffered(request, .booker), "of a request, the coach alone")
        #expect(!isOffered(session, .unknown("operator")) && !isOffered(request, .unknown("operator")))
        #expect(session.sessionActions(as: .coach, now: Self.before, offersChat: false) == [.directions, .calendar, .newTime],
                "it needs no conversation")

        #expect(isOffered(session, .booker, at: Self.start - 1) && !isOffered(session, .booker, at: Self.start))
        #expect(isOffered(request, .coach, at: Self.start - 1) && !isOffered(request, .coach, at: Self.start))

        let over = [session.cancelling(by: .coach), request.declining(at: Self.before), request.cancelling(by: .booker)]
        for booking in over {
            #expect(!isOffered(booking, .booker) && !isOffered(booking, .coach), "\(booking.status.wireName)")
        }

        let proposed = session.proposed(by: .coach)
        #expect(!isOffered(proposed, .booker) && !isOffered(proposed, .coach), "one proposal at a time")
        let earlier = session.proposed(by: .booker, movingBy: -2 * .hour)
        #expect(!isOffered(earlier, .coach, at: Self.start - 3 * .hour), "it stands until its own start")
        #expect(isOffered(earlier, .coach, at: Self.start - .hour), "a proposal whose time passed is in nobody's way")
    }

    /// A page stays open across the session's start and its end: what it offers turns at the instant, not a
    /// second before.
    @Test func whatIsOfferedTurnsAtTheStartAndAtTheEndToTheSecond() {
        let (lastSecond, end) = (Self.start - 1, Self.start + .hour)
        let (all, underWay) = (SessionAction.allCases, [SessionAction.message, .directions, .calendar])

        #expect(request.isAnswerable(by: .coach, now: lastSecond) && !request.isAnswerable(by: .coach, now: Self.start))
        #expect(request.sessionCancel(for: .booker, now: lastSecond) == .request)
        #expect(request.sessionCancel(for: .booker, now: Self.start) == nil)
        #expect(session.sessionCancel(for: .coach, now: lastSecond) == .session)
        #expect(session.sessionCancel(for: .coach, now: Self.start) == nil)
        #expect(request.sessionActions(as: .coach, now: lastSecond, offersChat: true) == all)
        #expect(request.sessionActions(as: .coach, now: Self.start, offersChat: true) == [.message], "expired at its start")
        #expect(session.sessionActions(as: .booker, now: lastSecond, offersChat: true) == all)
        #expect(session.sessionActions(as: .booker, now: Self.start, offersChat: true) == underWay, "no other time once begun")
        #expect(session.sessionActions(as: .booker, now: end - 1, offersChat: true) == underWay, "still under way")
        #expect(session.sessionActions(as: .booker, now: end, offersChat: true) == [.message], "finished at its end")
    }

    @Test func theGridStandsItsActionsInRowsAndTheLastMayBeShorter() {
        let all = SessionAction.allCases
        #expect(all.rows(of: 2) == [[.message, .directions], [.calendar, .newTime]])
        #expect(all.rows(of: 1) == [[.message], [.directions], [.calendar], [.newTime]])
        #expect(all.rows(of: 3) == [[.message, .directions, .calendar], [.newTime]])
        #expect(all.rows(of: 4) == [all] && all.rows(of: 5) == [all])
        #expect([SessionAction.message].rows(of: 2) == [[.message]])
        #expect([SessionAction]().rows(of: 2).isEmpty && all.rows(of: 0).isEmpty)
    }

    /// Either side calls a confirmed session off; a request is withdrawn by whoever made it, and answered, not
    /// cancelled, by the coach. Nothing that started can be called off.
    @Test func theFootOffersTheCancelOfTheCallersSide() {
        #expect(request.sessionCancel(for: .booker, now: Self.before) == .request)
        #expect(request.sessionCancel(for: .coach, now: Self.before) == nil)
        #expect(request.sessionCancel(for: .unknown("operator"), now: Self.before) == .request)
        #expect(session.sessionCancel(for: .booker, now: Self.before) == .session)
        #expect(session.sessionCancel(for: .coach, now: Self.before) == .session)
        #expect(session.sessionCancel(for: .booker, now: Self.start) == nil, "it has started")
        #expect(request.sessionCancel(for: .booker, now: Self.start) == nil, "it has expired")
        #expect(session.cancelling(by: .booker).sessionCancel(for: .booker, now: Self.before) == nil)
    }

    @Test func onlyTheCoachAnswersAndOnlyWhileTheRequestWaits() {
        #expect(request.isAnswerable(by: .coach, now: Self.before))
        #expect(!request.isAnswerable(by: .booker, now: Self.before))
        #expect(!request.isAnswerable(by: .coach, now: Self.start), "its start has passed")
        #expect(!session.isAnswerable(by: .coach, now: Self.before), "it was answered")
    }

    /// The coach for the person who booked, that person for the coach; an account that is gone reads as the
    /// deleted user.
    @Test func theOtherPersonIsTheOtherSideOfTheBooking() {
        let coach = request.counterpart(for: .booker)
        #expect(coach == SessionCounterpart(id: "coach-1", name: "Marta Kowalska", isDeleted: false))
        #expect(request.counterpart(for: .unknown("operator")) == coach, "a side nobody names reads as the booker's")
        let booker = request.counterpart(for: .coach)
        #expect(booker == SessionCounterpart(id: TestFixtures.user.id, name: TestFixtures.displayName, isDeleted: false))

        let gone = Booking.fixture(coach: .fixture(deleted: true)).counterpart(for: .booker)
        #expect(gone.isDeleted && gone.name == AppBranding.DeletedUser.name)
    }

    /// The calendar's event: the offer with the other person, at the place, from start to end, in the coach's
    /// zone.
    @Test func theCalendarDraftIsTheSessionAtItsPlaceInTheCoachsZone() {
        let draft = session.calendarDraft(for: .booker)
        #expect(draft.title == "Private lesson with Marta Kowalska")
        #expect(draft.locationName == "Tennis Club Tiergarten" && draft.coordinate == AppConfig.Location.mockCenter)
        #expect(draft.start == Self.start && draft.end == Self.start + .hour)
        #expect(draft.timeZone == CoachTime.berlin)
        #expect(session.calendarDraft(for: .coach).title == "Private lesson with \(TestFixtures.displayName)")
    }

    /// The page names the clock its times are on only where the coach's clock shows another time at the start.
    @Test func theZoneIsNamedOnlyWhenTheClocksDiffer() throws {
        let warsaw = try #require(TimeZone(identifier: "Europe/Warsaw"))
        #expect(!request.startsOnAnotherClock(than: CoachTime.berlin))
        #expect(!request.startsOnAnotherClock(than: warsaw), "another zone on the same clock")
        #expect(request.startsOnAnotherClock(than: CoachTime.newYork))
    }

    /// One mark says how a booking stands: its status while it is ahead, with the accent's tick on a confirmed
    /// session alone, and what became of one that is over, each with the glyph of what it signals.
    @Test func theMarkSaysHowTheBookingStands() {
        let waiting = SessionMark(booking: request, now: Self.before).standing
        #expect(waiting == SessionStanding(text: AppBranding.Coaches.statusPending, signal: .waiting))
        let confirmed = SessionMark(booking: session, now: Self.before).standing
        #expect(confirmed == SessionStanding(text: AppBranding.Coaches.statusApproved, signal: .confirmed))
        let underWay = SessionMark(booking: session, now: Self.start + .hour - 1).standing
        #expect(underWay == confirmed, "to its last second")
        let finished = SessionMark(booking: session, now: Self.start + .hour).standing
        #expect(finished == SessionStanding(text: AppBranding.Coaches.Sessions.finished, signal: .finished))
        let stillWaiting = SessionMark(booking: request, now: Self.start - 1).standing
        #expect(stillWaiting == waiting, "until its start")
        let expired = SessionMark(booking: request, now: Self.start).standing
        #expect(expired == SessionStanding(text: AppBranding.Coaches.statusExpired, signal: .calledOff))
        let cancelled = SessionMark(booking: session.cancelling(by: .coach), now: Self.before).standing
        #expect(cancelled == SessionStanding(text: AppBranding.Coaches.statusCancelled, signal: .calledOff))
    }

    /// A mark made of words alone carries no glyph unless it is the confirmed one; whose answer something waits
    /// for is a waiting mark in the words handed in.
    @Test func aMarkOfWordsAloneSignalsOnlyWhatItIsToldTo() {
        #expect(SessionMark(text: "Soon").standing == SessionStanding(text: "Soon", signal: .unnamed))
        #expect(SessionMark(text: "Agreed", isConfirmed: true).standing.signal == .confirmed)
        #expect(SessionStanding.waiting("Waiting for Aylin") == SessionStanding(text: "Waiting for Aylin", signal: .waiting))
    }
}
