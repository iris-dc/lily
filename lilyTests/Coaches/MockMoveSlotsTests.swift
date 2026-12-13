import Foundation
import Testing
@testable import lily

/// The starts a booking could move to, as the mock answers them: by the rules its new time is judged by, so the
/// grid a person picks from offers what a proposal would take. The coach's world: an hour's lesson, weekday
/// evenings from five to nine and Saturday mornings from nine to one; Mia's session on Saturday the 12th at ten,
/// Piotr's request on Tuesday the 8th at six, and Felix's session on Tuesday the 15th at seven, for which he
/// proposed Wednesday the 16th at six.
@MainActor
struct MockMoveSlotsTests {
    private static let saturday = CoachTime.day("2026-12-12")
    /// A session of Felix with Marta: nothing of the caller's.
    private static let strangersID = "b00c1e00-0000-4000-8000-000000000011"

    private let world = MockCoachWorld()
    private let coaching = MockCoachWorld(callerIsCoach: true)
    private var mock: MockCoachRepository { coaching.mock }
    private let mia = MockCoachFixtures.miaSessionID
    private let felix = MockCoachFixtures.felixSessionID
    private let upcomingID = MockCoachFixtures.callerUpcomingBookingID

    /// One date of a booking's move slots in the coach's world.
    private func starts(of bookingID: String, on day: String) async throws -> CoachSlots {
        try await mock.moveSlots(bookingID: bookingID, from: CoachTime.day(day), days: 1)
    }

    /// The starts of an answer by their wall clock in Berlin: all of them, the free ones, the taken ones.
    private func times(_ slots: CoachSlots, free: Bool? = nil) -> [String] {
        slots.slots.filter { free == nil || $0.free == free }.map { CoachTime.wallClock($0.startsAt) }
    }

    /// The half hours the session itself holds do not stand in its way, so it can move by half an hour, which
    /// a fresh request for those starts cannot have; the start it has is no new time.
    @Test func theBookingsOwnHalfHoursAreFreeAndTheStartItHasIsNoNewTime() async throws {
        let saturday = try await starts(of: mia, on: "2026-12-12")

        #expect(times(saturday) == ["09:00", "09:30", "10:00", "10:30", "11:00", "11:30", "12:00"])
        #expect(times(saturday, free: false) == ["10:00"])
        #expect(saturday.timeZone == "Europe/Berlin" && saturday.stepMinutes == 30)
        #expect(saturday.from == Self.saturday && saturday.days == 1)
        for time in ["09:30", "10:30"] {
            #expect(try await coaching.isFreeAtOwnCoach("2026-12-12", time) == false, "\(time) is taken for anyone else")
        }
        let moved = try await mock.propose(id: mia, startsAt: CoachTime.instant("2026-12-12", "09:30"))
        #expect(moved.proposal != nil, "what the read offers, a proposal takes")
    }

    /// Every other hold is taken: another booking's own half hours, and the ones another booking's proposal
    /// holds while it waits.
    @Test func otherBookingsAndTheirProposalsAreTaken() async throws {
        let tuesday = try await starts(of: mia, on: "2026-12-08")
        #expect(times(tuesday, free: false) == ["17:30", "18:00", "18:30"], "Piotr's request holds six to seven")
        #expect(times(tuesday, free: true) == ["17:00", "19:00", "19:30", "20:00"])

        let wednesday = try await starts(of: mia, on: "2026-12-16")
        #expect(times(wednesday, free: false) == ["17:30", "18:00", "18:30"], "the hour Felix proposed for his session")
    }

    /// The booking's own standing proposal is taken too: only the half hours of the session itself are free.
    @Test func theBookingsOwnStandingProposalIsTaken() async throws {
        let tuesday = try await starts(of: felix, on: "2026-12-15")
        #expect(times(tuesday, free: false) == ["19:00"], "the start it has; half an hour either way is free")

        let wednesday = try await starts(of: felix, on: "2026-12-16")
        #expect(times(wednesday, free: false) == ["17:30", "18:00", "18:30"], "the time proposed for it is held")
    }

