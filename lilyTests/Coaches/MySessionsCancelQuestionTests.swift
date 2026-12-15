import Foundation
import Testing
@testable import lily

/// The cancel's question on a card of My sessions holds for the booking it named. One the store holds
/// otherwise by the time the caller answers (approved, called off or moved behind the question) is not called
/// off on that word: the question is put again in the words of what the booking now is, or dropped where
/// nothing is left to cancel. A question that stood open past the start is still answered to the backend,
/// whose refusal says what happened.
@MainActor
struct MySessionsCancelQuestionTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private let harness = CoachHarness()
    private let clock = DateClock(start - .day)
    private var repository: FakeBookingRepository { harness.bookings }
    private var presentedError: AppError? { harness.errorCenter.current?.error }

    private func makeViewModel() -> MySessionsViewModel {
        MySessionsViewModel(store: harness.myBookings,
                            writer: harness.writer,
                            logger: harness.logger,
                            now: { [clock] in clock.now })
    }

    @discardableResult
    private func seed(_ id: String, approved: Bool = false) -> Booking {
        let request = Booking.fixture(id: id, startsAt: Self.start)
        let booking = approved ? request.approving(at: Self.start - 2 * .day) : request
        repository.stored[id] = booking
        return booking
    }

    /// The backend holds `booking` otherwise and the list hears of it, as the pane reads its bookings again on
    /// the approval's row while the question stands.
    private func lands(_ booking: Booking, on viewModel: MySessionsViewModel) async {
        repository.stored[booking.id] = booking
        await viewModel.reload()
    }

    private func changedBehindTheQuestion(_ outcome: String) -> Int {
        harness.logger.count(in: .coaches, at: .warning, mentioning: "changed behind its cancel's question", outcome)
    }

    /// The coach approves while "Cancel this request?" stands: the word was for the request, so the confirmed
    /// session is not cancelled on it. The card's question is put again, by the session's name, and a yes to
    /// that one cancels.
    @Test func aRequestApprovedBehindItsQuestionIsNotCancelledOnIt() async throws {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        viewModel.askToCancel(request)
        let asked = try #require(viewModel.confirmation)

        await lands(request.approving(at: clock.now), on: viewModel)
        await viewModel.cancel(asked)

        #expect(repository.cancelledIDs.isEmpty && viewModel.agenda.upcoming.map { $0.id } == ["request"], "nothing was sent")
        let again = try #require(viewModel.confirmation)
        #expect(again.status == .approved && SessionCancelQuestion(for: again).title.contains("session"))
        #expect(SessionCancelQuestion(for: again) != SessionCancelQuestion(for: asked), "in the session's words")
        #expect(changedBehindTheQuestion("put again") == 1 && presentedError == nil && viewModel.cancelling.isEmpty)

        await viewModel.cancel(again)
        #expect(repository.cancelledIDs == ["request"] && viewModel.agenda.calledOff.first?.status == .cancelled)
    }

    /// The coach declines behind the question: nothing is left to cancel, so the question is dropped and
    /// nothing is sent; the list already shows how the request stands.
    @Test func aRequestDeclinedBehindItsQuestionDropsTheQuestion() async throws {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        viewModel.askToCancel(request)
        let asked = try #require(viewModel.confirmation)

        await lands(request.declining(at: clock.now), on: viewModel)
        await viewModel.cancel(asked)

        #expect(repository.cancelledIDs.isEmpty && viewModel.confirmation == nil && presentedError == nil)
        #expect(viewModel.agenda.calledOff.first?.status == .declined && changedBehindTheQuestion("nothing is left") == 1)
    }

    /// A confirmed session that moved to another start behind "Cancel this session?" is asked about again.
    @Test func aSessionMovedBehindItsQuestionIsAskedAboutAgain() async throws {
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()
        viewModel.askToCancel(session)
        let asked = try #require(viewModel.confirmation)

        let moved = session.proposed(by: .coach).acceptingProposal(at: clock.now)
        await lands(moved, on: viewModel)
        await viewModel.cancel(asked)

        #expect(repository.cancelledIDs.isEmpty && viewModel.confirmation == moved, "asked again, of the moved session")
        await viewModel.cancel(moved)
        #expect(repository.cancelledIDs == ["session"])
    }

    /// A question left open past the session's start: the caller's word is still sent, and the backend's
    /// refusal says what happened, where the card would otherwise change without a word.
    @Test func aConfirmAfterTheStartIsToldByTheBackendsRefusal() async throws {
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()
        viewModel.askToCancel(session)
        let asked = try #require(viewModel.confirmation)

        clock.advance(by: .day + .minute)
        repository.writeError = AppError.bookingStarted
        await viewModel.cancel(asked)

        #expect(repository.cancelledIDs == ["session"], "sent: whether it is too late is the backend's to say")
        #expect(presentedError == .bookingStarted && viewModel.cancelling.isEmpty)
        #expect(harness.myBookings.booking(id: "session")?.status == .approved, "and the session stands as it did")
    }

    /// A booking the store does not list when the caller answers is judged as it was asked about: the store
    /// has no other word on it, and the backend answers for what it holds.
    @Test func aBookingTheStoreDoesNotListIsSentAsAsked() async {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        viewModel.askToCancel(request)
        harness.myBookings.sessionDidEnd()

        await viewModel.cancel(request)
        #expect(repository.cancelledIDs == ["request"])
    }
}
