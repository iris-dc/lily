import Foundation

/// Identifiers of the Premium offer, its welcome, the cards on Profile and Home and the member's mark; a UI test
/// that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The offer's page, on its root container.
    static let premiumOffer = "premium-offer"
    static let premiumClose = "premium-close"
    /// The list of what Premium adds, and its button to the plans.
    static let premiumAdvantages = "premium-advantages"
    static let premiumContinue = "premium-continue"
    static let premiumPlanPicker = "premium-plan-picker"
    static let premiumPrice = "premium-price"
    static let premiumBuy = "premium-buy"
    static let premiumRestore = "premium-restore"
    static let premiumTerms = "premium-terms"
    static let premiumPrivacy = "premium-privacy"
    /// The welcome after a purchase.
    static let premiumWelcome = "premium-welcome"
    static let premiumSeeProfile = "premium-see-profile"
    static let premiumDone = "premium-done"
    /// The card on Profile, and the member's chip under a name.
    static let profilePremium = "profile-premium"
    static let premiumMemberChip = "premium-member-chip"
    /// Home's card and its two buttons.
    static let homePremiumCard = "home-premium-card"
    static let homePremiumOpen = "home-premium-open"
    static let homePremiumClose = "home-premium-close"
    /// The sheet behind another member's chip.
    static let memberMarkSheet = "member-mark-sheet"
    static let memberMarkOpen = "member-mark-open"
    /// The note on the delete-account page for a subscriber.
    static let deletionPremiumNote = "deletion-premium-note"
    static let deletionPremiumManage = "deletion-premium-manage"
}
