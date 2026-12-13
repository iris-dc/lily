import Foundation

/// Identifiers of "Recent sessions" on the Coaching pane; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The section of the sessions that are over, and what folds it.
    static let coachingRecent = "coaching-recent"
    static let coachingRecentMore = "coaching-recent-more"
    static let coachingRecentLess = "coaching-recent-less"

    /// One finished session there: the row that leads to its page.
    static func coachingRecentRow(_ id: String) -> String {
        "coaching-recent-row-\(id)"
    }
}
