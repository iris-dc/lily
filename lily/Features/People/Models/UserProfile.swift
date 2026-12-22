import Foundation

/// Decodes the backend's `UserProfile`: another person as the caller may see them, with what the two share (never a
/// group, game or tournament the caller is not in; the caller's own id answers their own). The history arrays default
/// to empty for a backend that does not send them yet.
nonisolated struct UserProfile: Hashable, Codable, Sendable {
    let userId: String
    let displayName: String
    /// What they wrote about themselves; absent until they did.
    let bio: String?
    /// Whether they are Premium now; a backend that does not say means no.
    let premium: Bool
    let sharedGroups: [GroupSummary]
    /// The games both joined, past or upcoming, the latest first.
    let sharedEvents: [EventSummary]
    /// The tournaments whose room both are in, the latest first; a deleted or cancelled one is never listed.
    let sharedTournaments: [TournamentSummary]
    /// Their photo; absent when they have none.
    let avatar: RemotePhoto?

    init(userId: String,
         displayName: String,
         bio: String? = nil,
         premium: Bool = false,
         sharedGroups: [GroupSummary],
         sharedEvents: [EventSummary] = [],
         sharedTournaments: [TournamentSummary] = [],
         avatar: RemotePhoto? = nil) {
        self.userId = userId
        self.displayName = displayName
        self.bio = bio
        self.premium = premium
        self.sharedGroups = sharedGroups
        self.sharedEvents = sharedEvents
        self.sharedTournaments = sharedTournaments
        self.avatar = avatar
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        userId = try container.decode(String.self, forKey: .userId)
        displayName = try container.decode(String.self, forKey: .displayName)
        bio = try container.decodeIfPresent(String.self, forKey: .bio)
        premium = try container.decodeIfPresent(Bool.self, forKey: .premium) ?? false
        sharedGroups = try container.decode([GroupSummary].self, forKey: .sharedGroups)
        sharedEvents = try container.decodeIfPresent([EventSummary].self, forKey: .sharedEvents) ?? []
        sharedTournaments = try container.decodeIfPresent([TournamentSummary].self, forKey: .sharedTournaments) ?? []
        avatar = try container.decodeIfPresent(RemotePhoto.self, forKey: .avatar)
    }
}
