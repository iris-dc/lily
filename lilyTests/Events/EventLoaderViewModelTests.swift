import Foundation
import Testing
@testable import lily

/// The loader behind an event room's info button, the group loader's twin.
@MainActor
struct EventLoaderViewModelTests {
    private let repository = FakeEventRepository()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let destination = EventDestination(id: "e", name: "Sunset 5-a-side")

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    private var presentedError: AppError? { errorCenter.current?.error }

    private func makeViewModel() -> EventLoaderViewModel {
        EventLoaderViewModel(destination: destination, repository: repository, errorCenter: errorCenter, logger: logger)
    }

    @Test func loadsTheEventBehindTheDestination() async {
        let event = SportEvent.fixture(id: "e")
        repository.result = .success([event])
        let viewModel = makeViewModel()
        #expect(viewModel.state == .loading)

        await viewModel.load()

        #expect(viewModel.state == .loaded(event))
        #expect(repository.fetchedEventIDs == ["e"])
    }

    /// The view's task re-runs on every return from a pushed screen; the event on screen is kept and nothing is asked.
    @Test func aLoadedDetailIsKeptWhenTheTaskReRuns() async {
        repository.result = .success([.fixture(id: "e")])
        let viewModel = makeViewModel()

        await viewModel.loadIfNeeded()
        await viewModel.loadIfNeeded()

        #expect(repository.fetchedEventIDs == ["e"])
    }

    @Test func aFailedReloadKeepsTheLoadedEventAndShowsThePopup() async {
        let event = SportEvent.fixture(id: "e")
        repository.result = .success([event])
        let viewModel = makeViewModel()
        await viewModel.load()
        repository.thrownError = AppError.eventsUnavailable

        await viewModel.load()

        #expect(viewModel.state == .loaded(event))
        #expect(presentedError == .eventsUnavailable)
        #expect(logger.messages(in: .events, at: .error).count == 1)
    }

    /// Deleted, or a private group's event the caller may not read: the screen says so, no popup.
    @Test func aMissingEventIsNotFoundWithoutAPopup() async {
        repository.result = .success([])
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.state == .notFound)
        #expect(presentedError == nil)
        #expect(logger.messages(in: .events, at: .info).count == 1)
    }

    @Test func anyOtherFailureReachesThePopupAndTryAgainLoads() async {
        repository.thrownError = AppError.eventsUnavailable
        let viewModel = makeViewModel()

        await viewModel.loadIfNeeded()
        #expect(viewModel.state == .failed && presentedError == .eventsUnavailable)

        let event = SportEvent.fixture(id: "e")
        repository.thrownError = nil
        repository.result = .success([event])
        await viewModel.load()
        #expect(viewModel.state == .loaded(event))
    }

    /// The screen's fades run on the phase, which names each state without what it carries.
    @Test func thePhaseNamesEachState() async {
        let viewModel = makeViewModel()
        #expect(viewModel.phase == .waiting && viewModel.event == nil)

        repository.thrownError = AppError.eventNotFound
        await viewModel.load()
        #expect(viewModel.phase == .gone)

        repository.thrownError = AppError.network
        await viewModel.load()
        #expect(viewModel.phase == .failed)

        let event = SportEvent.fixture(id: "e")
        repository.thrownError = nil
        repository.result = .success([event])
        await viewModel.load()
        #expect(viewModel.phase == .arrived && viewModel.event == event)
    }

    /// A loaded event read again stays arrived while the request is out: the detail on screen is not rebuilt.
    @Test func aReloadOfALoadedEventNeverLeavesTheArrivedPhase() async {
        repository.result = .success([SportEvent.fixture(id: "e")])
        let viewModel = makeViewModel()
        await viewModel.load()

        repository.holdsRequests = true
        let reload = Task { await viewModel.load() }
        await settle(until: { repository.fetchedEventIDs.count == 2 })
        #expect(viewModel.phase == .arrived, "the event stays on screen while the reload is out")

        repository.releaseRequests()
        await reload.value
        #expect(viewModel.phase == .arrived)
    }
}
