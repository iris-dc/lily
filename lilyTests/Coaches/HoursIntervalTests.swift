import Foundation
import Testing
@testable import lily

/// A day's hours as intervals: how they merge, and one tap of the coach's grid.
struct HoursIntervalTests {
    @Test func touchingAndOverlappingIntervalsMergeAndInvalidOnesDrop() {
        let hours = [HoursInterval("18:00", "21:00"), HoursInterval("09:00", "12:00"), HoursInterval("12:00", "14:00"),
                     HoursInterval("17:00", "19:00"), HoursInterval("10:00", "10:00"), HoursInterval("15:15", "16:00")]
        #expect(hours.merged == [HoursInterval("09:00", "14:00"), HoursInterval("17:00", "21:00")])
        #expect([HoursInterval]().merged.isEmpty)
        #expect(HoursInterval("21:00", "24:00").isValid && !HoursInterval("21:00", "20:00").isValid)
    }

    @Test func aHalfHourIsOpenInsideAnIntervalAndClosedAtItsEnd() {
        let hours = [HoursInterval("17:00", "19:00")]
        #expect(hours.isOpen(at: CoachTime.time("17:00")) && hours.isOpen(at: CoachTime.time("18:30")))
        #expect(!hours.isOpen(at: CoachTime.time("19:00")) && !hours.isOpen(at: CoachTime.time("16:30")))
    }

    /// One tap opens a closed half hour or closes an open one, and the list stays merged.
    @Test func togglingAHalfHourOpensClosesSplitsAndJoins() {
        let hours = [HoursInterval("17:00", "19:00")]
        #expect(hours.toggling(CoachTime.time("19:00")) == [HoursInterval("17:00", "19:30")], "opened beside: joined")
        #expect(hours.toggling(CoachTime.time("20:00")) == [HoursInterval("17:00", "19:00"), HoursInterval("20:00", "20:30")])
        #expect(hours.toggling(CoachTime.time("17:00")) == [HoursInterval("17:30", "19:00")], "closed at the edge: shorter")
        #expect(hours.toggling(CoachTime.time("18:00")) == [HoursInterval("17:00", "18:00"), HoursInterval("18:30", "19:00")])
        #expect([HoursInterval("17:00", "17:30")].toggling(CoachTime.time("17:00")).isEmpty, "the last half hour closes the day")
        #expect([HoursInterval]().toggling(CoachTime.time("23:30")) == [HoursInterval("23:30", "24:00")])
        #expect(hours.toggling(CoachTime.time("17:15")) == hours, "a time off the grid changes nothing")
    }

    @Test func weeklyRulesGiveEachWeekdayItsMergedHours() {
        let rules = [WeeklyHours.fixture(days: [1, 2, 4], from: 16, to: 21), .fixture(days: [6], from: 9, to: 14),
                     .fixture(days: [2], from: 20, to: 22)]
        #expect(rules.hours(onWeekday: 1) == [HoursInterval("16:00", "21:00")])
        #expect(rules.hours(onWeekday: 2) == [HoursInterval("16:00", "22:00")], "two rules on one day merge")
        #expect(rules.hours(onWeekday: 3).isEmpty && rules.hours(onWeekday: 6) == [HoursInterval("09:00", "14:00")])
        #expect(rules.availableDays == [1, 2, 4, 6])
    }

    @Test func aWeeklyRuleNeedsRealWeekdaysNamedOnceAndValidHours() {
        #expect(WeeklyHours.fixture().isValid)
        #expect(!WeeklyHours.fixture(days: []).isValid && !WeeklyHours.fixture(days: [0, 1]).isValid)
        #expect(!WeeklyHours.fixture(days: [8]).isValid && !WeeklyHours.fixture(days: [1, 1]).isValid)
        #expect(!WeeklyHours.fixture(from: 21, to: 17).isValid)
        #expect(!WeeklyHours(days: [1], from: ClockTime(hour: 17, minute: 15), to: ClockTime(hour: 18)).isValid)
    }
}
