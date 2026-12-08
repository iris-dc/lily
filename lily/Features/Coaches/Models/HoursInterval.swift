import Foundation

/// One stretch of open hours on a day, `{from, to}` local to the coach's zone: the start included, the end not.
nonisolated struct HoursInterval: Hashable, Codable, Sendable {
    let from: ClockTime
    let to: ClockTime

    /// What the backend accepts: `from` before `to`, both on the half-hour grid.
    var isValid: Bool {
        from < to && from.isOn(step: AppConfig.Coaches.slotStepMinutes) && to.isOn(step: AppConfig.Coaches.slotStepMinutes)
    }

    func contains(_ time: ClockTime) -> Bool {
        from <= time && time < to
    }
}

/// A day's hours as a list of intervals: how the backend's slot calendar reads them, and the one-half-hour edits the
/// coach's grid makes.
nonisolated extension [HoursInterval] {
    /// Earliest first, touching and overlapping intervals joined, the invalid dropped: how a date's hours are read.
    var merged: [HoursInterval] {
        var result: [HoursInterval] = []
        for interval in filter(\.isValid).sorted(by: { $0.from < $1.from }) {
            guard let last = result.last, interval.from <= last.to else {
                result.append(interval)
                continue
            }
            result[result.count - 1] = HoursInterval(from: last.from, to: Swift.max(last.to, interval.to))
        }
        return result
    }

    /// Whether the half hour that starts at `time` lies inside the hours.
    func isOpen(at time: ClockTime) -> Bool {
        contains { $0.contains(time) }
    }

    /// The hours with the half hour at `time` opened when it was closed and closed when it was open: one tap on the
    /// coach's grid, sent as that date's override.
    func toggling(_ time: ClockTime, step: Int = AppConfig.Coaches.slotStepMinutes) -> [HoursInterval] {
        let cell = HoursInterval(from: time, to: time.adding(minutes: step))
        guard cell.isValid else { return merged }
        return isOpen(at: time) ? removing(cell) : (self + [cell]).merged
    }

    /// The hours without `cell`: an interval it cuts through is split in two.
    private func removing(_ cell: HoursInterval) -> [HoursInterval] {
        merged.flatMap { interval -> [HoursInterval] in
            guard interval.from < cell.to, cell.from < interval.to else { return [interval] }
            return [HoursInterval(from: interval.from, to: cell.from), HoursInterval(from: cell.to, to: interval.to)]
                .filter(\.isValid)
        }
    }
}

/// A coach's general availability, one rule: the same hours on each of `days` (ISO weekdays, Monday 1), local to the
/// coach's zone, as "Mon to Fri, 17:00 to 20:00".
nonisolated struct WeeklyHours: Hashable, Codable, Sendable {
    let days: [Int]
    let from: ClockTime
    let to: ClockTime

    var interval: HoursInterval { HoursInterval(from: from, to: to) }

    /// What the backend accepts: at least one weekday, each a real one and named once, and valid hours.
    var isValid: Bool {
        !days.isEmpty && Set(days).count == days.count && days.allSatisfy(AppConfig.Coaches.weekdays.contains)
            && interval.isValid
    }
}

nonisolated extension [WeeklyHours] {
    /// The general hours of a weekday (ISO, Monday 1), the rules that name it merged.
    func hours(onWeekday weekday: Int) -> [HoursInterval] {
        filter { $0.days.contains(weekday) }.map(\.interval).merged
    }

    /// The weekdays with general hours, Monday first: `Coach.availableDays`.
    var availableDays: [Int] {
        AppConfig.Coaches.weekdays.filter { !hours(onWeekday: $0).isEmpty }
    }
}
