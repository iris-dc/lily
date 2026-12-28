import Foundation
import Testing
@testable import lily

/// The dates changed on the coach's schedule page while their writes are out, as a value over a week's answer.
struct PendingScheduleEditsTests {
    private static let week = CoachTime.day("2026-12-07")
    private static let tuesday = CoachTime.day("2026-12-08")
    private static let wednesday = CoachTime.day("2026-12-09")

    private static func day(_ date: CalendarDay, _ from: String, _ to: String, overridden: Bool = true) -> ScheduleDay {
        ScheduleDay(date: date, hours: [HoursInterval(from, to)], overridden: overridden)
    }

    private static let stored = CoachSchedule(timeZone: "Europe/Berlin",
                                              stepMinutes: AppConfig.Coaches.slotStepMinutes,
                                              days: [day(tuesday, "09:00", "12:00", overridden: false),
                                                     day(wednesday, "09:00", "12:00", overridden: false)],
                                              bookings: [])

    @Test func editsAreDrawnOverTheirOwnWeekInTheOrderTheyWereMade() {
        var edits = PendingScheduleEdits()
        let first = edits.add(Self.day(Self.tuesday, "09:00", "11:00"), in: Self.week, over: Self.stored)
        let second = edits.add(Self.day(Self.tuesday, "09:00", "10:00"), in: Self.week, over: Self.stored)

        #expect(first.base == Self.stored.day(Self.tuesday) && second.base == first.day, "each stands on what was drawn")
        #expect(edits.applied(to: Self.stored, of: Self.week).day(Self.tuesday) == second.day)
        #expect(edits.applied(to: Self.stored, of: Self.week).day(Self.wednesday) == Self.stored.day(Self.wednesday))
        #expect(edits.applied(to: Self.stored, of: Self.week.adding(days: 7)) == Self.stored, "another week draws none")
    }

    @Test func anEditThatIsRemovedLeavesTheAnswerAsItWas() {
        var edits = PendingScheduleEdits()
        let edit = edits.add(Self.day(Self.tuesday, "09:00", "11:00"), in: Self.week, over: Self.stored)
        #expect(edits.holds(edit))

        edits.remove(edit)

        #expect(!edits.holds(edit) && edits.applied(to: Self.stored, of: Self.week) == Self.stored)
    }

    /// A fresh answer keeps the edits computed over its hours and takes out a date's whole chain once its first
    /// edit stands on other hours; another date and another week are left alone.
    @Test func aFreshAnswerTakesOutTheEditsThatDoNotStandOnIt() {
        var edits = PendingScheduleEdits()
        let first = edits.add(Self.day(Self.tuesday, "09:00", "11:00"), in: Self.week, over: Self.stored)
        let second = edits.add(Self.day(Self.tuesday, "09:00", "10:00"), in: Self.week, over: Self.stored)
        let other = edits.add(Self.day(Self.wednesday, "10:00", "12:00"), in: Self.week, over: Self.stored)
        let elsewhere = edits.add(Self.day(Self.tuesday.adding(days: 7), "09:00", "10:00"),
                                  in: Self.week.adding(days: 7),
                                  over: Self.stored)

        #expect(edits.removeEdits(of: Self.week, notStandingOn: Self.stored).isEmpty, "the same hours: all stand")
        let landed = Self.stored.replacing(first.day)
        #expect(edits.removeEdits(of: Self.week, notStandingOn: landed) == [first], "the first landed: the second stands on it")
        #expect(edits.holds(second) && edits.holds(other))

        let changed = Self.stored.replacing(Self.day(Self.tuesday, "08:00", "12:00", overridden: false))
        #expect(edits.removeEdits(of: Self.week, notStandingOn: changed) == [second])
        #expect(edits.edits == [other, elsewhere])
    }
}
