import Foundation
import Testing
@testable import lily

/// What the Coaching pane holds of new times and notes at one moment: the new times clients proposed, to answer
/// beside the requests, and what a row of today says of its session's proposal and notes.
@MainActor
struct CoachingAgendaProposalTests {
    /// Tuesday 8 December 2026, noon in Berlin: the week runs from Monday the 7th to Sunday the 13th.
    nonisolated private static let now = CoachTime.instant("2026-12-08", "12:00")
    private static let own = Coach.fixture(id: TestFixtures.user.id)

    /// An hour's lesson with the caller's coach, asked for by Piotr: waiting, or approved the day before.
    private func booking(_ id: String, _ day: String, _ time: String, approved: Bool = false) -> Booking {
        let request = Booking.fixture(id: id,
                                      coach: Self.own,
                                      bookerId: "u-piotr",
                                      bookerName: "Piotr",
                                      startsAt: CoachTime.instant(day, time))
        return approved ? request.approving(at: Self.now - .day) : request
    }

    /// The bookings, in the backend's order by start, as the pane lays them out on a Berlin calendar whose week
    /// begins on Monday: at noon on Tuesday unless the test names another moment.
    private func layOut(_ bookings: [Booking], at moment: Date = Self.now) -> CoachingAgenda {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = 2
        return CoachingAgenda(bookings: bookings, now: moment, calendar: calendar)
    }

    /// Beside the requests the coach answers the new times clients proposed for confirmed sessions, the nearest
    /// session first. The list points at them: each still stands under its day or its week.
    @Test func theNewTimesClientsProposedAreToAnswerBesideTheRequests() {
        let today = booking("today", "2026-12-08", "18:00", approved: true).proposed(by: .booker)
        let request = booking("request", "2026-12-09", "17:00")
        let thursday = booking("thursday", "2026-12-10", "17:00", approved: true).proposed(by: .booker)
        let plain = booking("plain", "2026-12-11", "10:00", approved: true)
        let nextWeek = booking("next-week", "2026-12-15", "19:00", approved: true).proposed(by: .booker)

        let agenda = layOut([today, request, thursday, plain, nextWeek])

        #expect(agenda.proposals == [today, thursday, nextWeek], "the nearest session first, whichever week it is in")
        #expect(agenda.requests == [request] && agenda.toAnswerCount == 4)
        #expect(agenda.today.map(\.booking) == [today] && agenda.thisWeek == [thursday, plain] && agenda.later == [nextWeek],
                "each still stands where it stood")
        #expect(layOut([request, plain]).proposals.isEmpty && layOut([plain]).toAnswerCount == 0)
    }

    /// The coach's own proposal waits for the client. A request is one thing to answer, whoever proposed another
    /// time for it. A proposed time that has passed is none, and its session goes on standing.
    @Test func aProposalOfTheCoachsOwnALapsedOneAndARequestsAreNoProposalsToAnswer() {
        let own = booking("own", "2026-12-09", "17:00", approved: true).proposed(by: .coach)
        let lapsing = booking("lapsing", "2026-12-10", "17:00", approved: true).proposed(by: .booker, movingBy: -1 * .day)
        let request = booking("request", "2026-12-11", "17:00").proposed(by: .coach)
        let odd = booking("odd", "2026-12-11", "18:00").proposed(by: .booker)
        let bookings = [own, lapsing, request, odd]

        let agenda = layOut(bookings)
        let waiting = bookings.filter { $0.waitsForCoach(now: Self.now) }
        #expect(agenda.proposals == [lapsing] && agenda.requests == [request, odd])
        #expect(agenda.toAnswerCount == 3 && waiting == [lapsing, request, odd], "each booking once")

        let proposedStart = CoachTime.instant("2026-12-09", "17:00")
        #expect(layOut(bookings, at: proposedStart - 1).proposals == [lapsing])
        let lapsed = layOut(bookings, at: proposedStart)
        #expect(lapsed.proposals.isEmpty && lapsed.thisWeek == [lapsing] && lapsed.toAnswerCount == 2)
    }

    /// A row of today says the new time that stands for its session, as the coach reads it, and one that is over
    /// carries the mark of its notes once they are written.
    @Test func aRowOfTodaySaysTheNewTimeThatStandsAndMarksTheNotesOfOneThatIsOver() throws {
        let notes = SessionNotesDraft(summary: "We worked on the serve toss.", homework: "")
        let written = booking("written", "2026-12-08", "08:00", approved: true).writingNotes(notes, at: Self.now - .hour)
        let bare = booking("bare", "2026-12-08", "09:00", approved: true)
        let moving = booking("moving", "2026-12-08", "18:00", approved: true).proposed(by: .booker)

        let rows = layOut([written, bare, moving]).today
        try #require(rows.count == 3)

        let finished = AppBranding.Coaches.Sessions.finished
        #expect(rows.map(\.hasNotes) == [true, false, false])
        #expect(rows[0].standing == AppBranding.Groups.caption([finished, AppBranding.Coaches.Notes.cardMark]))
        #expect(rows[1].standing == finished && rows[2].standing == nil, "one still ahead says nothing of how it ended")
        #expect(rows[0].proposal == nil && rows[1].proposal == nil)
        #expect(rows[2].proposal == ListedProposal(booking: moving, role: .coach, now: Self.now))
        #expect(rows[2].proposal?.isReadersOwn == false && rows[2].proposal?.counterpart.name == "Piotr")
    }
}
