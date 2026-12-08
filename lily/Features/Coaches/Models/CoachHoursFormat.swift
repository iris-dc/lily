import Foundation

/// How the coach's screens word hours, weekdays and how long ago something happened: in the app's language, the
/// hours in the system's own time format, so nothing of it is a catalog key.
nonisolated extension SessionTimeFormat {
    private typealias Copy = AppBranding.Coaches.Hours

    /// "08:00": a time of day as a rule states it. The end of the day reads as midnight.
    func clock(_ time: ClockTime) -> String {
        var plain = calendar
        plain.timeZone = .gmt
        let parts = DateComponents(year: Self.referenceYear, month: 1, day: 1, hour: time.hour, minute: time.minute)
        guard let date = plain.date(from: parts) else { return time.wireText }
        return date.formatted(Date.FormatStyle(locale: locale, calendar: plain, timeZone: .gmt).hour().minute())
    }

    /// "08:00 – 17:00": a rule's hours, worded as a session's are, by the system's own interval format. Hours that
    /// close at the day's end are joined here instead: across midnight the system's format would name both dates.
    func hours(from start: ClockTime, to end: ClockTime) -> String {
        guard end < .endOfDay else { return [clock(start), clock(end)].joined(separator: Copy.rangeSeparator) }
        let day = CalendarDay(year: Self.referenceYear, month: 1, day: 1)
        let zone = calendar.timeZone
        return hours(from: day.moment(of: start, in: zone), to: day.moment(of: end, in: zone))
    }

    /// "Mon – Fri" for three days in a row or more, "Sat, Sun" for fewer, "Mon – Wed, Sat" for both; ISO weekdays,
    /// Monday first.
    func weekdays(_ days: [Int]) -> String {
        var runs: [[Int]] = []
        for day in Set(days).sorted() {
            if let last = runs.last?.last, day == last + 1 {
                runs[runs.count - 1].append(day)
            } else {
                runs.append([day])
            }
        }
        return runs.flatMap { run -> [String] in
            let names = run.map { CoachWeekdays.shortName($0, locale: locale) }
            guard run.count >= Self.shortestNamedRun, let first = names.first, let last = names.last else { return names }
            return [[first, last].joined(separator: Copy.rangeSeparator)]
        }
        .joined(separator: Copy.listSeparator)
    }

    /// "2 hr. ago", "yesterday", "now": how long before `now` something happened, by name where the language has
    /// one. A moment the clocks put after `now` reads as now, never as something still to come.
    func ago(_ date: Date, relativeTo now: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.unitsStyle = .short
        formatter.dateTimeStyle = .named
        return formatter.localizedString(for: min(date, now), relativeTo: now)
    }

    /// "3rd" in English, where the phrase around it wants an ordinal; the plain number in every other language,
    /// whose phrases are worded round a cardinal.
    func ordinal(_ number: Int) -> String {
        guard locale.language.languageCode == .english else { return number.formatted(.number.locale(locale)) }
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .ordinal
        return formatter.string(from: NSNumber(value: number)) ?? String(number)
    }

    private static let referenceYear = 2001
    /// A run of days is named by its ends from this many on; two days in a row are listed.
    private static let shortestNamedRun = 3
}
