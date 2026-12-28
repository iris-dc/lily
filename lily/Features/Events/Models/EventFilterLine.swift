import Foundation

/// The filter in words, for the section that says it is on: one part per criterion that stands away from the
/// default, in the sheet's order. Nothing at the defaults.
nonisolated struct EventFilterLine: Equatable, Sendable {
    let parts: [String]

    private typealias Copy = AppBranding.Events.Filter

    init(_ filter: EventFilter, locale: Locale = AppLocale.locale) {
        var parts: [String] = []
        if let sports = Self.sports(of: filter) { parts.append(sports) }
        if filter.maxDistanceMeters != EventFilter().maxDistanceMeters {
            parts.append(filter.maxDistanceMeters.map { Self.distance($0, locale: locale) } ?? Copy.anywhere)
        }
        if let floor = filter.minAttendees { parts.append(Copy.atLeastJoined(floor)) }
        let times = TimeOfDay.allCases.filter(filter.timesOfDay.contains).map(\.displayName)
        if !times.isEmpty { parts.append(times.joined(separator: AppBranding.Events.listSeparator)) }
        if let level = filter.skillLevel { parts.append(level.displayName) }
        if let window = filter.dateWindow { parts.append(Self.days(of: window, locale: locale)) }
        if filter.openSpotsOnly { parts.append(Copy.openSpotsOnly) }
        self.parts = parts
    }

    /// One line of words; the section wraps it and cuts what does not fit.
    var text: String { parts.joined(separator: AppBranding.Events.captionSeparator) }

    /// The chosen sports in the order the sheet offers them: the first few by name, the rest as a count.
    private static func sports(of filter: EventFilter) -> String? {
        let names = EventType.known.filter(filter.types.contains).map(\.displayName)
        guard !names.isEmpty else { return nil }
        let named = names.prefix(AppConfig.Events.filterLineSportsNamed)
        let rest = names.count - named.count
        let list = named.joined(separator: AppBranding.Events.listSeparator)
        return rest > 0 ? Copy.andMore(list, rest) : list
    }

    private static func distance(_ meters: Double, locale: Locale) -> String {
        Measurement(value: meters, unit: UnitLength.meters).roadText(locale: locale)
    }

    private static func days(of window: DateWindow, locale: Locale) -> String {
        (window.start..<window.end).formatted(.interval.day().month(.abbreviated).locale(locale))
    }
}
