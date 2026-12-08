import Foundation
import Testing
@testable import lily

/// How the booking screens word days and times: in a named language and zone, whatever the machine is set to.
struct SessionTimeFormatTests {
    private static let british = Locale(identifier: "en_GB")
    private static let american = Locale(identifier: "en_US")

    private func format(_ locale: Locale = british, in zone: TimeZone = CoachTime.berlin) -> SessionTimeFormat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.firstWeekday = 2
        return SessionTimeFormat(locale: locale, calendar: calendar)
    }

    private let start = CoachTime.instant("2026-12-08", "18:00")
    private let end = CoachTime.instant("2026-12-08", "19:00")

    @Test func aSessionReadsAsItsDayAndItsHours() {
        let text = format().session(from: start, to: end)
        #expect(text.contains("Tue") && text.contains("8") && text.contains("Dec"))
        #expect(text.contains("18:00") && text.contains("19:00"))
        #expect(format().day(start) == "Tue 8 Dec" && format().time(start) == "18:00")
    }

    /// The same instant on a device in New York is noon, and reads so.
    @Test func timesAreTheZonesOfTheCalendar() {
        let abroad = format(in: CoachTime.newYork)
        #expect(abroad.time(start) == "12:00" && abroad.cellTime(start) == "12:00")
        #expect(abroad.hours(from: start, to: end).contains("13:00"))
    }

    @Test func todayTomorrowAndYesterdayAreNamed() {
        let now = CoachTime.instant("2026-12-08", "09:00")
        #expect(format().day(start, relativeTo: now) == "Today")
        #expect(format().day(start, relativeTo: now - .day) == "Tomorrow")
        #expect(format().day(start, relativeTo: now + .day) == "Yesterday")
        #expect(format().day(start, relativeTo: now + 2 * .day) == "Tue 8 Dec")
        #expect(format().session(from: start, to: end, relativeTo: now).hasPrefix("Today, "))
    }

    /// Late evening is still today, whatever the hours between the two moments.
    @Test func aDayIsNamedByTheCalendarNotByTheHoursBetween() {
        let lateToday = CoachTime.instant("2026-12-08", "23:30")
        #expect(format().day(start, relativeTo: lateToday) == "Today")
        #expect(format().day(CoachTime.instant("2026-12-09", "00:30"), relativeTo: lateToday) == "Tomorrow")
    }

    @Test func aWeekReadsFromItsFirstDayToItsLast() {
        let week = format().week(WeekSpan(first: CoachTime.day("2026-12-07"), zone: CoachTime.berlin))
        #expect(week.contains("7") && week.contains("13") && week.contains("Dec") && !week.contains("14"))
        let acrossMonths = format().week(WeekSpan(first: CoachTime.day("2026-12-28"), zone: CoachTime.berlin))
        #expect(acrossMonths.contains("28") && acrossMonths.contains("Dec") && acrossMonths.contains("Jan"))
    }

    @Test func aColumnIsNamedByItsWeekdayAndDate() {
        #expect(format().weekday(start) == "Tue" && format().dayOfMonth(start) == "8")
    }

    /// A twelve-hour clock leaves the half of the day to the row, so a cell's time still fits its column.
    @Test func aTwelveHourClockSplitsTheTimeBetweenTheRowAndTheCell() {
        let day = CoachTime.day("2026-12-08")
        #expect(format().cellTime(start) == "18:00" && format().rowTime(CoachTime.time("18:00"), on: day) == "18:00")

        let twelve = format(Self.american)
        #expect(twelve.cellTime(start) == "6:00")
        let row = twelve.rowTime(CoachTime.time("18:00"), on: day)
        #expect(row.hasPrefix("6") && row.contains("PM") && !row.contains(":"))
        #expect(twelve.rowTime(CoachTime.time("18:45"), on: day) == "6:45", "a row off the hour keeps its minutes")
    }

    @Test func theZoneIsNamedAsAPersonWould() {
        #expect(format().zoneName == "Central European Time")
        #expect(format(in: CoachTime.newYork).zoneName == "Eastern Time")
    }
}
