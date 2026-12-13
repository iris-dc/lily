import Foundation
import Testing
@testable import lily

/// The routes of session packs as the remote repository asks them: method, path, query and body, the fallback
/// each fails with, and what each refusal becomes.
@MainActor
struct PackRoutesTests {
    private let client = FakeAPIClient()
    private let logger = SpyLogger()
    private let pack = SessionPack.fixture(id: "p1")

    private var packs: RemotePackRepository { RemotePackRepository(client: client, logger: logger) }
    private var paths: [String] { client.requests.map { "\($0.method.rawValue) \($0.path)" } }

    private func refuse(_ status: Int, _ code: String) {
        client.error = APIError.http(status: status, body: APIErrorBody(code: code, message: "m"))
    }

    @Test func aRequestIsPostedToTheCoachWithThePackAsSeen() async throws {
        client.responses = [pack]
        let request = PackRequest.fixture(coachID: "coach-9", pack: .fixture(sessions: 10, euros: 400))

        #expect(try await packs.request(request) == pack)

        #expect(paths == ["POST /api/coaches/coach-9/packs"] && client.requests[0].queryItems.isEmpty)
        #expect(client.requests[0].body as? PackRequestPayload == PackRequestPayload(request: request))
        #expect((client.requests[0].body as? PackRequestPayload)?.minutes == request.offer.minutes, "the length as seen")
    }

