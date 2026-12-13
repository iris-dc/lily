import Foundation

/// Seven consecutive days of the device's calendar: the columns of a week grid, the instants they cover, and which
/// of the coach's dates to ask the backend for. The coach's zone may differ from the device's, so a week of the
/// device can touch eight of the coach's dates.
nonisolated struct WeekSpan: Hashable, Sendable {
    /// The week's first day, in `zone`.
    let first: CalendarDay
    /// The zone the week is drawn in: the device's.
    let zone: TimeZone

    init(first: CalendarDay, zone: TimeZone) {
        self.first = first
        self.zone = zone
    }

    /// The week that holds `date`, from the calendar's first weekday (Monday in most of Europe, Sunday in the US).
    init(containing date: Date, calendar: Calendar) {
        let start = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
        self.init(first: CalendarDay(start, in: calendar.timeZone), zone: calendar.timeZone)
    }

    var days: [CalendarDay] { (0..<AppConfig.Coaches.weekLength).map(first.adding(days:)) }
    var start: Date { first.start(in: zone) }
    /// The first instant after the week.
    var end: Date { first.adding(days: AppConfig.Coaches.weekLength).start(in: zone) }
    var next: WeekSpan { WeekSpan(first: first.adding(days: AppConfig.Coaches.weekLength), zone: zone) }
    var previous: WeekSpan { WeekSpan(first: first.adding(days: -AppConfig.Coaches.weekLength), zone: zone) }

    func contains(_ date: Date) -> Bool {
        start <= date && date < end
    }

    /// The `from` and `days` of a slots or schedule request that covers the week: the coach's dates from the one the
    /// week begins on to the one its last instant falls on.
    func query(in coachZone: TimeZone) -> (from: CalendarDay, days: Int) {
        let from = CalendarDay(start, in: coachZone)
        let last = CalendarDay(end.addingTimeInterval(-1), in: coachZone)
        return (from, from.days(until: last) + 1)
    }
}

