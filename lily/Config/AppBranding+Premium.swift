import Foundation

nonisolated extension AppBranding {
    /// Copy of iskra Premium: the offer's story and plans, the welcome after a purchase, the cards on Profile and
    /// Home, and the member's mark.
    enum Premium {
        /// The product's name: the brand, the same in every language.
        static var name: String { "\(AppBranding.name) Premium" }
        /// What a subscriber is called, on the mark, the cards and the welcome.
        static var member: String { localized("Founding member") }

        // The offer's story.
        static var welcomeKicker: String { localized("Welcome to iskra") }
        static var storyMarkTitle: String { localized("Your mark, seen by everyone you play with") }
        static var storyMarkBody: String { localized("A founding member's mark on your profile.") }
        static var storyFirstTitle: String { localized("New Premium features first") }
        static var storyFirstBody: String { localized("Everything we add to Premium is yours as it arrives.") }
        static var storyGrowTitle: String { localized("You keep iskra growing") }
        static var storyGrowBody: String { localized("Premium pays for the servers and for what comes next.") }
        static var proceed: String { AppBranding.Interests.proceed }
        static var skip: String { AppBranding.Interests.skip }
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
        static var welcomeTitle: String { localized("Welcome, founding member") }
        static func memberNumber(_ number: String) -> String { localized("You are member № \(number).") }
        static var seeProfile: String { localized("See my profile") }
        static var done: String { AppBranding.done }

        // Profile.
        static var cardOffer: String { localized("Become a founding member") }
        static var manage: String { localized("Manage subscription") }

        // Home.
        /// The milestones are 10, 25, 50 and 100, which take one plural form in every language the app ships.
        static func milestoneTitle(_ games: Int) -> String { localized("\(games) games with iskra") }
        static var milestoneBody: String { localized("Thank you for playing. Founding members keep it growing.") }
        static var seePremium: String { localized("See Premium") }
        static var trialEndedTitle: String { localized("Your trial has ended") }
        static var premiumEndedTitle: String { localized("Your Premium has ended") }
        static var lapsedBody: String { localized("Everything you use stays free. Your mark is waiting.") }
        static var comeBack: String { localized("Come back") }

        // Another member's mark.
        static func isMember(_ name: String) -> String { localized("\(name) is a founding member") }
        static var membersKeepGrowing: String { localized("Members keep iskra growing.") }

        // Deleting the account.
        static var deletionWarning: String {
            localized("""
            Your Premium subscription is billed by Apple. Deleting your account does not cancel it: \
            cancel it in your Apple account first.
            """)
        }
    }
}
