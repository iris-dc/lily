import Foundation
import Testing
@testable import lily

/// My sessions: the store's bookings as an agenda, and the cancel of a request and of a confirmed session.
@MainActor
struct MySessionsViewModelTests {
    /// The fixture session's start, an hour long; the clock stands a day before it.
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
    private func seed(_ id: String, approved: Bool = false, startsIn offset: TimeInterval = 0) -> Booking {
        let request = Booking.fixture(id: id, startsAt: Self.start + offset)
        let booking = approved ? request.approving(at: Self.start - 2 * .day) : request
        repository.stored[id] = booking
        return booking
    }

    @Test func theListIsAwaitedUntilTheStoreAnswersAndAnEmptyAnswerIsEmpty() async {
        let viewModel = makeViewModel()
        #expect(viewModel.state == .loading && viewModel.agenda.isEmpty)

        await viewModel.reload()
        #expect(viewModel.state == .empty && repository.listedRoles == [.booker])

        repository.listError = AppError.bookingsUnavailable
        await viewModel.reload()
        #expect(viewModel.state == .failed && presentedError == .bookingsUnavailable)
    }

    @Test func theStoresBookingsAreLaidOutAsTheAgenda() async {
        let waiting = seed("waiting")
        let confirmed = seed("confirmed", approved: true, startsIn: .hour)
        let finished = seed("finished", approved: true, startsIn: -3 * .day)
        let viewModel = makeViewModel()

        await viewModel.reload()

        #expect(viewModel.state == .content && viewModel.moment == clock.now)
        #expect(viewModel.agenda.waiting == [waiting] && viewModel.agenda.upcoming == [confirmed])
        #expect(viewModel.agenda.past == [finished])
        clock.advance(by: 2 * .day)
        #expect(viewModel.agenda.waiting.isEmpty && viewModel.agenda.upcoming.isEmpty, "the agenda is judged by the clock")
        #expect(viewModel.agenda.past.map(\.id) == ["confirmed", "waiting", "finished"])
    }

    /// A request the coach has not answered is withdrawn at the tap; the answer moves the row to the past ones.
    @Test func aRequestIsWithdrawnAtOnce() async {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()

        await viewModel.askToCancel(request)

        #expect(viewModel.confirmation == nil && repository.cancelledIDs == ["request"])
        #expect(viewModel.agenda.waiting.isEmpty && viewModel.agenda.calledOff.first?.status == .cancelled)
        #expect(viewModel.cancelling.isEmpty && presentedError == nil)
        #expect(repository.listedRoles.count == 1, "the answer is put in place; the list is not read again")
    }

    /// A confirmed session asks first: nothing is sent until the caller says so.
    @Test func aConfirmedSessionAsksBeforeItIsCancelled() async throws {
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()

        await viewModel.askToCancel(session)
        #expect(viewModel.confirmation == session && repository.cancelledIDs.isEmpty)
        #expect(viewModel.agenda.upcoming == [session])

        await viewModel.cancel(try #require(viewModel.confirmation))
        #expect(repository.cancelledIDs == ["session"] && viewModel.agenda.upcoming.isEmpty)
        #expect(viewModel.agenda.calledOff.first?.cancelledBy == .booker)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Booking session cancelled by the booker") == 1)
    }

    /// A refused cancel is the popup's to tell; the row stays as the store has it.
    @Test func aCancelThatFailsKeepsTheRowAndIsReported() async {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        repository.writeError = AppError.bookingActionFailed
        repository.lookupError = AppError.network

        await viewModel.askToCancel(request)

        #expect(presentedError == .bookingActionFailed && viewModel.agenda.waiting == [request])
        #expect(viewModel.cancelling.isEmpty, "the button is free for another try")
    }

    /// The coach answered meanwhile: the refusal is reported, and the row shows what the backend now holds.
    @Test func aCancelRefusedByAStaleRowBringsTheRowUpToDate() async {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        repository.stored["request"] = request.declining(at: clock.now)
        repository.writeError = AppError.bookingNotActive

        await viewModel.askToCancel(request)

        #expect(presentedError == .bookingNotActive && viewModel.agenda.waiting.isEmpty)
        #expect(viewModel.agenda.calledOff.first?.status == .declined)
    }

    /// Nothing that started, or is over, can be cancelled.
    @Test func onlyWhatIsStillAheadCanBeCancelled() async {
        let request = seed("request")
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()
        #expect(viewModel.canCancel(request) && viewModel.canCancel(session))

        clock.advance(by: .day + 60)
        #expect(!viewModel.canCancel(request) && !viewModel.canCancel(session))
        await viewModel.cancel(session)
        await viewModel.askToCancel(session)
        await viewModel.askToCancel(request)
        #expect(repository.cancelledIDs.isEmpty && viewModel.confirmation == nil, "nothing is asked and nothing is sent")
    }
}
