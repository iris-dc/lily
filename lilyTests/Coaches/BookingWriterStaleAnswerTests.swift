import Foundation
import Testing
@testable import lily

/// What the booking writer makes of an answer that does not say what the screen expected: a proposal sent a
/// second time, an answer to a proposal that was replaced meanwhile, and a withdrawal or an approval the other
/// side's accept overtook. An answer says how the booking stands, not which write made it so; the writer judges
/// it by the booking.
@MainActor
struct BookingWriterStaleAnswerTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// The new start every test proposes: a day after the fixture session's own.
    private static let newStart = start + .day

    private let harness = CoachHarness()
    private var writer: BookingWriter { harness.writer }
    private var repository: FakeBookingRepository { harness.bookings }
    private var store: MyBookingsStore { harness.myBookings }
    private var logger: SpyLogger { harness.logger }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    /// A confirmed session the test user booked, stored as the backend holds it.
    @discardableResult
    private func seedOwn(_ id: String = "b1") -> Booking {
        let request = Booking.fixture(id: id, startsAt: Self.start)
        let session = request.approving(at: request.createdAt)
        repository.stored[id] = session
        return session
    }

    /// A request someone made of the test user as their coach; the caller's side is the coach's.
    @discardableResult
    private func seedRequest(_ id: String = "r1") -> Booking {
        repository.cancellingSide = .coach
        let request = Booking.fixture(id: id,
                                      coach: .fixture(id: TestFixtures.user.id),
                                      bookerId: "u-piotr",
                                      bookerName: "Piotr",
                                      startsAt: Self.start)
        repository.stored[id] = request
        return request
    }

    /// `booking` with a proposal under `id` by `side`, to start `offset` after the session's own start.
    private func proposal(_ id: String, on booking: Booking, by side: BookingRole, after offset: TimeInterval = .day) -> Booking {
        booking.proposing(.fixture(id: id, startsAt: booking.startsAt + offset, for: booking, by: side))
    }

    /// The first sending landed while its answer and the read-back were both lost. Sent again, the backend
    /// refuses it as a proposal that exists already, and the booking carries exactly this start as the caller's
    /// own proposal: that is the write having landed, and nothing is reported.
    @Test func aProposalSentAgainAfterItLandedUnseenIsTheOneThatStands() async throws {
        let session = seedOwn()
        let standing = proposal("p1", on: session, by: .booker)
        repository.stored["b1"] = standing
        repository.writeError = AppError.proposalExists

        let proposed = try #require(await writer.propose(session, startsAt: Self.newStart))

        #expect(proposed == standing && presentedError == nil && repository.lookedUpIDs == ["b1"])
        #expect(store.bookings == [standing] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Proposing a new time for booking b1 landed despite") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time proposed for booking b1 by the booker") == 1)
        #expect(logger.count(in: .coaches, at: .error) == 0)
    }

    /// The refusal is a repeat only of this very proposal: the caller's own for another start, and the other
    /// side's for this one, are proposals that stand in this one's way.
    @Test func aProposalThatStandsInTheWayIsStillARefusal() async {
        let session = seedOwn()
        let earlier = proposal("p1", on: session, by: .booker, after: 2 * .day)
        repository.stored["b1"] = earlier
        repository.writeError = AppError.proposalExists

        #expect(await writer.propose(session, startsAt: Self.newStart) == nil, "the caller's own, for another start")
        #expect(presentedError == .proposalExists && store.bookings == [earlier])

        let theirs = proposal("p2", on: seedOwn("b2"), by: .coach)
        repository.stored["b2"] = theirs
        #expect(await writer.propose(theirs.droppingProposal(), startsAt: Self.newStart) == nil, "the other side's, for this one")
        #expect(presentedError == .proposalExists && store.booking(id: "b2") == theirs)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "New time proposed") == 0)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Proposing a new time for", "failed") == 2)
    }

    /// `PROPOSAL_EXISTS` answers a second sending of a proposal alone: on any other write it stays a refusal,
    /// whatever the booking read back carries.
    @Test func onlyAProposalIsJudgedAsItsOwnRepeat() async {
        let session = seedOwn()
        let asked = proposal("p1", on: session, by: .coach)
        repository.stored["b1"] = session
        repository.writeError = AppError.proposalExists

        #expect(await writer.declineProposal(asked) == nil, "the booking read back has no proposal, as a decline leaves it")
        #expect(presentedError == .proposalExists)
    }

    /// Each answer names the proposal the caller's copy of the booking carries; a withdrawal names none.
    @Test func anAnswerNamesTheProposalItsCallerSaw() async throws {
        let first = proposal("p1", on: seedOwn("b1"), by: .coach)
        let second = proposal("p2", on: seedOwn("b2"), by: .coach)
        let own = proposal("p3", on: seedOwn("b3"), by: .booker)
        for booking in [first, second, own] { repository.stored[booking.id] = booking }

        let moved = try #require(await writer.acceptProposal(first))
        let kept = try #require(await writer.declineProposal(second))
        _ = try #require(await writer.withdrawProposal(own))

        #expect(repository.namedProposalIDs == ["p1", "p2"])
        #expect(repository.sessionChanges == [.accepted(id: "b1"), .declined(id: "b2"), .withdrew(id: "b3")])
        #expect(moved.startsAt == Self.newStart && kept.startsAt == Self.start && presentedError == nil)
    }

    /// The coach took the proposal on the caller's screen back and proposed another time. The accept names the
    /// one the caller saw, so the session does not move to a time nobody showed them: the refusal is reported,
    /// and the booking read back carries the proposal that stands now.
    @Test func anAcceptOfAProposalThatWasReplacedMovesNothing() async {
        let session = seedOwn()
        let seen = proposal("p1", on: session, by: .coach)
        let standing = proposal("p2", on: session, by: .coach, after: 2 * .day)
        repository.stored["b1"] = standing
        await store.reload()

        #expect(await writer.acceptProposal(seen) == nil)

        #expect(repository.namedProposalIDs == ["p1"] && presentedError == .proposalNotFound)
        #expect(repository.stored["b1"] == standing, "nothing moved")
        #expect(store.bookings == [standing] && repository.lookedUpIDs == ["b1"])
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Accepting the new time of booking b1 failed") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "moved to its proposed time") == 0)
    }

    /// The same for a decline: the newer proposal is not turned down unseen.
    @Test func aDeclineOfAProposalThatWasReplacedTurnsNothingDown() async {
        let session = seedOwn()
        let seen = proposal("p1", on: session, by: .coach)
        let standing = proposal("p2", on: session, by: .coach, after: 2 * .day)
        repository.stored["b1"] = standing

        #expect(await writer.declineProposal(seen) == nil)

        #expect(repository.namedProposalIDs == ["p1"] && presentedError == .proposalNotFound)
        #expect(repository.stored["b1"] == standing && store.bookings == [standing])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "turned down") == 0)
    }

    /// The other side accepted while the caller was asked about the withdrawal. The backend answers a
    /// withdrawal with nothing standing as it answers one that landed, at the time the session moved to: the
    /// caller gets that booking, and the log says the accept came first, not that the time was taken back.
    @Test func aWithdrawalTheAcceptOvertookAnswersTheSessionWhereItMoved() async throws {
        let own = proposal("p1", on: seedOwn(), by: .booker)
        repository.stored["b1"] = own.acceptingProposal(at: Self.start - .hour)

        let answered = try #require(await writer.withdrawProposal(own))

        #expect(answered.startsAt == Self.newStart && answered.proposal == nil && presentedError == nil)
        #expect(store.bookings == [answered] && harness.changes.version == 1)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Withdrawal of booking b1", "overtaken") == 1)
        #expect(logger.count(in: .coaches, mentioning: "taken back") == 0, "the session did not keep its time")
    }

    /// The same race with the withdrawal's answer lost: the booking read back has no proposal left to take
    /// back, so there is nothing to report, and it is judged the same way.
    @Test func aLostWithdrawalTheAcceptOvertookIsJudgedTheSame() async throws {
        let own = proposal("p1", on: seedOwn(), by: .booker)
        repository.stored["b1"] = own.acceptingProposal(at: Self.start - .hour)
        repository.writeError = AppError.network

        let answered = try #require(await writer.withdrawProposal(own))

        #expect(answered.startsAt == Self.newStart && presentedError == nil && repository.lookedUpIDs == ["b1"])
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Withdrawal of booking b1", "overtaken") == 1)
        #expect(logger.count(in: .coaches, mentioning: "taken back") == 0)
    }

    /// The person who booked took the time their coach proposed for the request, which confirmed it, while the
    /// coach's page still offered Approve. The backend answers the session again where it moved and sends no
    /// message: the coach gets the booking, and the log does not claim an approval with a message.
    @Test func anApprovalTheAcceptOvertookIsNotLoggedAsAnApprovalWithAMessage() async throws {
        let request = seedRequest()
        let proposed = proposal("p1", on: request, by: .coach)
        repository.stored["r1"] = proposed.acceptingProposal(at: Self.start - .hour)

        let confirmed = try #require(await writer.approve(proposed, message: "See you on court 3"))

        #expect(confirmed.status == .approved && confirmed.startsAt == Self.newStart && presentedError == nil)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Approval of booking r1", "overtaken") == 1)
        #expect(logger.count(in: .coaches, mentioning: "approved with a message") == 0)
        #expect(!logger.entries.contains { $0.message.contains("court") }, "ids only")
    }

    /// An approval that lands at the request's own time is logged as before.
    @Test func anApprovalAtTheRequestsOwnTimeIsLoggedAsOne() async throws {
        let request = seedRequest()

        let approved = try #require(await writer.approve(request, message: "See you on court 3"))

        #expect(approved.startsAt == Self.start)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Booking r1 approved with a message") == 1)
        #expect(logger.count(in: .coaches, mentioning: "overtaken") == 0)
    }
}
