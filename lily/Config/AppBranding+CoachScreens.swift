import Foundation

nonisolated extension AppBranding {
    /// The Coaches tab's title, which is also its root's navigation title.
    static var coachesTitle: String { localized("Coaches") }

    /// A rating read aloud: the stars are drawn, so VoiceOver gets the number.
    enum Rating {
        static func label(_ value: String) -> String { localized("Rating \(value)") }
        /// A rating line read aloud: the number once, then how many reviews stand behind it.
        static func spoken(_ value: String, reviews: Int) -> String {
            Groups.caption([label(value), Coaches.Page.reviewCount(reviews)])
        }
    }
}

/// Copy of the coaches screens: the root's segments, Find and its filter, a coach's page and its reviews.
nonisolated extension AppBranding.Coaches {
    static var findSegment: String { localized("Find") }

    /// Find: the search field, a coach's card, the states around the list and the way into coaching oneself.
    enum Find {
        static var searchPrompt: String { localized("Search coaches") }
        /// Where the stars would be on a coach nobody has reviewed yet.
        static var new: String { localized("New (coach)") }
        static var noReviews: String { localized("No reviews yet") }
        /// The cheapest of several offers.
        static func from(_ price: String) -> String { localized("from \(price)") }
        static func nextFree(_ time: String) -> String { localized("Next free: \(time)") }
        static var noFreeTime: String { localized("No free times") }

        static var emptyTitle: String { localized("No coaches yet") }
        static var emptyMessage: String { localized("No coach offers sessions near you yet.") }
        static var nothingMatchesTitle: String { localized("No coach matches") }
        static var nothingMatchesMessage: String { localized("Try another search or fewer filters.") }
        static var showAll: String { localized("Show all coaches") }

        static var becomeTitle: String { localized("Coach on iskra") }
        static var becomeSubtitle: String { localized("Offer sessions, set your hours, approve each booking") }
    }

    /// The filter sheet behind Find's toolbar button. Its title, Reset and the distance row are the events filter's.
    enum Filter {
        static var sport: String { localized("Sport") }
        static var anySport: String { localized("Any sport") }
        static var priceUpTo: String { localized("Price up to") }
        static var minimumRating: String { localized("Minimum rating") }
        static var availableOn: String { localized("Available on") }
        static var anyDay: String { localized("Any day") }
        /// Their own keys: "any" agrees with the distance, the price and the rating in the gendered languages.
        static var anyDistance: String { localized("Any (distance)") }
        static var anyPrice: String { localized("Any (price)") }
        static func noPrices(in currencyCode: String) -> String {
            String(format: localized("No coach here lists prices in %@"), currencyCode)
        }
        static var anyRating: String { localized("Any (rating)") }
        /// The filter's line on Find: a price cap and a rating floor in words.
        static func upTo(_ price: String) -> String { localized("up to \(price)") }
        static func ratedFrom(_ rating: String) -> String { localized("\(rating)+ rating") }
        static func show(_ count: Int) -> String { localized("Show \(count) coaches") }
        /// The submit while the answer for a newly chosen sport is still out, so no count can be promised.
        static var showPending: String { localized("Show coaches") }
    }

    /// A coach's page: the stats row, the sections and the pinned bar.
    enum Page {
        static var ratingStat: String { localized("Rating") }
        static var reviewsStat: String { localized("Reviews") }
        static var sessionsStat: String { localized("Sessions") }
        static var prices: String { localized("Prices") }
        static var paidOnTheSpot: String { localized("Paid on the spot") }
        static func fromYou(_ distance: String) -> String { localized("\(distance) from you") }
        static var reviews: String { reviewsStat }
        static func reviewCount(_ count: Int) -> String { localized("\(count) reviews") }
        static func seeAllReviews(_ count: Int) -> String { localized("See all \(count) reviews") }
        static var bookSession: String { localized("Book a session") }
        /// Under the name of a coach who paused: why the page offers no booking.
        static var paused: String { localized("Not taking bookings right now") }
    }
}
