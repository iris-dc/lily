import Foundation

/// A time of day as a coach's hours state it: `"HH:mm"` on the wire, local to whichever zone the context names (the
/// coach's for hours and overrides, the device's for a grid's rows), minutes since midnight here. `24:00` is read as
/// the end of the day, so an interval may close at midnight.
nonisolated struct ClockTime: Hashable, Comparable, Codable, Sendable {
    static let minutesPerHour = 60
    static let minutesPerDay = 24 * minutesPerHour
    static let midnight = ClockTime(minutes: 0)
    static let endOfDay = ClockTime(minutes: minutesPerDay)
    private static let separator: Character = ":"

    /// Minutes since the day's midnight, `0...1440`.
    let minutes: Int

    /// Clamped into the day, so arithmetic never leaves it.
    init(minutes: Int) {
        self.minutes = min(max(minutes, 0), Self.minutesPerDay)
    }

    init(hour: Int, minute: Int = 0) {
        self.init(minutes: hour * Self.minutesPerHour + minute)
    }

    /// The time of day `date` shows in the calendar's zone.
    init(_ date: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
    }

    /// `"HH:mm"` with two digits each; anything else, or a time past `24:00`, is unreadable.
    init?(wireText: String) {
        let parts = wireText.split(separator: Self.separator, omittingEmptySubsequences: false)
        guard parts.count == 2, parts.allSatisfy({ $0.count == 2 }),
              let hour = Int(parts[0]), let minute = Int(parts[1]),
              hour >= 0, minute >= 0, minute < Self.minutesPerHour else { return nil }
        let total = hour * Self.minutesPerHour + minute
        guard total <= Self.minutesPerDay else { return nil }
        self.init(minutes: total)
    }

    var hour: Int { minutes / Self.minutesPerHour }
    var minute: Int { minutes % Self.minutesPerHour }
    var wireText: String { String(format: "%02d:%02d", hour, minute) }

    func adding(minutes delta: Int) -> ClockTime {
        ClockTime(minutes: minutes + delta)
    }

    /// Whether the time sits on a grid of `step` minutes counted from midnight.
    func isOn(step: Int) -> Bool {
        step > 0 && minutes.isMultiple(of: step)
    }

    static func < (lhs: ClockTime, rhs: ClockTime) -> Bool {
        lhs.minutes < rhs.minutes
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let time = ClockTime(wireText: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an HH:mm time: \(text)")
        }
        self = time
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wireText)
    }
}
