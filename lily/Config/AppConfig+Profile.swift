import Foundation

nonisolated extension AppConfig {
    /// The caller's public name. Both values mirror Laurel's `profile.*` settings, so a name that passes here is stored
    /// as typed and the card's nudge shows exactly while the backend's default stands.
    enum DisplayName {
        /// `max-display-name-length`, counted in code points like `DynamoProfileService.normalize`.
        static let length = 1...32
        /// `default-display-name`: the name every profile starts with until the user picks one.
        static let backendDefault = "Player"
    }

    /// What the user writes about themselves, shown on their profile to other players.
    enum About {
        /// Laurel's `profile.max-bio-length`, counted in code points like `DynamoProfileService.normalizeBio`.
        static let maxLength = 300
    }

    /// The caller's own Activity screen.
    enum Activity {
        /// How many rows a section shows at first, and how many each "Show more" reveals.
        static let visibleBatch = 5
        /// How long after its start a game with no finish is taken to be over. Neither side keeps a rule for that
        /// (a finish is optional, and the history lists a game from its start), so the row waits a day to say so.
        static let gameWithoutFinishLasts: TimeInterval = .day
    }

    /// The delete-account flow (the deletion contract).
    enum AccountDeletion {
        /// The wait before the locked sheet's first re-read of `GET /api/me`, which a 401 or `USER_NOT_FOUND`
        /// settles as the deletion landed; each later wait is twice the one before, up to `maxPollInterval`.
        static let pollInterval: Duration = .seconds(2)
        /// A job that runs long is asked about twice a minute, not thirty times.
        static let maxPollInterval: Duration = .seconds(30)

        /// The wait before the read that follows `polls` reads: 2, 4, 8, 16, then 30 seconds for good.
        static func pollWait(after polls: Int) -> Duration {
            var wait = pollInterval
            for _ in 0..<max(polls, 0) where wait < maxPollInterval { wait *= 2 }
            return min(wait, maxPollInterval)
        }
        /// How often the delete request is sent in all while its answer stays unknown (a lost connection, a 5xx),
        /// `pollInterval` apart, before the flow backs out with the popup.
        static let requestAttempts = 3
    }
}

nonisolated extension AppConfig.API {
    /// The code of the 401 the backend writes itself, where a handler and not the security chain refused the
    /// caller. It has no copy of its own (`BackendErrorCode`): the status decides what the user reads.
    static let unauthenticatedCode = "UNAUTHENTICATED"
}

nonisolated extension AppConfig.API.Paths {
    /// `PUT` makes an uploaded photo the caller's, `DELETE` removes it.
    static let profileAvatar = "\(profile)/avatar"
    /// `POST` asks for a presigned upload ticket for a profile photo.
    static let profileAvatarUploads = "\(profileAvatar)/uploads"
}

nonisolated extension AppConfig.LaunchArguments {
    /// Makes the mock repositories serve deleted-flagged fixtures (a chat message whose sender is deleted, a past
    /// game hosted by a deleted user, a tournament entry of one, and the two inbox notices another account's deletion
    /// writes), so tombstone rendering, the deleted-user glyph and the deletion notices are walkable without a backend.
    static let mockDeletedUser = "-mock-deleted-user"
}
