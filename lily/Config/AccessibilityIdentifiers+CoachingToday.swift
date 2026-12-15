import Foundation

/// The Coaching pane's sections as it reads top-down; UI tests mirror the literals by hand (the test target cannot
/// import the app).
nonisolated extension AccessibilityIdentifiers {
    /// The number beside "To answer".
    static let coachingRequestsCount = "coaching-requests-count"
    /// Today's confirmed sessions as a line of hours, and the line that stands there on a day without one.
    static let coachingToday = "coaching-today"
    static let coachingNoSessionsToday = "coaching-no-sessions-today"
    /// The bold line of the week's card: sessions, new clients, rating.
    static let coachingWeekLine = "coaching-week-line"
    /// The line that names the coach's clock, on a device whose own shows another time.
    static let coachingZoneNote = "coaching-zone-note"

    static func coachingTodayRow(_ id: String) -> String {
        "coaching-today-\(id)"
    }

    /// The lines of a request's or a confirmed session's card, the person's among them: the element that opens
    /// the session's page, as a tap anywhere on the card does.
    static func coachingOpen(_ id: String) -> String {
        "coaching-open-\(id)"
    }
}
