import Foundation
import Testing
@testable import lily

/// The invite link sheet of a chat's info screen: the link read once, copied, and reset by the owner.
@MainActor
struct GroupChatInviteLinkViewModelTests {
    private let harness = GroupHarness()
    private let chats = FakeGroupChatRepository()
    private let sleep = HeldSleep()
    private let first = FakeGroupChatRepository.link("first")
    private let second = FakeGroupChatRepository.link("second")

    private func makeViewModel(role: MemberRole = .owner) -> GroupChatInviteLinkViewModel {
        GroupChatInviteLinkViewModel(chat: .groupChatFixture(id: "c", role: role),
                                     repository: chats,
                                     pasteboard: harness.pasteboard,
                                     errorCenter: harness.errorCenter,
                                     logger: harness.logger,
                                     tryAgainDelay: .zero,
                                     sleep: { [sleep] in try await sleep.sleep(for: $0) })
    }

    private func loaded(role: MemberRole = .owner) async -> GroupChatInviteLinkViewModel {
        let viewModel = makeViewModel(role: role)
        await viewModel.load()
        return viewModel
    }

    @Test func theLinkIsReadOnceForTheChat() async {
        let viewModel = makeViewModel()
        #expect(viewModel.link == nil && !viewModel.loadFailed && !viewModel.isLoading)

        await viewModel.load()
        await viewModel.load()

        #expect(viewModel.link == first && chats.linkRequests == ["c"] && harness.presentedError == nil)
        #expect(!viewModel.isLoading && !viewModel.loadFailed)
    }

    @Test func aSecondLoadWhileOneIsOutIsDropped() async {
        let viewModel = makeViewModel()
        chats.holdsRequests = true

        let load = Task { await viewModel.load() }
        await settle(until: { viewModel.isLoading && chats.isHolding })
        await viewModel.load()
        chats.releaseRequests()
        await load.value

        #expect(chats.linkRequests.count == 1 && viewModel.link == first)
    }

    /// The read makes the link when the chat has none, so a lost race is repeated once like any write.
    @Test func aLostRaceOnTheReadIsRepeatedOnce() async {
        chats.linkResults = [.failure(.tryAgain), .success(first)]

        let viewModel = await loaded()

        #expect(viewModel.link == first && chats.linkRequests.count == 2 && harness.presentedError == nil)
    }

    @Test(arguments: [AppError.network, .inviteLinkUnavailable, .groupNotFound])
    func aFailedReadReachesThePopupAndTheRetryReadsAgain(error: AppError) async {
        chats.linkResults = [.failure(error), .success(first)]
        let viewModel = makeViewModel()

        await viewModel.load()
        #expect(viewModel.link == nil && viewModel.loadFailed && harness.presentedError == error)
        #expect(harness.logs(.error).count == 1)

        await viewModel.load()
        #expect(viewModel.link == first && !viewModel.loadFailed && chats.linkRequests.count == 2)
    }

    @Test func aDismissedSheetStaysQuiet() async {
        chats.thrownError = CancellationError()

        let viewModel = await loaded()

        #expect(viewModel.link == nil && !viewModel.loadFailed && harness.presentedError == nil)
        #expect(harness.logs(.error).isEmpty)
    }

    /// What the sheet's fade is keyed by: the wait, the retry after a failed read, the link; a reset swaps the link
    /// under the same phase, so nothing but the link changes on screen.
    @Test func thePhaseNamesWhatTheSheetShowsNotTheLink() async {
        chats.linkResults = [.failure(.network), .success(first)]
        let viewModel = makeViewModel()
        #expect(viewModel.phase == .waiting)

        await viewModel.load()
        #expect(viewModel.phase == .failed)

        await viewModel.load()
        #expect(viewModel.link == first && viewModel.phase == .arrived)

        await viewModel.reset()
        #expect(viewModel.link == second && viewModel.phase == .arrived)
    }

    @Test func onlyTheOwnerResets() async {
        let member = await loaded(role: .member)
        #expect(!member.canReset && member.link == first, "every member reads the link")

        await member.reset()
        #expect(chats.resetRequests.isEmpty && member.link == first)

        #expect(makeViewModel(role: .owner).canReset)
    }

