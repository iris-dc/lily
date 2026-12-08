import Foundation
import Testing
@testable import lily

/// The backend's slot rules as the mock applies them: a date's hours, the starts of a session, and when one is free.
struct SlotCalendarTests {
    /// Marta's general hours: Monday, Tuesday and Thursday evenings, Saturday mornings.
    private static let weekly = [WeeklyHours.fixture(days: [1, 2, 4], from: 16, to: 21), .fixture(days: [6], from: 9, to: 14)]
    private static let tuesday = CoachTime.day("2026-12-08")
    /// Monday 7 December 2026, 10:00 in Berlin.
    private static let now = CoachTime.instant("2026-12-07", "10:00")

    private func calendar(overrides: [CalendarDay: [HoursInterval]] = [:], held: Set<Date> = []) -> SlotCalendar {
        SlotCalendar(zone: CoachTime.berlin, weeklyHours: Self.weekly, overrides: overrides, held: held)
    }

    private static func instants(_ texts: [String]) -> [Date] {
        texts.map(CoachTime.utc)
    }

    @Test func aDatesHoursAreItsOverrideOrItsWeekdaysRules() {
        let wednesday = CoachTime.day("2026-12-09")
        let calendar = calendar(overrides: [Self.tuesday: [HoursInterval("10:00", "12:00"), HoursInterval("11:00", "13:00")],
                                            CoachTime.day("2026-12-10"): []])
        #expect(calendar.hours(on: CoachTime.day("2026-12-07")) == [HoursInterval("16:00", "21:00")])
        #expect(calendar.hours(on: Self.tuesday) == [HoursInterval("10:00", "13:00")], "the override replaces the rules, merged")
        #expect(calendar.isOverridden(Self.tuesday) && !calendar.isOverridden(wednesday))
        #expect(calendar.hours(on: wednesday).isEmpty, "no rule names Wednesday")
        #expect(calendar.hours(on: CoachTime.day("2026-12-10")).isEmpty, "an empty override closes a Thursday")
        #expect(calendar.hours(on: CoachTime.day("2026-12-12")) == [HoursInterval("09:00", "14:00")])
    }

    /// The hours are the coach's wall clock; the starts travel as instants.
    @Test func startsAreTheCoachsLocalTimesAsInstants() {
        let starts = calendar().starts(on: Self.tuesday, minutes: 60)
        #expect(starts.count == 9)
        #expect(starts.first == CoachTime.utc("2026-12-08T15:00:00Z"), "16:00 in Berlin's winter")
        #expect(starts.last == CoachTime.utc("2026-12-08T19:00:00Z"), "20:00, the last hour that fits")
        #expect(calendar().starts(on: CoachTime.day("2026-12-09"), minutes: 60).isEmpty)
        #expect(calendar().isStart(CoachTime.instant("2026-12-08", "16:30"), minutes: 60))
        #expect(!calendar().isStart(CoachTime.instant("2026-12-08", "20:30"), minutes: 60), "it would run past the hours")
        #expect(!calendar().isStart(CoachTime.instant("2026-12-08", "16:10"), minutes: 60), "off the grid")
    }

    /// Every step from the interval's start while the session still fits it.
    @Test func aSessionStartsEveryStepWhileItFits() {
        let day = CoachTime.day("2026-12-08")
        func starts(_ hours: [HoursInterval], _ minutes: Int) -> [String] {
            SlotCalendar.starts(in: hours, on: day, zone: CoachTime.berlin, minutes: minutes).map { CoachTime.wallClock($0) }
        }
        let evening = [HoursInterval("16:00", "21:00")]
        #expect(starts(evening, 60) == ["16:00", "16:30", "17:00", "17:30", "18:00", "18:30", "19:00", "19:30", "20:00"])
        #expect(starts(evening, 90).last == "19:30")
        #expect(starts(evening, 45).last == "20:00", "20:15 is off the grid")
        #expect(starts(evening, 300) == ["16:00"] && starts(evening, 330).isEmpty)
        let split = [HoursInterval("09:00", "10:00"), HoursInterval("16:00", "17:00")]
        #expect(starts(split, 60) == ["09:00", "16:00"], "a session never spans two intervals")
        #expect(starts([HoursInterval("22:00", "24:00")], 60) == ["22:00", "22:30", "23:00"], "up to the day's end")
        #expect(starts(evening, 0).isEmpty)
    }

    /// A date far east of UTC begins on the UTC day before: the date is the coach's, the instant is not.
    @Test func aDateIsComputedInTheCoachsZone() throws {
        let auckland = try #require(TimeZone(identifier: "Pacific/Auckland"))
        let calendar = SlotCalendar(zone: auckland, weeklyHours: [.fixture(days: [2], from: 9, to: 10)], overrides: [:])
        let nineInAuckland = try #require(APIJSONCoding.parseInstant("2026-12-07T20:00:00Z"))
        #expect(calendar.starts(on: Self.tuesday, minutes: 60) == [nineInAuckland])
    }

