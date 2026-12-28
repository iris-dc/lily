import Foundation

/// Identifiers of the profile screen and of the rows that open it; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The "Message" button on another person's profile.
    static let profileMessage = "profile-message"
    /// The menu in the bar of another person's profile, and its "Report photo".
    static let profileMore = "profile-more"
    static let profileReportPhoto = "profile-report-photo"
    /// The same menu's "Report person" and "Block".
    static let profileReport = "profile-report"
    static let profileBlock = "profile-block"
    /// The bio under a person's name.
    static let profileBio = "profile-bio"

    /// A game both joined, on a person's profile; a row, not a link.
    static func sharedEventRow(_ id: String) -> String {
        "shared-event-row-\(id)"
    }

    /// A row of an event's "Who's in" list; the caller's own row is not a link.
    static func participantRow(_ userID: String) -> String {
        "participant-row-\(userID)"
    }

    /// The host's Remove in the menu a "Who's in" row lifts.
    static let participantRemove = "participant-remove"

    /// The People card's one row on a detail screen; it opens the full list when the caller may see it.
    static let peopleRow = "people-row"
}
