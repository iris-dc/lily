import Foundation
import Testing
@testable import lily

/// A refusal the sheet shows as a product state is a warning; error-level lines stay faults.
extension NewGroupChatViewModelTests {
    @Test func anUnknownPersonIsLoggedAtWarning() async {
        chats.createResult = .failure(.overtaken(.personOutOfReach))
        let viewModel = await filledSheet()

        await viewModel.submit()

        #expect(harness.logger.count(in: .groups, at: .warning, mentioning: "Create failed", clientID) == 1)
        #expect(harness.logger.count(in: .groups, at: .error, mentioning: "Create failed") == 0)
    }

    @Test func theLimitOfOwnedChatsIsLoggedAtWarning() async {
        chats.createResult = .failure(.groupChatLimit)
        let viewModel = await filledSheet()

        await viewModel.submit()

        #expect(harness.logger.count(in: .groups, at: .warning, mentioning: "Create failed", clientID) == 1)
        #expect(harness.logger.count(in: .groups, at: .error, mentioning: "Create failed") == 0)
    }

    @Test func aFaultIsStillLoggedAtError() async {
        chats.createResult = .failure(.groupChatCreationFailed)
        let viewModel = await filledSheet()

        await viewModel.submit()

        #expect(harness.logger.count(in: .groups, at: .error, mentioning: "Create failed", clientID) == 1)
    }
}
