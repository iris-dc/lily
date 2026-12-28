import Foundation

nonisolated extension AppBranding {
    /// Copy of iskra Premium: what the offer says Premium adds, its plans, the welcome after a purchase, the cards
    /// on Profile and Home, and the subscriber's mark.
    enum Premium {
        /// The product's name: the brand, the same in every language.
        static var name: String { "\(AppBranding.name) Premium" }
        /// The word on a subscriber's mark: the brand's, the same in every language.
        static var member: String { "Premium" }

        // What Premium adds (`PremiumAdvantage.all`): a title and a line each.
        static var welcomeKicker: String { localized("Welcome to iskra") }
        static var advantageMarkTitle: String { localized("A Premium mark on your profile") }
        static var advantageMarkBody: String {
            localized("A ring and a mark by your name, seen by everyone you play with.")
        }
        static var advantageNewTitle: String { localized("New Premium features first") }
        static var advantageNewBody: String { localized("Everything we add to Premium is yours as it arrives.") }
        static var advantageSupportTitle: String { localized("You keep iskra growing") }
        static var advantageSupportBody: String { localized("Premium pays for the servers and for what comes next.") }
        /// The way from the advantages, and from Profile's card, to the plans.
        static var seePlans: String { localized("See plans") }
        static var close: String { AppBranding.Forms.close }

        // The plans.
        static var plansTitle: String { localized("Choose your plan") }
        static var monthly: String { localized("Monthly") }
        static var yearly: String { localized("Yearly") }
        static var planPicker: String { localized("Plan") }
        static var perMonth: String { localized("a month") }
        static var perYear: String { localized("a year") }
        static func byTheMonth(_ price: String) -> String { localized("\(price) a month") }
        /// The share is worded by the locale ("72%", "72 %"), outside the key.
        static func saving(_ percent: Int) -> String {
            let share = (Decimal(percent) / 100).formatted(.percent.locale(AppLocale.locale))
            return localized("Save \(share)")
        }
        static func freeDays(_ days: Int) -> String { localized("\(days) days free") }
        static var startTrial: String { localized("Start free trial") }
        static var subscribe: String { localized("Subscribe") }
        static func thenYearly(_ price: String) -> String { localized("Then \(price) a year. Cancel any time.") }
        static func thenMonthly(_ price: String) -> String { localized("Then \(price) a month. Cancel any time.") }
        static func billedYearly(_ price: String) -> String { localized("\(price) a year. Cancel any time.") }
        static func billedMonthly(_ price: String) -> String { localized("\(price) a month. Cancel any time.") }
        static var restore: String { localized("Restore purchases") }
        static var terms: String { AppBranding.Moderation.termsLink }
        static var privacy: String { AppBranding.Moderation.privacyLink }
        static var notNow: String { AppBranding.Coaches.Review.notNow }
        static var unavailable: String { localized("Premium isn't available right now") }
        static var tryLater: String { localized("Please try again in a moment.") }
        static var pending: String { localized("Your purchase is waiting for approval.") }

        // After a purchase.
        static var welcomeTitle: String { localized("Welcome to iskra Premium") }
        static func memberNumber(_ number: String) -> String { localized("You are member № \(number).") }
        static var seeProfile: String { localized("See my profile") }
        static var done: String { AppBranding.done }

        // Profile.
        static var manage: String { localized("Manage subscription") }

        // Home.
        /// The milestones are 10, 25, 50 and 100, which take one plural form in every language the app ships.
        static func milestoneTitle(_ games: Int) -> String { localized("\(games) games with iskra") }
        static var milestoneBody: String { localized("Thank you for playing. See what Premium adds.") }
        static var seePremium: String { localized("See Premium") }
        static var trialEndedTitle: String { localized("Your trial has ended") }
        static var premiumEndedTitle: String { localized("Your Premium has ended") }
        static var lapsedBody: String { localized("Subscribe again to get Premium back.") }

        // Another member's mark.
        static func hasPremium(_ name: String) -> String { localized("\(name) has iskra Premium") }
        static var whatPremiumIs: String { localized("Premium is iskra's subscription.") }

        // Deleting the account.
        static var deletionWarning: String {
            localized("""
            Your Premium subscription is billed by Apple. Deleting your account does not cancel it: \
            cancel it in your Apple account first.
            """)
        }
        static var deletionWarningIfSubscribed: String {
            localized("""
            If you have a Premium subscription, Apple bills it. Deleting your account does not cancel it: \
            cancel it in your Apple account first.
            """)
        }
    }
}
