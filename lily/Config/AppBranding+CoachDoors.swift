import Foundation

/// Copy of the ways into coaching and of the pages the become-a-coach flow opens and ends with: Find's card, the
/// profile's row, the page that says how coaching works, the last look before going live and the end that says it
/// worked.
nonisolated extension AppBranding.Coaches {
    /// A pane's title with the number of things that wait on it ("Coaching · 2"): a segmented picker takes text
    /// alone, so the count rides in the title, after the dot every caption uses.
    static func segmentTitle(_ title: String, waiting count: Int) -> String {
        AppBranding.Groups.caption([title, count.formatted(.number.locale(AppLocale.locale))])
    }

    /// The ways into coaching: the card that stands first on Find and the row on the profile.
    enum Door {
        static var title: String { Find.becomeTitle }
        /// The profile row's line.
        static var message: String { localized("Set your sports, prices and hours. You approve every booking.") }
        /// The card on Find, for someone who has not thought of coaching here: a question, and what a coach's
        /// page does for them.
        static var cardTitle: String { localized("Are you a coach?") }
        static var cardMessage: String {
            localized("""
            Create your coach page so players nearby can find you and book a session. \
            You set the times and prices, and approve every request.
            """)
        }
        static var start: String { localized("Become a coach") }
        static var notNow: String { Review.notNow }
        /// The profile's row once the caller is a coach.
        static var myCoaching: String { localized("My coaching") }
        static var myCoachingSubtitle: String { localized("Requests, sessions and your hours") }
    }
}

nonisolated extension AppBranding.Coaches.Become {
    /// The flow's first page: what coaching on iskra comes to, before anything is asked.
    static var introTitle: String { localized("How coaching works") }
    static var introOfferTitle: String { localized("You say what you offer") }
    static var introOfferMessage: String {
        localized("Sports, sessions with a length and a price, where you coach.")
    }
    static var introHoursTitle: String { localized("You set your hours") }
    static var introHoursMessage: String { localized("Players only see the starts you are free for.") }
    static var introApproveTitle: String { localized("You approve each request") }
    static var introApproveMessage: String { localized("Nothing is booked until you say yes. Paid on the spot.") }
    static var introChatTitle: String { localized("You talk in the app") }
    static var introChatMessage: String { localized("Every booking has its chat with the player.") }

    /// The flow's last page: the card and the prices as a player will find them, and the ways back.
    static var previewTitle: String { localized("This is what players see") }
    /// Over the general hours in words.
    static var previewHours: String { AppBranding.Create.eventWhen }
    static var editProfile: String { localized("Edit profile") }
    static var editOffers: String { localized("Edit offers") }
    static var editHours: String { localized("Edit hours") }

    /// The page that stands once the coach is stored.
    static var doneTitle: String { localized("You are a coach on iskra") }
    static var doneMessage: String {
        localized("Players near you can find you and ask for a session. You will get a notification for each request.")
    }
    static var blockDaysTitle: String { localized("Block single days") }
    static var blockDaysSubtitle: String { localized("Holidays and days off") }
    static var notificationsTitle: String { localized("Turn notifications on") }
    static var notificationsSubtitle: String { localized("So a request never waits") }
    static var openCoaching: String { localized("Open my coaching") }
}
