import Foundation

/// The words of the section that says a filter is on (`EventFilterLine`, `ActiveFilterSection`).
nonisolated extension AppBranding.Events.Filter {
    /// No radius at all, where the default has one.
    static var anywhere: String { localized("Anywhere") }
    /// An attendee floor in words; the sheet's chip says the number alone.
    static func atLeastJoined(_ count: Int) -> String { localized("\(count)+ joined") }
    /// The first few names of a list and how many more it holds ("Football, Tennis +2").
    static func andMore(_ named: String, _ rest: Int) -> String { "\(named) +\(rest)" }
    /// The section's heading, and what VoiceOver reads before the criteria.
    static var sectionHeading: String { localized("Filtered by") }
    /// VoiceOver's hint on the section's words: what a tap on them does.
    static var opensFilters: String { localized("Opens the filters") }

    /// The criteria for a text that may wrap: the dot between two stays with the one before it, so a line never
    /// starts with a dot. For display only.
    static func wrapping(_ line: String) -> String {
        line.replacingOccurrences(of: AppBranding.Events.captionSeparator, with: wrappingSeparator)
    }

    private static let wrappingSeparator = "\u{00A0}\(AppBranding.Events.separatorGlyph) "
}
