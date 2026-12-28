import Foundation
import Testing
@testable import lily

/// The profile's menu: who may be reported and blocked from it, and what a block there does.
@MainActor
struct UserProfileModerationTests {
    private let harness = GroupHarness()
    private let users = FakeUserRepository()
    private let moderation = FakeModerationRepository()
    private let blockedHere = Recorded<String>()

    private func makeBlocks() -> BlockListStore {
        BlockListStore(repository: moderation, identity: harness.identity, logger: harness.logger)
    }

    private func makeViewModel(destination: UserProfileDestination = .fixture(),
                               blocks: BlockListStore?) -> UserProfileViewModel {
        let blockedHere = blockedHere
        return UserProfileViewModel(destination: destination,
                                    repository: users,
                                    identity: harness.identity,
                                    conversations: ConversationStarter(repository: users,
                                                                       myGroups: harness.store,
                                                                       places: harness.places,
                                                                       errorCenter: harness.errorCenter,
                                                                       logger: harness.logger,
                                                                       tryAgainDelay: .zero),
                                    blocks: blocks,
                                    onBlocked: { blockedHere.record($0) },
                                    errorCenter: harness.errorCenter,
                                    logger: harness.logger)
    }

    @Test func anotherPersonMayBeReportedAndBlockedByASignedInCaller() {
        let viewModel = makeViewModel(blocks: makeBlocks())

        #expect(viewModel.canReport && viewModel.canBlock && viewModel.reportTarget == .user("u-2"))

        harness.identity.currentUserID = nil
        #expect(!viewModel.canReport && !viewModel.canBlock, "a guest reports and blocks nobody")
    }

    @Test func oneIsNeverOfferedOnesOwnProfile() {
        let mine = makeViewModel(destination: .fixture(userId: TestFixtures.user.id), blocks: makeBlocks())

        #expect(!mine.canReport && !mine.canBlock)
    }

    @Test func withoutABlockListTheMenuReportsOnly() async {
        let viewModel = makeViewModel(blocks: nil)

        #expect(viewModel.canReport && !viewModel.canBlock)
        await viewModel.block()
        #expect(moderation.blockedUserIDs.isEmpty && blockedHere.values.isEmpty)
    }

    @Test func blockingTellsTheListAndWhoeverHoldsThatPersonsItems() async {
        let blocks = makeBlocks()
        let viewModel = makeViewModel(blocks: blocks)

        await viewModel.block()
        await viewModel.block()

        #expect(moderation.blockedUserIDs == ["u-2"], "one blocked already is not blocked again")
        #expect(blocks.blockedUserIDs == ["u-2"] && blockedHere.values == ["u-2"] && !viewModel.canBlock)
        #expect(viewModel.canReport, "a blocked person can still be reported")
        #expect(harness.logs(.info).mentioning("Blocked user u-2", "profile").count == 1 && harness.presentedError == nil)
    }

    /// The backend keeps a blocked person's conversation out of the caller's chats, so the profile offers none.
    @Test func aBlockedPersonIsOfferedNoMessage() async {
        let viewModel = makeViewModel(blocks: makeBlocks())
        #expect(viewModel.canMessage)

        await viewModel.block()

        #expect(!viewModel.canMessage)
        await viewModel.message()
        #expect(viewModel.openedConversation == nil && users.conversationRequests.isEmpty)
    }

    @Test func aRefusedBlockReachesThePopupAndTellsNobody() async {
        let viewModel = makeViewModel(blocks: makeBlocks())

        moderation.error = AppError.blockLimitReached
        await viewModel.block()

        #expect(harness.presentedError == .blockLimitReached && blockedHere.values.isEmpty && viewModel.canBlock)
        #expect(harness.logs(.warning).mentioning("Blocking user u-2").count == 1 && harness.logs(.error).isEmpty)

        moderation.error = AppError.network
        await viewModel.block()
        #expect(harness.logs(.error).mentioning("Blocking user u-2").count == 1)
    }
}
