import Foundation

/// Copy of the Coaching pane as it reads top-down: what waits for an answer, today as a line of hours, the chips
/// that lead to the coach's own pages and the week in one line.
nonisolated extension AppBranding.Coaches.Dashboard {
    static var toAnswer: String { localized("To answer") }
    /// Over the week's numbers; the list under them is headed "This week".
    static var yourWeek: String { localized("Your week") }
    static var nothingToAnswer: String { localized("Nothing to answer") }
    static var today: String { AppBranding.Chat.today }
    static var noSessionsToday: String { localized("No sessions today") }
    static var hoursChip: String { AppBranding.Coaches.Hours.editTitle }
    static var offersChip: String { AppBranding.Coaches.Offers.title }
    static var profileChip: String { AppBranding.profileTitle }
    /// "6 sessions" and "2 new clients", the counted parts of the week's line.
    static func sessions(_ count: Int) -> String { localized("\(count) sessions") }
    static func newClients(_ count: Int) -> String { localized("\(count) new clients") }
    /// Over the pane on a device whose clock is not the coach's. The booking screens' note calls the device's
    /// zone "your time zone", so the pane names the profile's.
    static func zoneNote(_ zone: String) -> String { localized("Times are in your coach profile's time zone: \(zone)") }
}