    @Test func aSessionHoldsEveryHalfHourItCovers() {
        let start = CoachTime.instant("2026-12-08", "18:00")
        #expect(SlotCalendar.halfHours(from: start, minutes: 60) == [start, start + 30 * .minute])
        #expect(SlotCalendar.halfHours(from: start, minutes: 45).count == 2, "a quarter into a half hour holds all of it")
        #expect(SlotCalendar.halfHours(from: start, minutes: 90).count == 3)
        #expect(SlotCalendar.halfHours(from: start, minutes: 15).count == 1)
        #expect(SlotCalendar.halfHours(from: start, minutes: 0).isEmpty)
    }

    /// 18:00 to 19:00 is held: any session that touches either half hour is taken, the ones beside it are free.
    @Test func aStartIsTakenWhenAnyHalfHourOfItsSessionIsHeld() {
        let held = Set(SlotCalendar.halfHours(from: CoachTime.instant("2026-12-08", "18:00"), minutes: 60))
        let calendar = calendar(held: held)
        let free = { (time: String, minutes: Int) in
            calendar.isFree(CoachTime.instant("2026-12-08", time), minutes: minutes, now: Self.now)
        }
        #expect(free("17:00", 60) && free("19:00", 60))
        #expect(!free("17:30", 60) && !free("18:00", 60) && !free("18:30", 60))
        #expect(!free("17:00", 90), "its last half hour is held")
        #expect(free("17:30", 30) && !free("17:30", 45))
    }

    /// A hold is its half hour whole, judged by overlap: 45 minutes from 18:00 hold 18:00 and 18:30, and a session
    /// that ends a quarter into a held half hour is refused by it.
    @Test func aHeldHalfHourRefusesAnySessionThatOverlapsIt() {
        let held = Set(SlotCalendar.halfHours(from: CoachTime.instant("2026-12-08", "18:00"), minutes: 45))
        let calendar = calendar(held: held)
        let free = { (time: String, minutes: Int) in
            calendar.isFree(CoachTime.instant("2026-12-08", time), minutes: minutes, now: Self.now)
        }
        #expect(!free("18:30", 30), "the quarter nobody uses is held with its half hour")
        #expect(free("19:00", 60) && free("17:30", 30))
        #expect(!free("17:00", 75), "it would end at 18:15")
        #expect(free("17:45", 15), "it ends as the held half hour begins")
        #expect(!free("17:45", 30), "a quarter into the held half hour")
    }

    /// A start sooner than the lead time or past the horizon is inside the hours and not free.
    @Test func aStartTooSoonOrTooFarAheadIsNotFree() {
        let calendar = calendar()
        let monday = { (time: String) in CoachTime.instant("2026-12-07", time) }
        let now = monday("15:30")
        #expect(!calendar.isFree(monday("16:00"), minutes: 60, now: now), "half an hour ahead")
        #expect(calendar.isFree(monday("16:30"), minutes: 60, now: now), "exactly the lead time ahead")
        #expect(!calendar.isFree(monday("16:00"), minutes: 60, now: monday("17:00")), "already past")
        let horizon = now + AppConfig.Coaches.bookingHorizon
        #expect(calendar.isFree(horizon, minutes: 60, now: now) && !calendar.isFree(horizon + .minute, minutes: 60, now: now))
    }

    @Test func slotsListEveryStartOfTheRangeFreeOrNot() {
        let held = Set(SlotCalendar.halfHours(from: CoachTime.instant("2026-12-08", "18:00"), minutes: 60))
        let slots = calendar(held: held).slots(from: CoachTime.day("2026-12-07"), days: 3, minutes: 60, now: Self.now)
        #expect(slots.count == 18, "Monday and Tuesday, nine starts each; Wednesday is closed")
        #expect(slots.map(\.startsAt) == slots.map(\.startsAt).sorted())
        let taken = ["17:30", "18:00", "18:30"].map { CoachTime.instant("2026-12-08", $0) }
        #expect(slots.filter { !$0.free }.map(\.startsAt) == taken)
        #expect(calendar().slots(from: Self.tuesday, days: 0, minutes: 60, now: Self.now).isEmpty)
    }

