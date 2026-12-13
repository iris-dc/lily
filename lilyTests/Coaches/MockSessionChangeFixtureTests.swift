import Foundation
import Testing
@testable import lily

/// The mock world's bookings of the new-time and notes round, as the two agendas are given them: for the person
/// who booked, a confirmed session whose coach proposed a new time and a finished one with notes; for the coach,
/// a confirmed session whose client proposed a new time and a finished one nothing is written about yet.
@MainActor
struct MockSessionChangeFixtureTests {
    private static let fixtures = MockCoachFixtures.self

    private let world = MockCoachWorld()
    private let coaching = MockCoachWorld(callerIsCoach: true)
    private let now = MockCoachWorld.start

    /// The device's calendar on the coaches' clock, the week beginning on `firstWeekday` (1 is Sunday).
    private static func calendar(firstWeekday: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    /// Marta would rather start an hour later on Saturday: the caller answers, and the session with Aylin that
    /// morning stays the next one.
    @Test func theCallerHasANewTimeToAnswer() async throws {
        let bookings = try await world.mock.bookings(as: .booker)
        let session = try #require(bookings.first { $0.id == Self.fixtures.callerNewTimeBookingID })
        let proposal = try #require(session.proposal)

        #expect(session.status == .approved && session.coachName == "Marta Kowalska" && session.offer.name == "Private lesson")
        #expect(session.startsAt == CoachTime.instant("2026-12-12", "12:00"))
        #expect(session.endsAt == CoachTime.instant("2026-12-12", "13:00"))
        #expect(session.answeredAt == now - 4 * .day && session.createdAt == now - 5 * .day && session.note == nil)
        #expect(session.meetingPoint == Self.fixtures.martaMeetingPoint && session.locationName == "Tennis Club Tiergarten")
        #expect(proposal.id == Self.fixtures.martaProposalID && TestFixtures.isBackendEventId(proposal.id))
        #expect(proposal.by == .coach && proposal.startsAt == CoachTime.instant("2026-12-12", "13:00"))
        #expect(proposal.endsAt == CoachTime.instant("2026-12-12", "14:00"))
        #expect(proposal.createdAt == now - 3 * .hour)
        #expect(session.mustAnswerProposal(as: .booker, now: now) && !session.canWithdrawProposal(as: .booker, now: now))
        #expect(!session.canPropose(as: .booker, now: now) && session.canCancel(now: now))

        let agenda = SessionsAgenda(bookings: bookings, now: now)
        #expect(agenda.upcoming.map(\.id) == [Self.fixtures.callerUpcomingBookingID, session.id])
        #expect(agenda.next?.id == Self.fixtures.callerUpcomingBookingID, "the session with Aylin stays the next one")
        #expect(agenda.waiting.map(\.id) == [Self.fixtures.callerPendingBookingID] && agenda.calledOff.isEmpty)
        #expect(bookings.filter { $0.mustAnswerProposal(as: .booker, now: now) }.map(\.id) == [session.id], "one thing to answer")
    }

    /// The session with Marta six days ago: reviewed already, so nothing asks about it, and with her notes and
    /// the homework, written two hours after it ended.
    @Test func theCallerHasAFinishedSessionWithNotes() async throws {
        let bookings = try await world.mock.bookings(as: .booker)
        let session = try #require(bookings.first { $0.id == Self.fixtures.callerNotedBookingID })
        let notes = try #require(session.notes)

        #expect(session.status == .approved && session.coachId == Self.fixtures.martaID && session.offer.name == "Private lesson")
        #expect(session.startsAt == CoachTime.instant("2026-11-30", "18:00"))
        #expect(session.endsAt == CoachTime.instant("2026-11-30", "19:00"))
        #expect(session.reviewed && !session.canReview && session.proposal == nil)
        #expect(notes.summary == Self.fixtures.notesSummary && notes.homework == Self.fixtures.notesHomework)
        #expect(notes.writtenAt == CoachTime.instant("2026-11-30", "21:00") && notes.updatedAt == nil)
        #expect(SessionNotesDraft(notes: notes).isValid, "what the mock seeds, the route would take")

        let agenda = SessionsAgenda(bookings: bookings, now: now)
        #expect(agenda.past.map(\.id) == [Self.fixtures.callerFinishedBookingID, session.id], "the latest first")
        #expect(bookings.filter(\.canReview).map(\.id) == [Self.fixtures.callerFinishedBookingID], "the review asks as before")
        #expect(bookings.filter { $0.notes != nil }.map(\.id) == [session.id])
        #expect(try await world.mock.coach(id: Self.fixtures.martaID).rating.count == 38, "no review was added for it")
    }

    /// The coach's side: Felix's session of the Tuesday after next, for which he asked the Wednesday evening,
    /// stands after the bookings the world had, and Piotr's lesson two weeks ago has no notes yet.
    @Test func theCoachHasANewTimeToAnswerAndASessionToWriteUp() async throws {
        let received = try await coaching.mock.bookings(as: .coach)
        let felix = try #require(received.last)
        let proposal = try #require(felix.proposal)
        let finished = try #require(received.first { $0.id == Self.fixtures.piotrFinishedSessionID })

        let ids = Self.fixtures
        #expect(received.map(\.id) == ["b00c1e00-0000-4000-8000-000000000025", finished.id, ids.piotrRequestID,
                                       ids.saraRequestID, ids.miaSessionID, ids.felixSessionID])
        #expect(felix.status == .approved && felix.bookerName == "Felix" && felix.bookerId == Self.fixtures.personID("Felix"))
        #expect(felix.offer.name == "Lesson" && felix.isNewClient && felix.sessionsTogether == 0)
        #expect(felix.startsAt == CoachTime.instant("2026-12-15", "19:00"))
        #expect(felix.endsAt == CoachTime.instant("2026-12-15", "20:00"))
        #expect(felix.answeredAt == now - 2 * .day && felix.meetingPoint == Self.fixtures.callerMeetingPoint)
        #expect(proposal.id == Self.fixtures.felixProposalID && proposal.by == .booker && proposal.createdAt == now - 5 * .hour)
        #expect(proposal.startsAt == CoachTime.instant("2026-12-16", "18:00"))
        #expect(proposal.endsAt == CoachTime.instant("2026-12-16", "19:00"))
        #expect(received.filter { $0.mustAnswerProposal(as: .coach, now: now) }.map(\.id) == [felix.id], "one thing to answer")
        #expect(!felix.canWithdrawProposal(as: .coach, now: now) && !felix.canPropose(as: .coach, now: now))

