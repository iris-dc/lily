import Foundation

/// The backend's `Profile`.
nonisolated struct Profile: Codable, Hashable, Sendable {
    let userId: String
    let displayName: String
    let createdAt: Date
    /// What the user wrote about themselves; absent until they did.
    let bio: String?
    /// The sports the user said they are into; absent until they answered, empty when the answer was none, which is
    /// how an account that was asked is told from one that never was.
    let interests: [EventType]?
    /// The user's photo; absent until they set one.
    let avatar: RemotePhoto?

    init(userId: String,
         displayName: String,
         createdAt: Date,
         bio: String? = nil,
         interests: [EventType]? = nil,
         avatar: RemotePhoto? = nil) {
        self.userId = userId
        self.displayName = displayName
        self.createdAt = createdAt
        self.bio = bio
        self.interests = interests
        self.avatar = avatar
    }

    /// The same profile under another photo, or none.
    func withAvatar(_ avatar: RemotePhoto?) -> Profile {
        Profile(userId: userId, displayName: displayName, createdAt: createdAt, bio: bio, interests: interests, avatar: avatar)
    }
}

/// Body of `PUT /api/profile`: the name, the bio or the interests, each written on its own; the absent fields are left
/// out of the JSON, never sent as `null`, so the backend changes one thing.
nonisolated struct ProfileUpdateRequest: Codable, Hashable, Sendable {
    let displayName: String?
    let bio: String?
    let interests: [EventType]?

    init(displayName: String) {
        self.displayName = displayName
        bio = nil
        interests = nil
    }

    /// A blank clears the bio.
    init(bio: String) {
        displayName = nil
        self.bio = bio
        interests = nil
    }

    /// Replaces the interests as a whole; an empty list is the answer "none".
    init(interests: [EventType]) {
        displayName = nil
        bio = nil
        self.interests = interests
    }
}
