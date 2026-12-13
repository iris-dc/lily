import Foundation
import Testing
@testable import lily

/// The mock's rules for answering a proposed time are the contact plan's 3.1: the other side accepts or declines,
/// the proposer withdraws, an accepted time moves the session and frees the old one, and an answer or a cancel of
/// the booking takes a standing proposal with it.
@MainActor
struct MockProposalAnswerTests {
    private let world = MockCoachWorld()
    private let coaching = MockCoachWorld(callerIsCoach: true)
    private let upcomingID = MockCoachFixtures.callerUpcomingBookingID
    private let pendingID = MockCoachFixtures.callerPendingBookingID
    private let newTimeID = MockCoachFixtures.callerNewTimeBookingID
    private let mia = MockCoachFixtures.miaSessionID
    private let felix = MockCoachFixtures.felixSessionID
    private let marta = MockCoachFixtures.martaID

    /// The caller takes the hour Marta proposed: the session moves to it, its approval stays, and the old hour
    /// is free again.
    @Test func theOtherSideAcceptsAndTheSessionMoves() async throws {
        let mock = world.mock
        let before = try await mock.booking(id: newTimeID)
        #expect(try await world.isFreeAtMarta("2026-12-12", "12:00") == false)
        #expect(try await world.isFreeAtMarta("2026-12-12", "13:00") == false, "held while the answer is awaited")

        let moved = try await mock.acceptProposal(id: newTimeID)

        #expect(moved.startsAt == CoachTime.instant("2026-12-12", "13:00"))
        #expect(moved.endsAt == CoachTime.instant("2026-12-12", "14:00"), "the session keeps its length")
        #expect(moved.proposal == nil && moved.status == .approved && moved.answeredAt == before.answeredAt)
        #expect(try await world.isFreeAtMarta("2026-12-12", "12:00") == true, "the old hour is free again")
        #expect(try await world.isFreeAtMarta("2026-12-12", "13:00") == false, "the session's own now")
        #expect(try await mock.acceptProposal(id: newTimeID) == moved, "a repeat answers it again")
        #expect(try await mock.coach(id: marta).sessionCount == 214, "a confirmed session was counted when it was approved")
        let moves = world.logger.messages(in: .coaches, at: .info).mentioning("moved to its proposed time by the booker")
        #expect(moves.count == 1 && moves.mentioning(newTimeID).count == 1)
    }

    /// The coach proposed another time for a request: the booker's accept is the approval, at the new time.
    @Test func acceptingATimeProposedForARequestApprovesIt() async throws {
        let mock = world.mock
        let thursday = CoachTime.instant("2026-12-10", "16:00")
        world.plant(thursday, by: .coach, on: pendingID)
        #expect(try await world.isFreeAtMarta("2026-12-10", "16:00") == false, "held for the request")

        let approved = try await mock.acceptProposal(id: pendingID)

        #expect(approved.status == .approved && approved.answeredAt == MockCoachWorld.start && approved.startsAt == thursday)
        #expect(approved.endsAt == CoachTime.instant("2026-12-10", "17:00") && approved.proposal == nil)
        #expect(try await mock.coach(id: marta).sessionCount == 215, "a session of the coach's from then on")
        #expect(try await world.isFreeAtMarta("2026-12-08", "18:00") == true, "the hour that was asked for is free")
        #expect(try await !mock.bookings(as: .booker).contains { $0.status == .pending }, "nothing waits any more")
    }