        #expect(finished.status == .approved && finished.bookerName == "Piotr" && finished.notes == nil)
        #expect(finished.startsAt == CoachTime.instant("2026-11-22", "18:00") && finished.canWriteNotes(as: .coach, now: now))
        #expect(received.filter { $0.canWriteNotes(as: .coach, now: now) }.count == 2, "Piotr's two earlier sessions")
        #expect(received.allSatisfy { $0.notes == nil })
        #expect(try await coaching.mock.coach()?.sessionCount == 4, "Piotr's two, Mia's and Felix's")
    }

    /// The new bookings hold whenever the mock starts: the caller's session with a new time comes after the one
    /// with Aylin on the same day, Felix's stands outside the week that holds today whichever day a week begins
    /// on, and each proposed start is one the coach could give the booking.
    @Test(arguments: ["2026-12-06 10:00", "2026-12-07 08:00", "2026-12-08 19:00", "2026-12-12 23:30", "2027-03-27 12:00",
                      "2027-03-28 12:00", "2027-10-30 22:00", "2027-10-31 04:00", "2027-01-01 00:00"])
    func theNewBookingsHoldWheneverTheWorldStarts(start: String) async throws {
        let parts = start.split(separator: " ").map(String.init)
        let now = CoachTime.instant(parts[0], parts[1])
        let mock = MockCoachWorld(callerIsCoach: true, now: now).mock
        let mine = try await mock.bookings(as: .booker)
        let received = try await mock.bookings(as: .coach)
        let upcoming = try #require(mine.first { $0.id == Self.fixtures.callerUpcomingBookingID })
        let moving = try #require(mine.first { $0.id == Self.fixtures.callerNewTimeBookingID })
        let noted = try #require(mine.first { $0.id == Self.fixtures.callerNotedBookingID })
        let felix = try #require(received.first { $0.id == Self.fixtures.felixSessionID })

        #expect(moving.startsAt > upcoming.startsAt && SessionsAgenda(bookings: mine, now: now).next?.id == upcoming.id)
        #expect(CalendarDay(moving.startsAt, in: CoachTime.berlin) == CalendarDay(upcoming.startsAt, in: CoachTime.berlin))
        #expect(noted.hasEnded(now: now) && (noted.notes?.writtenAt ?? .distantFuture) <= now && !noted.canReview)
        #expect(mine.filter(\.canReview).map(\.id) == [Self.fixtures.callerFinishedBookingID])
        #expect(felix.startsAt > now + 7 * .day && felix.startsAt <= now + 15 * .day)
        for booking in [moving, felix] {
            let proposal = try #require(booking.standingProposal(now: now), "\(booking.id)")
            let coach = try mock.stored(booking.coachId)
            let calendar = mock.calendar(of: coach, leavingOut: booking.id)
            let minutes = booking.offer.minutes
            #expect(calendar.isStart(booking.startsAt, minutes: minutes), "\(booking.id) starts on its coach's grid")
            #expect(calendar.isStart(proposal.startsAt, minutes: minutes), "\(booking.id) could start when it was proposed")
            #expect(calendar.isFree(proposal.startsAt, minutes: minutes, now: now), "\(booking.id): nobody else holds it")
            #expect(proposal.endsAt.timeIntervalSince(proposal.startsAt) == TimeInterval(minutes) * .minute)
        }
        for firstWeekday in [1, 2] {
            let agenda = CoachingAgenda(bookings: received, now: now, calendar: Self.calendar(firstWeekday: firstWeekday))
            #expect(agenda.later.contains(felix) && !agenda.thisWeek.contains(felix), "a week beginning on \(firstWeekday)")
            #expect(!agenda.today.contains { $0.booking.id == felix.id } && agenda.sessionsThisWeek <= 1, "Mia's at most")
            #expect(Set(agenda.requests.map(\.id)) == [Self.fixtures.piotrRequestID, Self.fixtures.saraRequestID])
        }
    }
}
