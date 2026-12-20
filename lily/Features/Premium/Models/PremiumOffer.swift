import Foundation

/// The Premium offer as the shell is asked for it: where the ask came from, for the log and for the page's first
/// words.
nonisolated enum PremiumOffer: String, Identifiable, Hashable, Sendable {
    /// Once, after an account registered on this device.
    case welcome
    /// The card on Profile.
    case profile
    /// Home's card after a milestone.
    case milestone
    /// Another member's mark.
    case memberMark
    /// Home's card after a subscription ran out.
    case lapsed

    var id: String { rawValue }
}

/// What Home says about Premium above its lists, one thing at a time.
nonisolated enum PremiumHomeCard: Hashable, Sendable {
    /// The caller's subscription ran out; `trial` when what ran out was the free trial.
    case lapsed(trial: Bool)
    /// The caller joined this many games.
    case milestone(games: Int)
}

/// What Home's Premium cards remember about the caller, kept with the session's snapshots: a hint, lost with a
/// sign-out, after which the count starts again.
nonisolated struct PremiumMomentsRecord: Equatable, Codable, Sendable {
    /// The games the caller joined on this device.
    var joinedGames = 0
    /// Which games were counted, so one left and joined again is one; kept up to the last milestone.
    var countedGames: Set<String> = []
    /// The milestone a card is up for, until it is closed.
    var standingMilestone: Int?
    /// The milestones a card was shown for.
    var shownMilestones: [Int] = []
    /// When the last milestone card went up.
    var lastShown: Date?
    /// The ended subscription the caller closed the card of, by its expiry.
    var closedLapse: Date?
}
