import Foundation
@testable import lily

/// Scriptable `ProfileRepository`: every read answers `profileResult`, every update is recorded and answers
/// `updateResult`, or the text as the backend would store it; `holdsRequests` parks a call until `releaseRequests()`.
@MainActor
final class FakeProfileRepository: ProfileRepository, HoldsRequests {
    var profileResult: Result<Profile, any Error> = .success(.fixture())
    /// The update's answer when set; otherwise the request's text comes back as the stored one.
    var updateResult: Result<Profile, any Error>?
    let hold = RequestHold()
    private(set) var profileCallCount = 0
    private(set) var updatedNames: [String] = []
    private(set) var updatedBios: [String] = []
    private(set) var updatedInterests: [[EventType]] = []
    /// The photo routes: the tickets asked, the uploads made the caller's photo, and the removals.
    var ticketResult: Result<PhotoUploadTicket, any Error> = .success(.fixture())
    private(set) var ticketRequests: [PhotoUploadRequest] = []
    private(set) var avatarUploadIDs: [String] = []
    private(set) var avatarRemovals = 0
    /// What the next removals are refused with, one each.
    var removalRefusals: [AppError] = []

    func profile() async throws -> Profile {
        profileCallCount += 1
        try await hold.waitOrThrow()
        return try profileResult.get()
    }

    func updateDisplayName(_ name: String) async throws -> Profile {
        updatedNames.append(name)
        try await hold.waitOrThrow()
        if let updateResult { return try updateResult.get() }
        return .fixture(displayName: name)
    }

    /// Without a scripted answer the bio comes back stripped, nothing for a blank, as Laurel stores it.
    func updateBio(_ bio: String) async throws -> Profile {
        updatedBios.append(bio)
        try await hold.waitOrThrow()
        if let updateResult { return try updateResult.get() }
        return .fixture(bio: bio.nonBlankTrimmed)
    }

    /// Without a scripted answer the interests come back as sent.
    func updateInterests(_ interests: [EventType]) async throws -> Profile {
        updatedInterests.append(interests)
        try await hold.waitOrThrow()
        if let updateResult { return try updateResult.get() }
        return .fixture(interests: interests)
    }

    func requestAvatarUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        ticketRequests.append(request)
        return try ticketResult.get()
    }

    /// Without a scripted answer the upload comes back as the photo, at the address the backend would give it.
    func setAvatar(uploadID: String) async throws -> Profile {
        avatarUploadIDs.append(uploadID)
        try await hold.waitOrThrow()
        if let updateResult { return try updateResult.get() }
        return .fixture(avatar: .fixture(uploadID))
    }

    /// A scripted refusal answers the first removals in order; then the scripted answer, or the profile bare.
    func removeAvatar() async throws -> Profile {
        avatarRemovals += 1
        try await hold.waitOrThrow()
        if !removalRefusals.isEmpty { throw removalRefusals.removeFirst() }
        if let updateResult { return try updateResult.get() }
        return .fixture()
    }
}

extension Profile {
    /// The caller's profile as the backend creates it: the default name, no bio and no answer about interests,
    /// unless given.
    static func fixture(userId: String = TestFixtures.user.id,
                        displayName: String = AppConfig.DisplayName.backendDefault,
                        createdAt: Date = Date(timeIntervalSince1970: 1_757_584_800),
                        bio: String? = nil,
                        interests: [EventType]? = nil,
                        avatar: RemotePhoto? = nil) -> Profile {
        Profile(userId: userId, displayName: displayName, createdAt: createdAt, bio: bio, interests: interests, avatar: avatar)
    }
}

extension InterestsPrompt {
    /// The prompt over a profile store of its own; `profiles` answers what the account said about its interests. It is
    /// built while nobody is signed in, as at a launch on the landing, so `identity`'s user reads as one who registers
    /// or signs in afterwards: a test tells it so with `sessionDidSignIn(overShell:isNewAccount:)` once its holds are
    /// set.
    @MainActor
    static func make(profiles: FakeProfileRepository,
                     identity: FakeIdentityProvider,
                     logger: any Logging) -> InterestsPrompt {
        let user = identity.currentUserID
        identity.currentUserID = nil
        defer { identity.currentUserID = user }
        let snapshots = InMemoryListSnapshotStore()
        let store = ProfileStore(repository: profiles, identity: identity, snapshots: snapshots, logger: logger)
        return InterestsPrompt(profile: store, identity: identity, snapshots: snapshots, logger: logger)
    }
}
