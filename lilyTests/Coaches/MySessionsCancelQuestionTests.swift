import Foundation
import Testing
@testable import lily

/// The cancel's question on a card of My sessions holds for the booking it named. One the store holds
/// otherwise by the time the caller answers (approved, called off or moved behind the question) is not called
/// off on that word. The question is put again only where its words change, a request that became a session;
/// where the session moved in time the same words would say nothing new, so the caller is told and the card
/// shows the new time; where nothing is left to cancel the question is dropped. A question that stood open
/// past the start is still answered to the backend, whose refusal says what happened.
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
                            words: harness.words,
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

    /// A confirmed session that moved to another start behind "Cancel this session?" is not cancelled, and
    /// not asked about again in the same words, which name no time: the caller is told to look again, the
    /// card shows the new time, and a cancel of that is a new tap.
    @Test func aSessionMovedBehindItsQuestionIsToldAndNotAskedAboutAgain() async throws {
        let session = seed("session", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()
        viewModel.askToCancel(session)
        let asked = try #require(viewModel.confirmation)

        let moved = session.proposed(by: .coach).acceptingProposal(at: clock.now)
        #expect(SessionCancelQuestion(for: moved) == SessionCancelQuestion(for: asked), "the premise: the same words")
        await lands(moved, on: viewModel)
        await viewModel.cancel(asked)

        #expect(repository.cancelledIDs.isEmpty && viewModel.confirmation == nil, "not sent, and not asked again")
        #expect(presentedError == .tryAgain && changedBehindTheQuestion("moved in time") == 1)
        #expect(viewModel.agenda.upcoming.map(\.startsAt) == [moved.startsAt], "the card shows the new time")

        viewModel.askToCancel(moved)
        await viewModel.cancel(try #require(viewModel.confirmation))
        #expect(repository.cancelledIDs == ["session"], "a new tap on what the card now shows cancels")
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

    /// A booking the store does not hold when the caller answers has nothing to be judged against: the
    /// question's own copy would pass on itself, so nothing is sent.
    @Test func aBookingTheStoreDoesNotHoldIsNotCancelled() async {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        viewModel.askToCancel(request)
        harness.myBookings.sessionDidEnd()

        await viewModel.cancel(request)

        #expect(repository.cancelledIDs.isEmpty && viewModel.cancelling.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "request", "held by its screen no more") == 1)
    }

    // MARK: The app was away

    /// My sessions is on screen, read a moment ago; the app is in the background for half a minute, the coach
    /// approves, and no notice reaches a suspended app. Back, the list is fresh by its own rules and is not
    /// read. The cancel of what the card still calls a request reads that booking first, and does not call
    /// off the session it has become.
    @Test func aCancelOnACopyFromBeforeTheAppWasAwayReadsTheBookingFirst() async throws {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        harness.stays.appWentToBackground()
        repository.stored["request"] = request.approving(at: clock.now)

        await harness.myBookings.loadIfStale()
        #expect(repository.listedRoles == [.booker] && repository.lookedUpIDs.isEmpty, "the return itself reads nothing")
        viewModel.askToCancel(request)
        await viewModel.cancel(try #require(viewModel.confirmation))

        #expect(repository.lookedUpIDs == ["request"], "the booking was read for the word on it")
        #expect(repository.cancelledIDs.isEmpty, "the session the coach confirmed was called off")
        #expect(viewModel.agenda.upcoming.map(\.id) == ["request"], "the card shows the session")
        #expect(viewModel.confirmation?.status == .approved, "asked again, by the session's name")
    }

    /// The same word on a booking that still stands is sent once it was read, and a second word in the same
    /// stay reads nothing more.
    @Test func aCancelOnWhatStillStandsAfterTheAppWasAwayIsSentOnceItWasRead() async throws {
        let request = seed("request")
        let other = seed("other", approved: true)
        let viewModel = makeViewModel()
        await viewModel.reload()
        harness.stays.appWentToBackground()

        viewModel.askToCancel(request)
        await viewModel.cancel(try #require(viewModel.confirmation))
        #expect(repository.lookedUpIDs == ["request"] && repository.cancelledIDs == ["request"])
        #expect(harness.changes.version == 1, "the same booking read again is no news; the cancel is")

        viewModel.askToCancel(other)
        await viewModel.cancel(try #require(viewModel.confirmation))
        #expect(repository.lookedUpIDs == ["request", "other"], "each copy from before the return is read for its word")
        #expect(repository.cancelledIDs == ["request", "other"] && presentedError == nil)
    }

    /// The booking cannot be read: nothing is sent on the copy from before, and the popup says why.
    @Test func aCancelWhoseBookingCannotBeReadAfterTheAppWasAwaySendsNothing() async throws {
        let request = seed("request")
        let viewModel = makeViewModel()
        await viewModel.reload()
        harness.stays.appWentToBackground()
        repository.lookupError = AppError.network

        viewModel.askToCancel(request)
        await viewModel.cancel(try #require(viewModel.confirmation))

        #expect(repository.cancelledIDs.isEmpty && presentedError == .network && viewModel.cancelling.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "request", "not read since the app's return") == 1)
    }
}
