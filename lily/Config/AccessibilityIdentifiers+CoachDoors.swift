import Foundation

/// Identifiers of the ways into coaching and of the pages the become-a-coach flow opens and ends with; a UI test
/// that reads one mirrors the literal by hand. The door itself keeps `coachBecome`, on the card's start button
/// while the card stands and on the quiet row once it was put away.
nonisolated extension AccessibilityIdentifiers {
    /// The card that stands first on Find, and its "Not now".
    static let coachDoorCard = "coach-become-card"
    static let coachDoorNotNow = "coach-become-not-now"
    /// The profile's row: "Coach on iskra" for someone who is no coach, "My coaching" for a coach.
    static let profileCoaching = "profile-coaching"
    /// The flow's first page, and the last look's card, hours and ways back.
    static let coachWizardIntro = "coach-wizard-intro"
    static let coachPreviewCard = "coach-preview-card"
    static let coachPreviewHours = "coach-preview-hours"
    static let coachPreviewEditProfile = "coach-preview-edit-profile"
    static let coachPreviewEditOffers = "coach-preview-edit-offers"
    static let coachPreviewEditHours = "coach-preview-edit-hours"
    /// The page that stands once the coach is stored: the page, its rows and its button.
    static let coachWizardDone = "coach-wizard-done"
    static let coachDoneBlockDays = "coach-done-block-days"
    static let coachDoneNotifications = "coach-done-notifications"
    static let coachDoneOpen = "coach-done-open"
}
