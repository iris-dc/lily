import Foundation
import Testing
@testable import lily

/// The mock's rules for an answer that names the proposal it is for, and for an answer that finds none standing,
/// as Laurel's `BookingProposals` judges them (`isAccepted`, `isSettled`, `requireNamed`): an answer to a proposal
/// that was replaced moves nothing, a repeat of an accept is one of the same proposal, and a proposal that lapsed
/// is answered again and told to nobody.
@MainActor
struct MockProposalNamedAnswerTests {
    /// A proposal's id nobody made: the shape of the backend's, another number.
    private static let anotherID = "9e771e00-0000-4000-8000-000000000009"

    private let world = MockCoachWorld()
    private let coaching = MockCoachWorld(callerIsCoach: true)
    private let upcomingID = MockCoachFixtures.callerUpcomingBookingID
    private let pendingID = MockCoachFixtures.callerPendingBookingID
    private let newTimeID = MockCoachFixtures.callerNewTimeBookingID
    private let martasProposal = MockCoachFixtures.martaProposalID
    private let mia = MockCoachFixtures.miaSessionID
    private let felix = MockCoachFixtures.felixSessionID

    /// Marta's proposal for the caller's Saturday session replaced by one for nine o'clock, under another id,
    /// as her taking the first back and proposing again would leave the booking.
    private func replaceMartasProposal() throws -> BookingProposal {
        let stored = try #require(world.mock.storedBookings[newTimeID])
        let newer = BookingProposal.fixture(id: Self.anotherID,
                                            startsAt: CoachTime.instant("2026-12-12", "09:00"),
                                            for: stored,
                                            by: .coach,
                                            createdAt: MockCoachWorld.start)
        world.mock.storedBookings[newTimeID] = stored.proposing(newer)
        return newer
    }

    @Test func anAnswerThatNamesTheProposalThatStandsLands() async throws {
        let moved = try await world.mock.acceptProposal(id: newTimeID, proposalID: martasProposal)
        #expect(moved.startsAt == CoachTime.instant("2026-12-12", "13:00") && moved.proposal == nil)

        let declined = try await coaching.mock.declineProposal(id: felix, proposalID: MockCoachFixtures.felixProposalID)
        #expect(declined.proposal == nil && declined.startsAt == CoachTime.instant("2026-12-15", "19:00"))
    }

