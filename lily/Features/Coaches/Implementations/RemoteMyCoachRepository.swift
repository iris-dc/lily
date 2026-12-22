import Foundation

/// The caller's own coach from the Laurel backend.
final class RemoteMyCoachRepository: MyCoachRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// The backend answers `404 COACH_NOT_FOUND` for someone who is no coach: a state, not a failure.
    func coach() async throws -> Coach? {
        do {
            return try await client.send(APIRequest<Coach>.get(AppConfig.API.Paths.myCoach), failingWith: .coachesUnavailable)
        } catch AppError.coachNotFound {
            return nil
        }
    }

    func save(_ draft: CoachDraft) async throws -> Coach {
        guard let payload = SaveCoachPayload(draft: draft) else { throw AppError.coachUpdateFailed }
        return try await client.send(.put(AppConfig.API.Paths.myCoach, body: payload), failingWith: .coachUpdateFailed)
    }

    func schedule(from day: CalendarDay, days: Int) async throws -> CoachSchedule {
        try await client.send(.get(AppConfig.API.Paths.myCoachSchedule, query: day.rangeItems(days: days)),
                              failingWith: .scheduleUnavailable)
    }

    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async throws {
        let request = APIRequest<NoContent>.put(AppConfig.API.Paths.myCoachOverride(date: day.wireText),
                                                body: HoursOverridePayload(hours: hours))
        _ = try await client.send(request, failingWith: .availabilityUpdateFailed)
    }

    func resetHours(on day: CalendarDay) async throws {
        let request = APIRequest<NoContent>.delete(AppConfig.API.Paths.myCoachOverride(date: day.wireText))
        _ = try await client.send(request, failingWith: .availabilityUpdateFailed)
    }

    func saveInvitation(_ text: String?) async throws {
        let request = APIRequest<NoContent>.put(AppConfig.API.Paths.myCoachInvitation,
                                                body: CoachInvitationPayload(text: text))
        _ = try await client.send(request, failingWith: .coachUpdateFailed)
    }

    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        let call = APIRequest<PhotoUploadTicket>.post(AppConfig.API.Paths.myCoachPhotoUploads, body: request)
        return try await client.send(call, failingWith: .photo(.uploadFailed))
    }

    func addPhoto(_ payload: AddCoachPhotoPayload) async throws -> Coach {
        try await client.send(.post(AppConfig.API.Paths.myCoachPhotos, body: payload), failingWith: .photo(.uploadFailed))
    }

    func orderPhotos(_ ids: [String]) async throws -> Coach {
        try await client.send(.put(AppConfig.API.Paths.myCoachPhotos, body: CoachPhotoOrderPayload(photoIds: ids)),
                              failingWith: .photo(.updateFailed))
    }

    func removePhoto(id: String) async throws -> Coach {
        try await client.send(.delete(AppConfig.API.Paths.myCoachPhoto(id: id)), failingWith: .photo(.updateFailed))
    }
}
