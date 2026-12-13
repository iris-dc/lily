import Foundation

/// What a page of starts asks of the week it shows: which weeks lie around it, and whose clock its times are on.
nonisolated extension WeekSpan {
    /// Whether the week before can be shown: never one before the week that holds `now`.
    func hasPrevious(at now: Date, calendar: Calendar) -> Bool {
        start > WeekSpan(containing: now, calendar: calendar).start
    }

    /// Whether the week after can be shown: never one that begins past the booking horizon, where nothing
    /// could be asked for.
    func hasNext(at now: Date) -> Bool {
        next.start <= now.addingTimeInterval(AppConfig.Coaches.bookingHorizon)
    }

    /// Whether a clock in `other` shows another time than the week's own at either end of the week: the page
    /// then says whose clock its times are on.
    func isOnAnotherClock(than other: TimeZone) -> Bool {
        [start, end.addingTimeInterval(-1)].contains {
            zone.secondsFromGMT(for: $0) != other.secondsFromGMT(for: $0)
        }
    }
}
