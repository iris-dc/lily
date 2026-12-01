import Foundation

/// Identifiers of the interests page, the card on Profile and its editor; a UI test that reads one mirrors the
/// literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The page an account sees once (its content container) and its two actions.
    static let interestsPage = "interests-page"
    static let interestsContinue = "interests-continue"
    static let interestsSkip = "interests-skip"
    /// One sport in the picker, on the page and in the editor alike.
    static func interest(_ wireName: String) -> String { "interest-\(wireName)" }
    /// The "Interests" card on Profile and its editor's bar.
    static let profileInterests = "profile-interests"
    static let profileInterestsSave = "profile-interests-save"
    static let profileInterestsCancel = "profile-interests-cancel"
}
