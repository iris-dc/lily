import Foundation
import Testing
@testable import lily

/// Find after a change of sport: the root's task that asked for the list is cancelled by the change, and the
/// list must still come to the sport the filter names.
@MainActor
struct CoachListSportChangeTests {
    private let harness = CoachListHarness()

    private var requests: [(position: Coordinate?, type: EventType?)] { harness.repository.listRequests }

    /// The root's task is keyed on the sport, so picking one cancels the task whose load is out; the list must
    /// still come to the sport the filter names.
    @Test func aSportPickedWhileALoadIsOutIsLoadedThoughTheTaskOfThatLoadWasCancelled() async {
        harness.repository.holdsRequests = true
        let viewModel = harness.makeViewModel()
        let first = Task { await viewModel.loadIfStale() }
        await settle(until: { requests.count == 1 })

        viewModel.updateFilter { $0.sport = .tennis }
        first.cancel()
        let second = Task { await viewModel.loadIfStale() }
        await drain()
        harness.repository.releaseRequests()
        await first.value
        await second.value

        #expect(requests.last?.type == .tennis && viewModel.contentSport == .tennis)
        #expect(!viewModel.awaitsAnswerForSport && !viewModel.isLoading)
    }

    /// The load that was out fails: the sport picked meanwhile is still asked for, once.
    @Test func aSportPickedWhileALoadThatFailsIsOutIsStillAskedFor() async {
        harness.repository.holdsRequests = true
        let viewModel = harness.makeViewModel()
        let first = Task { await viewModel.loadIfStale() }
        await settle(until: { requests.count == 1 })

        viewModel.updateFilter { $0.sport = .tennis }
        let second = Task { await viewModel.loadIfStale() }
        await drain()
        harness.repository.listError = AppError.coachesUnavailable
        harness.repository.releaseRequests()
        await first.value
        await second.value

        #expect(requests.count == 2 && requests.last?.type == .tennis && !viewModel.isLoading)
    }
}
