import Foundation
import Testing
@testable import lily

/// The sheet an invite link opens: the preview, then the join made by a tap. Someone already in the chat is in
/// `+Members`.
@MainActor
struct JoinGroupChatViewModelTests {
    let harness = GroupHarness()
    let chats = FakeGroupChatRepository()
    let opened = Recorded<SportGroup>()
    private let sessionChecks = CallCounter()
    let link = GroupChatInviteLink.fixture()
    let joined = SportGroup.groupChatFixture(id: "c", memberCount: 4, role: .member)

    private func makeViewModel() -> JoinGroupChatViewModel {
        chats.joinResult = .success(joined)
        return JoinGroupChatViewModel(link: link,
                                      repository: chats,
                                      identity: harness.identity,
                                      store: harness.store,
                                      errorCenter: harness.errorCenter,
                                      logger: harness.logger,
                                      tryAgainDelay: .zero,
                                      confirmSession: sessionChecks.increment,
                                      onJoined: opened.record)
    }

    /// A sheet that read its preview: a chat of three the caller is not in, unless `preview` says otherwise.
    func ready(_ preview: GroupChatInvitePreview = .fixture()) async -> JoinGroupChatViewModel {
        chats.previewResults = [.success(preview)]
        let viewModel = makeViewModel()
        await viewModel.load()
        return viewModel
    }

    @Test func thePreviewIsReadForTheLinkAfterTheSessionCheck() async {
        let viewModel = makeViewModel()
        #expect(viewModel.state == .loading && !viewModel.canJoin)

        await viewModel.load()

        #expect(viewModel.state == .ready(.fixture()) && viewModel.canJoin && !viewModel.isJoining)
        #expect(chats.previewedTokens == [link.token] && sessionChecks.count == 1)
        #expect(chats.joinedTokens.isEmpty && harness.store.groups.isEmpty, "a link alone joins nothing")
    }

    @Test func aSecondLoadWhileOneIsOutIsDropped() async {
        let viewModel = makeViewModel()
        chats.holdsRequests = true

        let load = Task { await viewModel.load() }
        await settle(until: { chats.isHolding })
        await viewModel.load()
        chats.releaseRequests()
        await load.value

        #expect(chats.previewedTokens.count == 1 && viewModel.state == .ready(.fixture()))
    }

    /// A guest's sheet is never up; should the pool end the session during the check, nothing is asked.
    @Test func nothingIsAskedWithNobodySignedIn() async {
        harness.identity.currentUserID = nil
        let viewModel = makeViewModel()

        await viewModel.load()
        await viewModel.join()

        #expect(chats.previewedTokens.isEmpty && chats.joinedTokens.isEmpty && viewModel.state == .loading)
    }

