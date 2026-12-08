import Foundation
import Testing
@testable import lily

/// My sessions' sections: what waits, what is ahead, what was called off and what is over, judged at one moment.
struct SessionsAgendaTests {
    /// The fixture session's start; it runs for an hour.
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private static let before = start - .day

    private func booking(_ id: String, startsIn offset: TimeInterval = 0) -> Booking {
        .fixture(id: id, startsAt: Self.start + offset)
    }

    @Test func aBookingStandsInTheSectionOfItsStatus() {
        let waiting = booking("waiting")
        let confirmed = booking("confirmed", startsIn: .hour).approving(at: Self.before)
        let declined = booking("declined", startsIn: 2 * .hour).declining(at: Self.before)
        let cancelled = booking("cancelled", startsIn: 3 * .hour).cancelling(by: .coach)

        let agenda = SessionsAgenda(bookings: [waiting, confirmed, declined, cancelled], now: Self.before)

        #expect(agenda.waiting == [waiting] && agenda.upcoming == [confirmed])
        #expect(agenda.calledOff == [declined, cancelled], "called off before their time, the nearest first")
        #expect(agenda.past.isEmpty, "a date that is still ahead is not past")
        #expect(!agenda.isEmpty && SessionsAgenda(bookings: [], now: Self.before).isEmpty)

        let later = SessionsAgenda(bookings: [waiting, confirmed, declined, cancelled], now: Self.start + .day)
        #expect(later.calledOff.isEmpty, "once their time has passed they are past")
        #expect(later.past == [cancelled, declined, confirmed, waiting], "what is over reads from the latest start back")
        #expect(!SessionsAgenda(bookings: [cancelled], now: Self.before).isEmpty)
    }

    /// The list may have been loaded before the start passed: the agenda judges by the clock, not by the stored word.
    @Test func aRequestWhoseStartPassedIsOverAndAConfirmedSessionIsAheadUntilItEnds() {
        let request = booking("request")
        let session = booking("session").approving(at: Self.before)
        let bookings = [request, session]

        let during = SessionsAgenda(bookings: bookings, now: Self.start + 30 * .minute)
        #expect(during.waiting.isEmpty && during.upcoming == [session] && during.past == [request])
        #expect(request.standing(now: Self.start + 30 * .minute) == AppBranding.Coaches.statusExpired)

        let after = SessionsAgenda(bookings: bookings, now: Self.start + .hour)
        #expect(after.upcoming.isEmpty && after.past == [session, request])
    }

    @Test func whatIsOverSaysHowItStands() {
        let later = Self.start + 2 * .hour
        #expect(booking("a").approving(at: Self.before).standing(now: later) == AppBranding.Coaches.Sessions.finished)
        #expect(booking("b").declining(at: Self.before).standing(now: later) == AppBranding.Coaches.statusDeclined)
        #expect(booking("c").cancelling(by: .booker).standing(now: later) == AppBranding.Coaches.statusCancelled)
        #expect(booking("d").standing(now: later) == AppBranding.Coaches.statusExpired)
        #expect(!booking("e").isOver(now: Self.before) && booking("e").isOver(now: later))
    }

    /// A status a newer backend sends offers nothing and is not waited for.
    @Test func aStatusThisBuildCannotNameIsOver() throws {
        let json = ContractSamples.booking.replacingOccurrences(of: "\"pending\"", with: "\"rescheduled\"")
        let booking = try ContractSamples.decode(Booking.self, from: json)

        let agenda = SessionsAgenda(bookings: [booking], now: booking.startsAt - .day)
        #expect(agenda.past == [booking] && agenda.waiting.isEmpty && agenda.upcoming.isEmpty)
        #expect(booking.standing(now: booking.startsAt - .day) == "rescheduled")
    }

    @Test func aDeletedCoachIsShownAsTheDeletedUser() {
        #expect(booking("a").shownCoachName == "Marta Kowalska")
        let gone = Booking.fixture(coach: .fixture(deleted: true))
        #expect(gone.shownCoachName == AppBranding.DeletedUser.name)
    }
}
