import Foundation
import Testing
@testable import lily

/// The Coaching pane's list: what it reads and when, how it sections the coach's bookings, whose list it holds, what
/// a failure leaves on screen, the chat with whoever booked and the stats it takes from the own-coach store.
@MainActor
struct CoachingDashboardViewModelTests {
    private typealias Harness = CoachingDashboardHarness

    private let harness = Harness()
    private var repository: FakeBookingRepository { harness.repository }

    /// The clock stands on Sunday morning: the afternoon is this week's, Monday onwards is later.
    @Test func theFirstLoadListsTheCoachsSideInSections() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let sara = harness.seed("sara", "2026-12-10", "17:00")
        let today = harness.seed("today", "2026-12-06", "16:00", approved: true)
        let saturday = harness.seed("saturday", "2026-12-12", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        #expect(viewModel.state == .loading && !viewModel.hasLoaded)

        await viewModel.loadIfStale()

        #expect(repository.listedRoles == [.coach] && viewModel.state == .content && viewModel.hasLoaded)
        #expect(viewModel.agenda.requests == [piotr, sara])
        #expect(viewModel.agenda.thisWeek == [today] && viewModel.agenda.later == [saturday])
        #expect(viewModel.agenda.sessionsThisWeek == 1 && viewModel.moment == harness.clock.now)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Loaded 4 bookings") == 1)
    }

    /// The sections are judged by the clock, not by what the list said when it was read.
    @Test func aRequestWhoseStartPassedLeavesTheRequests() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        #expect(viewModel.agenda.requests.count == 1)

        harness.clock.advance(by: 3 * .day)

        #expect(viewModel.agenda.requests.isEmpty && viewModel.state == .content)
        #expect(repository.listedRoles.count == 1, "nothing is read for it")
    }

    /// Never polled: the list is read when the pane shows and again once anything of coaches changed.
    @Test func theListIsReadAgainOnlyAfterSomethingOfCoachesChanged() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1, "an answer in hand is kept")

        harness.seed("sara", "2026-12-10", "17:00")
        harness.coaching.changes.recordChange()
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 2 && viewModel.agenda.requests.map(\.id) == ["piotr", "sara"])

        await viewModel.reload()
        #expect(repository.listedRoles.count == 3, "a pull always reads")
    }

    @Test func anotherCallersListIsDroppedAndAGuestsClearedWithoutARequest() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        let repository = harness.repository
        await viewModel.loadIfStale()

        harness.coaching.identity.currentUserID = "someone-else"
        repository.holdsRequests = true
        let theirs = Task { await viewModel.loadIfStale() }
        await settle(until: { repository.isHolding })
        #expect(viewModel.bookings.isEmpty && viewModel.state == .loading, "the first caller's list goes before the answer")
        repository.releaseRequests()
        await theirs.value
        #expect(repository.listedRoles.count == 2 && viewModel.hasLoaded)

        harness.coaching.identity.currentUserID = nil
        await viewModel.loadIfStale()
        #expect(viewModel.bookings.isEmpty && !viewModel.hasLoaded && repository.listedRoles.count == 2)
    }

    /// The snapshot said coach and the backend says otherwise: no popup, the own-coach store settles it.
    @Test func aCoachTheBackendDoesNotKnowIsLeftToTheStore() async {
        repository.listError = AppError.coachNotFound
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()

        #expect(harness.presentedError == nil && viewModel.state == .empty && !viewModel.loadFailed)
        #expect(harness.coaching.ownCoach.loadCount == 1, "the own coach is read again")
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "coach is gone") == 1)
    }

    @Test func aFailedLoadIsReportedAndAFailedReloadKeepsTheList() async {
        repository.listError = AppError.bookingsUnavailable
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()
        #expect(viewModel.loadFailed && viewModel.state == .failed && harness.presentedError == .bookingsUnavailable)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "Loading the coach's bookings", "failed") == 1)

        repository.listError = nil
        harness.seed("piotr", "2026-12-08", "18:00")
        await viewModel.loadIfStale()
        #expect(!viewModel.loadFailed && viewModel.state == .content, "a failure is no answer: the next look reads again")

        repository.listError = AppError.network
        await viewModel.reload()
        #expect(viewModel.loadFailed && viewModel.state == .content && harness.presentedError == .network)
    }

    /// A read the screen left behind (the pane was closed under it) is nobody's failure.
    @Test func aCancelledLoadIsNotAFailure() async {
        repository.listError = CancellationError()
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()

        #expect(!viewModel.loadFailed && viewModel.state == .loading && harness.presentedError == nil)
    }

    @Test func theChatCircleOpensTheConversationWithWhoeverBooked() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        let conversations = harness.conversations

        conversations.holdsRequests = true
        let first = Task { await viewModel.openChat(with: piotr) }
        await settle(until: { conversations.isHolding })
        await viewModel.openChat(with: piotr)
        conversations.releaseRequests()
        await first.value

        #expect(conversations.startedWith == [Harness.piotrID], "a second tap while one is opening is dropped")
        #expect(harness.opened.values.count == 1 && harness.opened.values.first == conversations.result,
                "the conversation is handed on once, for the tab's stack")
    }

    @Test func theRatingAndThePauseFollowTheStoresCoach() async {
        let viewModel = harness.makeViewModel()
        #expect(viewModel.rating == .none && !viewModel.isPaused, "nobody's coach yet")

        let rating = CoachRating(distribution: [0, 0, 0, 1, 3])
        harness.coaching.ownCoach.stored = Coach.fixture(id: TestFixtures.user.id, rating: rating, listed: false)
        await harness.store.reload()

        #expect(viewModel.rating == rating && viewModel.rating.average == 4.8 && viewModel.isPaused)
    }
}