    @Test func theListsAskForOneSideAndReadThePacksKey() async throws {
        client.responses = [PacksResponse(packs: [pack]), PacksResponse(packs: [])]

        #expect(try await packs.packs(as: .booker) == [pack])
        #expect(try await packs.packs(as: .coach).isEmpty)

        #expect(paths == ["GET /api/me/packs", "GET /api/me/packs"])
        #expect(client.requests.map(\.queryItems) == [[URLQueryItem(name: "role", value: "booker")],
                                                      [URLQueryItem(name: "role", value: "coach")]])
    }

    @Test func onePackAndTheFourWritesAreUnderTheCoachsPath() async throws {
        client.responses = [pack, pack, pack, pack, pack]

        #expect(try await packs.pack(coachID: "c1", id: "p1") == pack)
        _ = try await packs.approve(coachID: "c1", id: "p1")
        _ = try await packs.decline(coachID: "c1", id: "p1")
        _ = try await packs.cancel(coachID: "c1", id: "p1")
        _ = try await packs.close(coachID: "c1", id: "p1")

        #expect(paths == ["GET /api/coaches/c1/packs/p1", "POST /api/coaches/c1/packs/p1/approve",
                          "POST /api/coaches/c1/packs/p1/decline", "POST /api/coaches/c1/packs/p1/cancel",
                          "POST /api/coaches/c1/packs/p1/close"])
        #expect(client.requests.allSatisfy { $0.body == nil && $0.queryItems.isEmpty }, "the path says everything")
    }

    /// A backend that has no packs yet answers the path itself not found, under a code the app does not know or
    /// with no body at all: nobody holds a pack there, on either side. An answer, with one warning each, never
    /// a failure.
    @Test func aBackendWithoutPacksHoldsNone() async throws {
        refuse(404, "NOT_FOUND")
        #expect(try await packs.packs(as: .booker).isEmpty)
        client.error = APIError.http(status: 404, body: nil)
        #expect(try await packs.packs(as: .coach).isEmpty)

        #expect(logger.count(in: .network, at: .warning, mentioning: "/api/me/packs", "no packs") == 2)
        #expect(logger.entries.count == 2 && paths == ["GET /api/me/packs", "GET /api/me/packs"])
    }

    /// Only the list reads a missing route as nothing there, and only a 404 without a code the app knows:
    /// someone who is no coach keeps their own answer, and one pack or a write that is not found is a failure.
    @Test func onlyAMissingListRouteReadsAsNoPacks() async {
        refuse(404, "COACH_NOT_FOUND")
        await #expect(throws: AppError.coachNotFound) { try await packs.packs(as: .coach) }
        refuse(404, "NOT_FOUND")
        await #expect(throws: AppError.bookingsUnavailable) { try await packs.pack(coachID: "c1", id: "p1") }
        await #expect(throws: AppError.bookingRequestFailed) { try await packs.request(.fixture()) }
        await #expect(throws: AppError.packActionFailed) { try await packs.close(coachID: "c1", id: "p1") }
        refuse(500, "NOT_FOUND")
        await #expect(throws: AppError.bookingsUnavailable) { try await packs.packs(as: .booker) }
        #expect(logger.entries.isEmpty, "nothing was read as no packs")
    }

    /// The day's cap on pack requests is a 429 with the wait: a throttle, with or without its body.
    @Test func theDaysCapOnRequestsIsAThrottleWithItsWait() async {
        client.error = APIError.http(status: 429, body: APIErrorBody(code: "RATE_LIMITED", message: "m"), retryAfter: 75_600)
        await #expect(throws: AppError.rateLimited(retryAfter: 75_600)) { try await packs.request(.fixture()) }
        client.error = APIError.http(status: 429, body: nil)
        await #expect(throws: AppError.rateLimited(retryAfter: nil)) { try await packs.request(.fixture()) }
    }

    /// Each pack code becomes its own error on whichever route answers it.
    @Test func thePackCodesBecomeTheirOwnErrors() async {
        let codes: [(code: String, expected: AppError)] = [
            ("PACK_NOT_FOUND", .packNotFound), ("PACK_NOT_PENDING", .packNotPending), ("PACK_NOT_ACTIVE", .packNotActive),
            ("TRY_AGAIN", .tryAgain),
        ]
        for (code, expected) in codes {
            refuse(code == "PACK_NOT_FOUND" ? 404 : 409, code)
            await #expect(throws: expected, "\(code)") { try await packs.approve(coachID: "c1", id: "p1") }
            await #expect(throws: expected, "\(code)") { try await packs.close(coachID: "c1", id: "p1") }
        }
        let asked: [(code: String, expected: AppError)] = [
            ("PACK_ID_REUSED", .packIDReused), ("TOO_MANY_PACK_REQUESTS", .tooManyPackRequests), ("OFFER_CHANGED", .offerChanged),
            ("COACH_NOT_FOUND", .coachNotFound), ("OFFER_NOT_FOUND", .offerNotFound), ("CANNOT_BOOK_SELF", .cannotBookSelf),
        ]
        for (code, expected) in asked {
            refuse(409, code)
            await #expect(throws: expected, "\(code)") { try await packs.request(.fixture()) }
        }
    }

    /// `FORBIDDEN` on a pack route is the other side's write, in the pack's own words: never a group role's
    /// refusal, and never a booking's, since the caller is one of the pack's two.
    @Test func theWrongSideIsToldItIsTheOtherSides() async {
        refuse(403, "FORBIDDEN")
        await #expect(throws: AppError.notYourPack) { try await packs.approve(coachID: "c1", id: "p1") }
        await #expect(throws: AppError.notYourPack) { try await packs.cancel(coachID: "c1", id: "p1") }
        await #expect(throws: AppError.notYourPack) { try await packs.packs(as: .coach) }
    }

    /// A failure without a code of its own reads as the route's: a request as a booking request's, a read as the
    /// sessions', a write as the packs' own. A lost connection is the network's on every one.
    @Test func eachRouteHasItsFallback() async {
        refuse(500, "INTERNAL_ERROR")
        await #expect(throws: AppError.bookingRequestFailed) { try await packs.request(.fixture()) }
        await #expect(throws: AppError.bookingsUnavailable) { try await packs.packs(as: .booker) }
        await #expect(throws: AppError.bookingsUnavailable) { try await packs.pack(coachID: "c1", id: "p1") }
        await #expect(throws: AppError.packActionFailed) { try await packs.approve(coachID: "c1", id: "p1") }
        await #expect(throws: AppError.packActionFailed) { try await packs.decline(coachID: "c1", id: "p1") }
        await #expect(throws: AppError.packActionFailed) { try await packs.cancel(coachID: "c1", id: "p1") }
        await #expect(throws: AppError.packActionFailed) { try await packs.close(coachID: "c1", id: "p1") }

        client.error = URLError(.notConnectedToInternet)
        await #expect(throws: AppError.network) { try await packs.close(coachID: "c1", id: "p1") }
        client.error = APIError.http(status: 401, body: nil)
        await #expect(throws: AppError.sessionExpired) { try await packs.packs(as: .coach) }
    }

    /// A session is taken from a pack through the bookings' own route, which answers the pack's refusals.
    @Test func aSessionFromAPackIsAskedOnTheBookingsRoute() async throws {
        let bookings = RemoteBookingRepository(client: client)
        var request = BookingRequest.fixture()
        request.packID = "p1"
        client.responses = [Booking.fixture().takenFromPack(id: "p1", sessions: 5)]

        let booking = try await bookings.request(request)

        #expect(booking.packId == "p1" && paths == ["POST /api/coaches/coach-1/bookings"])
        #expect((client.requests[0].body as? BookingRequestPayload)?.packId == "p1")
        let refusals: [(code: String, expected: AppError)] = [
            ("PACK_NOT_FOUND", .packNotFound), ("PACK_NOT_ACTIVE", .packNotActive), ("PACK_EXHAUSTED", .packExhausted),
        ]
        for (code, expected) in refusals {
            refuse(409, code)
            await #expect(throws: expected, "\(code)") { try await bookings.request(request) }
        }
    }
}
