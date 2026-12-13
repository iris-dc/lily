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

    /// The clock stands on Sunday morning: the afternoon is today's, Monday onwards is later.
    @Test func theFirstLoadListsTheCoachsSideInSections() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let sara = harness.seed("sara", "2026-12-10", "17:00")
        let today = harness.seed("today", "2026-12-06", "16:00", approved: true)
        let saturday = harness.seed("saturday", "2026-12-12", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        #expect(viewModel.state == .loading && !viewModel.hasLoaded && viewModel.waitingCount == 0)

        await viewModel.loadIfStale()

        #expect(repository.listedRoles == [.coach] && viewModel.state == .content && viewModel.hasLoaded)
        #expect(viewModel.agenda.requests == [piotr, sara] && viewModel.waitingCount == 2)
        #expect(viewModel.agenda.today.map(\.booking) == [today] && viewModel.agenda.thisWeek.isEmpty)
        #expect(viewModel.agenda.later == [saturday] && viewModel.agenda.sessionsThisWeek == 1)
        #expect(viewModel.agenda == viewModel.agenda(at: harness.clock.now), "by the model's clock unless a moment is named")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Loaded 4 bookings") == 1)
    }

    /// Never polled: the list is read when the pane shows, and again only once it is older than the lists allow
    /// or anything of coaches changed.
    @Test func theListIsReadAgainOnlyOnceItIsStaleOrSomethingOfCoachesChanged() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()
        harness.clock.advance(by: AppConfig.Lists.staleAfter - 1)
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1, "an answer in hand is kept while it is fresh")

        harness.clock.advance(by: 1)
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 2, "and read again once it is as old as the lists allow")

        harness.seed("sara", "2026-12-10", "17:00")
        harness.coaching.changes.recordChange()
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 3 && viewModel.agenda.requests.map(\.id) == ["piotr", "sara"])

        await viewModel.reload()
        #expect(repository.listedRoles.count == 4, "a pull always reads")
    }

    /// A new time a client proposed stands to answer until it is answered on the session's page. That write's
    /// answer is the session at its new time, and the pane shows it at once, with nothing read: the proposal
    /// leaves "To answer" and the title before the pane's next look, whose read then agrees.
    @Test func aNewTimeAnsweredOnTheSessionsPageLeavesToAnswerAtOnce() async throws {
        repository.stored["felix"] = harness.seed("felix", "2026-12-15", "19:00", approved: true).proposed(by: .booker)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        let felix = try #require(viewModel.agenda.proposals.first)
        #expect(viewModel.agenda.later == [felix] && viewModel.waitingCount == 1, "it still stands with the sessions ahead")

        let moved = await harness.screensWriter.acceptProposal(felix)

        let newStart = CoachTime.instant("2026-12-16", "19:00")
        #expect(repository.listedRoles.count == 1 && moved != nil, "nothing is read for it")
        #expect(viewModel.agenda.proposals.isEmpty && viewModel.waitingCount == 0, "answered, before any read")
        #expect(viewModel.agenda.later.map(\.startsAt) == [newStart], "and the session stands at its new time")

        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 2 && viewModel.agenda.proposals.isEmpty && viewModel.waitingCount == 0)
        #expect(viewModel.agenda.later.map(\.startsAt) == [newStart], "the pane's next look reads the same")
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
        _ = await theirs.value
        #expect(repository.listedRoles.count == 2 && viewModel.hasLoaded)

        harness.coaching.identity.currentUserID = nil
        await viewModel.loadIfStale()
        await viewModel.reload()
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

    /// A failed read is reported and left alone for the lists' cooldown, so a pane shown again while the backend
    /// is down neither asks again nor repeats the popup; Try again asks at once.
    @Test func aFailedLoadIsReportedAndLeftAloneForItsCooldown() async {
        repository.listError = AppError.bookingsUnavailable
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()
        #expect(viewModel.loadFailed && viewModel.state == .failed && harness.presentedError == .bookingsUnavailable)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "Loading the coach's bookings", "failed") == 1)

        harness.coaching.errorCenter.dismiss()
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1 && harness.presentedError == nil && viewModel.state == .failed)

        harness.clock.advance(by: AppConfig.Lists.retryAfterFailure)
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 2 && harness.presentedError == .bookingsUnavailable, "the next look asks")

        repository.listError = nil
        harness.seed("piotr", "2026-12-08", "18:00")
        await viewModel.reload()
        #expect(repository.listedRoles.count == 3 && !viewModel.loadFailed && viewModel.state == .content)
    }

    /// A reload that fails keeps the list on screen and says so in the popup.
    @Test func aFailedReloadKeepsTheList() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()

        repository.listError = AppError.network
        await viewModel.reload()

        #expect(viewModel.loadFailed && viewModel.state == .content && harness.presentedError == .network)
        #expect(viewModel.waitingCount == 1)
    }

    /// A read the screen left behind (the pane was closed under it) is nobody's failure.
    @Test func aCancelledLoadIsNotAFailure() async {
        repository.listError = CancellationError()
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()

        #expect(!viewModel.loadFailed && viewModel.state == .loading && harness.presentedError == nil)
    }

    /// The chat circle is the session's own way to the conversation, taken on the coach's side: it is offered
    /// for someone who can be written to, a second tap while one is opening is dropped, and what it opens is
    /// handed on for the tab's stack.
    @Test func theChatCircleOpensTheConversationWithWhoeverBooked() async throws {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let gone = try ContractSamples.decode(Booking.self, from: ContractSamples.cancelledBooking)
        let viewModel = harness.makeViewModel()
        let conversations = harness.conversations
        #expect(viewModel.offersChat(for: piotr) && !viewModel.offersChat(for: gone), "an account that is gone takes none")

        conversations.holdsRequests = true
        let first = Task { await viewModel.openChat(with: piotr) }
        await settle(until: { conversations.isHolding })
        await viewModel.openChat(with: piotr)
        conversations.releaseRequests()
        await first.value
        await viewModel.openChat(with: gone)

        #expect(conversations.startedWith == [Harness.piotrID], "one start: not for the second tap, nor for the one who is gone")
        #expect(harness.opened.values.count == 1 && harness.opened.values.first == conversations.result,
                "the conversation is handed on once, for the tab's stack")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "opened from booking piotr") == 1)
    }

    /// A start that failed was reported by the starter: nothing is handed on.
    @Test func aConversationThatDidNotStartOpensNothing() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        harness.conversations.result = nil

        await harness.makeViewModel().openChat(with: piotr)

        #expect(harness.conversations.startedWith == [Harness.piotrID] && harness.opened.values.isEmpty)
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
