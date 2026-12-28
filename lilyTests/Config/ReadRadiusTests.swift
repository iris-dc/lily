import Testing
@testable import lily

/// A positioned listing reads as far around the caller as Laurel's `ranking.read-radius-km` goes. A distance
/// filter that reached further would promise more than a listing reads, so its far end is tied to that radius.
struct ReadRadiusTests {
    @Test func theEventsFilterEndsWhereAListingStopsReading() {
        #expect(AppConfig.Events.backendReadRadiusKilometers == 150, "Laurel's ranking.read-radius-km")
        #expect(AppConfig.Events.filterRadiusRangeKilometers.upperBound == AppConfig.Events.backendReadRadiusKilometers)
    }

    /// The coaches' slider ends at "any distance", so every stop below that end lies inside what a listing reads.
    @Test func theCoachesFilterStaysInsideWhatAListingReads() {
        let farEnd = AppConfig.Coaches.Filter.distanceRangeKilometers.upperBound
        #expect(farEnd <= AppConfig.Events.backendReadRadiusKilometers)
    }
}
