import Foundation
import Testing
@testable import lily

/// The join sheet for someone already in the link's chat: "Open chat" hands them the chat, from Mine when Mine holds
/// it and by the join's idempotent call when it does not.
extension JoinGroupChatViewModelTests {
    /// Someone already in the chat whose Mine holds it gets it from there: no request, so nothing to gate, throttle
    /// or fail, however often they tap.
    @Test func someoneAlreadyInOpensTheChatFromMineWithoutARequest() async throws {
        let viewModel = await ready(.fixture(chatId: "c", memberCount: 50, isMember: true))
        #expect(viewModel.canJoin, "a member opens a full chat all the same")
        harness.store.add(joined)
        chats.joinResult = .failure(.network)

        await viewModel.join()

        #expect(chats.joinedTokens.isEmpty && chats.previewedTokens.count == 1, "nothing is asked")
        #expect(viewModel.joinedChat == joined && opened.values == [joined] && !viewModel.isJoining)
        #expect(harness.store.groups == [joined] && harness.presentedError == nil)
        let line = try #require(harness.logs(.info).last)
        #expect(line.contains("Group chat c") && line.contains("already") && !line.contains("Friday"))
    }

    /// Mine may not hold the chat yet (a launch opened by the link, a join made on another device): the same call
    /// fetches it, since the backend answers a member the chat as it is.
    @Test func someoneAlreadyInWhoseChatMineDoesNotHoldFetchesIt() async {
        let viewModel = await ready(.fixture(chatId: "c", memberCount: 4, isMember: true))

        await viewModel.join()

        #expect(chats.joinedTokens == [link.token] && opened.values == [joined])
        #expect(harness.store.groups == [joined], "Mine takes the chat")
    }

    /// Being in the chat before the request and after it proves nothing about the request: a failed fetch reaches
    /// the popup instead of being read back as landed, nothing opens, and the next tap asks again.
    @Test(arguments: [AppError.network, .inviteLinkUnavailable, .rateLimited(retryAfter: nil)])
    func aFailedFetchForSomeoneAlreadyInReachesThePopup(error: AppError) async {
        let member = GroupChatInvitePreview.fixture(chatId: "c", memberCount: 4, isMember: true)
        let viewModel = await ready(member)
        chats.joinResult = .failure(error)

        await viewModel.join()

        #expect(harness.presentedError == error && viewModel.joinedChat == nil && opened.values.isEmpty)
        #expect(!harness.logs(.info).contains { $0.contains("landed despite") }, "still a member is no proof")
        #expect(viewModel.state == .ready(member) && viewModel.canJoin && harness.store.groups.isEmpty)

        chats.joinResult = .success(joined)
        await viewModel.join()
        #expect(chats.joinedTokens.count == 2 && opened.values == [joined])
    }
}