    /// A coach who paused takes no new request, and everyone's slots read taken; the sessions they have can
    /// still move, so the hours count for those.
    @Test func aPausedCoachsHoursCount() async throws {
        var draft = CoachDraft(coach: try #require(try await mock.coach()))
        draft.listed = false
        _ = try await mock.save(draft)

        let saturday = try await starts(of: mia, on: "2026-12-12")

        #expect(times(saturday, free: true) == ["09:00", "09:30", "10:30", "11:00", "11:30", "12:00"])
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-12", "12:00") == false, "nothing is on offer to anyone else")
    }

    /// The starts are those of the booking's own length, whatever the coach made of the offer since: an hour
    /// still fits at twelve where the offer, an hour and a half by now, last fits at half past eleven. An offer
    /// takes another length only once no pack names it any more.
    @Test func theStartsAreForTheBookingsOwnLength() async throws {
        try await coaching.endOwnLessonPacks()
        var draft = CoachDraft(coach: try #require(try await mock.coach()))
        draft.offers = [.fixture(id: MockCoachFixtures.callerLessonID, name: "Lesson", minutes: 90, euros: 40)]
        _ = try await mock.save(draft)

        let offered = try await mock.slots(coachID: TestFixtures.user.id,
                                           offerID: MockCoachFixtures.callerLessonID,
                                           from: Self.saturday,
                                           days: 1)
        let movable = try await starts(of: mia, on: "2026-12-12")

        #expect(times(offered).last == "11:30" && times(movable).last == "12:00")
        #expect(times(movable, free: false) == ["10:00"])
    }

    /// A new time owes no lead, as a proposal owes none: half an hour ahead is free. A start that is not ahead
    /// is none, and neither is one past the horizon.
    @Test func noLeadIsOwedAndOnlyAStartAheadInsideTheHorizonIsFree() async throws {
        coaching.clock.now = CoachTime.instant("2026-12-07", "16:30")
        let halfAnHourAhead = try await starts(of: mia, on: "2026-12-07")
        #expect(times(halfAnHourAhead, free: true).first == "17:00")
        #expect(try await coaching.isFreeAtOwnCoach("2026-12-07", "17:00") == false, "too soon for a fresh request")

        coaching.clock.now = CoachTime.instant("2026-12-07", "17:00")
        let atTheStart = try await starts(of: mia, on: "2026-12-07")
        #expect(times(atTheStart, free: true).first == "17:30", "a start that is not ahead is none")

        let beyond = try await starts(of: mia, on: "2027-02-08")
        #expect(!beyond.slots.isEmpty && times(beyond, free: true).isEmpty, "past the horizon")
    }

    /// A booking that was called off or has started has nowhere to move: its coach's hours read taken.
    @Test func aBookingThatCanNoLongerMoveHasNowhereToGo() async throws {
        _ = try await mock.cancel(id: mia)
        let saturday = try await starts(of: mia, on: "2026-12-12")
        #expect(!saturday.slots.isEmpty && times(saturday, free: true).isEmpty, "called off")

        coaching.clock.now = CoachTime.instant("2026-12-15", "19:00")
        let thursday = try await starts(of: felix, on: "2026-12-17")
        #expect(!thursday.slots.isEmpty && times(thursday, free: true).isEmpty, "started")
    }

    /// Like the backend: the read is the booking's two parties' alone, the person who booked as much as the
    /// coach; a guest is refused first, and the days outside 1 to 14 are the route's fallback.
    @Test func theReadIsTheBookingsTwoPartiesAlone() async throws {
        let mine = try await world.mock.moveSlots(bookingID: upcomingID, from: Self.saturday, days: 2)
        let own = mine.slots.first { $0.startsAt == CoachTime.instant("2026-12-12", "09:00") }
        #expect(own?.free == false && mine.slots.contains { $0.free } && mine.days == 2)

        await #expect(throws: AppError.bookingNotFound) {
            try await world.mock.moveSlots(bookingID: Self.strangersID, from: Self.saturday, days: 7)
        }
        for days in [0, 15] {
            await #expect(throws: AppError.bookingsUnavailable) {
                try await world.mock.moveSlots(bookingID: upcomingID, from: Self.saturday, days: days)
            }
        }
        world.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) {
            try await world.mock.moveSlots(bookingID: upcomingID, from: Self.saturday, days: 7)
        }
    }
}
