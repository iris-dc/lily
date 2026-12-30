import Foundation
import Testing
@testable import lily

/// What a group chat's invite link sheet hands to the system's share: the link it holds, named by the chat alone,
/// since the link is a secret.
@MainActor
struct InviteLinkShareRequestTests {
    private let logger = SpyLogger()
    private let repository = FakeGroupChatRepository()

    private func makeViewModel() -> GroupChatInviteLinkViewModel {
        GroupChatInviteLinkViewModel(chat: .groupChatFixture(id: "c", role: .owner),
                                     repository: repository,
                                     links: InviteLinkMemory(),
                                     pasteboard: SpyPasteboard(),
                                     errorCenter: ErrorCenter(logger: logger),
                                     logger: logger,
                                     tryAgainDelay: .zero,
                                     sleep: { _ in })
    }

    /// Nothing to share until the link is read; then the link on screen, and after a reset the new one.
    @Test func theSheetSharesTheLinkItHolds() async throws {
        let viewModel = makeViewModel()
        #expect(viewModel.shareRequest == nil)

        await viewModel.load()
        let first = try #require(viewModel.shareRequest)
        #expect(first.link == FakeGroupChatRepository.link("first") && first.link == viewModel.link)

        await viewModel.reset()
        #expect(viewModel.shareRequest?.link == FakeGroupChatRepository.link("second"))
    }

    /// Shared through the app's presenter, taken by the system or not, the log names the chat and never the link.
    @Test func sharingTheLinkLogsTheChatAndNeverTheLink() async throws {
        let viewModel = makeViewModel()
        await viewModel.load()
        let request = try #require(viewModel.shareRequest)
        let stage = FakeShareStage()
        stage.takesSheet = false

        SharePresenter(stage: stage, logger: logger).share(request, from: ShareAnchor())

        let leaks = logger.entries.map { $0.message }.filter { line in
            ["join#", "#first", "iskra.red"].contains { line.contains($0) }
        }
        #expect(stage.links == [request.link] && leaks.isEmpty, "\(leaks)")
        #expect(logger.count(in: .ui, mentioning: "group chat c") == 2, "the ask and the sheet that did not go up")
    }
}
