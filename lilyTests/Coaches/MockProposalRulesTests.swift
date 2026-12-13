import Foundation
import Testing
@testable import lily

/// The mock's rules for proposing a new time are the contact plan's 3.1: who may propose, what the start must be,
/// the half hours it holds, one proposal at a time, and the refusals in the backend's order.
@MainActor
struct MockProposalRulesTests {
    private let world = MockCoachWorld()
    private let coaching = MockCoachWorld(callerIsCoach: true)
    private let upcomingID = MockCoachFixtures.callerUpcomingBookingID
    private let pendingID = MockCoachFixtures.callerPendingBookingID
    private let newTimeID = MockCoachFixtures.callerNewTimeBookingID
    private let mia = MockCoachFixtures.miaSessionID
    private let felix = MockCoachFixtures.felixSessionID
    /// A session of Felix with Marta: nothing of the caller's.
    private let strangersID = "b00c1e00-0000-4000-8000-000000000011"

    private func aylinIsFree(_ day: String, _ time: String) async throws -> Bool? {
        try await world.isFree(at: MockCoachFixtures.aylinID, offerID: MockCoachFixtures.aylinRunningFormID, day, time)
    }

    /// The person who booked a confirmed session proposes: the session keeps its time, and the proposed hour is
    /// held on the coach's grid beside it.
    @Test func theBookerOfAConfirmedSessionProposesAndTheTimeIsHeld() async throws {
        let start = CoachTime.instant("2026-12-13", "10:00")
        let proposed = try await world.mock.propose(id: upcomingID, startsAt: start)
        let proposal = try #require(proposed.proposal)

        #expect(proposal.by == .booker && proposal.startsAt == start && proposal.createdAt == MockCoachWorld.start)
        #expect(proposal.endsAt == CoachTime.instant("2026-12-13", "11:00"), "the session keeps its length")
        #expect(TestFixtures.isBackendEventId(proposal.id))
        #expect(proposed.startsAt == CoachTime.instant("2026-12-12", "09:00") && proposed.status == .approved)
        #expect(try await world.mock.booking(id: upcomingID) == proposed)
        for time in ["09:30", "10:00", "10:30"] {
            #expect(try await aylinIsFree("2026-12-13", time) == false, "\(time) runs into the proposed hour")
        }
        for time in ["09:00", "11:00"] {
            #expect(try await aylinIsFree("2026-12-13", time) == true, "\(time) stands beside it")
        }
        #expect(try await aylinIsFree("2026-12-12", "09:00") == false, "the session holds its own time meanwhile")
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "new time proposed by the booker", upcomingID) == 1)
    }

    /// The coach proposes too, and the booking's own half hours do not stand in its way: half an hour later is
    /// a start it can have.
    @Test func aMoveByHalfAnHourIsNotStoppedByTheBookingsOwnHalfHours() async throws {
        let proposed = try await coaching.mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-12", "10:30"))

        #expect(proposed.proposal?.by == .coach && proposed.proposal?.endsAt == CoachTime.instant("2026-12-12", "11:30"))
        for time in ["09:30", "10:00", "10:30", "11:00"] {
            #expect(try await coaching.isFreeAtOwnCoach("2026-12-12", time) == false, "\(time) is held by one of the two")
        }
        for time in ["09:00", "11:30", "12:00"] {
            #expect(try await coaching.isFreeAtOwnCoach("2026-12-12", time) == true, "\(time) is free")
        }
    }

    /// One answer for every way the start cannot be had: held by someone else, running into a held half hour,
    /// outside the coach's hours. The lead a fresh request owes is not asked of a new time, as the backend's
    /// `isOpenStart` asks none: a start half an hour ahead will do.
    @Test func aStartThatCannotBeHadIsUnavailable() async throws {
        let mock = coaching.mock
        for (day, time) in [("2026-12-08", "18:00"), ("2026-12-08", "17:30"), ("2026-12-13", "10:00"), ("2026-12-12", "12:30"),
                            ("2026-12-10", "16:30")] {
            let start = CoachTime.instant(day, time)
            await #expect(throws: AppError.slotUnavailable, "\(day) \(time)") { try await mock.propose(id: mia, startsAt: start) }
        }
        #expect(try await mock.booking(id: mia).proposal == nil, "a refusal leaves no proposal behind")

        coaching.clock.now = CoachTime.instant("2026-12-07", "16:30")
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-07", "17:00") == false, "too soon for a fresh request")
        let soon = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-07", "17:00"))
        #expect(soon.proposal?.startsAt == CoachTime.instant("2026-12-07", "17:00"), "a new time owes no lead")
    }

    /// A coach who paused takes no new request and keeps the sessions they have: one of them can still move,
    /// though nothing reads free on the grid everyone sees.
    @Test func aPausedCoachStillMovesTheSessionsTheyHave() async throws {
        let mock = coaching.mock
        var draft = CoachDraft(coach: try #require(try await mock.coach()))
        draft.listed = false
        _ = try await mock.save(draft)
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-07", "17:00") == false, "nothing is on offer")

        let proposed = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-07", "17:00"))

        #expect(proposed.proposal?.by == .coach && proposed.proposal?.startsAt == CoachTime.instant("2026-12-07", "17:00"))
    }

    /// What the body's validation refuses is a bare `400`, which reads as the route's fallback: off the grid, not
    /// ahead, beyond the horizon, or the start the session already has.
    @Test func aStartTheValidationRefusesIsTheRoutesFallback() async throws {
        let mock = coaching.mock
        let onTheGrid = CoachTime.instant("2026-12-09", "18:00")
        let refused = [onTheGrid + 10 * .minute, onTheGrid + 1, MockCoachWorld.start, MockCoachWorld.start - .hour,
                       CoachTime.instant("2027-02-08", "18:00"), CoachTime.instant("2026-12-12", "10:00")]
        for start in refused {
            await #expect(throws: AppError.bookingActionFailed, "\(start)") { try await mock.propose(id: mia, startsAt: start) }
        }
        #expect(try await mock.propose(id: mia, startsAt: onTheGrid).proposal?.startsAt == onTheGrid)
    }

    /// Laurel's order (`BookingProposals.propose`): who the caller is to the booking, whose a request is to
    /// move, then how the booking stands (over, started, a proposal waiting), and only then the start itself:
    /// one that is off the grid, or not ahead, is refused as such only of a booking that could still move.
    @Test func theRefusalsComeInTheBackendsOrder() async throws {
        let mock = world.mock
        let good = CoachTime.instant("2026-12-13", "10:00")
        let starts = [good, good + 10 * .minute, MockCoachWorld.start - .hour]

        for start in starts {
            await #expect(throws: AppError.bookingNotFound) { try await mock.propose(id: strangersID, startsAt: start) }
            await #expect(throws: AppError.notYourBooking, "a request is its coach's to move") {
                try await mock.propose(id: pendingID, startsAt: start)
            }
            // Marta is closed on Sundays: a second proposal is refused before the start or the calendar is asked.
            await #expect(throws: AppError.proposalExists) { try await mock.propose(id: newTimeID, startsAt: start) }
        }

        _ = try await mock.cancel(id: upcomingID)
        for start in starts {
            await #expect(throws: AppError.bookingNotActive, "what is over is said before the start is judged") {
                try await mock.propose(id: upcomingID, startsAt: start)
            }
        }

        world.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await mock.propose(id: newTimeID, startsAt: starts[1]) }
    }

    /// The calendar comes last, in Laurel's order (`requireNewTime`, then `requireOpen`): the start the session
    /// has, one that is not ahead and one past the horizon are a `400` whatever the coach's standing; then a
    /// coach who is gone has no free start, on the grid or off it; the grid comes before the hours and the holds.
    @Test func theCalendarIsAskedLastAndTheCoachsStandingBeforeTheGrid() async throws {
        let heldByPiotr = CoachTime.instant("2026-12-08", "18:00")
        await #expect(throws: AppError.slotUnavailable) { try await coaching.mock.propose(id: mia, startsAt: heldByPiotr) }
        await #expect(throws: AppError.bookingActionFailed, "off the grid is said before the hold on it") {
            try await coaching.mock.propose(id: mia, startsAt: heldByPiotr + 10 * .minute)
        }

        let mock = world.mock
        let good = CoachTime.instant("2026-12-13", "10:00")
        mock.storedCoaches[MockCoachFixtures.aylinID] = nil
        for start in [good, good + 10 * .minute] {
            await #expect(throws: AppError.slotUnavailable, "a coach who is gone has no free start") {
                try await mock.propose(id: upcomingID, startsAt: start)
            }
        }
        for start in [CoachTime.instant("2026-12-12", "09:00"), MockCoachWorld.start, CoachTime.instant("2027-02-08", "10:00")] {
            await #expect(throws: AppError.bookingActionFailed, "no new time at all, whoever the coach is") {
                try await mock.propose(id: upcomingID, startsAt: start)
            }
        }
    }

    /// A session that started is too late, be it under way or long over, a request left unanswered past its
    /// start is no longer active, and either is said before the start or the calendar is asked: the day
    /// proposed here is one the coach is closed on, and the second start is off the grid as well.
    @Test func aBookingWhoseStartPassedTakesNoProposal() async throws {
        let mock = coaching.mock
        let closedSunday = CoachTime.instant("2026-12-13", "10:00")

        _ = try await mock.decline(id: MockCoachFixtures.saraRequestID)
        await #expect(throws: AppError.bookingNotActive, "a declined request") {
            try await mock.propose(id: MockCoachFixtures.saraRequestID, startsAt: closedSunday)
        }
        coaching.clock.now = CoachTime.instant("2026-12-08", "18:00")
        await #expect(throws: AppError.bookingNotActive, "an expired one") {
            try await mock.propose(id: MockCoachFixtures.piotrRequestID, startsAt: closedSunday)
        }
        coaching.clock.now = CoachTime.instant("2026-12-12", "10:00")
        for start in [closedSunday, closedSunday + 10 * .minute] {
            await #expect(throws: AppError.bookingStarted) { try await mock.propose(id: mia, startsAt: start) }
            await #expect(throws: AppError.bookingStarted) {
                try await mock.propose(id: MockCoachFixtures.piotrFinishedSessionID, startsAt: start)
            }
        }
    }

    /// One proposal at a time, whoever made it; one whose start passed is left out of a read and leaves room
    /// for another.
    @Test func aSecondProposalIsRefusedUntilTheFirstIsGone() async throws {
        let mock = coaching.mock
        let monday = CoachTime.instant("2026-12-07", "17:00")
        let tuesday = CoachTime.instant("2026-12-08", "20:00")

        await #expect(throws: AppError.proposalExists, "Felix's proposal waits for the coach's answer") {
            try await mock.propose(id: felix, startsAt: CoachTime.instant("2026-12-17", "18:00"))
        }
        _ = try await mock.propose(id: mia, startsAt: monday)
        await #expect(throws: AppError.proposalExists) { try await mock.propose(id: mia, startsAt: tuesday) }
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-08", "20:00") == true, "the refused start is not held")

        coaching.clock.now = monday
        #expect(try await mock.booking(id: mia).proposal == nil, "a read leaves out a proposal whose start passed")
        let again = try await mock.propose(id: mia, startsAt: tuesday)
        #expect(again.proposal?.startsAt == tuesday && again.proposal?.createdAt == monday)
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-08", "20:00") == false)
    }

    /// The coach's schedule lists the booking with its proposal, and everyone's slots read the proposed half
    /// hours as taken: Felix's session of Tuesday the 15th, with the Wednesday evening he asked for.
    @Test func theSlotsAndTheScheduleCountTheProposedHalfHours() async throws {
        let mock = coaching.mock
        for time in ["17:30", "18:00", "18:30"] {
            #expect(try await coaching.isFreeAtOwnCoach("2026-12-16", time) == false, "\(time) runs into the proposed hour")
        }
        for time in ["17:00", "19:00", "20:00"] {
            #expect(try await coaching.isFreeAtOwnCoach("2026-12-16", time) == true, "\(time) is free")
        }
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-15", "19:00") == false, "the session's own hour")

        let week = try await mock.schedule(from: CoachTime.day("2026-12-14"), days: 7)
        #expect(week.bookings.map(\.id) == [felix])
        #expect(week.bookings.first?.proposal?.startsAt == CoachTime.instant("2026-12-16", "18:00"))
        #expect(week.bookings.first?.proposal?.endsAt == CoachTime.instant("2026-12-16", "19:00"))
    }
}