    @Test func aResetReplacesTheLink() async throws {
        let viewModel = await loaded()

        await viewModel.reset()

        #expect(viewModel.link == second && chats.resetRequests == ["c"] && !viewModel.isResetting)
        #expect(harness.presentedError == nil)
        let line = try #require(harness.logs(.info).last)
        #expect(line.contains("group chat c") && line.contains("reset"))
    }

    @Test func thereIsNothingToResetBeforeTheLinkIsRead() async {
        let viewModel = makeViewModel()

        await viewModel.reset()

        #expect(chats.resetRequests.isEmpty)
    }

    @Test func aSecondResetWhileOneIsOutIsDropped() async {
        let viewModel = await loaded()
        chats.holdsRequests = true

        let reset = Task { await viewModel.reset() }
        await settle(until: { viewModel.isResetting && chats.isHolding })
        await viewModel.reset()
        chats.releaseRequests()
        await reset.value

        #expect(chats.resetRequests.count == 1 && viewModel.link == second)
    }

    /// A refusal says the old link stands: it stays on screen under the popup.
    @Test(arguments: [AppError.rateLimited(retryAfter: nil), .accountSuspended, .groupNotFound])
    func aRefusedResetReachesThePopupAndKeepsTheLink(error: AppError) async {
        let viewModel = await loaded()
        chats.resetResult = .failure(error)

        await viewModel.reset()

        #expect(viewModel.link == first && harness.presentedError == error && chats.linkRequests.count == 1)
    }

    /// The backend commits before it answers: the link is read back, and another one means the reset landed.
    @Test(arguments: [AppError.network, .inviteLinkUnavailable])
    func aLostAnswerWhoseResetLandedShowsTheNewLinkWithoutAPopup(error: AppError) async {
        let viewModel = await loaded()
        chats.resetResult = .failure(error)
        chats.linkResults = [.success(second)]

        await viewModel.reset()

        #expect(viewModel.link == second && harness.presentedError == nil && chats.linkRequests.count == 2)
        #expect(harness.logs(.info).contains { $0.contains("landed despite") })
    }

    @Test func aLostAnswerWhoseResetDidNotLandKeepsThePopupAndTheLink() async {
        let viewModel = await loaded()
        chats.resetResult = .failure(.network)

        await viewModel.reset()
        #expect(viewModel.link == first && harness.presentedError == .network && chats.linkRequests.count == 2)

        chats.linkResults = [.failure(.network)]
        await viewModel.reset()
        #expect(viewModel.link == first, "a read-back that fails learns nothing and keeps what is shown")
    }

    /// Copy puts the whole link on the pasteboard and says so on the button until the timer runs out; a second copy
    /// starts the moment again. The link lets its holder in, so it is copied as a secret: for this device alone,
    /// and off the clipboard again after a while.
    @Test func copyPutsTheLinkOnThePasteboardAndConfirmsInPlace() async {
        let viewModel = await loaded()

        let copy = Task { await viewModel.copy() }
        await settle(until: { sleep.held.count == 1 })
        #expect(viewModel.justCopied && harness.pasteboard.copied == [first.absoluteString])
        #expect(harness.pasteboard.secrets.map(\.text) == [first.absoluteString])
        #expect(harness.pasteboard.secrets.map(\.lifetime) == [AppConfig.InviteLinks.copyLifetime])
        #expect(sleep.requested == [AppConfig.AssociatedLinks.copiedDuration] && harness.presentedError == nil)

        let again = Task { await viewModel.copy() }
        await settle(until: { sleep.held.count == 2 })
        sleep.release()
        await copy.value
        await again.value

        #expect(!viewModel.justCopied && harness.pasteboard.copied.count == 2)
    }

    @Test func anEarlierCopysTimerDoesNotEndALaterOnesConfirmation() async {
        let viewModel = await loaded()
        let early = Task { await viewModel.copy() }
        await settle(until: { sleep.held.count == 1 })
        let late = Task { await viewModel.copy() }
        await settle(until: { sleep.held.count == 2 })

        early.cancel()
        await early.value
        #expect(viewModel.justCopied, "the later copy's moment is still running")

        sleep.release()
        await late.value
        #expect(!viewModel.justCopied)
    }

    @Test func thereIsNothingToCopyBeforeTheLinkIsRead() async {
        let viewModel = makeViewModel()

        await viewModel.copy()

        #expect(harness.pasteboard.copied.isEmpty && !viewModel.justCopied && sleep.requested.isEmpty)
    }
}
