import Foundation
import Testing
@testable import lily

/// A coach without a venue through the remote repositories: the save's body carries the spot and neither a venue
/// nor a meeting point, and a list keeps a coach who has none as it came.
@MainActor
struct RemoteCoachVenueTests {
    private let client = FakeAPIClient()

    @Test func aSaveWithoutAVenueSendsTheSpotAndNoPlaceName() async throws {
        client.responses = [Coach.fixture(venueName: nil)]
        var draft = CoachDraft.fixture()
        draft.venueName = "  "
        draft.meetingPoint = "Clubhouse door"

        let saved = try await RemoteMyCoachRepository(client: client).save(draft)

        let body = try #require(client.requests.first?.body as? SaveCoachPayload)
        let json = try ContractSamples.jsonObject(of: body)
        #expect(body.locationName == nil && body.meetingPoint == nil)
        #expect(json["locationName"] == nil && json["meetingPoint"] == nil && json.keys.count == 9)
        #expect(json["latitude"] as? Double == 52.52 && saved.venue == nil, "the area is sent as ever")
    }

    @Test func aSaveWithAVenueSendsItsNameAndItsMeetingPoint() async throws {
        client.responses = [Coach.fixture()]
        var draft = CoachDraft.fixture()
        draft.meetingPoint = " Clubhouse door "

        _ = try await RemoteMyCoachRepository(client: client).save(draft)

        let body = try #require(client.requests.first?.body as? SaveCoachPayload)
        #expect(body.locationName == "Tennisplätze Monbijoupark" && body.meetingPoint == "Clubhouse door")
    }

    @Test func theListKeepsACoachWithoutAVenue() async throws {
        let free = try ContractSamples.decode(Coach.self, from: ContractSamples.coachWithoutVenue)
        client.responses = [Page<Coach>(items: [free, .fixture()])]

        let listed = try await RemoteCoachRepository(client: client).coaches(near: nil, type: nil)

        #expect(listed.map { $0.venueName } == [nil, "Tennis Club Tiergarten"] && listed.first == free)
    }
}
