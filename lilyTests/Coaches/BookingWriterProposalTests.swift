import Foundation
import Testing
@testable import lily

/// A new time through the booking writer: proposed, accepted, declined and withdrawn as every booking write is
/// made. Each write landed, refused, and with its answer lost, read off the booking either way.
@MainActor
struct BookingWriterProposalTests {
    /// The new start every test proposes: a day after the fixture session's own.
    private static let newStart = Date(timeIntervalSince1970: 1_800_086_400)

    private let harness = CoachHarness()
    private var writer: BookingWriter { harness.writer }
    private var repository: FakeBookingRepository { harness.bookings }
    private var store: MyBookingsStore { harness.myBookings }
    private var logger: SpyLogger { harness.logger }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    /// A confirmed session the test user booked, stored as the backend holds it.
    @discardableResult
    private func seedOwn(_ id: String = "b1", startsAt: Date = Date(timeIntervalSince1970: 1_800_000_000)) -> Booking {
        let request = Booking.fixture(id: id, startsAt: startsAt)
        let session = request.approving(at: request.createdAt)
        repository.stored[id] = session
        return session
    }

    /// A confirmed session someone booked with the test user as their coach; the caller's side is the coach's.
    @discardableResult
    private func seedCoached(_ id: String = "c1") -> Booking {
        repository.cancellingSide = .coach
        let request = Booking.fixture(id: id, coach: .fixture(id: TestFixtures.user.id), bookerId: "u-piotr", bookerName: "Piotr")
        let session = request.approving(at: request.createdAt)
        repository.stored[id] = session
        return session
    }

    /// The stored booking with the other side's proposal on it, as the screen that answers holds it.
    private func propose(on booking: Booking, by side: BookingRole) -> Booking {
        let proposed = booking.proposing(.fixture(startsAt: Self.newStart, for: booking, by: side))
        repository.stored[booking.id] = proposed
        return proposed
    }

    @Test func aProposalLandsInTheCallersBookingsAndIsLogged() async throws {
        let session = seedOwn()

        let proposed = try #require(await writer.propose(session, startsAt: Self.newStart))

        #expect(proposed.proposal?.startsAt == Self.newStart && proposed.proposal?.by == .booker)
        #expect(proposed.startsAt == session.startsAt, "the session keeps its time until the answer")
        #expect(repository.sessionChanges == [.proposed(id: "b1", startsAt: Self.newStart)])
        #expect(store.bookings == [proposed] && harness.changes.version == 1 && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time proposed for booking b1 by the booker") == 1)
    }

    /// Nothing of the coach's is in the booker's list, so the siblings alone are told.
    @Test func theCoachsProposalTellsTheSiblings() async throws {
        let session = seedCoached()

        let proposed = try #require(await writer.propose(session, startsAt: Self.newStart))

        #expect(proposed.proposal?.by == .coach && store.bookings.isEmpty && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time proposed for booking c1 by the coach") == 1)
    }

    @Test func aProposalThatLostARaceIsSentAgainOnce() async {
        let session = seedOwn()
        repository.transientErrors = [.tryAgain]

        #expect(await writer.propose(session, startsAt: Self.newStart)?.proposal != nil)
        #expect(repository.sessionChanges.count == 2 && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "lost a race") == 1)
    }

    /// A proposal has no repeat that answers it again: one whose answer was lost is told by the booking, which
    /// carries this start as this side's proposal, or does not.
    @Test func aProposalWhoseAnswerWasLostIsReadOffTheBooking() async throws {
        let session = seedOwn()
        repository.lostAnswerError = AppError.network

        let proposed = try #require(await writer.propose(session, startsAt: Self.newStart))
        #expect(proposed.proposal?.startsAt == Self.newStart && repository.lookedUpIDs == ["b1"] && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time proposed") == 1, "counted once")

        repository.writeError = AppError.network
        #expect(await writer.propose(seedOwn("b2"), startsAt: Self.newStart) == nil, "the read-back shows no proposal")
        #expect(presentedError == .network && store.booking(id: "b2")?.proposal == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time proposed") == 1)
    }

    /// The booking read back carries a proposal, but the other side's and for another start: this one did not land.
    @Test func anotherSidesProposalIsNotTakenForTheCallersOwn() async {
        let stale = seedOwn()
        let theirs = BookingProposal.fixture(startsAt: Self.newStart + .hour, for: stale, by: .coach)
        repository.stored["b1"] = stale.proposing(theirs)
        repository.writeError = AppError.bookingActionFailed

        #expect(await writer.propose(stale, startsAt: Self.newStart) == nil)
        #expect(presentedError == .bookingActionFailed && store.booking(id: "b1")?.proposal == theirs)
    }

    /// One proposal at a time: the refusal is a state the screen expects, and the booking read back shows the
    /// proposal that stands. A time that cannot be had says nothing about the booking and is not read back.
    @Test func aRefusedProposalIsReportedAndOnlyNewsOfTheBookingIsReadBack() async {
        let stale = seedOwn()
        let standing = propose(on: stale, by: .coach)
        repository.writeError = AppError.proposalExists

        #expect(await writer.propose(stale, startsAt: Self.newStart + .hour) == nil)
        #expect(presentedError == .proposalExists && repository.lookedUpIDs == ["b1"])
        #expect(store.bookings == [standing] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Proposing a new time for booking b1 failed") == 1)
        #expect(logger.count(in: .coaches, at: .error) == 0)

        repository.writeError = AppError.slotUnavailable
        #expect(await writer.propose(seedOwn("b2"), startsAt: Self.newStart) == nil)
        #expect(presentedError == .slotUnavailable && repository.lookedUpIDs == ["b1"] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .error) == 0)
    }