/// A week as the grid draws it, in the device's zone: seven day columns, the time-of-day rows that hold anything, and
/// what stands in each cell. Built from a slots answer for someone booking (free and taken starts) or from the
/// caller's own schedule (open half hours, requested and booked ones, and the ones a proposed new time holds).
/// Every cell keeps its instant, so a tap is
/// answered in the coach's zone whatever zone the grid was drawn in. Both grids follow one rule for their rows:
/// the hours that hold something are drawn, and the hours between them are one marked gap (`lines`).
nonisolated struct WeekGrid: Hashable, Sendable {
    enum Cell: Hashable, Sendable {
        /// Nothing here: outside the hours, or a time the day does not have.
        case closed
        /// A start that can be asked for.
        case free(startsAt: Date)
        /// A start inside the hours that is held, too soon or too far ahead.
        case taken(startsAt: Date)
        /// On the coach's own grid: an open half hour nobody asked for.
        case open(startsAt: Date)
        /// On the coach's own grid: a half hour of a request waiting for an answer.
        case requested(Booking, startsAt: Date)
        /// On the coach's own grid: a half hour of a confirmed session.
        case booked(Booking, startsAt: Date)
        /// On the coach's own grid: a half hour the new time proposed for a booking holds until it is answered.
        /// Nobody else can ask for it, and the booking's own half hours stand as they did.
        case proposed(Booking, startsAt: Date)

        var startsAt: Date? {
            switch self {
            case .closed: nil
            case .free(let date), .taken(let date), .open(let date): date
            case .requested(_, let date), .booked(_, let date), .proposed(_, let date): date
            }
        }

        var booking: Booking? {
            switch self {
            case .requested(let booking, _), .booked(let booking, _), .proposed(let booking, _): booking
            case .closed, .free, .taken, .open: nil
            }
        }

        /// The booking a tap on the cell leads to on the Coaching pane, where something about it waits: a
        /// request for its answer, a proposed time for the answer to it.
        var waitingBooking: Booking? {
            switch self {
            case .requested(let booking, _), .proposed(let booking, _): booking
            case .closed, .free, .taken, .open, .booked: nil
            }
        }
    }

    struct Day: Hashable, Identifiable, Sendable {
        let date: CalendarDay
        /// The instant the day begins on the device, for the column's weekday and date.
        let start: Date

        var id: CalendarDay { date }
    }

    private struct Position: Hashable, Sendable {
        let day: Int
        let row: ClockTime
    }

    /// One line of the grid as it is drawn: a row of cells, or the mark of the hours two rows skip.
    enum Line: Hashable, Sendable {
        case row(ClockTime)
        /// The first and the last time of day the gap leaves out.
        case gap(ClosedRange<ClockTime>)
    }

    /// The rows the coach's own grid draws beside the ones that hold something: `margin` minutes around every
    /// time that does, so a stretch is lengthened by a tap, and the ranges the coach asked to see whole. A week
    /// that holds nothing shows `whole`, so there is something to open.
    struct EditorRows: Hashable, Sendable {
        let whole: ClosedRange<ClockTime>
        let margin: Int
        var expanded: [ClosedRange<ClockTime>] = []

        func rows(around occupied: Set<ClockTime>, step: Int) -> Set<ClockTime> {
            guard !occupied.isEmpty else { return Self.steps(of: whole, by: step) }
            var rows = occupied
            let day = 0..<ClockTime.minutesPerDay
            for time in occupied {
                for offset in stride(from: step, through: margin, by: step) {
                    for minutes in [time.minutes - offset, time.minutes + offset] where day.contains(minutes) {
                        rows.insert(ClockTime(minutes: minutes))
                    }
                }
            }
            expanded.forEach { rows.formUnion(Self.steps(of: $0, by: step)) }
            return rows
        }

        private static func steps(of range: ClosedRange<ClockTime>, by step: Int) -> Set<ClockTime> {
            Set(stride(from: range.lowerBound.minutes, through: range.upperBound.minutes, by: step).map(ClockTime.init(minutes:)))
        }
    }

    let span: WeekSpan
    let days: [Day]
    /// The minutes between two rows that follow each other.
    let stepMinutes: Int
    /// The times of day that hold a cell on any day, earliest first, with the editor's rows on the coach's grid.
    let rows: [ClockTime]
    private let cells: [Position: Cell]

    /// The grid someone booking picks a start from: every start of the answer that falls in the week, up to
    /// `horizon`. A start past it is not held by anyone: it cannot be asked for yet, and drawn as taken it made
    /// the coach look booked out.
    init(slots: [CoachSlot], span: WeekSpan, horizon: Date = .distantFuture) {
        let entries = slots.filter { $0.startsAt <= horizon }.map {
            ($0.startsAt, $0.free ? Cell.free(startsAt: $0.startsAt) : Cell.taken(startsAt: $0.startsAt))
        }
        self.init(span: span, entries: Dictionary(entries, uniquingKeysWith: { first, _ in first }), editor: nil)
    }

    /// The coach's own grid: the open half hours of each date, with the half hours a proposed new time holds
    /// over them, and over both the half hours of the pending and approved bookings themselves, so a session
    /// keeps every half hour of its own whatever is proposed for it. `editor` adds the rows the coach can open
    /// beside them.
    init(schedule: CoachSchedule, span: WeekSpan, now: Date, editor: EditorRows? = nil) {
        let step = schedule.stepMinutes > 0 ? schedule.stepMinutes : AppConfig.Coaches.slotStepMinutes
        var entries: [Date: Cell] = [:]
        for day in schedule.days {
            let open = SlotCalendar.starts(in: day.hours, on: day.date, zone: schedule.zone, minutes: step, stepMinutes: step)
            for instant in open {
                entries[instant] = .open(startsAt: instant)
            }
        }
        for booking in schedule.bookings {
            guard let proposal = booking.standingProposal(now: now) else { continue }
            for instant in SlotCalendar.halfHours(from: proposal.startsAt, minutes: booking.offer.minutes, stepMinutes: step) {
                entries[instant] = .proposed(booking, startsAt: instant)
            }
        }
        for booking in schedule.bookings where booking.holdsTime(now: now) {
            for instant in SlotCalendar.halfHours(from: booking.startsAt, minutes: booking.offer.minutes, stepMinutes: step) {
                entries[instant] = booking.status == .approved
                    ? .booked(booking, startsAt: instant)
                    : .requested(booking, startsAt: instant)
            }
        }
        self.init(span: span, entries: entries, editor: editor, step: step)
    }

    /// A week nothing is known of yet: its seven days and no cell, for the head a page draws before the answer.
    init(span: WeekSpan) {
        self.init(span: span, entries: [:], editor: nil)
    }

    /// Places every instant of the week on its day and time of day in the span's zone. Two instants that show the
    /// same time on one day (the hour a clock change repeats) share a cell, which keeps the earlier one.
    private init(span: WeekSpan, entries: [Date: Cell], editor: EditorRows?, step: Int = AppConfig.Coaches.slotStepMinutes) {
        let calendar = Self.calendar(in: span.zone)
        var cells: [Position: Cell] = [:]
        for (instant, cell) in entries.sorted(by: { $0.key < $1.key }) where span.contains(instant) {
            let position = Position(day: span.first.days(until: CalendarDay(instant, in: span.zone)),
                                    row: ClockTime(instant, calendar: calendar))
            if cells[position] == nil { cells[position] = cell }
        }
        self.span = span
        self.cells = cells
        days = span.days.map { Day(date: $0, start: $0.start(in: span.zone)) }
        let occupied = Set(cells.keys.map(\.row))
        rows = (editor?.rows(around: occupied, step: step) ?? occupied).sorted()
        stepMinutes = step
    }

    /// The rows in order, with a gap wherever they skip a step or more. `range` adds the hours it covers before
    /// the first row and after the last: on the coach's grid those can be opened too. Rows less than a step apart
    /// (a device a quarter hour off the coach's zone beside rows drawn on the half hours) follow each other.
    func lines(within range: ClosedRange<ClockTime>? = nil) -> [Line] {
        var lines: [Line] = []
        var next = range?.lowerBound.minutes
        for row in rows {
            if let next, row.minutes - stepMinutes >= next {
                lines.append(.gap(ClockTime(minutes: next)...ClockTime(minutes: row.minutes - stepMinutes)))
            }
            lines.append(.row(row))
            next = row.minutes + stepMinutes
        }
        if let range, let next, !rows.isEmpty, next <= range.upperBound.minutes {
            lines.append(.gap(ClockTime(minutes: next)...range.upperBound))
        }
        return lines
    }

    /// No day of the week holds a cell.
    var isEmpty: Bool { cells.isEmpty }

    func cell(day: Int, row: ClockTime) -> Cell {
        cells[Position(day: day, row: row)] ?? .closed
    }

    /// Whether the day holds any cell: a day without one is drawn as off.
    func hasCells(onDay day: Int) -> Bool {
        cells.keys.contains { $0.day == day }
    }

    /// Whether `start` is a start of this week that can still be asked for: how a choice made earlier is judged
    /// against a newer answer.
    func isFree(_ start: Date) -> Bool {
        guard span.contains(start) else { return false }
        let position = Position(day: span.first.days(until: CalendarDay(start, in: span.zone)),
                                row: ClockTime(start, calendar: Self.calendar(in: span.zone)))
        return cells[position] == .free(startsAt: start)
    }

    /// The instant a cell stands for, drawn or closed: what a tap on a closed cell opens. `nil` for a day outside
    /// the week or a time that day does not have.
    func instant(day: Int, row: ClockTime) -> Date? {
        if let drawn = cell(day: day, row: row).startsAt { return drawn }
        guard days.indices.contains(day) else { return nil }
        return days[day].date.instant(at: row, in: span.zone)
    }

    private static func calendar(in zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }
}

nonisolated extension CoachSchedule {
    /// One tap on the coach's grid: the date the instant falls on in the coach's zone, and that date's hours with
    /// the half hour opened or closed, ready to be sent as its override. `nil` for a date the schedule does not hold.
    func toggling(_ instant: Date) -> (date: CalendarDay, hours: [HoursInterval])? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let date = CalendarDay(instant, in: zone)
        guard let day = day(date) else { return nil }
        return (date, day.hours.toggling(ClockTime(instant, calendar: calendar), step: stepMinutes))
    }
}
