import Foundation

/// The caller's profile on the backend: the name other players see, the bio under it and the sports they are into.
/// Identity stays with Cognito; the backend creates the profile with its default name on first contact, so a read
/// never finds nothing.
protocol ProfileRepository {
    /// `GET /api/profile`.
    func profile() async throws -> Profile
    /// `PUT /api/profile`; the answer carries the name as the backend stored it (trimmed, cut to its cap).
    func updateDisplayName(_ name: String) async throws -> Profile
    /// `PUT /api/profile` with the bio alone; a blank clears it. The answer carries it as stored (stripped, cut to its cap).
    func updateBio(_ bio: String) async throws -> Profile
    /// `PUT /api/profile` with the interests alone, replacing the stored ones; an empty list is the answer "none". The
    /// answer carries them as stored (each once, in the backend's order).
    func updateInterests(_ interests: [EventType]) async throws -> Profile
    /// `POST /api/profile/avatar/uploads`: where to PUT a profile photo and its small copy.
    func requestAvatarUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket
    /// `PUT /api/profile/avatar`: the uploaded photo becomes the caller's; the answer carries it. A repeat with the
    /// same upload answers the profile as stored.
    func setAvatar(uploadID: String) async throws -> Profile
    /// `DELETE /api/profile/avatar`; the answer carries no photo, and so does a repeat.
    func removeAvatar() async throws -> Profile
}