    /// The accepted session moves in the caller's list to where its new start belongs.
    @Test func anAcceptedTimeMovesTheSessionInTheCallersBookings() async throws {
        let first = propose(on: seedOwn("b1"), by: .coach)
        let second = seedOwn("b2", startsAt: Self.newStart - .hour)
        await store.reload()
        #expect(store.bookings.map(\.id) == ["b1", "b2"])

        let moved = try #require(await writer.acceptProposal(first))

        #expect(moved.startsAt == Self.newStart && moved.proposal == nil && moved.status == .approved)
        #expect(repository.sessionChanges == [.accepted(id: "b1")] && presentedError == nil)
        #expect(store.bookings == [second, moved] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking b1 moved to its proposed time") == 1)
    }

    /// The coach proposed another time for a request: the booker's accept is its approval.
    @Test func acceptingATimeProposedForARequestApprovesIt() async throws {
        let request = Booking.fixture(id: "b1")
        let proposed = propose(on: request, by: .coach)

        let moved = try #require(await writer.acceptProposal(proposed))
        #expect(moved.status == .approved && moved.answeredAt != nil && moved.startsAt == Self.newStart)
    }

    @Test func anAcceptWhoseAnswerWasLostIsReadOffTheBooking() async throws {
        let proposed = propose(on: seedOwn(), by: .coach)
        repository.lostAnswerError = AppError.bookingActionFailed

        let moved = try #require(await writer.acceptProposal(proposed))
        #expect(moved.startsAt == Self.newStart && repository.lookedUpIDs == ["b1"] && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "moved to its proposed time") == 1, "counted once")

        let other = propose(on: seedOwn("b2"), by: .coach)
        repository.writeError = AppError.network
        #expect(await writer.acceptProposal(other) == nil, "the read-back shows the proposal still standing")
        #expect(presentedError == .network && store.booking(id: "b2")?.startsAt == other.startsAt)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "moved to its proposed time") == 1)
    }

    /// The proposal was withdrawn while the screen still offered the answer: the refusal is reported and the
    /// booking read back, so the screens behind show it without one.
    @Test func anAcceptWithNothingLeftToAcceptShowsTheBookingAsItStands() async {
        let session = seedOwn()
        let stale = session.proposing(.fixture(startsAt: Self.newStart, for: session))
        await store.reload()
        repository.writeError = AppError.proposalNotFound

        #expect(await writer.acceptProposal(stale) == nil)
        #expect(presentedError == .proposalNotFound && repository.lookedUpIDs == ["b1"])
        #expect(store.bookings == [session] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Accepting the new time of booking b1 failed") == 1)
        #expect(logger.count(in: .coaches, at: .error) == 0 && logger.count(in: .coaches, at: .info, mentioning: "moved") == 0)
    }

    @Test func aDeclineAndAWithdrawalLeaveTheBookingAtItsTime() async throws {
        let asked = propose(on: seedOwn("b1"), by: .coach)
        let own = propose(on: seedOwn("b2"), by: .booker)

        let declined = try #require(await writer.declineProposal(asked))
        let withdrawn = try #require(await writer.withdrawProposal(own))

        #expect(declined.proposal == nil && declined.startsAt == asked.startsAt && declined.status == .approved)
        #expect(withdrawn.proposal == nil && withdrawn.startsAt == own.startsAt)
        #expect(repository.sessionChanges == [.declined(id: "b1"), .withdrew(id: "b2")] && presentedError == nil)
        #expect(store.bookings == [declined, withdrawn] && harness.changes.version == 2)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking b1 keeps its time", "turned down") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking b2 keeps its time", "taken back") == 1)
    }

    /// Lost answers: a decline that landed is read off the booking, and so is a withdrawal, which landed when
    /// no proposal is left and did not while its own still stands. What a withdrawal that the other side's
    /// accept overtook does is in `BookingWriterStaleAnswerTests`.
    @Test func aLostDeclineOrWithdrawalIsSettledByTheBooking() async throws {
        let asked = propose(on: seedOwn("b1"), by: .coach)
        repository.lostAnswerError = AppError.network
        let declined = try #require(await writer.declineProposal(asked))
        #expect(declined.proposal == nil && repository.lookedUpIDs == ["b1"] && presentedError == nil)

        let own = propose(on: seedOwn("b2"), by: .booker)
        repository.lostAnswerError = AppError.network
        let withdrawn = try #require(await writer.withdrawProposal(own))
        #expect(withdrawn.proposal == nil && withdrawn.startsAt == own.startsAt && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking b2 keeps its time", "taken back") == 1)

        let still = propose(on: seedOwn("b3"), by: .booker)
        repository.writeError = AppError.network
        #expect(await writer.withdrawProposal(still) == nil, "the read-back shows it still standing")
        #expect(presentedError == .network && store.booking(id: "b3")?.proposal == still.proposal)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "taken back") == 1)
    }

    @Test func aGuestProposesAndAnswersNothing() async {
        let proposed = propose(on: seedOwn(), by: .coach)
        harness.identity.currentUserID = nil

        #expect(await writer.propose(proposed, startsAt: Self.newStart) == nil)
        #expect(await writer.acceptProposal(proposed) == nil)
        #expect(await writer.declineProposal(proposed) == nil)
        #expect(await writer.withdrawProposal(proposed) == nil)
        #expect(await writer.saveNotes(proposed, SessionNotesDraft(summary: "Serve")) == nil)
        #expect(await writer.removeNotes(proposed) == nil)
        #expect(repository.sessionChanges.isEmpty && repository.lookedUpIDs.isEmpty && presentedError == nil)
    }
}
