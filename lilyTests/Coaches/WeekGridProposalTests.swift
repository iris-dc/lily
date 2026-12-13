import Foundation
import Testing
@testable import lily

/// The half hours a proposed new time holds on the coach's own grid: marked as proposed, beside the booking's own
/// half hours, for as long as the proposal stands.
@MainActor
struct WeekGridProposalTests {
    /// The week of Monday 7 December 2026; the clock stands at that Monday's noon.
    private static let monday = CoachTime.day("2026-12-07")
    nonisolated private static let now = CoachTime.instant("2026-12-07", "12:00")
    nonisolated private static let tuesdayAtSix = CoachTime.instant("2026-12-08", "18:00")
    nonisolated private static let wednesdayAtSix = CoachTime.instant("2026-12-09", "18:00")
    private static let halfHour: TimeInterval = 30 * .minute

    /// The coach's week with Tuesday and Wednesday open from 17:00 to 20:00 and `bookings` in its range.
    private func grid(_ bookings: [Booking], now: Date = Self.now) -> WeekGrid {
        let days = ["2026-12-08", "2026-12-09"].map {
            ScheduleDay(date: CoachTime.day($0), hours: [HoursInterval("17:00", "20:00")], overridden: false)
        }
        let schedule = CoachSchedule(timeZone: "Europe/Berlin", stepMinutes: 30, days: days, bookings: bookings)
        return WeekGrid(schedule: schedule, span: WeekSpan(first: Self.monday, zone: CoachTime.berlin), now: now)
    }

    /// What stands on Tuesday (`day` 1) or Wednesday (`day` 2) at `time`.
    private func cell(_ grid: WeekGrid, day: Int, _ time: String) -> WeekGrid.Cell {
        grid.cell(day: day, row: CoachTime.time(time))
    }

    /// An hour at 18:00 on `day`, confirmed the day before the clock.
    private func session(_ id: String = "session", on day: String = "2026-12-08") -> Booking {
        Booking.fixture(id: id, startsAt: CoachTime.instant(day, "18:00")).approving(at: Self.now - .day)
    }

    /// The proposed hour reads as held and is marked as proposed; the hours around it stay open, and the
    /// session keeps its own half hours. A tap on a proposed half hour leads to the booking, one on the
    /// session's own leads nowhere.
    @Test func aProposedTimeHoldsItsHalfHoursBesideTheSessionsOwn() {
        let moving = session().proposed(by: .booker)
        let week = grid([moving])

        #expect(cell(week, day: 2, "18:00") == .proposed(moving, startsAt: Self.wednesdayAtSix))
        #expect(cell(week, day: 2, "18:30") == .proposed(moving, startsAt: Self.wednesdayAtSix + Self.halfHour))
        #expect(cell(week, day: 2, "17:30") == .open(startsAt: Self.wednesdayAtSix - Self.halfHour))
        #expect(cell(week, day: 2, "19:00") == .open(startsAt: Self.wednesdayAtSix + .hour))
        #expect(cell(week, day: 1, "18:00") == .booked(moving, startsAt: Self.tuesdayAtSix), "the session's own stand")
        #expect(cell(week, day: 1, "18:30") == .booked(moving, startsAt: Self.tuesdayAtSix + Self.halfHour))
        #expect(cell(week, day: 2, "18:00").waitingBooking == moving && cell(week, day: 1, "18:00").waitingBooking == nil)
    }

    /// A request for which the coach proposed another time holds both: its own half hours as requested, the
    /// proposed ones as proposed, whoever proposed.
    @Test func aRequestHoldsItsOwnTimeAndTheOneProposedForIt() {
        let request = Booking.fixture(id: "request", startsAt: Self.tuesdayAtSix).proposed(by: .coach)
        let week = grid([request])

        #expect(cell(week, day: 1, "18:00") == .requested(request, startsAt: Self.tuesdayAtSix))
        #expect(cell(week, day: 2, "18:00") == .proposed(request, startsAt: Self.wednesdayAtSix))
        #expect(cell(week, day: 2, "18:30").booking == request)
    }

    /// Where the proposed time overlaps the session's own, the session keeps every half hour it has: only the
    /// half hour the proposal adds is marked as proposed.
    @Test func aSessionKeepsItsOwnHalfHoursWhereTheProposedTimeOverlapsThem() {
        let nudged = session().proposed(by: .coach, movingBy: Self.halfHour)
        let week = grid([nudged])

        #expect(cell(week, day: 1, "18:00") == .booked(nudged, startsAt: Self.tuesdayAtSix))
        #expect(cell(week, day: 1, "18:30") == .booked(nudged, startsAt: Self.tuesdayAtSix + Self.halfHour))
        #expect(cell(week, day: 1, "19:00") == .proposed(nudged, startsAt: Self.tuesdayAtSix + .hour))
        #expect(cell(week, day: 1, "19:30") == .open(startsAt: Self.tuesdayAtSix + .hour + Self.halfHour))
    }

    /// A proposed time holds nothing once its start has passed. A booking the schedule lists for its proposed
    /// start alone, its own start being another week's, marks that start and nothing else.
    @Test func aProposalThatPassedHoldsNothingAndOneFromAnotherWeekStandsAlone() {
        let earlier = session(on: "2026-12-09").proposed(by: .booker, movingBy: -1 * .day)
        #expect(cell(grid([earlier]), day: 1, "18:00") == .proposed(earlier, startsAt: Self.tuesdayAtSix))
        let lapsed = grid([earlier], now: Self.tuesdayAtSix)
        #expect(cell(lapsed, day: 1, "18:00") == .open(startsAt: Self.tuesdayAtSix), "the proposed start passed")
        #expect(cell(lapsed, day: 2, "18:00") == .booked(earlier, startsAt: Self.wednesdayAtSix))

        let nextWeeks = session(on: "2026-12-15").proposed(by: .booker, movingBy: -7 * .day)
        let alone = grid([nextWeeks])
        #expect(cell(alone, day: 1, "18:00") == .proposed(nextWeeks, startsAt: Self.tuesdayAtSix))
        #expect(cell(alone, day: 1, "18:30").booking == nextWeeks && cell(alone, day: 1, "19:00").booking == nil)
        #expect(alone.rows.map(\.wireText) == ["17:00", "17:30", "18:00", "18:30", "19:00", "19:30"])
    }

    /// The mock coach's world: Felix would rather come the evening after his session, and the coach's schedule
    /// of that week shows his session as booked and the evening he proposed as held for it.
    @Test func theMockCoachsScheduleHoldsTheEveningFelixProposed() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let schedule = try await world.mock.schedule(from: CoachTime.day("2026-12-14"), days: AppConfig.Coaches.weekLength)
        let felix = try #require(schedule.bookings.first { $0.id == MockCoachFixtures.felixSessionID })
        let span = WeekSpan(first: CoachTime.day("2026-12-14"), zone: CoachTime.berlin)

        let grid = WeekGrid(schedule: schedule, span: span, now: world.clock.now)

        let proposed = CoachTime.instant("2026-12-16", "18:00")
        #expect(grid.cell(day: 2, row: CoachTime.time("18:00")) == .proposed(felix, startsAt: proposed))
        #expect(grid.cell(day: 2, row: CoachTime.time("18:30")) == .proposed(felix, startsAt: proposed + Self.halfHour))
        let own = CoachTime.instant("2026-12-15", "19:00")
        #expect(grid.cell(day: 1, row: CoachTime.time("19:00")) == .booked(felix, startsAt: own), "his session stands")
    }
}
