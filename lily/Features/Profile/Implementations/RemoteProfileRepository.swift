import Foundation

final class RemoteProfileRepository: ProfileRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    func profile() async throws -> Profile {
        try await client.send(APIRequest<Profile>.get(AppConfig.API.Paths.profile), failingWith: .profileUnavailable)
    }

    func updateDisplayName(_ name: String) async throws -> Profile {
        let request = APIRequest<Profile>.put(AppConfig.API.Paths.profile, body: ProfileUpdateRequest(displayName: name))
        return try await client.send(request, failingWith: .profileUpdateFailed)
    }

    func updateBio(_ bio: String) async throws -> Profile {
        let request = APIRequest<Profile>.put(AppConfig.API.Paths.profile, body: ProfileUpdateRequest(bio: bio))
        return try await client.send(request, failingWith: .aboutUpdateFailed)
    }

    func updateInterests(_ interests: [EventType]) async throws -> Profile {
        let request = APIRequest<Profile>.put(AppConfig.API.Paths.profile, body: ProfileUpdateRequest(interests: interests))
        return try await client.send(request, failingWith: .interestsUpdateFailed)
    }

    func requestAvatarUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        let call = APIRequest<PhotoUploadTicket>.post(AppConfig.API.Paths.profileAvatarUploads, body: request)
        return try await client.send(call, failingWith: .photo(.uploadFailed))
    }

    func setAvatar(uploadID: String) async throws -> Profile {
        let request = APIRequest<Profile>.put(AppConfig.API.Paths.profileAvatar, body: PhotoUploadRef(uploadId: uploadID))
        return try await client.send(request, failingWith: .photo(.uploadFailed))
    }

    func removeAvatar() async throws -> Profile {
        try await client.send(APIRequest<Profile>.delete(AppConfig.API.Paths.profileAvatar), failingWith: .photo(.updateFailed))
    }
}