    /// Nobody answers their own proposal, and nobody takes back the other side's.
    @Test func eachSideDoesItsOwnPartOfAProposal() async throws {
        let mock = coaching.mock
        let proposed = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-07", "18:00"))

        await #expect(throws: AppError.notYourBooking) { try await mock.acceptProposal(id: mia) }
        await #expect(throws: AppError.notYourBooking) { try await mock.declineProposal(id: mia) }
        await #expect(throws: AppError.notYourBooking, "Felix's proposal is his to take back") {
            try await mock.withdrawProposal(id: felix)
        }
        await #expect(throws: AppError.notYourBooking, "Marta's is hers") { try await world.mock.withdrawProposal(id: newTimeID) }
        #expect(try await mock.booking(id: mia) == proposed, "a refusal changes nothing")
    }

    /// Like the backend: a stranger and a guest first; a booking that is over is not active; with nothing to
    /// accept there is no proposal; once the booking's start or the proposed one passed it is too late.
    @Test func anAcceptIsRefusedByHowTheBookingAndTheProposalStand() async throws {
        await #expect(throws: AppError.proposalNotFound) { try await world.mock.acceptProposal(id: upcomingID) }
        await #expect(throws: AppError.bookingNotFound) {
            try await world.mock.acceptProposal(id: "b00c1e00-0000-4000-8000-000000000011")
        }

        let started = MockCoachWorld()
        started.clock.now = CoachTime.instant("2026-12-12", "12:00")
        await #expect(throws: AppError.bookingStarted) { try await started.mock.acceptProposal(id: newTimeID) }

        let lapsed = MockCoachWorld()
        lapsed.plant(CoachTime.instant("2026-12-08", "08:00"), by: .coach, on: upcomingID)
        lapsed.clock.now = CoachTime.instant("2026-12-08", "08:00")
        await #expect(throws: AppError.bookingStarted, "the proposed start has passed") {
            try await lapsed.mock.acceptProposal(id: upcomingID)
        }

        let cancelled = MockCoachWorld()
        _ = try await cancelled.mock.cancel(id: newTimeID)
        await #expect(throws: AppError.bookingNotActive) { try await cancelled.mock.acceptProposal(id: newTimeID) }

        world.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await world.mock.acceptProposal(id: newTimeID) }
    }

    /// A declined proposal and a withdrawn one leave the booking at its time and free the proposed hour; with
    /// none standing either call answers the booking again.
    @Test func aDeclineAndAWithdrawalKeepTheTimeAndFreeTheProposedOne() async throws {
        let declined = try await world.mock.declineProposal(id: newTimeID)
        #expect(declined.proposal == nil && declined.startsAt == CoachTime.instant("2026-12-12", "12:00"))
        #expect(declined.status == .approved)
        #expect(try await world.isFreeAtMarta("2026-12-12", "13:00") == true, "the proposed hour is free again")
        #expect(try await world.isFreeAtMarta("2026-12-12", "12:00") == false)
        #expect(try await world.mock.declineProposal(id: newTimeID) == declined, "a repeat answers it again")
        #expect(try await world.mock.withdrawProposal(id: newTimeID) == declined, "with none standing, whoever asks")
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "turned down by the booker", newTimeID) == 1)

        let mock = coaching.mock
        _ = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-07", "18:00"))
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-07", "18:00") == false)
        let withdrawn = try await mock.withdrawProposal(id: mia)
        #expect(withdrawn.proposal == nil && withdrawn.startsAt == CoachTime.instant("2026-12-12", "10:00"))
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-07", "18:00") == true)
        #expect(try await mock.withdrawProposal(id: mia) == withdrawn)
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "taken back by the coach", mia) == 1)
    }

    /// The coach answers Felix: declining his Wednesday keeps the Tuesday, and he may then be offered another.
    @Test func theCoachDeclinesTheClientsProposalAndProposesAnother() async throws {
        let mock = coaching.mock
        let declined = try await mock.declineProposal(id: felix)
        #expect(declined.proposal == nil && declined.startsAt == CoachTime.instant("2026-12-15", "19:00"))
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-16", "18:00") == true)

        let thursday = CoachTime.instant("2026-12-17", "18:00")
        let proposed = try await mock.propose(id: felix, startsAt: thursday)
        #expect(proposed.proposal?.by == .coach && proposed.proposal?.startsAt == thursday)
        await #expect(throws: AppError.proposalNotFound, "an accept nobody made is no repeat") {
            try await mock.acceptProposal(id: mia)
        }
    }

    /// The booking's other writes with a proposal standing: an approval settles the request at its own time,
    /// a decline and a cancel end the booking, and each frees the proposed hour.
    @Test func anAnswerOrACancelOfTheBookingTakesAStandingProposalWithIt() async throws {
        let mock = coaching.mock
        _ = try await mock.propose(id: MockCoachFixtures.piotrRequestID, startsAt: CoachTime.instant("2026-12-08", "20:00"))
        let approved = try await mock.approve(id: MockCoachFixtures.piotrRequestID)
        #expect(approved.status == .approved && approved.proposal == nil)
        #expect(approved.startsAt == CoachTime.instant("2026-12-08", "18:00"), "the time that was asked for")
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-08", "20:00") == true)
        #expect(try await mock.coach()?.sessionCount == 5)

        _ = try await mock.propose(id: MockCoachFixtures.saraRequestID, startsAt: CoachTime.instant("2026-12-10", "19:00"))
        let declined = try await mock.decline(id: MockCoachFixtures.saraRequestID)
        #expect(declined.status == .declined && declined.proposal == nil)
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-10", "19:00") == true)
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-10", "17:00") == true)

        let cancelled = try await world.mock.cancel(id: newTimeID)
        #expect(cancelled.status == .cancelled && cancelled.proposal == nil)
        #expect(try await world.isFreeAtMarta("2026-12-12", "12:00") == true)
        #expect(try await world.isFreeAtMarta("2026-12-12", "13:00") == true)
    }

    /// A request left unanswered past its start expires as before, and holds neither its own hour nor the one
    /// its coach proposed.
    @Test func anExpiredRequestHoldsNeitherItsTimeNorTheProposedOne() async throws {
        let mock = coaching.mock
        let sara = MockCoachFixtures.saraRequestID
        _ = try await mock.propose(id: sara, startsAt: CoachTime.instant("2026-12-11", "18:00"))
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-11", "18:00") == false)

        coaching.clock.now = CoachTime.instant("2026-12-10", "17:00")
        let expired = try await mock.booking(id: sara)
        #expect(expired.status == .expired && expired.standingProposal(now: coaching.clock.now) == nil)
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-11", "18:00") == true)
        await #expect(throws: AppError.bookingNotActive, "and takes no other proposal") {
            try await mock.propose(id: sara, startsAt: CoachTime.instant("2026-12-11", "19:00"))
        }
    }
}
