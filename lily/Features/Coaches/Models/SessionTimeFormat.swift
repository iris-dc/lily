import Foundation

/// How the booking screens word a day, a time and a span of time: in the app's language, in the zone of the calendar
/// it is given (the device's), so a session reads the same on the grid, in the request and in My sessions.
nonisolated struct SessionTimeFormat: Sendable {
    let locale: Locale
    /// Carries the zone the times are shown in.
    let calendar: Calendar

    init(locale: Locale = AppLocale.locale, calendar: Calendar = .current) {
        self.locale = locale
        self.calendar = calendar
    }

    /// "Tue 9 Dec": the day a session is on.
    func day(_ date: Date) -> String {
        date.formatted(style.weekday(.abbreviated).day().month(.abbreviated))
    }

    /// The day as an agenda names it: "Today", "Tomorrow" and "Yesterday" for those three, the date otherwise.
    func day(_ date: Date, relativeTo now: Date) -> String {
        let (today, thatDay) = (calendar.startOfDay(for: now), calendar.startOfDay(for: date))
        guard let distance = calendar.dateComponents([.day], from: today, to: thatDay).day, abs(distance) <= 1 else {
            return day(date)
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.dateTimeStyle = .named
        formatter.formattingContext = .beginningOfSentence
        return formatter.localizedString(from: DateComponents(day: distance))
    }

    /// "18:00": a start as a sentence names it.
    func time(_ date: Date) -> String {
        date.formatted(style.hour().minute())
    }

    /// "18:00 – 19:00": a session from its start to its end.
    func hours(from start: Date, to end: Date) -> String {
        let interval = Date.IntervalFormatStyle(date: .omitted,
                                                time: .shortened,
                                                locale: locale,
                                                calendar: calendar,
                                                timeZone: calendar.timeZone)
        return interval.format(start..<max(start, end))
    }

    /// "Tue 9 Dec, 18:00 – 19:00": a whole session on one line.
    func session(from start: Date, to end: Date, relativeTo now: Date? = nil) -> String {
        let day = now.map { self.day(start, relativeTo: $0) } ?? day(start)
        return [day, hours(from: start, to: end)].joined(separator: AppBranding.Coaches.Schedule.dayTimeSeparator)
    }

    /// "8 – 14 Dec": the week a grid shows, from its first day to its last.
    func week(_ span: WeekSpan) -> String {
        let interval = Date.IntervalFormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .day()
            .month(.abbreviated)
        return interval.format(span.start..<max(span.start, span.end.addingTimeInterval(-1)))
    }

    /// "Mon": a grid column's weekday.
    func weekday(_ date: Date) -> String {
        date.formatted(style.weekday(.abbreviated))
    }

    /// "8": a grid column's day of the month.
    func dayOfMonth(_ date: Date) -> String {
        date.formatted(style.day())
    }

    /// A start inside a grid cell, where the row already says which half of the day it is: "18:00", or "6:00" on a
    /// twelve-hour clock. The twelve-hour form is put together here: asked to leave the half of the day out, the
    /// system's style pads the hour ("06:00"), which reads as six in the morning.
    func cellTime(_ date: Date) -> String {
        guard usesTwelveHourClock else { return time(date) }
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let hour = (parts.hour ?? 0) % Self.hoursPerHalfDay
        return String(format: "%d:%02d", hour == 0 ? Self.hoursPerHalfDay : hour, parts.minute ?? 0)
    }

    /// A grid row's time of day at the row's edge: "18:00", or "6 PM" on a twelve-hour clock, whose full time would
    /// not fit the column. A time of day the reference day does not have reads as the wire spells it.
    func rowTime(_ time: ClockTime, on day: CalendarDay) -> String {
        guard let instant = day.instant(at: time, in: calendar.timeZone) else { return time.wireText }
        guard usesTwelveHourClock, time.minute == 0 else { return cellTime(instant) }
        return instant.formatted(style.hour(.defaultDigits(amPM: .abbreviated)))
    }

    /// The zone the times are shown in, as a person names it ("Central European Time"); its id when it has no name.
    var zoneName: String {
        calendar.timeZone.localizedName(for: .generic, locale: locale) ?? calendar.timeZone.identifier
    }

    private static let hoursPerHalfDay = 12

    private var usesTwelveHourClock: Bool {
        locale.hourCycle == .oneToTwelve || locale.hourCycle == .zeroToEleven
    }

    private var style: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
    }
}
