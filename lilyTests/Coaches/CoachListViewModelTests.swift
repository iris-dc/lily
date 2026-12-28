import Foundation
import Testing
@testable import lily

/// Find's list: when it asks the backend, with what, and what it keeps between loads, launches and callers.
@MainActor
struct CoachListViewModelTests {
    private let harness = CoachListHarness()
    private let marta = Coach.fixture(id: "marta")
    private let jonas = Coach.fixture(id: "jonas", displayName: "Jonas Weber", types: [.football])

    private var requests: [(position: Coordinate?, type: EventType?)] { harness.repository.listRequests }

    /// The position gets its head start, so the first request carries it.
    @Test func theFirstLoadCarriesThePosition() async {
        harness.repository.listed = [marta, jonas]
        let viewModel = harness.makeViewModel()
        #expect(viewModel.isInitialLoad && viewModel.state == .loading)

        await viewModel.loadIfStaleNearTheUser()

        #expect(requests.count == 1 && requests.first?.position == AppConfig.Location.mockCenter && requests.first?.type == nil)
        #expect(viewModel.coaches == [marta, jonas] && viewModel.state == .list && !viewModel.isLoading)
        #expect(viewModel.distanceText(for: marta) != nil)
        #expect(harness.logger.hasLine(in: .coaches, at: .info, mentioning: "Loaded 2 coaches"))
    }

    /// The list is anyone's: a guest's load asks like a user's.
    @Test func aGuestIsLoadedToo() async {
        harness.identity.currentUserID = nil
        harness.repository.listed = [marta]
        let viewModel = harness.makeViewModel()

        await viewModel.loadIfStale()

        #expect(viewModel.coaches == [marta])
    }

    @Test func aFreshListAsksNothingUntilSomethingChanges() async {
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        await viewModel.loadIfStale()
        #expect(requests.count == 1)

        harness.changes.recordChange()
        await viewModel.loadIfStale()
        #expect(requests.count == 2, "a booking or a review made anywhere reloads the list")

        harness.identity.currentUserID = "someone-else"
        await viewModel.loadIfStale()
        #expect(requests.count == 3, "the backend ranks and hides per caller")
    }

    @Test func theListGoesStaleWithItsTTL() async {
        var now = CoachListHarness.now
        let viewModel = harness.makeViewModel(now: { now })
        await viewModel.loadIfStale()

        now += AppConfig.Lists.staleAfter - 1
        await viewModel.loadIfStale()
        #expect(requests.count == 1)

        now += 1
        await viewModel.loadIfStale()
        #expect(requests.count == 2)
    }

    /// The sport is the one criterion the backend applies, so another one in the filter is another list.
    @Test func anotherSportInTheFilterAsksForIt() async {
        harness.repository.listed = [marta]
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()

        viewModel.updateFilter { $0.sport = .football }
        #expect(viewModel.awaitsAnswerForSport && viewModel.state == .loading, "what the device filters out is no verdict yet")

        harness.repository.listed = [jonas]
        await viewModel.loadIfStale()

        #expect(requests.count == 2 && requests.last?.type == .football)
        #expect(!viewModel.awaitsAnswerForSport && viewModel.visibleCoaches == [jonas])
    }

    /// The other criteria are the device's: changing them asks nothing.
    @Test func aCriterionJudgedOnTheDeviceAsksNothing() async {
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()

        viewModel.updateFilter { $0.minRating = 4.5 }
        await viewModel.loadIfStale()

        #expect(requests.count == 1 && !viewModel.awaitsAnswerForSport)
    }

    /// A sport picked while a request was out is missing from its answer, so it earns one reload at once.
    @Test func aSportPickedWhileALoadIsOutEarnsOneReload() async {
        harness.repository.holdsRequests = true
        let viewModel = harness.makeViewModel()
        let load = Task { await viewModel.load() }
        await settle(until: { requests.count == 1 })

        viewModel.updateFilter { $0.sport = .tennis }
        let joined = Task { await viewModel.load() }
        await drain()
        #expect(requests.count == 1, "a call made while a run is in flight joins it")
        harness.repository.releaseRequests()
        await load.value
        await joined.value

        #expect(requests.count == 2 && requests.last?.type == .tennis && viewModel.contentSport == .tennis)
    }

    /// The popup says why; the screen says so only over nothing, and switching tabs does not hammer the backend.
    @Test func aFailedLoadIsReportedAndLeftAloneForItsCooldown() async {
        var now = CoachListHarness.now
        harness.repository.error = .coachesUnavailable
        let viewModel = harness.makeViewModel(now: { now })

        await viewModel.loadIfStale()
        #expect(viewModel.state == .failed && viewModel.loadFailed && harness.presentedError == .coachesUnavailable)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "Loading coaches failed") == 1)

        await viewModel.loadIfStale()
        #expect(requests.count == 1)

        now += AppConfig.Lists.retryAfterFailure
        harness.repository.error = nil
        harness.repository.listed = [marta]
        await viewModel.loadIfStale()
        #expect(requests.count == 2 && viewModel.state == .list && !viewModel.loadFailed)
    }

    /// The cooldown is the failed request's: another sport is another question and is asked at once.
    @Test func anotherSportIsAskedDespiteAFailureJustBefore() async {
        harness.repository.error = .coachesUnavailable
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()

        viewModel.updateFilter { $0.sport = .padel }
        await viewModel.loadIfStale()
        #expect(requests.count == 2 && requests.last?.type == .padel)

        await viewModel.loadIfStale()
        #expect(requests.count == 2, "the same sport waits its cooldown")
    }

