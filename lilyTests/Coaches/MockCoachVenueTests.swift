import Foundation
import Testing
@testable import lily

/// The mock world mirrors the backend's rule of a coach's place: the area is required, the venue is not, a
/// meeting point is taken only together with a venue, and a spot without a venue is kept coarse. One coach of
/// the world, Jonas, has no venue.
@MainActor
struct MockCoachVenueTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }

    /// Jonas is found by his area, with a distance, and booked like anyone: the request takes his spot and no
    /// venue.
    @Test func theWorldsCoachWithoutAVenueIsFoundByHisAreaAndBooked() async throws {
        let jonas = try await mock.coach(id: MockCoachFixtures.jonasID)
        #expect(jonas.venue == nil && jonas.locationName == nil && jonas.meetingPoint == nil && jonas.listed)
        #expect(jonas.coordinate == Coordinate(latitude: 52.54, longitude: 13.41) && jonas.types == [.football])
        #expect(jonas.coordinate == jonas.coordinate.rounded(toDecimals: AppConfig.Coaches.areaDecimals), "as coarse as stored")
        let near = try await mock.coaches(near: jonas.coordinate, type: .football)
        #expect(near.map { $0.id } == [MockCoachFixtures.jonasID] && near.first?.distance(from: jonas.coordinate)?.value == 0)

        let offer = try #require(jonas.offers.first)
        let start = try #require(jonas.nextFreeAt)
        let asked = try await mock.request(world.request(of: jonas.id, offerID: offer.id, at: start))
        #expect(asked.status == .pending && asked.venue == nil && asked.locationName == nil)
        #expect(asked.coordinate == jonas.coordinate && asked.meetingPoint == nil)
        #expect(asked.placeLine(now: world.clock.now) == AppBranding.Coaches.Place.toBeAgreed)
        #expect(try await mock.bookings(as: .booker).count == 6, "the five the world is seeded with and this one")
    }

    /// The other coaches of the world keep their venues: every walk that reads a place still finds it.
    @Test func everyOtherCoachOfTheWorldHasAVenue() async throws {
        let coaches = try await mock.coaches(near: nil, type: nil)
        #expect(coaches.filter { $0.venue == nil }.map { $0.id } == [MockCoachFixtures.jonasID])
        let seeded = try await mock.bookings(as: .booker)
        #expect(seeded.allSatisfy { $0.venue != nil }, "no seeded session of the caller is with him")
    }

    /// The save takes a draft without a venue, keeps its spot coarse and drops a meeting point typed beside
    /// none; with a venue it takes both and the spot as it came; without a spot it is refused.
    @Test func aSaveNeedsTheAreaAndTakesTheVenueOrNone() async throws {
        var draft = CoachDraft.fixture()
        draft.venueName = ""
        draft.meetingPoint = "Clubhouse door"

        let free = try await mock.save(draft)
        #expect(free.venue == nil && free.meetingPoint == nil)
        #expect(free.coordinate == Coordinate(latitude: 52.52, longitude: 13.41), "the centre of an area, kept coarse")
        #expect(try await mock.coach(id: TestFixtures.user.id).locationName == nil)
        var later = CoachDraft(coach: free)
        later.venueName = "Tennisplätze Monbijoupark"
        #expect(later.issues == [.venueSpotNotSet], "the coarse spot is an area's, and no venue's")

        draft.venueName = "Tennisplätze Monbijoupark"
        let named = try await mock.save(draft)
        #expect(named.venueName == "Tennisplätze Monbijoupark" && named.meetingPoint == "Clubhouse door")
        #expect(named.coordinate == AppConfig.Location.mockCenter, "a venue's spot is its pin")

        draft.area.pickSpot(nil)
        await #expect(throws: AppError.coachUpdateFailed) { try await mock.save(draft) }
        #expect(try await mock.coach()?.venueName == "Tennisplätze Monbijoupark", "a refused save changes nothing")
    }
}
