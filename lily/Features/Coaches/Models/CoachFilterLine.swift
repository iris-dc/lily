import Foundation

/// Find's filter in words, for the section that says it is on: one part per criterion that is set, in the
/// sheet's order. Nothing at the defaults.
nonisolated struct CoachFilterLine: Equatable, Sendable {
    let parts: [String]

    init(_ filter: CoachFilter, locale: Locale = AppLocale.locale) {
        var parts: [String] = []
        if let sport = filter.sport { parts.append(sport.displayName) }
        if let meters = filter.maxDistanceMeters {
            parts.append(Measurement(value: meters, unit: UnitLength.meters).roadText(locale: locale))
        }
        if let cap = filter.maxPrice { parts.append(AppBranding.Coaches.Filter.upTo(cap.text(in: locale))) }
        if let floor = filter.minRating {
            parts.append(AppBranding.Coaches.Filter.ratedFrom(RatingNumber.text(floor, locale: locale)))
        }
        let days = CoachWeekdays.ordered().filter(filter.days.contains).map { CoachWeekdays.shortName($0, locale: locale) }
        if !days.isEmpty { parts.append(days.joined(separator: AppBranding.Events.listSeparator)) }
        self.parts = parts
    }

    /// One line of words; the section wraps it and cuts what does not fit.
    var text: String { parts.joined(separator: AppBranding.Events.captionSeparator) }
}
