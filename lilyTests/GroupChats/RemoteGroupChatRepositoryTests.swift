import Foundation
import Testing
@testable import lily

@MainActor
struct RemoteGroupChatRepositoryTests {
    nonisolated private static let otherFailures: [APIError] = [
        .http(status: 500, body: nil), .http(status: 400, body: APIErrorBody(code: "VALIDATION_FAILED", message: "m")),
        .decodingFailed, .notHTTPResponse,
    ]

    private let client = FakeAPIClient()
    private let chat = SportGroup.groupChatFixture(role: .owner)

    private var repository: RemoteGroupChatRepository { RemoteGroupChatRepository(client: client) }

    private func refusal(_ code: String, status: Int = 409) -> APIError {
        .http(status: status, body: APIErrorBody(code: code, message: "m"))
    }

    @Test func createPostsTheDraft() async throws {
        client.responses = [chat]
        let draft = GroupChatDraft.fixture()

        #expect(try await repository.create(draft) == chat)
        let request = try #require(client.requests.first)
        #expect(request.method == .post && request.path == "/api/group-chats" && request.queryItems.isEmpty)
        #expect(request.body as? CreateGroupChatPayload == CreateGroupChatPayload(draft: draft))
    }

    /// The cap has copy of its own; an id someone else owns is the chat's creation failure, not the group's; a reused
    /// id is what `CreateFlow` settles; anything without a code falls back.
    @Test func createMapsItsRefusals() async {
        client.error = refusal("GROUP_CHAT_LIMIT")
        await #expect(throws: AppError.groupChatLimit) { try await repository.create(.fixture()) }
        client.error = refusal("GROUP_ID_TAKEN")
        await #expect(throws: AppError.groupChatCreationFailed) { try await repository.create(.fixture()) }
        client.error = refusal("GROUP_ID_REUSED")
        await #expect(throws: AppError.createIdReused) { try await repository.create(.fixture()) }
        client.error = refusal("USER_NOT_FOUND", status: 404)
        await #expect(throws: AppError.overtaken(.personOutOfReach)) { try await repository.create(.fixture()) }
        client.error = URLError(.notConnectedToInternet)
        await #expect(throws: AppError.network) { try await repository.create(.fixture()) }
    }

    @Test(arguments: otherFailures)
    func everyRouteFallsBackToItsOwnFailure(failure: APIError) async {
        client.error = failure
        await #expect(throws: AppError.groupChatCreationFailed) { try await repository.create(.fixture()) }
        await #expect(throws: AppError.groupChatPeopleUnavailable) { try await repository.candidates(chatID: nil) }
        await #expect(throws: AppError.groupChatUpdateFailed) { try await repository.add(userIDs: ["u-4"], to: "c") }
        await #expect(throws: AppError.groupChatUpdateFailed) { try await repository.rename(id: "c", to: "Padel") }
    }

    @Test func candidatesReadTheCallersPoolOrTheChatsOwn() async throws {
        let marta = InviteCandidate.fixture(userId: "u-2", displayName: "Marta")
        client.responses = [Page<InviteCandidate>(items: [marta]), Page<InviteCandidate>(items: [marta])]

        #expect(try await repository.candidates(chatID: nil) == [marta])
        #expect(try await repository.candidates(chatID: "c") == [marta])
        #expect(client.requests.map(\.path) == ["/api/group-chats/candidates", "/api/group-chats/c/candidates"])
        #expect(client.requests.allSatisfy { $0.method == .get && $0.body == nil })
    }

    @Test func addPostsTheIdsAndRenamePutsTheName() async throws {
        client.responses = [chat, chat]

        #expect(try await repository.add(userIDs: ["u-4", "u-5"], to: "c") == chat)
        #expect(try await repository.rename(id: "c", to: "Padel") == chat)
        let add = try #require(client.requests.first)
        let rename = try #require(client.requests.last)
        #expect(add.method == .post && add.path == "/api/group-chats/c/members")
        #expect(add.body as? AddGroupChatMembersPayload == AddGroupChatMembersPayload(userIds: ["u-4", "u-5"]))
        #expect(rename.method == .put && rename.path == "/api/group-chats/c")
        #expect(rename.body as? RenameGroupChatPayload == RenameGroupChatPayload(name: "Padel"))
    }

    /// The group table's codes in a chat's words: the chat is full, and a forbidden rename or a room that is no chat
    /// is the route's own failure, never a line about a group's admins; a chat that is gone stays "not found".
    @Test func aChatsRefusalsAreRestatedInItsWords() async {
        client.error = refusal("GROUP_FULL")
        await #expect(throws: AppError.groupChatFull) { try await repository.add(userIDs: ["u-4"], to: "c") }
        client.error = refusal("FORBIDDEN", status: 403)
        await #expect(throws: AppError.groupChatUpdateFailed) { try await repository.rename(id: "c", to: "Padel") }
        await #expect(throws: AppError.groupChatUpdateFailed) { try await repository.add(userIDs: ["u-4"], to: "c") }
        await #expect(throws: AppError.groupChatPeopleUnavailable) { try await repository.candidates(chatID: "c") }
        client.error = refusal("GROUP_NOT_FOUND", status: 404)
        await #expect(throws: AppError.groupNotFound) { try await repository.add(userIDs: ["u-4"], to: "c") }
        client.error = refusal("NOT_A_MEMBER", status: 403)
        await #expect(throws: AppError.notAMember) { try await repository.candidates(chatID: "c") }
    }

    @Test func theNewErrorsNameTheChatAndItsLimits() {
        let full = ErrorMessageMapper.message(for: .groupChatFull)
        #expect(full.title == "This chat is full" && full.body.contains("\(AppConfig.GroupChats.memberRange.upperBound)"))
        let limit = ErrorMessageMapper.message(for: .groupChatLimit)
        #expect(limit.title == "Too many group chats" && limit.body.contains("\(AppConfig.GroupChats.maxChats)"))
        #expect(ErrorMessageMapper.message(for: .groupChatCreationFailed).title == "Couldn't create the chat")
        #expect(ErrorMessageMapper.message(for: .groupChatUpdateFailed).title == "Couldn't update the chat")
        #expect(ErrorMessageMapper.message(for: .groupChatPeopleUnavailable).title == "Couldn't load people")
    }
}
