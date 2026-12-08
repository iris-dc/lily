import Foundation

/// How a save of the caller's coach ended, for the screens that lead on from it.
nonisolated enum CoachSaveOutcome: Equatable, Sendable {
    /// The backend holds the coach as it answered.
    case stored(Coach)
    /// The backend wants the account to have a display name of its own first (`DISPLAY_NAME_REQUIRED`); reported.
    case nameRequired
    /// A create for a caller who turned out to be a coach already: nothing was sent, and this is the coach they
    /// have.
    case existing(Coach)
    /// Nothing was stored, and whoever found out reported why.
    case notStored

    var coach: Coach? {
        if case .stored(let coach) = self { coach } else { nil }
    }
}
