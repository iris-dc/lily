import Foundation
import Testing
@testable import lily

/// The coaches routes of the plan's section 2.2 as the three remote repositories ask them: path, method, query,
/// body, and what each refusal becomes.
@MainActor
struct RemoteCoachRepositoryTests {
    private let client = FakeAPIClient()
    private let coach = Coach.fixture()
    private let booking = Booking.fixture()

    private var coaches: RemoteCoachRepository { RemoteCoachRepository(client: client) }
    private var ownCoach: RemoteMyCoachRepository { RemoteMyCoachRepository(client: client) }
    private var bookings: RemoteBookingRepository { RemoteBookingRepository(client: client) }

    private var paths: [String] { client.requests.map { "\($0.method.rawValue) \($0.path)" } }

    private func refuse(_ status: Int, _ code: String) {
        client.error = APIError.http(status: status, body: APIErrorBody(code: code, message: "m"))
    }

    /// The position goes out coarse, both parts or neither; the sport narrows on the server.
    @Test func theListSendsThePositionAndTheSport() async throws {
        client.responses = [Page<Coach>(items: [coach]), Page<Coach>(items: [])]

        let near = try await coaches.coaches(near: Coordinate(latitude: 52.5234, longitude: 13.4055), type: .tennis)
        _ = try await coaches.coaches(near: nil, type: nil)

        #expect(near == [coach] && paths == ["GET /api/coaches", "GET /api/coaches"])
        #expect(client.requests[0].queryItems == [URLQueryItem(name: "lat", value: "52.52"),
                                                  URLQueryItem(name: "lon", value: "13.41"),
                                                  URLQueryItem(name: "type", value: "tennis")])
        #expect(client.requests[1].queryItems.isEmpty)
    }

    @Test func theCoachSlotsAndReviewsUseTheirRoutes() async throws {
        let slots = CoachSlots(timeZone: "Europe/Berlin", stepMinutes: 30, from: CoachTime.day("2026-12-08"), days: 8, slots: [])
        client.responses = [coach, slots, Page<CoachReview>(items: [.fixture()], nextCursor: "c2"), Page<CoachReview>(items: [])]

        #expect(try await coaches.coach(id: "u-marta") == coach)
        #expect(try await coaches.slots(coachID: "u-marta", offerID: "o1", from: CoachTime.day("2026-12-08"), days: 8) == slots)
        let first = try await coaches.reviews(coachID: "u-marta", cursor: nil)
        _ = try await coaches.reviews(coachID: "u-marta", cursor: first.nextCursor)

        #expect(paths == ["GET /api/coaches/u-marta", "GET /api/coaches/u-marta/slots", "GET /api/coaches/u-marta/reviews",
                          "GET /api/coaches/u-marta/reviews"])
        #expect(client.requests[1].queryItems == [URLQueryItem(name: "offerId", value: "o1"),
                                                  URLQueryItem(name: "from", value: "2026-12-08"),
                                                  URLQueryItem(name: "days", value: "8")])
        #expect(client.requests[2].queryItems.isEmpty)
        #expect(client.requests[3].queryItems == [URLQueryItem(name: "cursor", value: "c2")])
    }

    @Test func theAnonymousReadsMapTheirRefusalsAndFallBackToUnavailable() async {
        refuse(404, "COACH_NOT_FOUND")
        await #expect(throws: AppError.coachNotFound) { try await coaches.coach(id: "x") }
        await #expect(throws: AppError.coachNotFound) { try await coaches.reviews(coachID: "x", cursor: nil) }
        refuse(404, "OFFER_NOT_FOUND")
        await #expect(throws: AppError.offerNotFound) {
            try await coaches.slots(coachID: "x", offerID: "o", from: CoachTime.day("2026-12-08"), days: 7)
        }
        refuse(400, "VALIDATION_FAILED")
        await #expect(throws: AppError.coachesUnavailable) { try await coaches.coaches(near: nil, type: nil) }
        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.coachesUnavailable) { try await coaches.coach(id: "x") }
        client.error = URLError(.notConnectedToInternet)
        await #expect(throws: AppError.network) { try await coaches.coaches(near: nil, type: nil) }
    }

    /// `404 COACH_NOT_FOUND` on the caller's own coach is "no coach", an answer; anything else is a failure.
    @Test func noCoachOfOnesOwnIsAnAnswerNotAFailure() async throws {
        client.responses = [coach]
        #expect(try await ownCoach.coach() == coach)
        #expect(paths == ["GET /api/me/coach"])

        refuse(404, "COACH_NOT_FOUND")
        #expect(try await ownCoach.coach() == nil)
        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.coachesUnavailable) { try await ownCoach.coach() }
        client.error = APIError.http(status: 401, body: nil)
        await #expect(throws: AppError.sessionExpired) { try await ownCoach.coach() }
    }

    @Test func theOwnCoachWritesUseTheirRoutesAndBodies() async throws {
        let schedule = CoachSchedule(timeZone: "Europe/Berlin", stepMinutes: 30, days: [], bookings: [])
        client.responses = [coach, schedule, NoContent(), NoContent()]
        let draft = CoachDraft.fixture()
        let hours = [HoursInterval("09:00", "12:00")]

        _ = try await ownCoach.save(draft)
        #expect(try await ownCoach.schedule(from: CoachTime.day("2026-12-07"), days: 7) == schedule)
        try await ownCoach.setHours(hours, on: CoachTime.day("2026-12-09"))
        try await ownCoach.resetHours(on: CoachTime.day("2026-12-09"))

        #expect(paths == ["PUT /api/me/coach", "GET /api/me/coach/schedule", "PUT /api/me/coach/overrides/2026-12-09",
                          "DELETE /api/me/coach/overrides/2026-12-09"])
        #expect(client.requests[0].body as? SaveCoachPayload == SaveCoachPayload(draft: draft))
        #expect(client.requests[1].queryItems == [URLQueryItem(name: "from", value: "2026-12-07"),
                                                  URLQueryItem(name: "days", value: "7")])
        #expect(client.requests[2].body as? HoursOverridePayload == HoursOverridePayload(hours: hours))
        #expect(client.requests[3].body == nil)
    }

    @Test func theOwnCoachWritesMapTheirRefusalsAndFallbacks() async {
        await #expect(throws: AppError.coachUpdateFailed) { try await ownCoach.save(.fixture(coordinate: nil)) }
        #expect(client.requests.isEmpty, "a draft without a spot never reaches the wire")

        refuse(400, "CONTENT_REJECTED")
        await #expect(throws: AppError.contentRejected) { try await ownCoach.save(.fixture()) }
        refuse(400, "VALIDATION_FAILED")
        await #expect(throws: AppError.coachUpdateFailed) { try await ownCoach.save(.fixture()) }
        let day = CoachTime.day("2026-12-09")
        await #expect(throws: AppError.availabilityUpdateFailed) { try await ownCoach.setHours([], on: day) }
        await #expect(throws: AppError.availabilityUpdateFailed) { try await ownCoach.resetHours(on: day) }
        await #expect(throws: AppError.scheduleUnavailable) { try await ownCoach.schedule(from: day, days: 7) }
        refuse(404, "COACH_NOT_FOUND")
        await #expect(throws: AppError.coachNotFound) { try await ownCoach.schedule(from: day, days: 7) }
    }

    @Test func bookingsUseTheirRoutesAndBodies() async throws {
        let review = CoachReview.fixture()
        client.responses = [booking, Page<Booking>(items: [booking]), Page<Booking>(items: []), booking, booking, booking,
                            booking, review]
        let request = BookingRequest.fixture(coachID: "u-marta", note: "Backhand")
        let draft = ReviewDraft(stars: 5, tags: [.punctual], text: "Great")

        _ = try await bookings.request(request)
        #expect(try await bookings.bookings(as: .booker) == [booking])
        _ = try await bookings.bookings(as: .coach)
        _ = try await bookings.booking(id: "b1")
        _ = try await bookings.approve(id: "b1")
        _ = try await bookings.decline(id: "b1")
        _ = try await bookings.cancel(id: "b1")
        #expect(try await bookings.review(bookingID: "b1", draft) == review)

        #expect(paths == ["POST /api/coaches/u-marta/bookings", "GET /api/me/bookings", "GET /api/me/bookings",
                          "GET /api/bookings/b1", "POST /api/bookings/b1/approve", "POST /api/bookings/b1/decline",
                          "POST /api/bookings/b1/cancel", "POST /api/bookings/b1/review"])
        #expect(client.requests[0].body as? BookingRequestPayload == BookingRequestPayload(request: request))
        #expect(client.requests[1].queryItems == [URLQueryItem(name: "role", value: "booker")])
        #expect(client.requests[2].queryItems == [URLQueryItem(name: "role", value: "coach")])
        #expect(client.requests[4].body == nil && client.requests[6].body == nil)
        #expect(client.requests[7].body as? ReviewPayload == ReviewPayload(draft: draft))
    }

    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let requestRefusals: [(code: String, expected: AppError)] = [
        ("COACH_NOT_FOUND", .coachNotFound), ("OFFER_NOT_FOUND", .offerNotFound), ("CANNOT_BOOK_SELF", .cannotBookSelf),
        ("CONTENT_REJECTED", .contentRejected), ("SLOT_UNAVAILABLE", .slotUnavailable), ("BOOKING_LIMIT", .bookingLimit),
        ("BOOKING_ID_REUSED", .bookingAlreadyRequested), ("BOOKING_ID_TAKEN", .bookingRequestFailed), ("TRY_AGAIN", .tryAgain),
        ("VALIDATION_FAILED", .bookingRequestFailed), ("ACCOUNT_SUSPENDED", .accountSuspended),
    ]

    @Test(arguments: requestRefusals)
    func aRequestsRefusalsBecomeTheirErrors(testCase: (code: String, expected: AppError)) async {
        refuse(409, testCase.code)
        await #expect(throws: testCase.expected) { try await bookings.request(.fixture()) }
    }

    /// A booking has no update to send, so a reused id is its own refusal, never `CreateFlow`'s `.createIdReused`.
    @Test func aReusedBookingIdIsNotTheCreateFlowsReuse() {
        #expect(BackendErrorCode.bookingIdReused.appError != .createIdReused)
    }

    @Test func theAnswersAndTheCancelMapTheirRefusals() async {
        refuse(404, "BOOKING_NOT_FOUND")
        await #expect(throws: AppError.bookingNotFound) { try await bookings.booking(id: "b1") }
        await #expect(throws: AppError.bookingNotFound) { try await bookings.approve(id: "b1") }
        refuse(409, "BOOKING_NOT_PENDING")
        await #expect(throws: AppError.bookingNotPending) { try await bookings.decline(id: "b1") }
        refuse(409, "BOOKING_STARTED")
        await #expect(throws: AppError.bookingStarted) { try await bookings.approve(id: "b1") }
        await #expect(throws: AppError.bookingStarted) { try await bookings.cancel(id: "b1") }
        refuse(409, "BOOKING_NOT_ACTIVE")
        await #expect(throws: AppError.bookingNotActive) { try await bookings.cancel(id: "b1") }
        refuse(409, "REVIEW_NOT_ALLOWED")
        await #expect(throws: AppError.reviewNotAllowed) { try await bookings.review(bookingID: "b1", ReviewDraft(stars: 5)) }
    }

    /// The shared mapping reads `FORBIDDEN` as a group role's refusal; on a booking route it is the other side's action.
    @Test func forbiddenOnABookingIsTheOtherSidesAction() async {
        refuse(403, "FORBIDDEN")
        await #expect(throws: AppError.notYourBooking) { try await bookings.approve(id: "b1") }
        await #expect(throws: AppError.notYourBooking) { try await bookings.decline(id: "b1") }
        await #expect(throws: AppError.notYourBooking) { try await bookings.review(bookingID: "b1", ReviewDraft(stars: 5)) }
    }

    @Test func bookingFallbacksFollowTheRequest() async {
        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.bookingRequestFailed) { try await bookings.request(.fixture()) }
        await #expect(throws: AppError.bookingsUnavailable) { try await bookings.bookings(as: .booker) }
        await #expect(throws: AppError.bookingsUnavailable) { try await bookings.booking(id: "b1") }
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.approve(id: "b1") }
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.decline(id: "b1") }
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.cancel(id: "b1") }
        await #expect(throws: AppError.reviewFailed) { try await bookings.review(bookingID: "b1", ReviewDraft(stars: 5)) }
        refuse(404, "COACH_NOT_FOUND")
        await #expect(throws: AppError.coachNotFound) { try await bookings.bookings(as: .coach) }
    }
}
