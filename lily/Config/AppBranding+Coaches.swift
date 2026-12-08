import Foundation

nonisolated extension AppBranding {
    /// Copy of the coaches feature that the data layer's own types read: a booking's status and a review's quick tags.
    enum Coaches {
        static var statusPending: String { localized("Waiting for approval") }
        static var statusApproved: String { localized("Confirmed") }
        /// A booking's own words: a session is declined, cancelled or expired in another gender than an invite or a
        /// tournament in half the languages.
        static var statusDeclined: String { localized("Declined (booking)") }
        static var statusCancelled: String { localized("Cancelled (booking)") }
        static var statusExpired: String { localized("Expired (booking)") }

        static var tagClearExplanations: String { localized("Clear explanations") }
        static var tagPunctual: String { localized("Punctual") }
        static var tagGreatDrills: String { localized("Great drills") }
        static var tagGoodValue: String { localized("Good value") }
        static var tagFriendly: String { localized("Friendly") }
        static var tagMotivating: String { localized("Motivating") }
    }
}
