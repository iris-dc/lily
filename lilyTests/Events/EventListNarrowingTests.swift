import Foundation
import Testing
@testable import lily

/// The filter as Explore's own, seen through the view model: what it leaves of the tournaments and groups beside
/// the games, what the screen's line says, and the reset from that line.
@MainActor
struct EventListNarrowingTests {
    private let center = AppConfig.Location.mockCenter
    private let far = EventLocation(name: "Far Hall", coordinate: .aroundMockCenter(lat: 1.65, lon: 0))

    @Test func theChosenSportNarrowsTournamentsAndGroups() {
        let viewModel = makeEventListViewModel(repository: FakeEventRepository())
        let tournaments = [Tournament.fixture(id: "ping", type: .tableTennis), Tournament.fixture(id: "futsal", type: .football)]
        let groups = [SportGroup.fixture(id: "padel", type: .padel),
                      SportGroup.fixture(id: "kickers", type: .football),
                      SportGroup.fixture(id: "any", type: nil)]
        #expect(viewModel.narrowed(tournaments) == tournaments && viewModel.narrowed(groups) == groups)

        viewModel.toggleType(.football)

        #expect(viewModel.narrowed(tournaments).map(\.id) == ["futsal"])
        #expect(viewModel.narrowed(groups).map(\.id) == ["kickers", "any"])
    }

    @Test func theRadiusNarrowsThemOnceThePositionIsKnown() async {
        let viewModel = makeEventListViewModel(repository: FakeEventRepository(),
                                               locationService: MockLocationService(coordinate: center))
        let tournaments = [Tournament.fixture(id: "near"), Tournament.fixture(id: "far", location: far)]
        viewModel.updateFilter { $0.maxDistanceMeters = 5_000 }
        #expect(viewModel.narrowed(tournaments).count == 2, "no position yet, so distance is not judged")

        await viewModel.loadUserLocation()

        #expect(viewModel.narrowed(tournaments).map(\.id) == ["near"])
        #expect(viewModel.narrowed([SportGroup.fixture(location: far)]).isEmpty)
    }

    @Test func theLineSpeaksOnlyWhileTheFilterNarrows() {
        let viewModel = makeEventListViewModel(repository: FakeEventRepository())
        #expect(viewModel.filterLine == nil)

        viewModel.toggleType(.football)
        #expect(viewModel.filterLine == "Football")

        viewModel.clearFilter()
        #expect(viewModel.filterLine == nil)
    }

    /// The line's Reset is no panel session, so it stores the defaults and reports the change itself.
    @Test func resetFromTheLineStoresTheDefaultsAndReportsItself() {
        let store = InMemoryEventFilterStore()
        let recorder = SpyInteractionRecorder()
        let viewModel = makeEventListViewModel(repository: FakeEventRepository(), recorder: recorder, filterStore: store)
        viewModel.toggleType(.football)
        #expect(recorder.kinds.isEmpty, "a change in the panel is reported when the panel closes")

        viewModel.resetFilter()

        #expect(viewModel.filter == EventFilter() && store.stored == EventFilter())
        #expect(recorder.kinds == [.filterApplied])
    }

    /// The section stays on screen while it fades, so Reset can be tapped again with nothing left to reset.
    @Test func resetWithNoFilterOnReportsNothing() {
        let recorder = SpyInteractionRecorder()
        let viewModel = makeEventListViewModel(repository: FakeEventRepository(), recorder: recorder)
        viewModel.toggleType(.football)

        viewModel.resetFilter()
        viewModel.resetFilter()

        #expect(recorder.kinds == [.filterApplied])
        #expect(viewModel.filter == EventFilter())
    }
}
