import Foundation

/// The card of a session's update in a conversation and the two controls of a confirmed one; UI tests mirror the
/// literals by hand (the test target cannot import the app).
nonisolated extension AccessibilityIdentifiers {
    static func bookingUpdateCard(_ messageID: String) -> String {
        "booking-update-\(messageID)"
    }

    /// Neither begins as the card's does, so a query for the cards finds the cards alone.
    static func bookingUpdateDirections(_ messageID: String) -> String {
        "booking-directions-\(messageID)"
    }

    static func bookingUpdateCalendar(_ messageID: String) -> String {
        "booking-calendar-\(messageID)"
    }
}
