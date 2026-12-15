import Foundation
import Testing
@testable import lily

/// My sessions' sections: what the caller must answer, what waits, what is ahead, what was called off and what is
/// over, judged at one moment.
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

    /// What stands first on My sessions and on Home: the confirmed session that comes first, whatever order the
    /// bookings are held in. A request is not agreed yet, and one that was called off will not take place.
    @Test func theNextSessionIsTheEarliestConfirmedOneThatHasNotEnded() {
        let request = booking("request")
        let sooner = booking("sooner", startsIn: .hour).approving(at: Self.before)
        let later = booking("later", startsIn: 2 * .day).approving(at: Self.before)
        let cancelled = booking("cancelled", startsIn: 30 * .minute).approving(at: Self.before).cancelling(by: .coach)
        let bookings = [later, cancelled, request, sooner]

        #expect(SessionsAgenda(bookings: bookings, now: Self.before).next == sooner)
        #expect(SessionsAgenda(bookings: bookings, now: Self.start + 90 * .minute).next == sooner,
                "a session under way is still the next one")
        #expect(SessionsAgenda(bookings: bookings, now: Self.start + 2 * .hour).next == later, "once it ended, the one after")
        #expect(SessionsAgenda(bookings: bookings, now: Self.start + 3 * .day).next == nil)
        #expect(SessionsAgenda(bookings: [request, cancelled], now: Self.before).next == nil)
    }

    /// What the caller must answer: a new time their coach proposed that still stands, for a confirmed session
    /// and for a request alike. The list points at them: each stands in the section of its status too.
    @Test func aNewTimeTheCoachProposedIsTheCallersToAnswerAndStaysWhereItStood() {
        let plain = booking("plain").approving(at: Self.before)
        let sooner = booking("sooner", startsIn: .hour).approving(at: Self.before).proposed(by: .coach)
        let later = booking("later", startsIn: 2 * .day).approving(at: Self.before).proposed(by: .coach)
        let request = booking("request", startsIn: 3 * .day).proposed(by: .coach)

        let agenda = SessionsAgenda(bookings: [plain, sooner, later, request], now: Self.before)

        #expect(agenda.toAnswer == [sooner, later, request], "the nearest start first")
        #expect(agenda.upcoming == [plain, sooner, later] && agenda.waiting == [request], "each still stands where it stood")
        #expect(agenda.next == plain, "and the next session is the next one, proposal or none")
        #expect(SessionsAgenda(bookings: [plain], now: Self.before).toAnswer.isEmpty)
    }

    /// A proposal of the caller's own waits for the coach, and one by a side this build cannot name is nobody's to
    /// answer here. One that lapsed is none either: its own start passed, or the session's, which goes on
    /// standing under Upcoming until it ends.
    @Test func theCallersOwnProposalALapsedOneAndOneByAnUnknownSideAreNotToAnswer() {
        let own = booking("own").approving(at: Self.before).proposed(by: .booker)
        let foreign = booking("foreign", startsIn: .hour).approving(at: Self.before).proposed(by: .unknown("operator"))
        let earlier = booking("earlier", startsIn: 2 * .day).approving(at: Self.before).proposed(by: .coach, movingBy: -1 * .day)
        let begun = booking("begun", startsIn: 3 * .day).approving(at: Self.before).proposed(by: .coach)
        let bookings = [own, foreign, earlier, begun]

        #expect(SessionsAgenda(bookings: bookings, now: Self.before).toAnswer == [earlier, begun])

        let proposedStart = Self.start + .day
        #expect(SessionsAgenda(bookings: bookings, now: proposedStart - 1).toAnswer == [earlier, begun])
        let lapsed = SessionsAgenda(bookings: bookings, now: proposedStart)
        #expect(lapsed.toAnswer == [begun] && lapsed.upcoming == [earlier, begun], "the proposed time has passed")

        let underWay = SessionsAgenda(bookings: bookings, now: Self.start + 3 * .day)
        #expect(underWay.toAnswer.isEmpty && underWay.upcoming == [begun], "a session that began keeps its time")
    }

    /// What a mark's glyph signals follows the booking as it reads at the moment: a declined request, a
    /// cancelled session and a request left unanswered past its start all came to nothing, and a status this
    /// build cannot name is words alone.
    @Test func aStandingSignalsWhatBecameOfTheBooking() throws {
        let later = Self.start + 2 * .hour
        let declined = SessionStanding(booking: booking("b").declining(at: Self.before), now: Self.before)
        #expect(declined == SessionStanding(text: AppBranding.Coaches.statusDeclined, signal: .calledOff))
        #expect(SessionStanding(booking: booking("d"), now: later).signal == .calledOff, "expired")
        #expect(SessionStanding(booking: booking("d"), now: Self.before).signal == .waiting)
        #expect(SessionStanding(booking: booking("a").approving(at: Self.before), now: later).signal == .finished)

        let json = ContractSamples.booking.replacingOccurrences(of: "\"pending\"", with: "\"rescheduled\"")
        let unnamed = try ContractSamples.decode(Booking.self, from: json)
        let standing = SessionStanding(booking: unnamed, now: unnamed.startsAt - .day)
        #expect(standing == SessionStanding(text: "rescheduled", signal: .unnamed))
    }

    /// The cards are keyed by which booking stands where: a cancel moves one from its section to another, which
    /// is a change; notes written on one that stays where it is are none.
    @Test func theCardsChangeWhenABookingChangesItsPlaceAndNotWhenItsWordsDo() {
        let waiting = booking("waiting")
        let confirmed = booking("confirmed", startsIn: .hour).approving(at: Self.before)
        let finished = booking("finished", startsIn: -2 * .day).approving(at: Self.before - 3 * .day)
        let agenda = SessionsAgenda(bookings: [finished, waiting, confirmed], now: Self.before)
        #expect(agenda.cards == [[], ["confirmed"], ["waiting"], ["confirmed"], [], ["finished"]])

        let cancelled = SessionsAgenda(bookings: [finished, waiting, confirmed.cancelling(by: .booker)], now: Self.before)
        #expect(cancelled.cards == [[], [], ["waiting"], [], ["confirmed"], ["finished"]])
        #expect(cancelled.cards != agenda.cards, "the session left Upcoming and the next session's card")

        let noted = finished.writingNotes(SessionNotesDraft(summary: "Serve", homework: ""), at: Self.before)
        let after = SessionsAgenda(bookings: [noted, waiting, confirmed], now: Self.before)
        #expect(after != agenda && after.cards == agenda.cards, "the card changed its words, not its place")
    }

    /// The two sections that fold hand over their own bookings.
    @Test func aFoldingSectionHoldsItsOwnBookings() {
        let cancelled = booking("cancelled", startsIn: .hour).cancelling(by: .coach)
        let finished = booking("finished", startsIn: -2 * .day).approving(at: Self.before - 3 * .day)
        let agenda = SessionsAgenda(bookings: [finished, cancelled], now: Self.before)
        #expect(agenda.bookings(in: .calledOff) == [cancelled] && agenda.bookings(in: .past) == [finished])
        #expect(FoldedSessions.allCases == [.calledOff, .past], "in the order the pane draws them")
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
