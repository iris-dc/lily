import Foundation
import Testing
@testable import lily

/// The mock's reads and the caller's own coach, by the backend's rules.
@MainActor
struct MockCoachRepositoryTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }
    private let monday = CoachTime.day("2026-12-07")

    /// Nearest first around a position, like the backend's ranked answer; the sport narrows the list.
    @Test func theListIsNearestFirstAndNarrowsBySport() async throws {
        let mauerpark = Coordinate(latitude: 52.5437, longitude: 13.4024)
        let near = try await mock.coaches(near: mauerpark, type: nil)
        #expect(near.first?.id == MockCoachFixtures.danielID && near.last?.id == MockCoachFixtures.martaID)
        #expect(near[1].id == MockCoachFixtures.jonasID, "Jonas's area is next door: without a venue he is found by his spot")

        #expect(try await mock.coaches(near: nil, type: .running).map(\.id) == [MockCoachFixtures.aylinID])
        #expect(try await mock.coaches(near: mauerpark, type: .yoga).map(\.id) == [MockCoachFixtures.aylinID])
        #expect(try await mock.coaches(near: nil, type: .chess).isEmpty)
    }

    @Test func aCoachIsReadWithoutItsHoursAndAnUnknownOneIsNotFound() async throws {
        let marta = try await mock.coach(id: MockCoachFixtures.martaID)
        #expect(marta.displayName == "Marta Kowalska" && marta.weeklyHours == nil && marta.nextFreeAt != nil)
        await #expect(throws: AppError.coachNotFound) { try await mock.coach(id: "nobody") }
        await #expect(throws: AppError.coachNotFound) { try await mock.reviews(coachID: "nobody", cursor: nil) }
        await #expect(throws: AppError.coachNotFound) {
            try await mock.slots(coachID: "nobody", offerID: MockCoachFixtures.martaPrivateLessonID, from: monday, days: 7)
        }
    }

    /// Like the backend: an offer the coach does not list is not found, and a range outside 1 to 14 days is a bare 400.
    @Test func slotsAnswerARangeOfTheCoachsDates() async throws {
        let week = try await mock.slots(coachID: MockCoachFixtures.martaID,
                                        offerID: MockCoachFixtures.martaExtendedSessionID,
                                        from: monday,
                                        days: 7)
        #expect(week.timeZone == "Europe/Berlin" && week.stepMinutes == 30 && week.from == monday && week.days == 7)
        #expect(week.slots.count == 32, "ninety minutes: eight starts on each of three evenings and Saturday morning")
        #expect(week.slots.first?.startsAt == CoachTime.instant("2026-12-07", "16:00"))
        #expect(week.slots.last?.startsAt == CoachTime.instant("2026-12-12", "12:30"))
        #expect(week.slots.contains { !$0.free } && week.slots.contains { $0.free })

        await #expect(throws: AppError.offerNotFound) {
            try await mock.slots(coachID: MockCoachFixtures.martaID,
                                 offerID: MockCoachFixtures.aylinRunningFormID,
                                 from: monday,
                                 days: 7)
        }
        for days in [0, 15] {
            await #expect(throws: AppError.coachesUnavailable) {
                try await mock.slots(coachID: MockCoachFixtures.martaID,
                                     offerID: MockCoachFixtures.martaPrivateLessonID,
                                     from: monday,
                                     days: days)
            }
        }
    }

    /// The four reads are anonymous; everything of the caller's own answers the backend's 401.
    @Test func aGuestReadsCoachesAndNothingOfTheirOwn() async throws {
        world.identity.currentUserID = nil

        #expect(try await mock.coaches(near: nil, type: nil).count == 6)
        #expect(try await mock.coach(id: MockCoachFixtures.martaID).id == MockCoachFixtures.martaID)
        #expect(try await mock.reviews(coachID: MockCoachFixtures.martaID, cursor: nil).items.count == 20)
        #expect(try await world.isFreeAtMarta("2026-12-07", "16:00") == true)
        await #expect(throws: AppError.sessionExpired) { try await mock.coach() }
        await #expect(throws: AppError.sessionExpired) { try await mock.save(.fixture()) }
        await #expect(throws: AppError.sessionExpired) { try await mock.schedule(from: monday, days: 7) }
        await #expect(throws: AppError.sessionExpired) { try await mock.setHours([], on: monday) }
        await #expect(throws: AppError.sessionExpired) { try await mock.resetHours(on: monday) }
        await #expect(throws: AppError.sessionExpired) { try await mock.bookings(as: .booker) }
        await #expect(throws: AppError.sessionExpired) { try await mock.request(world.martaRequest("2026-12-07", "16:00")) }
        await #expect(throws: AppError.sessionExpired) { try await mock.cancel(id: MockCoachFixtures.callerPendingBookingID) }
    }

    /// A first save makes the caller a coach under their own id; a draft the validation refuses is the route's fallback.
    @Test func savingMakesTheCallerACoach() async throws {
        await #expect(throws: AppError.coachUpdateFailed) { try await mock.save(CoachDraft()) }
        await #expect(throws: AppError.coachUpdateFailed) { try await mock.save(.fixture(coordinate: nil)) }
        #expect(try await mock.coach() == nil)

        let saved = try await mock.save(.fixture())
        #expect(saved.id == TestFixtures.user.id && saved.headline == "Club coach for adults" && saved.listed)
        #expect(saved.rating == .none && saved.sessionCount == 0 && saved.createdAt == MockCoachWorld.start)
        #expect(saved.weeklyHours == [.fixture()] && saved.availableDays == [1, 2, 3, 4, 5])
        #expect(saved.nextFreeAt == CoachTime.instant("2026-12-07", "17:00"))
        #expect(try await mock.coach() == saved)
        #expect(try await mock.coach(id: TestFixtures.user.id).weeklyHours == nil, "the public read carries no hours")
        #expect(try await mock.coaches(near: nil, type: nil).contains { $0.id == TestFixtures.user.id })
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "saved", TestFixtures.user.id) == 1)
    }

    /// A save replaces what a coach may set and keeps the rating, the count and the creation; paused is off the list,
    /// has no free start and takes no request, yet is still readable by id.
    @Test func aSaveKeepsTheCountsAndPausingHidesTheCoach() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let before = try #require(try await coaching.mock.coach())
        var draft = CoachDraft(coach: before)
        draft.headline = "Tennis for everyone"
        draft.listed = false

        let paused = try await coaching.mock.save(draft)
        #expect(paused.headline == "Tennis for everyone" && !paused.listed && paused.nextFreeAt == nil)
        #expect(paused.sessionCount == before.sessionCount && paused.rating == before.rating)
        #expect(paused.createdAt == before.createdAt)
        #expect(try await coaching.mock.coaches(near: nil, type: nil).count == 6)
        #expect(try await coaching.mock.coach(id: TestFixtures.user.id).headline == "Tennis for everyone")
        let slots = try await coaching.mock.slots(coachID: TestFixtures.user.id,
                                                  offerID: MockCoachFixtures.callerLessonID,
                                                  from: monday,
                                                  days: 7)
        #expect(!slots.slots.isEmpty && !slots.slots.contains { $0.free })
        #expect(try await coaching.mock.bookings(as: .coach).count == 6, "pausing never touches the bookings")
    }

    /// Each date's effective hours, and the bookings that hold time in the range, as the coach reads them.
    @Test func theScheduleShowsEffectiveHoursAndTheBookingsThatHoldTime() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true).mock
        let schedule = try await coaching.schedule(from: monday, days: 7)

        #expect(schedule.zone == CoachTime.berlin && schedule.stepMinutes == 30)
        #expect(schedule.days.map(\.date) == (0..<7).map { monday.adding(days: $0) })
        #expect(schedule.days[0].hours == [HoursInterval("17:00", "21:00")])
        #expect(schedule.days[5].hours == [HoursInterval("09:00", "13:00")])
        #expect(schedule.days[6].hours.isEmpty && schedule.days.allSatisfy { !$0.overridden })
        #expect(schedule.bookings.map(\.id) == [MockCoachFixtures.piotrRequestID, MockCoachFixtures.saraRequestID,
                                                MockCoachFixtures.miaSessionID])
        #expect(schedule.bookings[0].sessionsTogether == 2 && schedule.bookings.allSatisfy { $0.coachId == TestFixtures.user.id })
        #expect(try await coaching.schedule(from: CoachTime.day("2026-12-09"), days: 1).bookings.isEmpty)
        for days in [0, 15] {
            await #expect(throws: AppError.scheduleUnavailable) { try await coaching.schedule(from: monday, days: days) }
        }
    }

    /// One date's own hours replace the general ones for that date alone; none closes the day; a reset returns it.
    @Test func anOverrideChangesOneDateAndAResetReturnsIt() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true).mock
        let wednesday = CoachTime.day("2026-12-09")
        let lesson = MockCoachFixtures.callerLessonID

        try await coaching.setHours([HoursInterval("08:00", "09:00"), HoursInterval("09:00", "10:00")], on: wednesday)
        try await coaching.setHours([], on: monday)
        let schedule = try await coaching.schedule(from: monday, days: 3)
        #expect(schedule.days.map(\.overridden) == [true, false, true])
        #expect(schedule.days[0].hours.isEmpty && schedule.days[2].hours == [HoursInterval("08:00", "10:00")])
        let slots = try await coaching.slots(coachID: TestFixtures.user.id, offerID: lesson, from: monday, days: 3)
        #expect(slots.slots.first?.startsAt == CoachTime.instant("2026-12-08", "17:00"), "Monday is closed")
        let onWednesday = slots.slots.filter { CalendarDay($0.startsAt, in: CoachTime.berlin) == wednesday }
        #expect(onWednesday.count == 3, "08:00, 08:30, 09:00")

        try await coaching.resetHours(on: wednesday)
        try await coaching.resetHours(on: CoachTime.day("2026-12-20"))
        let after = try await coaching.schedule(from: wednesday, days: 1)
        #expect(!after.days[0].overridden && after.days[0].hours == [HoursInterval("17:00", "21:00")])
    }

    /// Like the backend: a date in the past or beyond the horizon, more than six intervals or an invalid one are a
    /// bare 400, which reads as the route's fallback.
    @Test func anOverrideIsRefusedForABadDateOrBadHours() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true).mock
        let hours = [HoursInterval("09:00", "10:00")]
        let seven = (8..<15).map { HoursInterval(from: ClockTime(hour: $0), to: ClockTime(hour: $0, minute: 30)) }

        for day in ["2026-12-05", "2027-02-05"] {
            let date = CoachTime.day(day)
            await #expect(throws: AppError.availabilityUpdateFailed, "\(day)") { try await coaching.setHours(hours, on: date) }
        }
        await #expect(throws: AppError.availabilityUpdateFailed) { try await coaching.setHours(seven, on: monday) }
        await #expect(throws: AppError.availabilityUpdateFailed) {
            try await coaching.setHours([HoursInterval("10:00", "09:00")], on: monday)
        }
        try await coaching.setHours(hours, on: CoachTime.day("2026-12-06"))
        try await coaching.setHours(Array(seven.prefix(6)), on: CoachTime.day("2027-02-04"))
        await #expect(throws: AppError.coachNotFound) { try await mock.setHours(hours, on: monday) }
        await #expect(throws: AppError.coachNotFound) { try await mock.resetHours(on: monday) }
    }

    /// Availability edits never touch existing bookings: a closed day keeps its confirmed session and its request.
    @Test func closingADayKeepsItsBookings() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true).mock
        let saturday = CoachTime.day("2026-12-12")

        try await coaching.setHours([], on: saturday)
        try await coaching.setHours([], on: CoachTime.day("2026-12-08"))

        let schedule = try await coaching.schedule(from: monday, days: 7)
        #expect(schedule.day(saturday)?.hours.isEmpty == true)
        #expect(schedule.bookings.map(\.id) == [MockCoachFixtures.piotrRequestID, MockCoachFixtures.saraRequestID,
                                                MockCoachFixtures.miaSessionID])
        #expect(schedule.bookings.map(\.status) == [.pending, .pending, .approved])
        #expect(try await coaching.approve(id: MockCoachFixtures.piotrRequestID).status == .approved, "still answerable")
    }
}