    /// The caller's screen still shows the hour Marta proposed first. An accept that names it does not move the
    /// session to the hour that replaced it, and a decline that names it does not turn the newer one down.
    @Test func anAnswerThatNamesAProposalThatWasReplacedMovesNothing() async throws {
        let mock = world.mock
        let newer = try replaceMartasProposal()

        await #expect(throws: AppError.proposalNotFound) {
            try await mock.acceptProposal(id: newTimeID, proposalID: martasProposal)
        }
        await #expect(throws: AppError.proposalNotFound) {
            try await mock.declineProposal(id: newTimeID, proposalID: martasProposal)
        }

        let standing = try await mock.booking(id: newTimeID)
        #expect(standing.proposal == newer && standing.startsAt == CoachTime.instant("2026-12-12", "12:00"))
        #expect(mock.endedProposals[newTimeID] == nil, "nothing is told in the conversation of the two")
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: newTimeID) == 0)

        let moved = try await mock.acceptProposal(id: newTimeID, proposalID: newer.id)
        #expect(moved.startsAt == newer.startsAt && moved.proposal == nil, "the one that stands is taken by its own id")
    }

    /// An answer that names no proposal answers whichever waits, as before an answer could name one.
    @Test func anAnswerThatNamesNoProposalAnswersWhicheverWaits() async throws {
        let newer = try replaceMartasProposal()

        let moved = try await world.mock.acceptProposal(id: newTimeID, proposalID: nil)

        #expect(moved.startsAt == newer.startsAt)
    }

    /// A repeat of an accept is the same side's, of the proposal that was taken when the call names one; an
    /// accept that names another finds nothing to accept.
    @Test func aRepeatOfAnAcceptIsOfTheProposalThatWasTaken() async throws {
        let mock = world.mock
        let moved = try await mock.acceptProposal(id: newTimeID, proposalID: martasProposal)

        #expect(try await mock.acceptProposal(id: newTimeID, proposalID: martasProposal) == moved)
        #expect(try await mock.acceptProposal(id: newTimeID, proposalID: nil) == moved, "naming none")
        await #expect(throws: AppError.proposalNotFound, "another proposal was never taken") {
            try await mock.acceptProposal(id: newTimeID, proposalID: Self.anotherID)
        }
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "moved to its proposed time") == 1, "moved once")
    }

    /// Whose answer it is comes before which proposal it names, so the proposer learns nothing from a wrong id;
    /// and with none standing a decline is answered again whatever it names, while an accept finds nothing.
    @Test func whoseAnswerItIsComesBeforeWhichProposalItNames() async throws {
        let mock = coaching.mock
        _ = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-07", "18:00"))
        await #expect(throws: AppError.notYourBooking) {
            try await mock.acceptProposal(id: mia, proposalID: Self.anotherID)
        }
        await #expect(throws: AppError.notYourBooking) {
            try await mock.declineProposal(id: mia, proposalID: Self.anotherID)
        }

        let declined = try await world.mock.declineProposal(id: newTimeID, proposalID: martasProposal)
        #expect(try await world.mock.declineProposal(id: newTimeID, proposalID: Self.anotherID) == declined)
        await #expect(throws: AppError.proposalNotFound) {
            try await world.mock.acceptProposal(id: newTimeID, proposalID: martasProposal)
        }
    }

    /// A proposal whose start passed no longer stands, though the booking still carries it: a withdrawal and a
    /// decline answer the booking again, whoever asks, and nothing is told or logged; an accept is too late.
    @Test func aProposalThatLapsedIsAnsweredAgainAndToldToNobody() async throws {
        let lapsed = MockCoachWorld()
        lapsed.plant(CoachTime.instant("2026-12-08", "08:00"), by: .coach, on: upcomingID)
        lapsed.clock.now = CoachTime.instant("2026-12-08", "08:00")
        let mock = lapsed.mock

        let again = try await mock.withdrawProposal(id: upcomingID)
        #expect(again.proposal == nil && again.startsAt == CoachTime.instant("2026-12-12", "09:00"))
        #expect(try await mock.declineProposal(id: upcomingID, proposalID: Self.anotherID) == again)
        #expect(mock.endedProposals[upcomingID] == nil, "nothing is told in the conversation of the two")
        #expect(lapsed.logger.count(in: .coaches, at: .info, mentioning: "keeps its time") == 0)
        await #expect(throws: AppError.bookingStarted) { try await mock.acceptProposal(id: upcomingID) }
    }

    /// A request replayed after its session moved to a proposed time is still that request: the backend holds
    /// a replay against the start the booking was asked for, and answers the booking where it stands.
    @Test func aRequestReplayedAfterItsSessionMovedIsStillThatRequest() async throws {
        let mock = world.mock
        let thursday = CoachTime.instant("2026-12-10", "16:00")
        let request = world.request(of: MockCoachFixtures.martaID,
                                    offerID: MockCoachFixtures.martaPrivateLessonID,
                                    at: CoachTime.instant("2026-12-08", "18:00"),
                                    note: MockCoachFixtures.callerPendingNote,
                                    id: pendingID)
        #expect(try await mock.request(request).status == .pending, "a replay while it waits at its own time")
        world.plant(thursday, by: .coach, on: pendingID)
        let moved = try await mock.acceptProposal(id: pendingID)

        #expect(try await mock.request(request) == moved, "the session moved; what was asked for did not")
        var atTheNewTime = request
        atTheNewTime.startsAt = thursday
        await #expect(throws: AppError.bookingAlreadyRequested, "the new start was never asked for") {
            try await mock.request(atTheNewTime)
        }
    }
}
