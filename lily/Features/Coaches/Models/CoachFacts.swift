import Foundation

/// A coach and an offer as the cards and the page word them: the price, the length and the next free start.
nonisolated extension CoachOffer {
    /// "€45", or "Free" for an offer without a price.
    var priceText: String { price?.text ?? AppBranding.Events.free }

    /// "60 min" in the app's language.
    var lengthText: String { Self.lengthText(minutes: minutes) }

    /// A length as every surface words one, also where there is no offer yet (the editor's slider).
    static func lengthText(minutes: Int) -> String {
        Measurement(value: Double(minutes), unit: UnitDuration.minutes)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(AppLocale.locale))
    }

    /// "60 min · €45": what the offer comes to, under its name.
    var termsText: String { AppBranding.Groups.caption([lengthText, priceText]) }
}

nonisolated extension Coach {
    /// What a session costs at least: "from €30" when the offers differ in price, the one price otherwise. A free
    /// offer beside priced ones is named beside them ("Free · from €30"): "from Free" is no price. Amounts are
    /// compared within one currency only, so a coach who lists offers in two is given the lowest of each, in
    /// the order the offers name them ("from 150 zł · €40").
    var priceLine: String? {
        guard !offers.isEmpty else { return nil }
        let priced = offers.compactMap(\.price).filter { !$0.isFree }
        var lines = priced.count < offers.count ? [AppBranding.Events.free] : []
        var currencies: [String] = []
        for price in priced where !currencies.contains(price.currencyCode) { currencies.append(price.currencyCode) }
        for currencyCode in currencies {
            let prices = priced.filter { $0.currencyCode == currencyCode }
            guard let cheapest = prices.min(by: { $0.amount < $1.amount }) else { continue }
            let hasDearerOffer = prices.contains { $0.amount > cheapest.amount }
            lines.append(hasDearerOffer ? AppBranding.Coaches.Find.from(cheapest.text) : cheapest.text)
        }
        return lines.joined(separator: AppBranding.Events.captionSeparator)
    }

    /// "Next free: Tue 18:00", in the device's zone: the weekday alone names a start inside the coming week, a later
    /// one carries its date; "No free times" without one.
    func nextFreeLine(now: Date, calendar: Calendar = .current) -> String {
        guard let nextFreeAt else { return AppBranding.Coaches.Find.noFreeTime }
        let weekAhead = calendar.date(byAdding: .day, value: AppConfig.Coaches.weekLength, to: calendar.startOfDay(for: now))
        let isWithinTheWeek = weekAhead.map { nextFreeAt < $0 } ?? false
        var style = isWithinTheWeek ? LilyTheme.DateStyles.weekdayTime : LilyTheme.DateStyles.dayTime
        style.timeZone = calendar.timeZone
        return AppBranding.Coaches.Find.nextFree(nextFreeAt.formatted(style))
    }
}

/// The week's days for the filter's chips, as ISO numbers (Monday 1).
nonisolated enum CoachWeekdays {
    private static let sunday = 7

    /// From the calendar's first weekday: Monday in most of Europe, Sunday in the US.
    static func ordered(calendar: Calendar = .current) -> [Int] {
        let first = isoDay(ofCalendarWeekday: calendar.firstWeekday)
        return AppConfig.Coaches.weekdays.map { ($0 - 1 + first - 1) % sunday + 1 }
    }

    /// "Mon" in the app's language.
    static func shortName(_ day: Int, locale: Locale = AppLocale.locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        let symbols = calendar.shortStandaloneWeekdaySymbols
        // The symbols count from Sunday, ISO from Monday with Sunday last.
        return symbols.indices.contains(day % sunday) ? symbols[day % sunday] : String(day)
    }

    /// A calendar counts weekdays from Sunday as 1.
    private static func isoDay(ofCalendarWeekday weekday: Int) -> Int {
        weekday == 1 ? sunday : weekday - 1
    }
}
