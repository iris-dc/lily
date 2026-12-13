import Foundation
import Testing
@testable import lily

/// The read made ahead of the Coaching pane, for the count in its title: quiet, one request shared with the pane,
/// and repeated only once the list is stale.
@MainActor
struct CoachingDashboardPreloadTests {
    private typealias Harness = CoachingDashboardHarness

    private let harness = Harness()
    private var repository: FakeBookingRepository { harness.repository }

    /// The title counts what can still be answered, by the clock and with nothing read for it.
    @Test func theTitleCountsTheRequestsThatStillWait() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        harness.seed("sara", "2026-12-10", "17:00")
        harness.seed("mia", "2026-12-12", "10:00", approved: true)
        let viewModel = harness.makeViewModel()

        await viewModel.preload()
        #expect(repository.listedRoles == [.coach] && viewModel.waitingCount == 2 && viewModel.hasLoaded)

        harness.clock.now = CoachTime.instant("2026-12-08", "18:00")
        #expect(viewModel.waitingCount == 1, "a request whose start passed waits for nothing")
        #expect(repository.listedRoles.count == 1 && harness.presentedError == nil)
    }

    /// A new time a client proposed counts beside the requests, each booking once; the coach's own proposal
    /// waits for the client and counts nothing. A session that began has nothing left to answer.
    @Test func theTitleCountsTheNewTimesClientsProposedBesideTheRequests() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        repository.stored["felix"] = harness.seed("felix", "2026-12-15", "19:00", approved: true).proposed(by: .booker)
        repository.stored["own"] = harness.seed("own", "2026-12-16", "19:00", approved: true).proposed(by: .coach)
        let viewModel = harness.makeViewModel()

        await viewModel.preload()
        #expect(viewModel.waitingCount == 2 && viewModel.agenda.toAnswerCount == 2, "Piotr's request and Felix's new time")
        #expect(viewModel.agenda.requests.map(\.id) == ["piotr"] && viewModel.agenda.proposals.map(\.id) == ["felix"])

        harness.clock.now = CoachTime.instant("2026-12-15", "19:00")
        #expect(viewModel.waitingCount == 0 && viewModel.agenda.toAnswerCount == 0)
        #expect(repository.listedRoles.count == 1 && harness.presentedError == nil, "by the clock, with nothing read")
    }

    /// A failure is logged and nobody is told while the pane is not looked at; the pane, shown within the
    /// cooldown, asks nothing again and says once why it has no list.
    @Test func aReadForTheTitleFailsQuietlyAndThePaneSaysWhyOnceItIsLookedAt() async {
        repository.listError = AppError.bookingsUnavailable
        let viewModel = harness.makeViewModel()

        await viewModel.preload()
        #expect(harness.presentedError == nil && viewModel.loadFailed && viewModel.waitingCount == 0)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "Loading the coach's bookings", "failed") == 1)

        await viewModel.preload()
        #expect(repository.listedRoles.count == 1 && harness.presentedError == nil, "left alone for the cooldown")

        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1 && harness.presentedError == .bookingsUnavailable)

        harness.coaching.errorCenter.dismiss()
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1 && harness.presentedError == nil, "told once")
    }

    /// A quiet failure the next read made good is nobody's news.
    @Test func aQuietFailureThatTheNextReadMadeGoodIsNeverTold() async {
        repository.listError = AppError.network
        let viewModel = harness.makeViewModel()
        await viewModel.preload()

        repository.listError = nil
        harness.seed("piotr", "2026-12-08", "18:00")
        harness.clock.advance(by: AppConfig.Lists.retryAfterFailure)
        await viewModel.preload()
        await viewModel.loadIfStale()

        #expect(repository.listedRoles.count == 2 && harness.presentedError == nil)
        #expect(!viewModel.loadFailed && viewModel.waitingCount == 1)
    }

    /// A pane shown while the title's read is out joins it: one request for the two.
    @Test func aPaneShownMidReadJoinsItAndSendsNoSecondRequest() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        harness.seed("sara", "2026-12-10", "17:00")
        let viewModel = harness.makeViewModel()
        let repository = harness.repository

        repository.holdsRequests = true
        let title = Task { await viewModel.preload() }
        await settle(until: { repository.isHolding })
        let pane = Task { await viewModel.loadIfStale() }
        let pull = Task { await viewModel.reload() }
        await drain()
        #expect(repository.listedRoles.count == 1 && viewModel.state == .loading, "one request, still out")

        repository.releaseRequests()
        await title.value
        _ = await pane.value
        _ = await pull.value
        #expect(repository.listedRoles == [.coach] && viewModel.state == .content && viewModel.waitingCount == 2)

        await viewModel.preload()
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1, "the answer serves both while it is fresh")
    }

    /// The pane that joined the title's read is told what became of it.
    @Test func aPaneThatJoinedAReadForTheTitleIsToldOfItsFailure() async {
        let viewModel = harness.makeViewModel()
        let repository = harness.repository
        repository.listError = AppError.network

        repository.holdsRequests = true
        let title = Task { await viewModel.preload() }
        await settle(until: { repository.isHolding })
        let pane = Task { await viewModel.loadIfStale() }
        await drain()
        #expect(harness.presentedError == nil)

        repository.releaseRequests()
        await title.value
        _ = await pane.value
        #expect(repository.listedRoles.count == 1 && harness.presentedError == .network && viewModel.state == .failed)
    }

    /// Requests that arrived while the app was away reach the title on the next look once the list is as old as
    /// the lists allow; a look before that costs nothing.
    @Test func aListThatWentStaleIsReadAgainForTheTitle() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.preload()

        harness.seed("sara", "2026-12-10", "17:00")
        harness.clock.advance(by: AppConfig.Lists.staleAfter - 1)
        await viewModel.preload()
        #expect(repository.listedRoles.count == 1 && viewModel.waitingCount == 1, "fresh: nothing is asked")

        harness.clock.advance(by: 1)
        await viewModel.preload()
        #expect(repository.listedRoles.count == 2 && viewModel.waitingCount == 2 && harness.presentedError == nil)
    }

    /// What changed while a request was out may be missing from its answer: the answer is kept, and one more
    /// request follows in the same run.
    @Test func aChangeThatArrivedMidReadEarnsOneMoreRequest() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        let repository = harness.repository

        repository.holdsRequests = true
        let read = Task { await viewModel.preload() }
        await settle(until: { repository.isHolding })
        harness.seed("sara", "2026-12-10", "17:00")
        harness.coaching.changes.recordChange()
        repository.releaseRequests()
        await read.value

        #expect(repository.listedRoles.count == 2 && viewModel.waitingCount == 2)
        #expect(harness.logger.count(in: .cache, at: .debug, mentioning: "reading once more") == 1)
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 2, "the second answer is current")
    }

    /// The pane's own reads answer whether the list stands read, which is what lets the reads beside them keep
    /// quiet: not after a failure, which was told, nor inside its cooldown.
    @Test func thePanesReadsAnswerWhetherTheListStandsRead() async {
        let viewModel = harness.makeViewModel()
        let first = await viewModel.loadIfStale()
        #expect(first && viewModel.hasLoaded)

        repository.listError = AppError.network
        let failed = await viewModel.reload()
        let waiting = await viewModel.loadIfStale()
        #expect(!failed && !waiting && repository.listedRoles.count == 2 && harness.reports == 1)

        repository.listError = nil
        let again = await viewModel.reload()
        #expect(again && !viewModel.loadFailed && harness.reports == 1)
    }

    /// A guest has no list: nothing is asked for one, and nothing stands read.
    @Test func aGuestIsAskedNothing() async {
        harness.coaching.identity.currentUserID = nil
        let viewModel = harness.makeViewModel()

        await viewModel.preload()
        let read = await viewModel.loadIfStale()
        let reloaded = await viewModel.reload()

        #expect(repository.listedRoles.isEmpty && viewModel.waitingCount == 0 && !viewModel.hasLoaded)
        #expect(!read && !reloaded)
    }
}
