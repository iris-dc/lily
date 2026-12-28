import Foundation

#if DEBUG
/// Mirrors Laurel's profile rules in memory, so previews, UI tests and `-mock-events` runs see what a new account sees:
/// a profile created with the default name on the first read, a rename trimmed and cut to the cap, a blank name falling
/// back to the default, a bio trimmed and cut to its cap and cleared by a blank, interests stored each once in the
/// backend's order. The reserved names and the link rule are not mirrored. A new account has never answered what
/// it is into, as on the backend, when `asksInterests` is set (`-mock-interests`); otherwise it starts with the
/// answer "none", so a UI test or demo that registers is not stopped by the interests page. `startingName` is the
/// name a new account starts under in place of the default: the mock caller who is a coach already (`-mock-coach`)
/// has one, as every coach on the backend does. A profile photo lives in the mock world's bucket
/// (`MockPhotoStore`): a write names an upload the mock uploader put there, and the photo it replaces goes.
final class MockProfileRepository: ProfileRepository {
    private var profiles: [String: Profile] = [:]
    private let identity: any IdentityProvider
    private let logger: any Logging
    private let asksInterests: Bool
    private let startingName: String
    private let photos: MockPhotoStore
    private let now: () -> Date

    init(identity: any IdentityProvider,
         logger: any Logging,
         asksInterests: Bool = false,
         startingName: String = AppConfig.DisplayName.backendDefault,
         photos: MockPhotoStore = MockPhotoStore(),
         now: @escaping () -> Date = { .now }) {
        self.identity = identity
        self.logger = logger
        self.asksInterests = asksInterests
        self.startingName = startingName
        self.photos = photos
        self.now = now
    }

    func profile() async throws -> Profile {
        let userID = try caller()
        if let profile = profiles[userID] { return profile }
        let created = Profile(userId: userID,
                              displayName: startingName,
                              createdAt: now(),
                              interests: asksInterests ? nil : [])
        profiles[userID] = created
        logger.debug(.auth, "Mock profile created for user \(userID)")
        return created
    }

    func updateDisplayName(_ name: String) async throws -> Profile {
        let current = try await profile()
        return store(Profile(userId: current.userId,
                             displayName: Self.normalized(name),
                             createdAt: current.createdAt,
                             bio: current.bio,
                             interests: current.interests,
                             avatar: current.avatar))
    }

    func updateBio(_ bio: String) async throws -> Profile {
        let current = try await profile()
        return store(Profile(userId: current.userId,
                             displayName: current.displayName,
                             createdAt: current.createdAt,
                             bio: Self.normalizedBio(bio),
                             interests: current.interests,
                             avatar: current.avatar))
    }

    func updateInterests(_ interests: [EventType]) async throws -> Profile {
        let current = try await profile()
        return store(Profile(userId: current.userId,
                             displayName: current.displayName,
                             createdAt: current.createdAt,
                             bio: current.bio,
                             interests: Self.normalizedInterests(interests),
                             avatar: current.avatar))
    }

    func requestAvatarUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        _ = try caller()
        guard request.sizeBytes <= AppConfig.Media.avatarMaxBytes,
              request.thumbnailSizeBytes <= AppConfig.Media.avatarThumbnailMaxBytes else { throw AppError.photo(.tooLarge) }
        return photos.ticket(now: now())
    }

    func setAvatar(uploadID: String) async throws -> Profile {
        let current = try await profile()
        if let held = current.avatar, photos.isUpload(uploadID, servedAs: held) { return current }
        let photo = try photos.publish(uploadID)
        if let replaced = current.avatar { photos.remove(replaced) }
        photos.setAvatar(photo, of: current.userId)
        return store(current.withAvatar(photo))
    }

    func removeAvatar() async throws -> Profile {
        let current = try await profile()
        guard let held = current.avatar else { return current }
        photos.remove(held)
        photos.setAvatar(nil, of: current.userId)
        return store(current.withAvatar(nil))
    }

    private func store(_ updated: Profile) -> Profile {
        profiles[updated.userId] = updated
        logger.debug(.auth, "Mock profile updated for user \(updated.userId)")
        return updated
    }

    private func caller() throws -> String {
        guard let userID = identity.currentUserID else { throw AppError.sessionExpired }
        return userID
    }

    /// Laurel's `normalize`: trimmed, the default for a blank, the first `length.upperBound` code points. The API refuses
    /// a blank name with 400 before the service's default applies, so the fallback here mirrors the service rule only.
    private static func normalized(_ name: String) -> String {
        guard let trimmed = name.nonBlankTrimmed else { return AppConfig.DisplayName.backendDefault }
        return trimmed.prefix(codePoints: AppConfig.DisplayName.length.upperBound)
    }

    /// Laurel's `interestsValue`: each chosen type once, in the enum's order, which `EventType.known` repeats. Laurel
    /// refuses a type its enum does not have; the app never offers one, so here it is left out.
    private static func normalizedInterests(_ interests: [EventType]) -> [EventType] {
        EventType.known.filter(Set(interests).contains)
    }

    /// Laurel's `normalizeBio`: stripped, nothing for a blank, the first `maxLength` code points.
    private static func normalizedBio(_ bio: String) -> String? {
        bio.nonBlankTrimmed?.prefix(codePoints: AppConfig.About.maxLength)
    }
}
#endif
