import Foundation
import Testing
@testable import lily

@MainActor
struct RemoteModerationRepositoryTests {
    private let client = FakeAPIClient()

    private var repository: RemoteModerationRepository { RemoteModerationRepository(client: client) }

    @Test func reportPostsTheTargetReasonAndTrimmedComment() async throws {
        let receipt = ReportReceipt(id: "r1", createdAt: .now)
        client.responses = [receipt]
        let payload = ReportPayload(target: .group(id: "g1"), reason: .spam, comment: "  Sells things  ")

        #expect(try await repository.report(payload) == receipt)
        let request = try #require(client.requests.first)
        #expect(request.method == .post && request.path == "/api/reports")
        #expect(request.body as? ReportPayload == payload)
        let json = try ContractSamples.jsonObject(of: payload, as: String.self)
        #expect(json == ["targetType": "group", "targetId": "g1", "groupId": "g1", "reason": "spam", "comment": "Sells things"])
    }

    /// A blank comment is left out, never sent as `null`.
    @Test func absentReportFieldsAreLeftOut() throws {
        let payload = ReportPayload(target: .group(id: "g1"), reason: .other, comment: "   ")
        let json = try ContractSamples.jsonObject(of: payload, as: String.self)

        #expect(json == ["targetType": "group", "targetId": "g1", "groupId": "g1", "reason": "other"])
    }

    /// A tournament's report names the tournament and its room, which share the id (B3: `targetType: "tournament"`).
    @Test func aTournamentReportCarriesTheTournamentAsItsRoom() throws {
        let payload = ReportPayload(target: .tournament(id: "t1"), reason: .inappropriate)
        let json = try ContractSamples.jsonObject(of: payload, as: String.self)

        #expect(json == ["targetType": "tournament", "targetId": "t1", "groupId": "t1", "reason": "inappropriate"])
    }

    @Test func blockRoutesAnswerTheWholeListAsASet() async throws {
        client.responses = [BlockedUsers(blockedUserIds: ["u-7"]), BlockedUsers(blockedUserIds: ["u-7", "u-9"])]

        #expect(try await repository.blocks() == ["u-7"])
        #expect(try await repository.block(userID: "u-9") == ["u-7", "u-9"])

        #expect(client.requests.map(\.method) == [.get, .put])
        #expect(client.requests.map(\.path) == ["/api/blocks", "/api/blocks/u-9"])
        #expect(client.requests.allSatisfy { $0.body == nil })
    }

    @Test func moderationCodesMapToTheirOwnErrors() async {
        client.error = APIError.http(status: 409, body: APIErrorBody(code: "BLOCK_LIMIT", message: "m"))
        await #expect(throws: AppError.blockLimitReached) { try await repository.block(userID: "u-9") }

        let report = ReportPayload(target: .group(id: "x"), reason: .spam)
        client.error = APIError.http(status: 404, body: APIErrorBody(code: "USER_NOT_FOUND", message: "m"))
        await #expect(throws: AppError.userNotFound) { try await repository.report(report) }

        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.reportFailed) { try await repository.report(report) }
        await #expect(throws: AppError.unknown) { try await repository.blocks() }
    }

    /// The backend answers a report of a person from somebody who shares no room and no game with them as
    /// `USER_NOT_FOUND`, whether or not the account is there: the app says the person is out of reach, never
    /// that the account is gone. The same code on a profile photo's report keeps its own meaning.
    @Test func aReportOfAPersonTheCallerSharesNothingWithIsOutOfReach() async throws {
        client.error = APIError.http(status: 404, body: APIErrorBody(code: "USER_NOT_FOUND", message: "m"))

        await #expect(throws: AppError.overtaken(.personOutOfReach)) {
            try await repository.report(ReportPayload(target: .user("u-2"), reason: .harassment))
        }
        await #expect(throws: AppError.userNotFound) {
            try await repository.report(ReportPayload(target: .avatar(of: "u-2"), reason: .inappropriate))
        }
        let json = try ContractSamples.jsonObject(of: ReportPayload(target: .user("u-2"), reason: .harassment), as: String.self)
        #expect(json == ["targetType": "user", "targetId": "u-2", "reason": "harassment"])
    }
}
