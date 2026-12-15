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

    /// The weeks a page of starts pages through, in order, this one among them: from the week that holds `now`
    /// to the last that begins within the booking horizon, by the rules of `hasPrevious` and `hasNext`.
    func pageable(at now: Date, calendar: Calendar) -> [WeekSpan] {
        let current = WeekSpan(containing: now, calendar: calendar)
        var weeks = [start < current.start ? self : current]
        while let last = weeks.last, last.start < start || last.hasNext(at: now) {
            weeks.append(last.next)
        }
        return weeks
    }

    /// The chosen start where it is one of this week's; `nil` for a start chosen in another week, which is
    /// nothing this week's grid draws.
    func choice(_ start: Date?) -> Date? {
        start.flatMap { contains($0) ? $0 : nil }
    }

    /// The `from` and `days` of one slots request that covers this week and every week up to `last`: the
    /// coach's dates from the one this week begins on to the one the last instant of `last` falls on.
    func query(through last: WeekSpan, in coachZone: TimeZone) -> (from: CalendarDay, days: Int) {
        let from = CalendarDay(start, in: coachZone)
        let until = CalendarDay(last.end.addingTimeInterval(-1), in: coachZone)
        return (from, from.days(until: until) + 1)
    }

    /// Whether a clock in `other` shows another time than the week's own at either end of the week: the page
    /// then says whose clock its times are on.
    func isOnAnotherClock(than other: TimeZone) -> Bool {
        [start, end.addingTimeInterval(-1)].contains {
            zone.secondsFromGMT(for: $0) != other.secondsFromGMT(for: $0)
        }
    }
}
