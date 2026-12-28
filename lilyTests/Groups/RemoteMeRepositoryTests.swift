import Foundation
import Testing
@testable import lily

@MainActor
struct RemoteMeRepositoryTests {
    private let client = FakeAPIClient()

    private var repository: RemoteMeRepository { RemoteMeRepository(client: client) }

    @Test func meGetsTheMeResource() async throws {
        let account = Account.fixture()
        client.responses = [account]

        #expect(try await repository.me() == account)
        let request = try #require(client.requests.first)
        #expect(request.method == .get && request.path == "/api/me" && request.body == nil && request.queryItems.isEmpty)
    }

    /// This route has no fallback of its own, so a code it does not know is `.unknown`; the shared mapping has its own tests.
    @Test func unnamedFailuresFallBackToUnknown() async {
        client.error = APIError.http(status: 400, body: APIErrorBody(code: "VALIDATION_FAILED", message: "m"))
        await #expect(throws: AppError.unknown) { try await repository.me() }
    }

    @Test func deletionPlanGetsThePreview() async throws {
        let plan = DeletionPlan(groupsTransferring: 2,
                                groupsDeleted: 1,
                                eventsCancelled: 1,
                                entriesWithdrawn: 3,
                                tournamentsCancelled: 0)
        client.responses = [plan]

        #expect(try await repository.deletionPlan() == plan)
        let request = try #require(client.requests.first)
        #expect(request.method == .get && request.path == "/api/me/deletion-plan" && request.body == nil)
    }

    /// `202 Accepted`, empty body, first call and replays alike.
    @Test func deleteAccountDeletesTheMeResource() async throws {
        client.responses = [NoContent()]

        #expect(try await repository.deleteAccount() == .claimed)

        let request = try #require(client.requests.first)
        #expect(request.method == .delete && request.path == "/api/me" && request.body == nil)
    }

    @Test func theDeletionRoutesFallBackToTheirOwnErrors() async {
        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.deletionPlanUnavailable) { try await repository.deletionPlan() }
        await #expect(throws: AppError.accountDeletionFailed) { try await repository.deleteAccount() }
    }

    /// The tombstone's categorical 401 (`UNAUTHENTICATED`, "This account was deleted") is the caller gate's own
    /// word that the job completed: an answer to the delete, not a failure of it.
    @Test func aPostCompletionReplayIsToldTheAccountIsDeleted() async throws {
        client.error = APIError.http(status: 401,
                                     body: APIErrorBody(code: "UNAUTHENTICATED", message: "This account was deleted"))

        #expect(try await repository.deleteAccount() == .alreadyDeleted)
    }

    /// The security chain's 401 for a token it does not take has no body, and neither has the client's own for a
    /// token that cannot be had: the session is over, and nothing was said about the account.
    @Test(arguments: [nil, APIErrorBody(code: "NOT_THE_GATE", message: "m")])
    func a401ThatNamesNoDeletionOnTheDeleteIsAnExpiredSession(body: APIErrorBody?) async {
        client.error = APIError.http(status: 401, body: body)

        await #expect(throws: AppError.sessionExpired) { try await repository.deleteAccount() }
    }

    /// The gate's code under another status is no word of a deletion.
    @Test func theGatesCodeCountsOnlyOnA401() {
        let body = APIErrorBody(code: "UNAUTHENTICATED", message: "m")
        #expect(APIError.http(status: 401, body: body).saysTheAccountIsDeleted)
        #expect(!APIError.http(status: 403, body: body).saysTheAccountIsDeleted)
        #expect(!APIError.http(status: 401, body: nil).saysTheAccountIsDeleted)
        #expect(!APIError.decodingFailed.saysTheAccountIsDeleted)
    }

    @Test func aLostConnectionOnTheDeleteIsANetworkFailureAndACancellationPassesThrough() async {
        client.error = URLError(.networkConnectionLost)
        await #expect(throws: AppError.network) { try await repository.deleteAccount() }
        client.error = URLError(.cancelled)
        await #expect(throws: URLError.self) { try await repository.deleteAccount() }
    }

    /// The poll's read is not the delete: its 401 stays the one every route reads, with or without the gate's body.
    @Test func theAccountReadMapsEvery401ToAnExpiredSession() async {
        client.error = APIError.http(status: 401,
                                     body: APIErrorBody(code: "UNAUTHENTICATED", message: "This account was deleted"))
        await #expect(throws: AppError.sessionExpired) { try await repository.me() }
    }
}