    @Test func aFailedReloadKeepsTheCoachesOnScreen() async {
        harness.repository.listed = [marta]
        let viewModel = harness.makeViewModel()
        await viewModel.load()

        harness.repository.error = .network
        await viewModel.load()

        #expect(viewModel.coaches == [marta] && viewModel.state == .list && viewModel.loadFailed)
    }

    @Test func aCancelledLoadIsQuiet() async {
        harness.repository.listError = CancellationError()
        let viewModel = harness.makeViewModel()

        await viewModel.load()

        #expect(harness.presentedError == nil && !viewModel.loadFailed && viewModel.isInitialLoad)
        #expect(harness.logger.messages(in: .coaches, at: .error).isEmpty)
    }

    /// A fix that arrives after a load without one makes the content stale: the backend ranks around it.
    @Test func aPositionThatArrivesLaterReloadsOnce() async {
        harness.location.result = nil
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStaleNearTheUser()
        #expect(requests.count == 1 && requests.first?.position == nil && viewModel.distanceText(for: marta) == nil)

        harness.location.result = AppConfig.Location.mockCenter
        await viewModel.loadUserLocation()

        #expect(requests.count == 2 && requests.last?.position == AppConfig.Location.mockCenter)
    }

    /// Content on the first frame of the next launch; the load is still made and decides.
    @Test func theLastAnswerIsTheFirstFrameOfTheNextLaunch() async {
        harness.repository.listed = [marta]
        await harness.makeViewModel().load()
        #expect(harness.snapshots.storedFiles == ["coaches-find.\(TestFixtures.user.id).json"])

        harness.repository.listed = [jonas]
        let next = harness.makeViewModel()
        #expect(next.coaches == [marta] && !next.isInitialLoad && next.state == .list)

        await next.loadIfStale()
        #expect(next.coaches == [jonas] && requests.count == 2)
    }

    /// An empty answer kept from the last launch is content: "No coaches yet" from the first frame, never a wait.
    @Test func anEmptySnapshotIsTheEmptyStateFromTheFirstFrame() async {
        await harness.makeViewModel().load()

        let next = harness.makeViewModel()

        #expect(!next.isInitialLoad && next.state == .empty)
    }

    /// A list kept for one sport is not the list for another: the next launch waits rather than showing it.
    @Test func aSnapshotKeptForAnotherSportIsNotUsed() async {
        harness.filterStore.stored = CoachFilter(sport: .tennis)
        harness.repository.listed = [marta]
        await harness.makeViewModel().load()

        harness.filterStore.stored = CoachFilter(sport: .football)
        let other = harness.makeViewModel()
        #expect(other.coaches.isEmpty && other.isInitialLoad && other.state == .loading)

        harness.filterStore.stored = CoachFilter(sport: .tennis)
        #expect(harness.makeViewModel().coaches == [marta])
    }

    /// The list outlives the session: the next caller starts from nothing, and a load still out is disowned.
    @Test func theSessionEndingEmptiesTheListAndDisownsALoadInFlight() async {
        harness.repository.listed = [marta]
        let viewModel = harness.makeViewModel()
        await viewModel.load()
        viewModel.query = "marta"
        harness.repository.holdsRequests = true
        let stale = Task { await viewModel.load() }
        await settle(until: { requests.count == 2 })

        viewModel.clear()
        #expect(viewModel.coaches.isEmpty && viewModel.isInitialLoad && !viewModel.isLoading && viewModel.query.isEmpty)
        harness.identity.currentUserID = nil
        harness.repository.releaseRequests()
        await stale.value
        #expect(viewModel.coaches.isEmpty, "a signed-out caller's answer is dropped")

        await viewModel.loadIfStale()
        #expect(viewModel.coaches == [marta] && requests.count == 3, "the next caller's first load is theirs")
    }

    /// The page hands back the coach as it just read them; the card behind it follows without a round trip.
    @Test func aCoachReadByTheirPageReplacesTheCard() async {
        harness.repository.listed = [marta, jonas]
        let viewModel = harness.makeViewModel()
        await viewModel.load()
        let rated = marta.rated(CoachRating(distribution: [0, 0, 0, 0, 3]))

        viewModel.replace(rated)
        #expect(viewModel.coaches == [rated, jonas] && requests.count == 1)

        viewModel.replace(Coach.fixture(id: "jonas", displayName: "Jonas Weber", types: [.football], listed: false))
        #expect(viewModel.coaches == [rated], "a coach who paused leaves the list, as on the backend")

        viewModel.replace(.fixture(id: "stranger"))
        #expect(viewModel.coaches == [rated], "the backend's order cannot be guessed, so nobody is added")
    }

    /// A booking was just made on the coach's page, which read the next free start after it; the list reloads
    /// for the same change and the backend's hint still names the start that was taken. The page's stands.
    @Test func aListAnswerWithinTheMinuteDoesNotTakeBackTheStartThePageRead() async {
        let taken = Date(timeIntervalSince1970: 1_800_010_000)
        let next = taken.addingTimeInterval(3 * .hour)
        harness.repository.listed = [marta.read(nextFreeAt: taken, includingHours: true), jonas]
        let viewModel = harness.makeViewModel()
        await viewModel.load()

        viewModel.replace(marta.read(nextFreeAt: next, includingHours: true))
        harness.changes.recordChange()
        await viewModel.loadIfStale()

        #expect(requests.count == 2 && viewModel.coaches.first?.nextFreeAt == next)
        #expect(viewModel.coaches.last == jonas)
    }
}