    /// A dead link is a state of the sheet, logged as a refusal the screen expects, never a popup.
    @Test func aDeadLinkIsAStateNotAPopup() async {
        chats.previewResults = [.failure(.inviteLinkNotFound)]
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.state == .dead && !viewModel.canJoin && harness.presentedError == nil)
        #expect(harness.logs(.warning).count == 1 && harness.logs(.error).isEmpty)
    }

    @Test(arguments: [AppError.network, .inviteLinkUnavailable, .rateLimited(retryAfter: nil)])
    func aFailedPreviewReachesThePopupAndTheRetryReadsAgain(error: AppError) async {
        chats.previewResults = [.failure(error), .success(.fixture())]
        let viewModel = makeViewModel()

        await viewModel.load()
        #expect(viewModel.state == .failed && harness.presentedError == error && !viewModel.canJoin)
        #expect(harness.logs(.error).count == 1)

        await viewModel.load()
        #expect(viewModel.state == .ready(.fixture()) && chats.previewedTokens.count == 2)
    }

    @Test func aDismissedSheetStaysQuiet() async {
        chats.thrownError = CancellationError()
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.state == .loading && harness.presentedError == nil && harness.logs(.error).isEmpty)
    }

    @Test func aPreviewForAPreviousCallerIsDropped() async {
        let viewModel = makeViewModel()
        chats.holdsRequests = true

        let load = Task { await viewModel.load() }
        await settle(until: { chats.isHolding })
        harness.identity.currentUserID = "someone-else"
        chats.releaseRequests()
        await load.value

        #expect(viewModel.state == .loading && harness.logger.hasLine(in: .cache, mentioning: "previous caller"))
    }

    /// The joined chat is in Mine before it opens, and the log names the chat, never its name.
    @Test func joiningPutsTheChatInMineAndOpensIt() async throws {
        let viewModel = await ready()

        await viewModel.join()

        #expect(chats.joinedTokens == [link.token] && viewModel.joinedChat == joined && !viewModel.isJoining)
        #expect(harness.store.groups == [joined] && opened.values == [joined] && harness.presentedError == nil)
        let line = try #require(harness.logs(.info).last)
        #expect(line.contains("Group chat c") && line.contains("invite link") && !line.contains("Friday"))

        #expect(!viewModel.canJoin, "the sheet is closing")
        await viewModel.join()
        #expect(chats.joinedTokens.count == 1 && opened.values.count == 1)
    }

    @Test func aSecondTapWhileTheJoinIsOutIsDroppedAndALostRaceIsRepeatedOnce() async {
        let viewModel = await ready()
        chats.holdsRequests = true
        let first = Task { await viewModel.join() }
        await settle(until: { viewModel.isJoining && chats.isHolding })
        await viewModel.join()
        chats.releaseRequests()
        await first.value
        #expect(chats.joinedTokens.count == 1 && opened.values == [joined])

        let raced = await ready()
        chats.joinResult = .failure(.tryAgain)
        await raced.join()
        #expect(chats.joinedTokens.count == 3 && harness.presentedError == .tryAgain, "one repeat, then the popup")
        #expect(raced.joinedChat == nil && raced.canJoin)
    }

    @Test func aFullChatKeepsTheButtonOff() async {
        let viewModel = await ready(.fixture(memberCount: 50))

        #expect(!viewModel.canJoin)
        await viewModel.join()

        #expect(chats.joinedTokens.isEmpty && harness.presentedError == nil)
    }

    /// The chat filled up under the sheet: the popup says so as an expected state, and the sheet reads the chat again.
    @Test func aChatThatFilledUpReachesThePopupAndTheSheetCatchesUp() async {
        let viewModel = await ready()
        chats.joinResult = .failure(.groupChatFull)
        chats.previewResults = [.success(.fixture(memberCount: 50))]

        await viewModel.join()

        #expect(harness.presentedError == .groupChatFull && viewModel.joinedChat == nil && opened.values.isEmpty)
        #expect(harness.logs(.warning).count == 1 && harness.logs(.error).isEmpty)
        #expect(viewModel.state == .ready(.fixture(memberCount: 50)) && !viewModel.canJoin)
        #expect(harness.store.groups.isEmpty && chats.previewedTokens.count == 2)
    }

    /// What the sheet's fade is keyed by: the state's case alone, so a chat read again swaps nothing on screen.
    @Test func thePhaseNamesTheStateWithoutTheChatItCarries() {
        typealias State = JoinGroupChatViewModel.State
        let roomy = State.ready(.fixture())
        let full = State.ready(.fixture(memberCount: 50))

        #expect(State.loading.phase == .waiting && State.dead.phase == .gone && State.failed.phase == .failed)
        #expect(roomy.phase == .arrived && roomy != full && roomy.phase == full.phase)
    }

    /// The owner reset the link between the preview and the tap: the sheet turns to its dead state, without a popup.
    @Test func aLinkResetBeforeTheTapTurnsTheSheetDead() async {
        let viewModel = await ready()
        chats.joinResult = .failure(.inviteLinkNotFound)

        await viewModel.join()

        #expect(viewModel.state == .dead && harness.presentedError == nil && viewModel.joinedChat == nil)
        #expect(harness.store.groups.isEmpty && opened.values.isEmpty && chats.joinedTokens.count == 1)
    }

    /// The backend commits before it answers: the preview says whether the caller is in, and the sheet then offers
    /// the chat instead of a popup.
    @Test(arguments: [AppError.network, .inviteLinkUnavailable])
    func aLostAnswerWhoseJoinLandedOffersTheChatWithoutAPopup(error: AppError) async {
        let viewModel = await ready()
        chats.joinResult = .failure(error)
        chats.previewResults = [.success(.fixture(memberCount: 4, isMember: true))]

        await viewModel.join()

        #expect(harness.presentedError == nil && viewModel.state == .ready(.fixture(memberCount: 4, isMember: true)))
        #expect(viewModel.joinedChat == nil && viewModel.canJoin)
        #expect(harness.logs(.info).contains { $0.contains("landed despite") })

        chats.joinResult = .success(joined)
        await viewModel.join()
        #expect(opened.values == [joined] && harness.store.groups == [joined])
    }

    @Test func aLostAnswerWhoseJoinDidNotLandKeepsThePopupAndTheSheet() async {
        let viewModel = await ready()
        chats.joinResult = .failure(.network)

        await viewModel.join()

        #expect(harness.presentedError == .network && viewModel.state == .ready(.fixture()) && viewModel.canJoin)
        #expect(harness.store.groups.isEmpty && opened.values.isEmpty)
    }

    @Test(arguments: [AppError.accountSuspended, .rateLimited(retryAfter: nil), .sessionExpired])
    func aRefusedJoinReachesThePopupAndTheSheetStays(error: AppError) async {
        let viewModel = await ready()
        chats.joinResult = .failure(error)

        await viewModel.join()

        #expect(harness.presentedError == error && viewModel.joinedChat == nil && viewModel.canJoin)
        #expect(chats.previewedTokens.count == 1, "a refusal is the backend's word; nothing is read back")
    }

    /// The answer belongs to whoever asked: after a sign-out or a switch nothing enters Mine and nothing opens.
    @Test func aJoinAnswerForAPreviousCallerIsDropped() async {
        let viewModel = await ready()
        chats.holdsRequests = true

        let join = Task { await viewModel.join() }
        await settle(until: { chats.isHolding })
        harness.identity.currentUserID = nil
        chats.releaseRequests()
        await join.value

        #expect(viewModel.joinedChat == nil && harness.store.groups.isEmpty && opened.values.isEmpty)
        #expect(harness.logger.hasLine(in: .cache, mentioning: "Group chat join answer", "previous caller"))
    }

    /// The sheet's Close and its swipe are off while `isJoining`, so a join is never left behind by its own sheet
    /// with its outcome unknown; the flag covers the whole request and nothing more.
    @Test func theSheetIsHeldForAsLongAsAJoinIsOut() async {
        let viewModel = await ready()
        #expect(!viewModel.isJoining)
        chats.holdsRequests = true

        let join = Task { await viewModel.join() }
        await settle(until: { chats.isHolding })
        #expect(viewModel.isJoining && viewModel.joinedChat == nil)
        chats.releaseRequests()
        await join.value

        #expect(!viewModel.isJoining && viewModel.joinedChat == joined)
    }
}
