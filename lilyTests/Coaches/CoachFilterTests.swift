import Foundation
import Testing
@testable import lily

/// Find's filter as a value: what each criterion lets through, and what is kept between launches.
struct CoachFilterTests {
    private static let origin = AppConfig.Location.mockCenter
    /// About 2.2 km north of the origin.
    private static let nearby = Coordinate(latitude: origin.latitude + 0.02, longitude: origin.longitude)
    private static let euros = "EUR"

    @Test func theDefaultHidesNobodyAndIsNotActive() {
        let filter = CoachFilter()

        #expect(!filter.isActive)
        #expect(filter.matches(.fixture(), from: Self.origin))
        #expect(filter.matches(.fixture(offers: [.fixture(euros: nil)]), from: nil))
    }

    /// A coach of several sports matches by any of theirs.
    @Test func theSportMatchesAnyOfTheCoachsSports() {
        let filter = CoachFilter(sport: .running)

        #expect(filter.isActive)
        #expect(filter.matches(.fixture(types: [.yoga, .running]), from: nil))
        #expect(!filter.matches(.fixture(types: [.tennis]), from: nil))
    }

    /// Without a position the distance cannot be judged, so the criterion is skipped rather than hiding every coach.
    @Test func theDistanceIsJudgedFromThePositionAndSkippedWithoutOne() {
        let filter = CoachFilter(maxDistanceMeters: 1_000)
        let coach = Coach.fixture(coordinate: Self.nearby)

        #expect(!filter.matches(coach, from: Self.origin))
        #expect(filter.matches(coach, from: nil))
        #expect(CoachFilter(maxDistanceMeters: 5_000).matches(coach, from: Self.origin))
    }

    /// The cap is on the cheapest session: one offer at or under it is enough, and a free one always passes.
    @Test func thePriceCapPassesACoachWithOneOfferAtOrUnderIt() {
        let filter = CoachFilter(maxPrice: Price(amount: 30, currencyCode: Self.euros))
        let cheapAndDear = Coach.fixture(offers: [.fixture(id: "a", euros: 60), .fixture(id: "b", euros: 30)])

        #expect(filter.matches(cheapAndDear, from: nil))
        #expect(!filter.matches(.fixture(offers: [.fixture(euros: 45)]), from: nil))
        #expect(filter.matches(.fixture(offers: [.fixture(euros: nil)]), from: nil), "a free offer passes any cap")
    }

    /// Nothing is converted, so a coach priced in another currency stays out while a cap is set.
    @Test func aCoachPricedInAnotherCurrencyStaysOutWhileACapIsSet() {
        let zloty = CoachOffer(id: "z", name: "Lesson", minutes: 60, price: Price(amount: 20, currencyCode: "PLN"))
        let coach = Coach.fixture(offers: [zloty])

        #expect(!CoachFilter(maxPrice: Price(amount: 30, currencyCode: Self.euros)).matches(coach, from: nil))
        #expect(CoachFilter().matches(coach, from: nil))
    }

    /// A floor leaves out a lower average and a coach nobody reviewed yet.
    @Test func theRatingFloorLeavesOutLowerAveragesAndUnreviewedCoaches() {
        let filter = CoachFilter(minRating: 4.5)

        #expect(filter.matches(.fixture(rating: CoachRating(distribution: [0, 0, 0, 1, 9])), from: nil))
        #expect(!filter.matches(.fixture(rating: CoachRating(distribution: [0, 0, 2, 2, 1])), from: nil))
        #expect(!filter.matches(.fixture(), from: nil), "a new coach has no average to pass a floor with")
    }

    @Test func aCoachWithHoursOnAnyChosenDayMatches() {
        var filter = CoachFilter()
        filter.toggle(day: 6)
        filter.toggle(day: 7)

        #expect(filter.isActive && filter.days == [6, 7])
        #expect(filter.matches(.fixture(availableDays: [1, 6]), from: nil))
        #expect(!filter.matches(.fixture(availableDays: [1, 2, 3]), from: nil))

        filter.toggle(day: 6)
        filter.toggle(day: 7)
        #expect(!filter.isActive && filter.matches(.fixture(availableDays: []), from: nil), "no day chosen is any day")
    }

    @Test func clearReturnsToTheDefault() {
        var filter = CoachFilter(sport: .padel, maxDistanceMeters: 2_000, minRating: 4, days: [1])

        filter.clear()

        #expect(filter == CoachFilter())
    }

    /// A cap set before the user changed their currency could neither be shown on the slider nor moved.
    @Test func aCapInAnotherCurrencyThanTheUsersIsDropped() {
        let filter = CoachFilter(sport: .tennis, maxPrice: Price(amount: 30, currencyCode: Self.euros))

        #expect(filter.judged(in: Self.euros) == filter)
        #expect(filter.judged(in: "PLN") == CoachFilter(sport: .tennis))
        #expect(CoachFilter().judged(in: "PLN") == CoachFilter())
    }
}

/// Find's filter between launches: what `UserDefaultsCoachFilterStore` keeps and what comes back.
@MainActor
struct CoachFilterStoreTests {
    private let defaults = makeTestDefaults()
    private let logger = SpyLogger()

    private var store: UserDefaultsCoachFilterStore { UserDefaultsCoachFilterStore(defaults: defaults, logger: logger) }

    @Test func aStoredFilterComesBackWhole() {
        let filter = CoachFilter(sport: .tennis,
                                 maxDistanceMeters: 5_000,
                                 maxPrice: Price(amount: 45, currencyCode: "EUR"),
                                 minRating: 4.5,
                                 days: [2, 6])
        #expect(store.load() == nil, "nothing stored reads as none")

        store.save(filter)

        #expect(store.load() == filter)
        #expect(logger.hasLine(in: .cache, at: .info, mentioning: "Coach filter restored"))
    }

    @Test func clearForgetsTheFilter() {
        store.save(CoachFilter(minRating: 4))

        store.clear()

        #expect(store.load() == nil)
    }

    /// A filter kept by another build: what this one cannot offer is left out, the rest survives.
    @Test func whatThisBuildCannotOfferIsLeftOut() throws {
        let stored = #"{"sport":"quidditch","maxDistanceMeters":3000,"minRating":4.2,"days":[0,3,9]}"#
        defaults.set(Data(stored.utf8), forKey: AppConfig.Storage.Keys.coachFilter)

        let filter = try #require(store.load())

        #expect(filter == CoachFilter(maxDistanceMeters: 3_000, days: [3]))
    }

    @Test func aFilterWithEveryKeyMissingIsTheDefault() {
        defaults.set(Data("{}".utf8), forKey: AppConfig.Storage.Keys.coachFilter)

        #expect(store.load() == CoachFilter())
    }

    @Test func anUnreadableValueReadsAsNoneWithAWarning() {
        defaults.set(Data("not json".utf8), forKey: AppConfig.Storage.Keys.coachFilter)

        #expect(store.load() == nil)
        #expect(logger.hasLine(in: .cache, at: .warning, mentioning: "could not be read"))
    }

    @Test func equalSelectionsStoreTheSameBytes() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let one = try encoder.encode(PersistedCoachFilter(CoachFilter(days: [5, 1, 3])))
        let other = try encoder.encode(PersistedCoachFilter(CoachFilter(days: [3, 5, 1])))

        #expect(one == other)
        #expect(NoOpCoachFilterStore().load() == nil)
    }
}