    /// The first free start within the horizon: today's are too soon or held, so the next open date answers.
    @Test func theNextFreeStartSkipsWhatIsHeldOrTooSoon() {
        let mondayEvening = CoachTime.instant("2026-12-07", "20:30")
        #expect(calendar().nextFree(minutes: 60, now: mondayEvening) == CoachTime.instant("2026-12-08", "16:00"))
        let heldTuesday = Set(SlotCalendar.halfHours(from: CoachTime.instant("2026-12-08", "16:00"), minutes: 300))
        #expect(calendar(held: heldTuesday).nextFree(minutes: 60, now: mondayEvening) == CoachTime.instant("2026-12-10", "16:00"))
        let never = SlotCalendar(zone: CoachTime.berlin, weeklyHours: [], overrides: [:])
        #expect(never.nextFree(minutes: 60, now: Self.now) == nil)
    }

    /// Berlin, the night of 28 March 2027: 02:00 and 02:30 do not exist, so open hours from 01:00 to 04:00 give
    /// four half hours, not six, and none is a duplicate.
    @Test func theNightTheClocksGoForwardIsAnHourShorter() {
        let night = SlotCalendar(zone: CoachTime.berlin, weeklyHours: [.fixture(days: [7], from: 1, to: 4)], overrides: [:])
        let sunday = CoachTime.day("2027-03-28")
        let starts = night.starts(on: sunday, minutes: 30)
        let onTheWall = ["2027-03-28T00:00:00Z", "2027-03-28T00:30:00Z", "2027-03-28T01:00:00Z", "2027-03-28T01:30:00Z"]
        #expect(starts == Self.instants(onTheWall), "01:00, 01:30, 03:00 and 03:30 on the wall")
        #expect(night.starts(on: sunday, minutes: 60) == Array(starts.prefix(3)), "03:30 would run past 04:00")
        #expect(night.starts(on: sunday, minutes: 150).isEmpty, "the three hours on the wall are two of real time")
    }

    /// The same night: an end the clocks skip stands for the moment they jump, 03:00 on the wall.
    @Test func anEndTheClocksSkipIsTheMomentTheyJump() {
        let sunday = CoachTime.day("2027-03-28")
        func starts(_ from: String, _ to: String, _ minutes: Int) -> [Date] {
            SlotCalendar.starts(in: [HoursInterval(from, to)], on: sunday, zone: CoachTime.berlin, minutes: minutes)
        }
        let one = CoachTime.utc("2027-03-28T00:00:00Z")
        let three = CoachTime.utc("2027-03-28T01:00:00Z")
        #expect(starts("01:00", "02:30", 30) == [one, one + 30 * .minute], "closes when the clocks jump")
        #expect(starts("01:00", "03:00", 60) == [one], "one real hour: a start at 01:30 would end at 03:30")
        #expect(starts("02:30", "04:00", 30) == [three, three + 30 * .minute], "opens when the clocks jump")
        #expect(starts("02:00", "03:00", 30).isEmpty, "the whole interval was skipped")
    }

    /// Berlin, the night of 31 October 2027: 02:00 to 03:00 happens twice and is walked once per pass, so the three
    /// hours on the wall are four of real time and 02:00 and 02:30 are each offered twice, an hour apart.
    @Test func theNightTheClocksGoBackWalksTheRepeatedHourTwice() {
        let night = SlotCalendar(zone: CoachTime.berlin, weeklyHours: [.fixture(days: [7], from: 1, to: 4)], overrides: [:])
        let starts = night.starts(on: CoachTime.day("2027-10-31"), minutes: 30)
        #expect(starts == Self.instants(["2027-10-30T23:00:00Z", "2027-10-30T23:30:00Z", "2027-10-31T00:00:00Z",
                                         "2027-10-31T00:30:00Z", "2027-10-31T01:00:00Z", "2027-10-31T01:30:00Z",
                                         "2027-10-31T02:00:00Z", "2027-10-31T02:30:00Z"]))
        #expect(starts.allSatisfy { night.isStart($0, minutes: 30) })
        let early = SlotCalendar.starts(in: [HoursInterval("01:00", "02:30")],
                                        on: CoachTime.day("2027-10-31"),
                                        zone: CoachTime.berlin,
                                        minutes: 30)
        #expect(early == Array(starts.prefix(3)), "an end that occurs twice is its first occurrence")
    }

    /// The afternoon after a clock change is the same wall clock an hour of UTC earlier.
    @Test func hoursFollowTheWallClockAcrossAClockChange() {
        let hours = [WeeklyHours.fixture(days: [6, 7], from: 16, to: 17)]
        let weekend = SlotCalendar(zone: CoachTime.berlin, weeklyHours: hours, overrides: [:])
        #expect(weekend.starts(on: CoachTime.day("2027-03-27"), minutes: 60) == [CoachTime.utc("2027-03-27T15:00:00Z")])
        #expect(weekend.starts(on: CoachTime.day("2027-03-28"), minutes: 60) == [CoachTime.utc("2027-03-28T14:00:00Z")])
    }
}
