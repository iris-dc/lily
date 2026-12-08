import Foundation

/// A date without a time, as the slots, schedule and override routes carry one: `yyyy-MM-dd` on the wire, a day of the
/// Gregorian calendar in whichever zone the context names (the coach's for hours and overrides, the device's for a
/// grid's columns). The same day begins at different instants in different zones, so every conversion names its zone.
nonisolated struct CalendarDay: Hashable, Comparable, Codable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    private static let separator: Character = "-"
    private static let yearDigits = 4
    private static let noon = 12
    /// Gregorian weekdays count from Sunday; ISO counts from Monday.
    private static let isoShift = 5
    private static let daysPerWeek = 7
    /// Day arithmetic and weekdays do not depend on a zone, so they run in one that has no clock changes.
    private static let plain = calendar(in: .gmt)

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day `date` falls on in `zone`.
    init(_ date: Date, in zone: TimeZone) {
        let parts = Self.calendar(in: zone).dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 1, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    /// `yyyy-MM-dd`, a date that exists; anything else is unreadable.
    init?(wireText: String) {
        let parts = wireText.split(separator: Self.separator, omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == Self.yearDigits, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]) else { return nil }
        let candidate = CalendarDay(year: year, month: month, day: day)
        guard candidate.noon(in: .gmt).map({ CalendarDay($0, in: .gmt) }) == candidate else { return nil }
        self = candidate
    }

    var wireText: String { String(format: "%04d-%02d-%02d", year, month, day) }

    /// ISO weekday: Monday is 1, Sunday 7, as `WeeklyHours.days` counts.
    var weekday: Int {
        guard let noon = noon(in: .gmt) else { return 1 }
        return (Self.plain.component(.weekday, from: noon) + Self.isoShift) % Self.daysPerWeek + 1
    }

    /// The instant the day begins in `zone`: midnight, or the first instant after it where a clock change skips midnight.
    func start(in zone: TimeZone) -> Date {
        let calendar = Self.calendar(in: zone)
        guard let noon = calendar.date(from: components(hour: Self.noon)) else { return .distantPast }
        return calendar.startOfDay(for: noon)
    }

    /// The instant `time` shows on this day in `zone`, or `nil` for a time a clock change skips (02:30 on the night
    /// the clocks go forward); a time that occurs twice (the night they go back) answers its first occurrence, and
    /// `24:00` the start of the next day.
    func instant(at time: ClockTime, in zone: TimeZone) -> Date? {
        guard time < .endOfDay else { return adding(days: 1).start(in: zone) }
        let calendar = Self.calendar(in: zone)
        guard let date = calendar.date(from: components(hour: time.hour, minute: time.minute)) else { return nil }
        let shown = calendar.dateComponents([.day, .hour, .minute], from: date)
        guard shown.day == day, shown.hour == time.hour, shown.minute == time.minute else { return nil }
        return date
    }

    /// The instant an end of an hours interval stands for on this day in `zone`, as the backend reads one: a time a
    /// clock change skips is the moment the clocks jump, one that occurs twice its first occurrence, and `24:00` the
    /// next midnight.
    func moment(of time: ClockTime, in zone: TimeZone) -> Date {
        if let shown = instant(at: time, in: zone) { return shown }
        let nextDay = adding(days: 1).start(in: zone)
        guard let wallClock = Self.plain.date(from: components(hour: time.hour, minute: time.minute)) else { return nextDay }
        // Read with the offset the clocks jump to, a skipped time falls before the jump by less than its length.
        let beforeJump = wallClock.addingTimeInterval(-TimeInterval(zone.secondsFromGMT(for: nextDay)))
        return min(zone.nextDaylightSavingTimeTransition(after: beforeJump) ?? nextDay, nextDay)
    }

    func adding(days: Int) -> CalendarDay {
        guard let noon = noon(in: .gmt), let moved = Self.plain.date(byAdding: .day, value: days, to: noon) else { return self }
        return CalendarDay(moved, in: .gmt)
    }

    /// Whole days from this day to `other`; negative when `other` is earlier.
    func days(until other: CalendarDay) -> Int {
        guard let from = noon(in: .gmt), let to = other.noon(in: .gmt) else { return 0 }
        return Self.plain.dateComponents([.day], from: from, to: to).day ?? 0
    }

    static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let day = CalendarDay(wireText: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not a yyyy-MM-dd date: \(text)")
        }
        self = day
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wireText)
    }

    private static func calendar(in zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    /// Noon exists on every day in every zone, so it names the day safely.
    private func noon(in zone: TimeZone) -> Date? {
        Self.calendar(in: zone).date(from: components(hour: Self.noon))
    }

    private func components(hour: Int, minute: Int = 0) -> DateComponents {
        DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
    }
}
