import Foundation
import Testing
@testable import lily

/// What the slot rules ask of a booking's new time, beside what they ask of a fresh request: the same holds and
/// the same horizon, a start that lies ahead, and no lead.
struct SlotCalendarNewTimeTests {
    /// Monday, Tuesday and Thursday evenings.
    private static let weekly = [WeeklyHours.fixture(days: [1, 2, 4], from: 16, to: 21)]

    private func calendar(held: Set<Date> = []) -> SlotCalendar {
        SlotCalendar(zone: CoachTime.berlin, weeklyHours: Self.weekly, overrides: [:], held: held)
    }

    private func monday(_ time: String) -> Date {
        CoachTime.instant("2026-12-07", time)
    }

    private func tuesday(_ time: String) -> Date {
        CoachTime.instant("2026-12-08", time)
    }

    /// Half an hour ahead is too soon for a fresh request and open to a session that moves; the moment a start
    /// comes it is none, and the horizon is the same for both.
    @Test func aNewTimeOwesNoLeadAndMustLieAheadInsideTheHorizon() {
        let calendar = calendar()
        let now = monday("15:30")

        #expect(calendar.isOpen(monday("16:00"), minutes: 60, now: now))
        #expect(!calendar.isFree(monday("16:00"), minutes: 60, now: now), "the lead a fresh request owes")
        #expect(calendar.isOpen(monday("16:00"), minutes: 60, now: monday("16:00") - 1))
        #expect(!calendar.isOpen(monday("16:00"), minutes: 60, now: monday("16:00")), "not ahead")
        #expect(!calendar.isOpen(monday("16:00"), minutes: 60, now: monday("17:00")), "already past")
        let horizon = now + AppConfig.Coaches.bookingHorizon
        #expect(calendar.isOpen(horizon, minutes: 60, now: now) && !calendar.isOpen(horizon + .minute, minutes: 60, now: now))
    }

    /// A held half hour stands in the way of a new time as of a request, judged by overlap; without the hold
    /// the same starts are open.
    @Test func aHeldHalfHourStandsInTheWayOfANewTime() {
        let held = Set(SlotCalendar.halfHours(from: tuesday("18:00"), minutes: 60))
        let calendar = calendar(held: held)
        let now = monday("10:00")

        for start in ["17:30", "18:00", "18:30"].map(tuesday) {
            #expect(!calendar.isUnheld(start, minutes: 60), "\(start) runs into the held hour")
            #expect(!calendar.isOpen(start, minutes: 60, now: now) && !calendar.isFree(start, minutes: 60, now: now))
            #expect(self.calendar().isOpen(start, minutes: 60, now: now), "\(start) without the hold")
        }
        for start in ["17:00", "19:00"].map(tuesday) {
            #expect(calendar.isUnheld(start, minutes: 60) && calendar.isOpen(start, minutes: 60, now: now), "\(start)")
        }
        #expect(calendar.isUnheld(tuesday("17:45"), minutes: 15), "it ends as the held half hour begins")
        #expect(!calendar.isUnheld(tuesday("17:45"), minutes: 30), "a quarter into the held half hour")
    }
}
