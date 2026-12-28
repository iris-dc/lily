import Foundation

nonisolated extension AppConfig {
    /// iskra Premium: one subscription sold through the App Store, kept per account by the backend.
    enum Premium {
        /// The subscription group's products, the plan a paywall leads with first. App Store Connect, the StoreKit
        /// test file (`lilyTests/Premium/Premium.storekit`) and Laurel's `premium.apple.product-ids` name the same.
        static let productIDs = ["iris.lily.premium.yearly", "iris.lily.premium.monthly"]
        /// Months in a year, for a yearly plan's price by the month.
        static let monthsPerYear = 12
        static let daysPerWeek = 7
        /// The joined games at which Home thanks the caller and names Premium, each once.
        static let milestones = [10, 25, 50, 100]
        /// The least time between two of Home's milestone cards.
        static let momentInterval: TimeInterval = 14 * .day
        /// A member number is drawn with at least this many digits ("№ 0042").
        static let memberNumberDigits = 4
        /// How old a "no member" answer may be before a run reads the state again: the backend may have learned
        /// of a subscription this device's store account does not hold.
        static let nonMemberReadInterval: TimeInterval = .hour
    }
}

nonisolated extension AppConfig.Lists {
    /// Whether the account registered on this device and has not seen the welcome offer yet.
    static let premiumWelcomeSnapshot = "premium-welcome"
    /// What Home's Premium cards remember for the caller (`PremiumMomentsRecord`).
    static let premiumMomentsSnapshot = "premium-moments"
}

nonisolated extension AppConfig.LaunchArguments {
    /// With the mock data, one Premium scene a walk would otherwise have to earn: `welcome` (a registration is
    /// followed by the welcome offer, as a real one is), `milestone` (the caller's next joined game is their tenth)
    /// or `lapsed` (the caller's free trial has ended). Without it a mock run raises no offer by itself.
    static let mockPremium = "-mock-premium"
}

nonisolated extension AppConfig.FeatureFlags {
    /// Premium: the offer, its cards and the mark, watching the store for purchases and telling the backend. Off
    /// in Release while the subscription exists in the test store alone.
    static let premium = AppConfig.Build.configuration != .release
}

nonisolated extension AppConfig.API.Paths {
    /// `GET`: whether the caller is Premium, and the subscription on record.
    static let premium = "\(me)/premium"
    /// `POST {signedTransaction}`: hands the backend a purchase the App Store signed; answers the state.
    static let premiumApple = "\(premium)/apple"
}
