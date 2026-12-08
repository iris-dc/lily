import Foundation
import Testing
@testable import lily

/// `ClockTime` and `CalendarDay`: the wire spellings, and the conversions that name a zone.
struct CoachTimeValuesTests {
    @Test func aClockTimeReadsAndWritesHoursAndMinutes() throws {
        #expect(ClockTime(wireText: "09:05")?.minutes == 545)
        #expect(ClockTime(wireText: "00:00") == .midnight && ClockTime(wireText: "24:00") == .endOfDay)
        #expect(ClockTime(hour: 17, minute: 30).wireText == "17:30" && ClockTime(minutes: 5).wireText == "00:05")
        for unreadable in ["9:00", "24:30", "12:60", "ab:cd", "1200", "12:00:00", "", "-1:00"] {
            #expect(ClockTime(wireText: unreadable) == nil, "\(unreadable)")
        }
        #expect(ClockTime(hour: 23).adding(minutes: 90) == .endOfDay, "arithmetic never leaves the day")
        #expect(ClockTime(hour: 16) < ClockTime(hour: 16, minute: 30))
        #expect(ClockTime(hour: 16, minute: 30).isOn(step: 30) && !ClockTime(hour: 16, minute: 15).isOn(step: 30))
    }

    @Test func aClockTimeTravelsAsOneString() throws {
        let decoded = try ContractSamples.decode([ClockTime].self, from: #"["07:00","21:30"]"#)
        #expect(decoded == [ClockTime(hour: 7), ClockTime(hour: 21, minute: 30)])
        let encoded = try #require(String(bytes: try APIJSONCoding.makeEncoder().encode(decoded), encoding: .utf8))
        #expect(encoded == #"["07:00","21:30"]"#)
        #expect(throws: DecodingError.self) { try ContractSamples.decode([ClockTime].self, from: #"["7pm"]"#) }
    }

    @Test func aCalendarDayReadsAndWritesADate() throws {
        let day = try #require(CalendarDay(wireText: "2026-12-08"))
        #expect(day == CalendarDay(year: 2026, month: 12, day: 8) && day.wireText == "2026-12-08")
        for unreadable in ["2027-02-30", "2026-13-01", "2026-12-8", "26-12-08", "2026/12/08", "", "2026-12-08T10:00"] {
            #expect(CalendarDay(wireText: unreadable) == nil, "\(unreadable)")
        }
        let decoded = try ContractSamples.decode([CalendarDay].self, from: #"["2026-12-08"]"#)
        #expect(decoded == [day])
        #expect(String(bytes: try APIJSONCoding.makeEncoder().encode(decoded), encoding: .utf8) == #"["2026-12-08"]"#)
        #expect(throws: DecodingError.self) { try ContractSamples.decode([CalendarDay].self, from: #"["tomorrow"]"#) }
    }

    /// ISO weekdays, Monday 1: what `WeeklyHours.days` counts in.
    @Test func weekdaysAndDayArithmeticNeedNoZone() {
        #expect(CoachTime.day("2026-12-07").weekday == 1 && CoachTime.day("2026-12-08").weekday == 2)
        #expect(CoachTime.day("2026-12-12").weekday == 6 && CoachTime.day("2026-12-13").weekday == 7)
        #expect(CoachTime.day("2026-12-31").adding(days: 1) == CoachTime.day("2027-01-01"))
        #expect(CoachTime.day("2027-03-01").adding(days: -1) == CoachTime.day("2027-02-28"))
        #expect(CoachTime.day("2026-12-08").days(until: CoachTime.day("2027-01-07")) == 30)
        #expect(CoachTime.day("2026-12-08").days(until: CoachTime.day("2026-12-01")) == -7)
        #expect(CoachTime.day("2026-12-08") < CoachTime.day("2027-01-01"))
        #expect(CoachTime.day("2026-11-30") < CoachTime.day("2026-12-01"))
    }

    /// One instant is two dates: half past midnight in Berlin is still the evening before in New York.
    @Test func theDayOfAnInstantDependsOnTheZone() throws {
        let instant = try #require(APIJSONCoding.parseInstant("2026-12-08T23:30:00Z"))
        #expect(CalendarDay(instant, in: CoachTime.berlin) == CoachTime.day("2026-12-09"))
        #expect(CalendarDay(instant, in: CoachTime.newYork) == CoachTime.day("2026-12-08"))
        #expect(CoachTime.day("2026-12-08").start(in: CoachTime.berlin) == CoachTime.utc("2026-12-07T23:00:00Z"))
        #expect(CoachTime.day("2026-12-08").start(in: CoachTime.newYork) == CoachTime.utc("2026-12-08T05:00:00Z"))
        #expect(ClockTime(instant, calendar: Self.calendar(in: CoachTime.kathmandu)) == ClockTime(hour: 5, minute: 15))
    }

    /// Berlin, 28 March 2027: the clocks go from 02:00 to 03:00, so 02:30 never happens.
    @Test func aTimeTheClocksSkipIsNoInstant() {
        let day = CoachTime.day("2027-03-28")
        #expect(day.instant(at: CoachTime.time("01:30"), in: CoachTime.berlin) == CoachTime.utc("2027-03-28T00:30:00Z"))
        #expect(day.instant(at: CoachTime.time("02:00"), in: CoachTime.berlin) == nil)
        #expect(day.instant(at: CoachTime.time("02:30"), in: CoachTime.berlin) == nil)
        #expect(day.instant(at: CoachTime.time("03:00"), in: CoachTime.berlin) == CoachTime.utc("2027-03-28T01:00:00Z"))
        #expect(day.instant(at: CoachTime.time("02:30"), in: CoachTime.newYork) != nil, "New York skips another night")
    }

    /// Berlin, 31 October 2027: the clocks go back from 03:00 to 02:00, so 02:30 happens twice; the first one answers.
    @Test func aTimeTheClocksRepeatAnswersItsFirstOccurrence() {
        let day = CoachTime.day("2027-10-31")
        #expect(day.instant(at: CoachTime.time("02:30"), in: CoachTime.berlin) == CoachTime.utc("2027-10-31T00:30:00Z"))
        #expect(day.instant(at: CoachTime.time("03:00"), in: CoachTime.berlin) == CoachTime.utc("2027-10-31T02:00:00Z"))
    }

    /// What an end of an hours interval stands for: the time itself, the moment the clocks jump for one they skip,
    /// the first of two for one they repeat, and the next midnight for the day's end.
    @Test func anEndOfAnIntervalIsAlwaysAMoment() throws {
        let spring = CoachTime.day("2027-03-28")
        let jump = CoachTime.utc("2027-03-28T01:00:00Z")
        #expect(spring.moment(of: CoachTime.time("01:30"), in: CoachTime.berlin) == CoachTime.utc("2027-03-28T00:30:00Z"))
        #expect(spring.moment(of: CoachTime.time("02:00"), in: CoachTime.berlin) == jump)
        #expect(spring.moment(of: CoachTime.time("02:30"), in: CoachTime.berlin) == jump)
        #expect(spring.moment(of: CoachTime.time("03:00"), in: CoachTime.berlin) == jump)
        let autumn = CoachTime.day("2027-10-31")
        #expect(autumn.moment(of: CoachTime.time("02:30"), in: CoachTime.berlin) == CoachTime.utc("2027-10-31T00:30:00Z"))
        #expect(autumn.moment(of: .endOfDay, in: CoachTime.berlin) == CoachTime.day("2027-11-01").start(in: CoachTime.berlin))
        let beirut = try #require(TimeZone(identifier: "Asia/Beirut"))
        let firstInstant = CoachTime.utc("2027-03-27T22:00:00Z")
        #expect(spring.moment(of: .midnight, in: beirut) == firstInstant, "midnight itself is skipped there")
        #expect(spring.moment(of: CoachTime.time("00:30"), in: beirut) == firstInstant)
    }

    /// The end of a day is the start of the next, and a day begins where its zone lets it: Beirut skips midnight on
    /// the night its clocks go forward.
    @Test func theEndOfTheDayAndASkippedMidnight() throws {
        let day = CoachTime.day("2026-12-08")
        #expect(day.instant(at: .endOfDay, in: CoachTime.berlin) == CoachTime.day("2026-12-09").start(in: CoachTime.berlin))
        let beirut = try #require(TimeZone(identifier: "Asia/Beirut"))
        let skipped = CoachTime.day("2027-03-28")
        #expect(skipped.instant(at: .midnight, in: beirut) == nil)
        #expect(skipped.start(in: beirut) == CoachTime.utc("2027-03-27T22:00:00Z"), "01:00 local, its first instant")
    }

    private static func calendar(in zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }
}
