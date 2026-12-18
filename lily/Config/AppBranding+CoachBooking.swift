import Foundation

/// Copy of booking a session: the schedule page with its week grid, the request sheet and My sessions.
nonisolated extension AppBranding.Coaches {
    static var mySessionsSegment: String { localized("My sessions") }

    /// The schedule page behind "Book a session": the offer control, the week grid and the pinned bar.
    enum Schedule {
        static var title: String { localized("Pick a time") }
        static var previousWeek: String { localized("Previous week") }
        static var nextWeek: String { localized("Next week") }
        /// A start that can be asked for; "Free" alone is the word for an offer without a price.
        static var free: String { localized("Free (time)") }
        static var taken: String { localized("Taken") }
        static var yourPick: String { localized("Your pick") }
        static var emptyTitle: String { localized("No times this week") }
        static var emptyMessage: String { localized("Try another week.") }
        static var loadFailedTitle: String { localized("Couldn't load the times") }
        /// Under the grid when the device's clock is not the coach's.
        static func zoneNote(_ zone: String) -> String { localized("Times are in your time zone: \(zone)") }
        static var proceed: String { AppBranding.Interests.proceed }
        /// Under the chosen session while the request made on the page is still out, its sheet gone: why
        /// Continue is off.
        static var requestOut: String { localized("Your request is still being sent") }
        /// Between a day and its time on one line ("Tue 9 Dec, 18:00"); the two parts are the system's wording.
        static let dayTimeSeparator = ", "
        /// What stands between a time's hour and its minutes, where a cell sets the two under each other.
        static let clockSeparator: Character = ":"
    }

    /// The request sheet over the grid.
    enum Request {
        static var title: String { localized("Request a session") }
        static var notePlaceholder: String { localized("Note for the coach (optional)") }
        static var submit: String { localized("Request booking") }
        static func approval(_ coach: String) -> String { localized("\(coach) approves each request before it is booked.") }
        static func paidOnTheSpot(_ price: String) -> String { localized("\(price), paid on the spot") }
    }

    /// My sessions: the caller's bookings as an agenda.
    enum Sessions {
        /// Over several requests, where the status alone speaks of one.
        static var waiting: String { localized("Waiting for approval (section)") }
        static var upcoming: String { localized("Upcoming (sessions)") }
        static var calledOff: String { localized("Called off (sessions)") }
        static var past: String { localized("Past (sessions)") }
        static var cancelRequest: String { localized("Cancel request") }
        static var cancelSession: String { localized("Cancel session") }
        static var cancelTitle: String { localized("Cancel this session?") }
        static var cancelMessage: String { localized("The coach is told, and the time becomes free again.") }
        static var keepSession: String { localized("Keep session") }
        static var rate: String { localized("Rate") }
        /// A confirmed session that took place.
        static var finished: String { localized("Finished (booking)") }
        static var emptyTitle: String { localized("No sessions yet") }
        static var emptyMessage: String { localized("Book a session with a coach and it shows up here.") }
        static var findCoach: String { localized("Find a coach") }
        static var guestMessage: String { localized("Sign in to book sessions and keep track of them.") }
    }
}
