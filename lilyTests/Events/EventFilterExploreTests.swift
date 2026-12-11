import Foundation
import Testing
@testable import lily

/// The filter as Explore's own: what its sports and its radius leave of the tournaments and the groups beside the
/// games, and how many criteria it counts as on.
struct EventFilterExploreTests {
    private let center = AppConfig.Location.mockCenter
    /// About 5.5 km north of the centre.
    private let far = EventLocation(name: "Far Hall", coordinate: .aroundMockCenter(lat: 1.65, lon: 0))

    @Test func theDefaultsLeaveEveryTournamentAndGroupNearby() {
        let filter = EventFilter()
        #expect(filter.matches(Tournament.fixture(), from: center))
        #expect(filter.matches(SportGroup.fixture(type: .padel), from: center))
        #expect(filter.matches(SportGroup.fixture(), from: nil))
    }

    @Test func aChosenSportHidesTournamentsOfAnother() {
        var filter = EventFilter()
        filter.toggle(.football)

        #expect(!filter.matches(Tournament.fixture(type: .tableTennis), from: center), "ping pong is not football")
        #expect(filter.matches(Tournament.fixture(type: .football), from: center))

        filter.toggle(.tableTennis)
        #expect(filter.matches(Tournament.fixture(type: .tableTennis), from: center), "either chosen sport passes")
    }

    @Test func aChosenSportHidesGroupsOfAnotherAndKeepsGroupsOfAnySport() {
        var filter = EventFilter()
        filter.toggle(.football)

        #expect(!filter.matches(SportGroup.fixture(type: .padel), from: center))
        #expect(filter.matches(SportGroup.fixture(type: .football), from: center))
        #expect(filter.matches(SportGroup.fixture(type: nil), from: center), "a group of any sport may play it")
    }

    @Test func theRadiusHidesWhatLiesBeyondItOnceThePositionIsKnown() {
        var filter = EventFilter()
        filter.maxDistanceMeters = 5_000
        let tournament = Tournament.fixture(location: far)
        let group = SportGroup.fixture(location: far)

        #expect(!filter.matches(tournament, from: center))
        #expect(!filter.matches(group, from: center))
        #expect(filter.matches(tournament, from: nil), "no position, no judging")
        #expect(filter.matches(group, from: nil))

        filter.maxDistanceMeters = nil
        #expect(filter.matches(tournament, from: center) && filter.matches(group, from: center), "anywhere")
    }

    @Test func aGroupThatNamedNoPlaceIsNeverOutOfReach() {
        var filter = EventFilter()
        filter.maxDistanceMeters = 5_000
        #expect(filter.matches(SportGroup.fixture(location: nil), from: center))
    }

    /// The criteria that are a game's own hide no tournament and no group.
    @Test func aGamesOwnCriteriaHideNothingBesideTheGames() {
        var filter = EventFilter()
        filter.minAttendees = 20
        filter.toggle(TimeOfDay.morning)
        filter.skillLevel = .advanced
        filter.openSpotsOnly = true
        filter.dateWindow = DateWindow(start: .distantPast, end: .distantPast)

        #expect(filter.matches(Tournament.fixture(), from: center))
        #expect(filter.matches(SportGroup.fixture(type: .padel), from: center))
    }

    @Test func theCountIsOnePerCriterionAwayFromTheDefault() {
        var filter = EventFilter()
        #expect(filter.activeCount == 0)

        filter.toggle(.football)
        filter.toggle(.tennis)
        #expect(filter.activeCount == 1, "the sports are one criterion however many are chosen")

        filter.maxDistanceMeters = 25_000
        filter.minAttendees = 5
        filter.toggle(TimeOfDay.evening)
        filter.skillLevel = .beginner
        filter.dateWindow = .proposal()
        filter.openSpotsOnly = true
        #expect(filter.activeCount == 7)

        #expect(EventFilter.everything.activeCount == 1, "no radius is a choice away from the default one")
    }

    @Test(arguments: [EventFilter(), .everything, EventFilter(types: [.padel]), EventFilter(openSpotsOnly: true)])
    func activeMeansAtLeastOneCounted(filter: EventFilter) {
        #expect(filter.isActive == (filter.activeCount > 0))
    }
}
