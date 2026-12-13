import Foundation
import Testing
@testable import lily

/// The two routes of an approval's invitation as the remote repositories ask them: the approval with its optional
/// body, and the coach's usual text.
@MainActor
struct ApproveInviteRequestTests {
    private let client = FakeAPIClient()
    private let booking = Booking.fixture()

    private var ownCoach: RemoteMyCoachRepository { RemoteMyCoachRepository(client: client) }
    private var bookings: RemoteBookingRepository { RemoteBookingRepository(client: client) }

    private var paths: [String] { client.requests.map { "\($0.method.rawValue) \($0.path)" } }

    private func refuse(_ status: Int, _ code: String) {
        client.error = APIError.http(status: status, body: APIErrorBody(code: code, message: "m"))
    }

    /// The JSON a body goes out as, keys sorted.
    private func json(_ body: some Encodable) throws -> String? {
        let encoder = APIJSONCoding.makeEncoder()
        encoder.outputFormatting = .sortedKeys
        return String(bytes: try encoder.encode(body), encoding: .utf8)
    }

    @Test func anApprovalCarriesItsMessageAndNoBodyWithoutOne() async throws {
        client.responses = [booking, booking, booking]

        _ = try await bookings.approve(id: "b1", message: "  See you at the clubhouse door.\n")
        _ = try await bookings.approve(id: "b1", message: nil)
        _ = try await bookings.approve(id: "b1", message: " \n ")

        #expect(paths == Array(repeating: "POST /api/bookings/b1/approve", count: 3))
        let sent = try #require(client.requests[0].body as? ApproveBookingPayload)
        #expect(sent.message == "See you at the clubhouse door.")
        #expect(try json(sent) == #"{"message":"See you at the clubhouse door."}"#)
        #expect(client.requests[1].body == nil, "no message: the request as it was before there were messages")
        #expect(client.requests[2].body == nil, "a blank message counts as none")
    }

    @Test func anApprovalWithAMessageMapsItsRefusals() async {
        refuse(400, "CONTENT_REJECTED")
        await #expect(throws: AppError.contentRejected) { try await bookings.approve(id: "b1", message: "Hi") }
        refuse(400, "VALIDATION_FAILED")
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.approve(id: "b1", message: "Hi") }
        refuse(409, "BOOKING_NOT_PENDING")
        await #expect(throws: AppError.bookingNotPending) { try await bookings.approve(id: "b1", message: "Hi") }
        refuse(403, "FORBIDDEN")
        await #expect(throws: AppError.notYourBooking) { try await bookings.approve(id: "b1", message: "Hi") }
    }

    @Test func theUsualTextIsPutWithItsTextOrWithAnEmptyBody() async throws {
        client.responses = [NoContent(), NoContent(), NoContent()]

        try await ownCoach.saveInvitation("  Bring water and flat shoes. ")
        try await ownCoach.saveInvitation(nil)
        try await ownCoach.saveInvitation("   ")

        #expect(paths == Array(repeating: "PUT /api/me/coach/invitation", count: 3))
        let kept = try #require(client.requests[0].body as? CoachInvitationPayload)
        #expect(try json(kept) == #"{"text":"Bring water and flat shoes."}"#)
        for cleared in client.requests.dropFirst() {
            let body = try #require(cleared.body as? CoachInvitationPayload)
            #expect(try json(body) == "{}", "nothing to keep is an empty object, never null")
        }
    }

    @Test func theUsualTextMapsItsRefusalsAndItsFallback() async {
        refuse(400, "CONTENT_REJECTED")
        await #expect(throws: AppError.contentRejected) { try await ownCoach.saveInvitation("x") }
        refuse(404, "COACH_NOT_FOUND")
        await #expect(throws: AppError.coachNotFound) { try await ownCoach.saveInvitation("x") }
        refuse(400, "VALIDATION_FAILED")
        await #expect(throws: AppError.coachUpdateFailed) { try await ownCoach.saveInvitation("x") }
        client.error = APIError.http(status: 404, body: nil)
        await #expect(throws: AppError.coachUpdateFailed) { try await ownCoach.saveInvitation("x") }
        client.error = URLError(.notConnectedToInternet)
        await #expect(throws: AppError.network) { try await ownCoach.saveInvitation("x") }
    }
}
