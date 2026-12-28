import Foundation
import Testing
@testable import lily

/// The routes outside chat whose `429` can name a wait of hours: an invite into a game or a tournament, a
/// photo's upload ticket, a new time for a session. Each hands the wait on as it came, whatever the route falls
/// back to, so the popup says the allowance is used up and when to come back.
@MainActor
struct HourLongWaitTests {
    private static let halfADay: TimeInterval = 43_200
    private let client = FakeAPIClient()
    private let expected = AppError.rateLimited(retryAfter: HourLongWaitTests.halfADay)

    init() {
        client.error = APIError.http(status: 429,
                                     body: APIErrorBody(code: "RATE_LIMITED", message: "Slow down"),
                                     retryAfter: Self.halfADay)
    }

    @Test func anInviteIntoAGameOrATournamentKeepsTheWait() async {
        await #expect(throws: expected) {
            try await RemoteEventInviteRepository(client: client).invite(groupID: "e1", userID: "u-2")
        }
        await #expect(throws: expected) {
            try await RemoteTournamentInviteRepository(client: client).invite(groupID: "t1", userID: "u-2")
        }
        #expect(client.requests.map(\.path) == ["/api/events/e1/invites", "/api/tournaments/t1/invites"])
    }

    @Test func aPhotosUploadTicketKeepsTheWait() async {
        let request = PhotoUploadRequest(sizeBytes: 338_044, thumbnailSizeBytes: 31_020)

        await #expect(throws: expected) {
            try await RemoteProfileRepository(client: client).requestAvatarUpload(request)
        }
        await #expect(throws: expected) {
            try await RemoteMyCoachRepository(client: client).requestPhotoUpload(request)
        }
        #expect(client.requests.map(\.path) == [AppConfig.API.Paths.profileAvatarUploads,
                                                AppConfig.API.Paths.myCoachPhotoUploads])
    }

    @Test func aNewTimeForASessionKeepsTheWait() async {
        await #expect(throws: expected) {
            try await RemoteBookingRepository(client: client).propose(id: "b1", startsAt: .now + .day)
        }
    }

    /// The same words on every one of them: the wait as a person plans by it, never "a few seconds".
    @Test func theWaitIsSaidInWords() {
        let message = ErrorMessageMapper.message(for: expected)

        #expect(message.title == "That's the limit for now")
        #expect(message.body == "You've done this as often as you can for now. Try again in about 12 hours.")
        #expect(ErrorMessageMapper.message(for: .rateLimited(retryAfter: 86_400)).body.hasSuffix("Try again tomorrow."))
        #expect(expected.isRefusalOfAnyWrite, "logged as a refusal the screen expects, never as a fault")
        #expect(PhotoFailure.isExpected(expected), "also where a photo's ticket was refused")
    }
}
