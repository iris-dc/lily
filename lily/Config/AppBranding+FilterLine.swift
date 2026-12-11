import Foundation

/// The words of the line that says Explore's filter is on (`EventFilterLine`, `FilterLineBar`).
nonisolated extension AppBranding.Events.Filter {
    /// No radius at all, where the default has one.
    static var anywhere: String { localized("Anywhere") }
    /// An attendee floor in words; the sheet's chip says the number alone.
    static func atLeastGoing(_ count: Int) -> String { localized("\(count)+ going") }
    /// The first few names of a list and how many more it holds ("Football, Tennis +2").
    static func andMore(_ named: String, _ rest: Int) -> String { "\(named) +\(rest)" }
    /// What VoiceOver reads before the criteria.
    static var lineLabel: String { localized("Filtered by") }
}
