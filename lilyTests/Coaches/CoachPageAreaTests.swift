import Foundation
import Testing
@testable import lily

/// Roughly where a coach without a venue works, on their page: the town the reader's device names the coach's
/// spot with, asked once per page, kept with the cached coach, and quiet when it cannot be had.
@MainActor
struct CoachPageAreaTests {
    private let geocoder = FakeGeocodingService()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let cache: InMemoryCoachCache
    private let free = Coach.fixture(id: "coach-free", venueName: nil, coordinate: Coordinate(latitude: 54.35, longitude: 18.65))

    init() {
        errorCenter = ErrorCenter(logger: logger)
        cache = InMemoryCoachCache(logger: logger)
    }

    private func makeArea() -> CoachPageArea {
        CoachPageArea(geocoder: geocoder, cache: cache, logger: logger)
    }

    private func makePage(_ coach: Coach) -> CoachPageViewModel {
        CoachPageViewModel(destination: CoachDestination(coach: coach),
                           repository: FakeCoachRepository(),
                           bookings: SpyBookingsStore(),
                           identity: FakeIdentityProvider(currentUserID: TestFixtures.user.id),
                           conversations: FakeConversationStarter(),
                           changes: ChangeTracker(),
                           errorCenter: errorCenter,
                           recorder: SpyInteractionRecorder(),
                           logger: logger,
                           cache: cache,
                           geocoder: geocoder)
    }

    /// One request per page, and none for the next page of the same coach: the name is kept with the coach the
    /// session's cache holds.
    @Test func theAreaIsNamedOncePerPageAndKeptWithTheCachedCoach() async {
        geocoder.localityResult = " Wrzeszcz "
        cache.store(free)
        let area = makeArea()
        #expect(area.name(for: free) == nil)

        await area.load(for: free)
        await area.load(for: free)
        #expect(area.name(for: free) == "Wrzeszcz" && geocoder.localityCoordinates == [free.coordinate])
        #expect(logger.count(in: .location, at: .debug, mentioning: "coach-free", "was named") == 1)

        let next = makeArea()
        #expect(next.name(for: free) == "Wrzeszcz", "the next page opens with the name")
        await next.load(for: free)
        #expect(geocoder.localityCoordinates.count == 1, "and asks nothing")
    }

    /// A venue has a name of its own: nothing is asked and nothing is said about its surroundings.
    @Test func aCoachWithAVenueIsNeverAskedAbout() async {
        geocoder.localityResult = "Berlin"
        let area = makeArea()
        let venue = Coach.fixture()

        await area.load(for: venue)

        #expect(venue.areaSpot == nil && area.name(for: venue) == nil && geocoder.localityCoordinates.isEmpty)
    }

    /// A geocoder that cannot be asked is quiet: one warning with the coach's id, no popup, and no second try
    /// from the same page. A spot the device has no name for is no failure, and is not asked about twice either.
    @Test func aFailureIsQuietLoggedOnceAndNotTriedAgain() async {
        geocoder.localityError = AppError.network
        let area = makeArea()
        await area.load(for: free)
        geocoder.localityError = nil
        geocoder.localityResult = "Wrzeszcz"
        await area.load(for: free)

        #expect(area.name(for: free) == nil && geocoder.localityCoordinates.count == 1, "one request per page")
        #expect(logger.count(in: .location, at: .warning, mentioning: "coach-free", "could not be named") == 1)
        #expect(errorCenter.current == nil)

        geocoder.localityResult = nil
        let unnamed = makeArea()
        await unnamed.load(for: free)
        await unnamed.load(for: free)
        #expect(unnamed.name(for: free) == nil && geocoder.localityCoordinates.count == 2)
        #expect(logger.count(in: .location, at: .debug, mentioning: "coach-free", "has no name") == 1)
    }

    /// A coach who moved their area is another spot: the page asks about it, and the old name is not said of it.
    @Test func aCoachWhoMovedIsAskedAboutAgain() async {
        geocoder.localityResult = "Wrzeszcz"
        cache.store(free)
        let area = makeArea()
        await area.load(for: free)

        let moved = Coach.fixture(id: "coach-free", venueName: nil)
        cache.store(moved)
        #expect(area.name(for: moved) == nil && cache.areaName(of: moved) == nil)
        geocoder.localityResult = "Berlin"
        await area.load(for: moved)
        #expect(area.name(for: moved) == "Berlin" && geocoder.localityCoordinates == [free.coordinate, moved.coordinate])
    }

    /// The cache keeps a name only with a coach it holds and for the spot the coach has: it goes when the coach
    /// does, and with the session.
    @Test func theCacheKeepsANameWithItsCoachAndForItsSpot() {
        let small = InMemoryCoachCache(logger: logger, limit: 1)
        small.store(areaName: "Wrzeszcz", of: free)
        #expect(small.areaName(of: free) == nil, "a coach the cache does not hold keeps no name")

        small.store(free)
        small.store(areaName: "Wrzeszcz", of: free)
        #expect(small.areaName(of: free) == "Wrzeszcz")
        #expect(small.areaName(of: Coach.fixture(id: "coach-free", venueName: nil)) == nil, "another spot, no name yet")

        small.store(Coach.fixture(id: "other"))
        small.store(free)
        #expect(small.areaName(of: free) == nil, "the name left with the coach")

        small.store(areaName: "Wrzeszcz", of: free)
        small.remove(id: free.id)
        small.store(free)
        #expect(small.areaName(of: free) == nil)
        small.store(areaName: "Wrzeszcz", of: free)
        small.sessionDidEnd()
        small.store(free)
        #expect(small.areaName(of: free) == nil && NoOpCoachCache().areaName(of: free) == nil)
    }

    /// The page's own words: "Around Wrzeszcz" once the area has a name, nothing before, and never for a venue.
    @Test func thePageSaysRoughlyWhereOnceTheAreaIsNamed() async {
        geocoder.localityResult = "Wrzeszcz"
        let page = makePage(free)
        #expect(page.areaSpot == free.coordinate && page.areaLine == nil)

        await page.nameArea()
        await page.nameArea()
        #expect(page.areaLine == AppBranding.Coaches.Place.around("Wrzeszcz") && page.areaLine == "Around Wrzeszcz")
        #expect(geocoder.localityCoordinates.count == 1)

        let withVenue = makePage(.fixture())
        await withVenue.nameArea()
        #expect(withVenue.areaSpot == nil && withVenue.areaLine == nil && geocoder.localityCoordinates.count == 1)
    }

    /// The mock world's spots all lie in its demo city, at either grain.
    @Test func theMockNamesEverySpotAfterTheDemoCity() async {
        let mock = MockGeocodingService()
        #expect(await mock.localityName(for: free.coordinate) == "Berlin")
        #expect(await mock.placeName(for: free.coordinate) == "Berlin")
    }
}
