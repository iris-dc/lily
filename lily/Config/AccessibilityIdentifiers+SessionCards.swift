import Foundation

/// Identifiers of the two sections of My sessions that fold to their headings; a UI test that reads one mirrors
/// the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The heading that opens and folds the section, and the two buttons under its rows once it is open.
    static let sessionsCalledOffFold = "sessions-called-off-fold"
    static let sessionsCalledOffMore = "sessions-called-off-more"
    static let sessionsCalledOffLess = "sessions-called-off-less"
    static let sessionsPastFold = "sessions-past-fold"
    static let sessionsPastMore = "sessions-past-more"
    static let sessionsPastLess = "sessions-past-less"
}
