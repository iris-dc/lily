import Foundation
import Testing
@testable import lily

/// The four invite link routes of the remote repository: where each goes, what it carries and how its refusals read.
@MainActor
struct RemoteGroupChatInviteLinkTests {
    private let client = FakeAPIClient()
    private let token = GroupChatInviteLink.fixtureToken
    private let link = FakeGroupChatRepository.link("first")

    private var repository: RemoteGroupChatRepository { RemoteGroupChatRepository(client: client) }

    private func refusal(_ code: String, status: Int = 409) -> APIError {
        .http(status: status, body: APIErrorBody(code: code, message: "m"))
    }

    @Test func theLinkAndItsResetArePostsWithoutABody() async throws {
        let fresh = FakeGroupChatRepository.link("second")
        client.responses = [GroupChatInviteLinkAnswer(url: link), GroupChatInviteLinkAnswer(url: fresh)]

        #expect(try await repository.inviteLink(chatID: "c") == link)
        #expect(try await repository.resetInviteLink(chatID: "c") == fresh)

        #expect(client.requests.map(\.path) == ["/api/group-chats/c/invite-link", "/api/group-chats/c/invite-link/reset"])
        #expect(client.requests.allSatisfy { $0.method == .post && $0.body == nil && $0.queryItems.isEmpty })
    }

    /// The backend still spells a link on the API's host; the app hands the same token out on the site's, where a
    /// link that does not open the app lands on a page. An answer that is no invite link is handed out as it came.
    @Test func aLinkAnsweredOnTheFormerHostIsHandedOutOnTheSites() async throws {
        let former = try #require(URL(string: "https://api.iskra.red/join#\(token)"))
        let foreign = try #require(URL(string: "https://example.org/join#\(token)"))
        client.responses = [GroupChatInviteLinkAnswer(url: former), GroupChatInviteLinkAnswer(url: former),
                            GroupChatInviteLinkAnswer(url: foreign)]
        let onTheSite = try #require(URL(string: "https://iskra.red/join#\(token)"))

        #expect(try await repository.inviteLink(chatID: "c") == onTheSite)
        #expect(try await repository.resetInviteLink(chatID: "c") == onTheSite)
        #expect(try await repository.inviteLink(chatID: "c") == foreign)
    }

    /// The token is a secret: it rides in the body, never in the path or a query, which the client logs.
    @Test func thePreviewAndTheJoinCarryTheTokenInTheBodyAlone() async throws {
        let preview = GroupChatInvitePreview.fixture()
        let chat = SportGroup.groupChatFixture(memberCount: 4)
        client.responses = [preview, chat]

        #expect(try await repository.previewInvite(token: token) == preview)
        #expect(try await repository.join(token: token) == chat)

        #expect(client.requests.map(\.path) == ["/api/group-chats/invite-links/preview", "/api/group-chats/invite-links/join"])
        for request in client.requests {
            #expect(request.method == .post && request.queryItems.isEmpty && !request.path.contains(token))
            #expect(request.body as? GroupChatInviteTokenPayload == GroupChatInviteTokenPayload(token: token))
        }
    }

    /// A dead link has copy of its own on both routes; a chat without room reads as the chat's "full"; a member's
    /// reset and a room that is no chat are the route's own failure, never a line about admins; an outsider's read
    /// stays "not found".
    @Test func theRefusalsReadInALinksWords() async {
        client.error = refusal("INVITE_LINK_NOT_FOUND", status: 404)
        await #expect(throws: AppError.inviteLinkNotFound) { try await repository.previewInvite(token: token) }
        await #expect(throws: AppError.inviteLinkNotFound) { try await repository.join(token: token) }
        client.error = refusal("GROUP_FULL")
        await #expect(throws: AppError.groupChatFull) { try await repository.join(token: token) }
        client.error = refusal("FORBIDDEN", status: 403)
        await #expect(throws: AppError.inviteLinkUnavailable) { try await repository.resetInviteLink(chatID: "c") }
        await #expect(throws: AppError.inviteLinkUnavailable) { try await repository.inviteLink(chatID: "c") }
        client.error = refusal("GROUP_NOT_FOUND", status: 404)
        await #expect(throws: AppError.groupNotFound) { try await repository.inviteLink(chatID: "c") }
        client.error = refusal("TRY_AGAIN")
        await #expect(throws: AppError.tryAgain) { try await repository.join(token: token) }
        client.error = URLError(.notConnectedToInternet)
        await #expect(throws: AppError.network) { try await repository.join(token: token) }
    }

    /// The ask has an allowance of its own, and an ask or a reset can lose a race for the chat's links: neither
    /// is the route's failure. The first reads as the throttle any write can meet, with the wait the backend
    /// names beside it, the second as a write to repeat.
    @Test func anAskOverItsAllowanceOrInARaceIsNotTheRoutesFailure() async {
        client.error = refusal("RATE_LIMITED", status: 429)
        await #expect(throws: AppError.rateLimited(retryAfter: nil)) { try await repository.inviteLink(chatID: "c") }
        client.error = APIError.http(status: 429, body: APIErrorBody(code: "RATE_LIMITED", message: "m"), retryAfter: 6)
        await #expect(throws: AppError.rateLimited(retryAfter: 6)) { try await repository.inviteLink(chatID: "c") }
        client.error = refusal("TRY_AGAIN")
        await #expect(throws: AppError.tryAgain) { try await repository.inviteLink(chatID: "c") }
        await #expect(throws: AppError.tryAgain) { try await repository.resetInviteLink(chatID: "c") }
    }

    @Test(arguments: [APIError.http(status: 500, body: nil), .decodingFailed, .notHTTPResponse,
                      .http(status: 400, body: APIErrorBody(code: "VALIDATION_FAILED", message: "m"))])
    func everyLinkRouteFallsBackToTheSameFailure(failure: APIError) async {
        client.error = failure
        await #expect(throws: AppError.inviteLinkUnavailable) { try await repository.inviteLink(chatID: "c") }
        await #expect(throws: AppError.inviteLinkUnavailable) { try await repository.resetInviteLink(chatID: "c") }
        await #expect(throws: AppError.inviteLinkUnavailable) { try await repository.previewInvite(token: token) }
        await #expect(throws: AppError.inviteLinkUnavailable) { try await repository.join(token: token) }
    }

    @Test func theLinkErrorsSayWhatHappenedToTheLink() {
        let dead = ErrorMessageMapper.message(for: .inviteLinkNotFound)
        #expect(dead.title == "This invite link no longer works" && dead.body == "Ask someone in the chat for a new one.")
        let unavailable = ErrorMessageMapper.message(for: .inviteLinkUnavailable)
        #expect(unavailable.title == "Invite link unavailable" && unavailable != ErrorMessageMapper.unknownMessage)
    }
}
