import Foundation

/// Coaches from the Laurel backend: the anonymous reads. Failures arrive as `AppError`, ready for the popup.
final class RemoteCoachRepository: CoachRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// The list comes as `{items: [Coach]}` without a cursor; the position goes out coarse, both parts or neither.
    func coaches(near position: Coordinate?, type: EventType?) async throws -> [Coach] {
        var query = position?.queryItems ?? []
        if let type { query.append(URLQueryItem(name: AppConfig.API.Query.type, value: type.wireName)) }
        let request = APIRequest<Page<Coach>>.get(AppConfig.API.Paths.coaches, query: query)
        return try await client.send(request, failingWith: .coachesUnavailable).items
    }

    func coach(id: String) async throws -> Coach {
        try await client.send(.get(AppConfig.API.Paths.coach(id: id)), failingWith: .coachesUnavailable)
    }

    func slots(coachID: String, offerID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots {
        let query = [URLQueryItem(name: AppConfig.API.Query.offerID, value: offerID)] + day.rangeItems(days: days)
        return try await client.send(.get(AppConfig.API.Paths.coachSlots(id: coachID), query: query),
                                     failingWith: .coachesUnavailable)
    }

    func reviews(coachID: String, cursor: String?) async throws -> Page<CoachReview> {
        let query = cursor.map { [URLQueryItem(name: AppConfig.API.Query.cursor, value: $0)] } ?? []
        return try await client.send(.get(AppConfig.API.Paths.coachReviews(id: coachID), query: query),
                                     failingWith: .coachesUnavailable)
    }
}
