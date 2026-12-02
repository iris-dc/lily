import Foundation

nonisolated extension AppConfig {
    /// The sports a user says they are into: asked once of an account that registers, changed on Profile. The
    /// backend puts events, groups and tournaments of those types first, beside what the user views and joins.
    enum Interests {
        /// The types offered: every known one but Other, which says nothing about what to put first.
        static let offered: [EventType] = EventType.known.filter { $0 != .other }
        /// How long the landing stays up after a registration on it while the profile is read; past it the shell
        /// shows and the account is asked on its next launch instead.
        static let entryCheckDeadline: Duration = .seconds(3)
        /// The snapshot that says an account registered on this device has not been shown the page yet.
        static let pendingSnapshot = "interests-pending"
    }
}

nonisolated extension AppConfig.LaunchArguments {
    /// With the mock events, a new account's profile has never answered what it is into, as on the backend, so the
    /// interests page can be walked; without it the mock profile starts with the answer "none" and nothing is asked.
    static let mockInterests = "-mock-interests"
}
