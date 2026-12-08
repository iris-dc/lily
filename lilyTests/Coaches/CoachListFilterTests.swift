import Foundation
import Testing
@testable import lily

/// Find's search and filter as the screen drives them through the list's view model.
@MainActor
struct CoachListFilterTests {
    private let harness = CoachListHarness()
    private let marta = Coach.fixture(id: "marta",
                                      offers: [.fixture(id: "m1", euros: 45), .fixture(id: "m2", euros: 30)],
                                      rating: CoachRating(distribution: [0, 0, 0, 3, 35]),
                                      availableDays: [1, 2, 4, 6])
    private let jonas = Coach.fixture(id: "jonas",
                                      displayName: "Jonas Weber",
                                      headline: "Goalkeeper coach, UEFA B licence",
                                      types: [.football],
                                      offers: [.fixture(id: "j1", euros: 35)],
                                      rating: CoachRating(distribution: [0, 0, 1, 2, 18]),
                                      availableDays: [1, 2, 3, 4, 5])
    private let daniel = Coach.fixture(id: "daniel",
                                       displayName: "Daniel Okafor",
                                       headline: "Shooting and footwork",
                                       types: [.basketball],
                                       offers: [.fixture(id: "d1", euros: 25)],
                                       availableDays: [6, 7])

    private func makeLoadedViewModel(currencyCode: String = "EUR") async -> CoachListViewModel {
        harness.repository.listed = [marta, jonas, daniel]
        let viewModel = harness.makeViewModel(currencyCode: currencyCode)
        await viewModel.load()
        return viewModel
    }

    /// The name, the headline and the sport, by the app's one search rule; never sent to the backend.
    @Test func theSearchNarrowsByNameHeadlineAndSport() async {
        let viewModel = await makeLoadedViewModel()

        viewModel.query = "jon"
        #expect(viewModel.visibleCoaches == [jonas])
        viewModel.query = "FOOTWORK"
        #expect(viewModel.visibleCoaches == [daniel])
        viewModel.query = EventType.tennis.displayName
        #expect(viewModel.visibleCoaches == [marta])
        viewModel.query = "   "
        #expect(viewModel.visibleCoaches.count == 3, "a blank search hides nobody")
        #expect(harness.repository.listRequests.count == 1)
    }

    @Test func theFilterNarrowsOnTheDevice() async {
        let viewModel = await makeLoadedViewModel()

        viewModel.updateFilter { $0.minRating = 4.9 }
        #expect(viewModel.visibleCoaches == [marta])

        viewModel.updateFilter {
            $0.minRating = nil
            $0.days = [7]
        }
        #expect(viewModel.visibleCoaches == [daniel])

        viewModel.updateFilter {
            $0.days = []
            $0.maxPrice = Price(amount: 30, currencyCode: "EUR")
        }
        #expect(viewModel.visibleCoaches == [marta, daniel])
    }

    /// Every change is kept, and the next launch starts from it.
    @Test func theFilterIsKeptForTheNextLaunch() async {
        let viewModel = await makeLoadedViewModel()

        viewModel.updateFilter { $0.maxDistanceMeters = 5_000 }
        viewModel.updateFilter { $0.days = [6] }

        #expect(harness.filterStore.saveCount == 2)
        #expect(harness.makeViewModel().filter == CoachFilter(maxDistanceMeters: 5_000, days: [6]))

        viewModel.clearFilter()
        #expect(!viewModel.filter.isActive && harness.filterStore.stored == CoachFilter())
    }

    /// The states under the search field: hidden coaches are "no coach matches" with the way out, nobody listed is
    /// "no coaches yet".
    @Test func hiddenCoachesOfferTheWayOutAndNobodyListedIsEmpty() async {
        let viewModel = await makeLoadedViewModel()
        viewModel.query = "nobody by that name"
        viewModel.updateFilter { $0.minRating = 5 }
        #expect(viewModel.state == .nothingMatches)

        viewModel.showEverything()
        #expect(viewModel.state == .list && viewModel.query.isEmpty && !viewModel.filter.isActive)

        harness.repository.listed = []
        await viewModel.load()
        #expect(viewModel.state == .empty)
    }

    /// The slider is cut to the list's "from" prices in the user's currency.
    @Test func thePriceSliderSpansThePricesOnTheList() async throws {
        let viewModel = await makeLoadedViewModel()

        let scale = try #require(viewModel.priceScale)

        #expect(scale.range == 25...35 && scale.currencyCode == "EUR")
        let inZloty = await makeLoadedViewModel(currencyCode: "PLN")
        #expect(inZloty.priceScale == nil, "nothing on the list is priced in złoty")
    }

    /// A cap from before the user changed their currency is dropped at launch and when the sheet opens: the slider
    /// could neither show nor move it.
    @Test func aCapInAnotherCurrencyThanTheUsersIsDropped() async {
        harness.filterStore.stored = CoachFilter(sport: .tennis, maxPrice: Price(amount: 30, currencyCode: "EUR"))

        #expect(harness.makeViewModel(currencyCode: "EUR").filter.maxPrice != nil)
        #expect(harness.makeViewModel(currencyCode: "PLN").filter == CoachFilter(sport: .tennis))

        var currency = "EUR"
        let viewModel = CoachListViewModel(repository: harness.repository,
                                           identity: harness.identity,
                                           locationService: harness.location,
                                           changes: harness.changes,
                                           errorCenter: harness.errorCenter,
                                           logger: harness.logger,
                                           currencyCode: { currency },
                                           filterStore: harness.filterStore)
        currency = "PLN"
        viewModel.filterPanelOpened()
        #expect(viewModel.filter == CoachFilter(sport: .tennis) && harness.filterStore.stored == CoachFilter(sport: .tennis))

        let saves = harness.filterStore.saveCount
        viewModel.filterPanelOpened()
        #expect(harness.filterStore.saveCount == saves, "nothing to drop, nothing written")
    }
}
