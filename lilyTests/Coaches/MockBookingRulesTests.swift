import Foundation
import Testing
@testable import lily

/// The mock's booking rules are section 2.3's: holds, replays, the cap, expiry on read and who may answer what.
@MainActor
struct MockBookingRulesTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }
    private let pendingID = MockCoachFixtures.callerPendingBookingID
    private let upcomingID = MockCoachFixtures.callerUpcomingBookingID

    /// A request is pending and holds every half hour it covers: the same start, and one that overlaps, are taken.
    @Test func aRequestIsPendingAndHoldsItsTime() async throws {
        let request = world.martaRequest("2026-12-07", "19:00", note: "  Serve, please  ")
        let booking = try await mock.request(request)

        #expect(booking.id == request.clientBookingId && booking.status == .pending && booking.bookerId == TestFixtures.user.id)
        #expect(booking.coachId == MockCoachFixtures.martaID && booking.offer.name == "Private lesson")
        #expect(booking.note == "Serve, please")
        #expect(booking.endsAt == CoachTime.instant("2026-12-07", "20:00") && booking.createdAt == MockCoachWorld.start)
        for time in ["18:30", "19:00", "19:30"] {
            #expect(try await world.isFreeAtMarta("2026-12-07", time) == false, "\(time) runs into the request")
        }
        for time in ["18:00", "20:00"] {
            #expect(try await world.isFreeAtMarta("2026-12-07", time) == true, "\(time) stands beside it")
        }
        await #expect(throws: AppError.slotUnavailable) { try await mock.request(world.martaRequest("2026-12-07", "19:30")) }
        #expect(try await mock.bookings(as: .booker).count == 6, "the fixtures' five and this one")
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "requested", booking.id, MockCoachFixtures.martaID) == 1)
    }

    /// One answer for every way a start cannot be had: outside the hours, off the grid, held, too soon, too far ahead.
    @Test func aStartThatCannotBeHadIsUnavailable() async throws {
        for (day, time) in [("2026-12-07", "15:30"), ("2026-12-07", "20:30"), ("2026-12-09", "17:00"), ("2026-12-07", "17:00"),
                            ("2026-12-08", "17:30"), ("2027-02-08", "17:00")] {
            let request = world.martaRequest(day, time)
            await #expect(throws: AppError.slotUnavailable, "\(day) \(time)") { try await mock.request(request) }
        }
        var offGrid = world.martaRequest("2026-12-07", "16:00")
        offGrid.startsAt += 10 * .minute
        await #expect(throws: AppError.slotUnavailable) { try await mock.request(offGrid) }

        world.clock.now = CoachTime.instant("2026-12-07", "15:30")
        await #expect(throws: AppError.slotUnavailable) { try await mock.request(world.martaRequest("2026-12-07", "16:00")) }
        world.clock.now = CoachTime.instant("2026-12-07", "15:00")
        let onTheLead = try await mock.request(world.martaRequest("2026-12-07", "16:00"))
        #expect(onTheLead.status == .pending, "exactly the lead time ahead")
    }

    /// Like the backend: the coach, then the offer, then oneself; a note over the limit is a bare 400.
    @Test func aRequestIsRefusedForWhoOrWhatItNames() async throws {
        let start = CoachTime.instant("2026-12-07", "19:00")
        let lesson = MockCoachFixtures.martaPrivateLessonID

        await #expect(throws: AppError.coachNotFound) {
            try await mock.request(BookingRequest(coachID: "nobody", offerID: lesson, startsAt: start))
        }
        await #expect(throws: AppError.offerNotFound) {
            try await mock.request(BookingRequest(coachID: MockCoachFixtures.martaID, offerID: "no-offer", startsAt: start))
        }
        await #expect(throws: AppError.bookingRequestFailed) {
            try await mock.request(world.martaRequest("2026-12-07", "19:00", note: String(repeating: "n", count: 501)))
        }

        let coaching = MockCoachWorld(callerIsCoach: true)
        let own = coaching.request(of: TestFixtures.user.id, offerID: MockCoachFixtures.callerLessonID, at: start)
        await #expect(throws: AppError.cannotBookSelf) { try await coaching.mock.request(own) }
        var draft = CoachDraft(coach: try #require(try await coaching.mock.coach()))
        draft.listed = false
        _ = try await coaching.mock.save(draft)
        await #expect(throws: AppError.coachNotFound, "a paused coach takes no request") { try await coaching.mock.request(own) }
    }

    /// The same id with the same details answers the stored booking; with other details it is a reuse; an id another
    /// person's booking holds reads as the request's fallback.
    @Test func aRepeatAnswersTheStoredBookingAndAReuseIsRefused() async throws {
        let request = world.martaRequest("2026-12-07", "19:00", note: "Serve")
        let first = try await mock.request(request)
        let again = try await mock.request(request)

        #expect(again == first)
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "replayed", request.clientBookingId) == 1)
        #expect(try await mock.bookings(as: .booker).count == 6, "no second booking")

        var edited = request
        edited.note = "Volley"
        await #expect(throws: AppError.bookingAlreadyRequested) { try await mock.request(edited) }
        edited = request
        edited.startsAt += .hour
        await #expect(throws: AppError.bookingAlreadyRequested) { try await mock.request(edited) }

        let felixes = "b00c1e00-0000-4000-8000-000000000011"
        let taken = BookingRequest(coachID: MockCoachFixtures.martaID,
                                   offerID: MockCoachFixtures.martaPrivateLessonID,
                                   startsAt: CoachTime.instant("2026-12-07", "19:00"),
                                   clientBookingId: felixes)
        await #expect(throws: AppError.bookingRequestFailed) { try await mock.request(taken) }
    }

    /// Ten requests may wait at once; a repeat of a stored one is answered before the cap is looked at.
    @Test func theEleventhWaitingRequestIsRefusedAndARepeatIsNot() async throws {
        let offer = try #require(try await mock.coach(id: MockCoachFixtures.tomaszID).offers.last, "the hour-long intro lesson")
        var sent: [BookingRequest] = []
        for hour in 12..<20 {
            let request = BookingRequest(coachID: MockCoachFixtures.tomaszID,
                                         offer: offer,
                                         startsAt: CoachTime.instant("2026-12-07", String(format: "%02d:00", hour)))
            sent.append(request)
            _ = try await mock.request(request)
        }
        let ninth = world.martaRequest("2026-12-07", "19:00")
        _ = try await mock.request(ninth)
        #expect(try await mock.bookings(as: .booker).filter { $0.status == .pending }.count == 10, "the fixture's and nine more")

        await #expect(throws: AppError.bookingLimit) { try await mock.request(world.martaRequest("2026-12-07", "20:00")) }
        #expect(try await mock.request(sent[0]).id == sent[0].clientBookingId, "a repeat at the cap is still answered")
        _ = try await mock.cancel(id: ninth.clientBookingId)
        #expect(try await mock.request(world.martaRequest("2026-12-07", "20:00")).status == .pending, "a cancel made room")
    }

    /// A request whose start passed unanswered reads expired everywhere, and nothing can be done with it.
    @Test func anUnansweredRequestReadsExpiredOnceItsStartPassed() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        coaching.clock.now = CoachTime.instant("2026-12-08", "18:00")

        #expect(try await coaching.mock.booking(id: pendingID).status == .expired)
        #expect(try await coaching.mock.bookings(as: .booker).first { $0.id == pendingID }?.status == .expired)
        let received = try await coaching.mock.bookings(as: .coach)
        #expect(received.first { $0.id == MockCoachFixtures.piotrRequestID }?.status == .expired)
        await #expect(throws: AppError.bookingNotActive) { try await coaching.mock.cancel(id: pendingID) }
        await #expect(throws: AppError.bookingStarted) { try await coaching.mock.approve(id: MockCoachFixtures.piotrRequestID) }
        await #expect(throws: AppError.bookingStarted) { try await coaching.mock.decline(id: MockCoachFixtures.piotrRequestID) }
        let week = try await coaching.mock.schedule(from: CoachTime.day("2026-12-07"), days: 7)
        #expect(!week.bookings.contains { $0.id == MockCoachFixtures.piotrRequestID }, "an expired request holds nothing")
    }

    /// Either side cancels before the start; the time is free again, a repeat answers the cancelled booking, and a
    /// cancelled confirmed session leaves the coach's count.
    @Test func aCancelFreesTheTimeAndAnswersAgain() async throws {
        let cancelled = try await mock.cancel(id: pendingID)
        #expect(cancelled.status == .cancelled && cancelled.cancelledBy == .booker)
        #expect(cancelled.answeredAt == nil, "a withdrawn request was never answered, as the backend reads it")
        #expect(try await world.isFreeAtMarta("2026-12-08", "18:00") == true)
        #expect(try await mock.cancel(id: pendingID) == cancelled, "a repeat answers it again")
        await #expect(throws: AppError.bookingNotFound) { try await mock.cancel(id: "b00c1e00-0000-4000-8000-000000000011") }
        await #expect(throws: AppError.bookingNotFound) { try await mock.cancel(id: "nothing") }

        #expect(try await mock.cancel(id: upcomingID).cancelledBy == .booker)
        #expect(try await mock.coach(id: MockCoachFixtures.aylinID).sessionCount == 40, "one confirmed session fewer")
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "cancelled") == 2)
    }

    /// A confirmed session that started is too late to cancel.
    @Test func aStartedSessionCannotBeCancelled() async throws {
        world.clock.now = CoachTime.instant("2026-12-12", "09:00")
        await #expect(throws: AppError.bookingStarted) { try await mock.cancel(id: upcomingID) }
        #expect(try await mock.booking(id: upcomingID).status == .approved)
    }

    /// The coach answers a request once: an approval counts a session, a repeat changes nothing, and the other
    /// answer afterwards finds it no longer pending.
    @Test func theCoachApprovesOrDeclinesOnce() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let mock = coaching.mock
        let approved = try await mock.approve(id: MockCoachFixtures.piotrRequestID)

        #expect(approved.status == .approved && approved.answeredAt == MockCoachWorld.start && approved.sessionsTogether == 2)
        #expect(try await mock.coach()?.sessionCount == 5)
        #expect(try await mock.approve(id: MockCoachFixtures.piotrRequestID) == approved)
        #expect(try await mock.coach()?.sessionCount == 5, "a repeat counts nothing")
        await #expect(throws: AppError.bookingNotPending) { try await mock.decline(id: MockCoachFixtures.piotrRequestID) }

        let lesson = MockCoachFixtures.callerLessonID
        let thursday = CoachTime.day("2026-12-10")
        let before = try await mock.slots(coachID: TestFixtures.user.id, offerID: lesson, from: thursday, days: 1)
        let declined = try await mock.decline(id: MockCoachFixtures.saraRequestID)
        let after = try await mock.slots(coachID: TestFixtures.user.id, offerID: lesson, from: thursday, days: 1)
        #expect(declined.status == .declined && before.slots.first?.free == false && after.slots.first?.free == true)
        #expect(try await mock.decline(id: MockCoachFixtures.saraRequestID) == declined)
        await #expect(throws: AppError.bookingNotPending) { try await mock.approve(id: MockCoachFixtures.saraRequestID) }
        await #expect(throws: AppError.bookingNotActive) { try await mock.cancel(id: MockCoachFixtures.saraRequestID) }
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "approved") == 1)
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "declined") == 1)
    }

    /// Only the coach answers; the coach cancels their side; a booking of two other people is not there.
    @Test func eachSideDoesItsOwnPart() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let mock = coaching.mock

        await #expect(throws: AppError.notYourBooking) { try await mock.approve(id: pendingID) }
        await #expect(throws: AppError.notYourBooking) { try await mock.decline(id: pendingID) }
        await #expect(throws: AppError.bookingNotFound) { try await mock.approve(id: "b00c1e00-0000-4000-8000-000000000012") }
        await #expect(throws: AppError.bookingNotFound) { try await mock.booking(id: "b00c1e00-0000-4000-8000-000000000012") }
        await #expect(throws: AppError.bookingsUnavailable) { try await mock.bookings(as: .unknown("operator")) }

        let cancelled = try await mock.cancel(id: MockCoachFixtures.miaSessionID)
        #expect(cancelled.cancelledBy == .coach && cancelled.bookerName == "Mia")
        #expect(try await mock.coach()?.sessionCount == 3)
        await #expect(throws: AppError.notYourBooking) {
            try await mock.review(bookingID: MockCoachFixtures.miaSessionID, ReviewDraft(stars: 5))
        }
    }

    /// The caller is whoever is signed in: the same fixtures serve another mock user.
    @Test func theCallerIsWhoeverIsSignedIn() async throws {
        world.identity.currentUserID = "someone-else"
        let bookings = try await mock.bookings(as: .booker)
        #expect(bookings.count == 5 && bookings.allSatisfy { $0.bookerId == "someone-else" })
        #expect(try await mock.booking(id: pendingID).role(of: "someone-else") == .booker)
    }
}
