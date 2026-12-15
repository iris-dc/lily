import Foundation

/// Identifiers of the corner profile button and its sheet, the display name and "About you" cards and their editors,
/// and the Settings screen; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The corner profile button on every tab root, and the profile sheet it presents (on the sheet's root container).
    static let profileCorner = "profile-corner"
    static let profileSheet = "profile-sheet"
    /// The "Display name" card on Profile.
    static let profileName = "profile-name"
    static let profileNameField = "profile-name-field"
    static let profileNameSave = "profile-name-save"
    /// The "About you" card on Profile.
    static let profileAbout = "profile-about"
    static let profileAboutField = "profile-about-field"
    static let profileAboutSave = "profile-about-save"
    /// The "Activity" link row on the profile root; its screen reuses the shared-history row identifiers.
    static let profileActivity = "profile-activity"
    /// The "Show more" / "Show less" actions under the Activity screen's folded sections.
    static let activityMoreGames = "activity-more-games"
    static let activityMoreTournaments = "activity-more-tournaments"
    static let activityLessGames = "activity-less-games"
    static let activityLessTournaments = "activity-less-tournaments"
    static let activityMoreSessions = "activity-more-sessions"
    static let activityLessSessions = "activity-less-sessions"
    /// The Activity screen's section of finished coach sessions, and a session's row in it by the booking's id.
    static let activitySessions = "activity-sessions"
    static func activitySessionRow(_ id: String) -> String { "activity-session-row-\(id)" }
    /// The Settings link row on the profile root, and the Settings screen's own rows.
    static let profileSettings = "profile-settings"
    static let settingsSignOut = "settings-sign-out"
    /// The Notifications link row on Settings, its screen's two permission actions, and the per-kind switches.
    static let settingsNotifications = "settings-notifications"
    static let notificationsEnable = "notifications-enable"
    static let notificationsOpenSettings = "notifications-open-settings"
    static func notificationToggle(_ kind: NotificationKind) -> String {
        "notifications-toggle-\(kind.wireName)"
    }
    static let settingsPrivacy = "settings-privacy"
    static let settingsTerms = "settings-terms"
    /// The pushed privacy policy screen (its content container; the sections are plain text).
    static let settingsPrivacyPolicy = "settings-privacy-policy"
    /// The pushed terms-of-use screen (its content container; the sections are plain text).
    static let settingsTermsOfUse = "settings-terms-of-use"
    /// The delete-account flow: the Settings row and the page's two actions.
    static let settingsDeleteAccount = "settings-delete-account"
    static let deleteAccountConfirm = "delete-account-confirm"
    static let deleteAccountAcknowledge = "delete-account-acknowledge"
}
