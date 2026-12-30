import Foundation
import Testing
@testable import lily

/// The backend answers a new link at every ask and keeps none to answer again. So the link a sheet was answered is
/// kept for the session and shown at the next opening, and a reset whose answer was lost is settled by resetting
/// again, never by asking for "the" link. What follows when the repeat goes unanswered too is in `+OwedReset`.
extension GroupChatInviteLinkViewModelTests {
    private var third: URL { FakeGroupChatRepository.link("third") }

    /// A sheet that opens again shows the link the session was answered, at once and without an ask; another
    /// chat's sheet asks for its own.
    @Test func theAnsweredLinkIsShownAgainWithoutAnotherAsk() async {
        chats.linkResults = [.success(first), .success(third)]
        _ = await loaded()

        let again = makeViewModel(role: .member)
        #expect(again.link == first && again.phase == .arrived, "before anything is asked")
        await again.load()
        #expect(again.link == first && chats.linkRequests == ["c"])

        let other = makeViewModel(chatID: "d")
        #expect(other.link == nil && other.phase == .waiting)
        await other.load()
        #expect(other.link == third && chats.linkRequests == ["c", "d"] && links.link(of: "c") == first)
    }

    /// The links are the session's: its end drops them, and so does a sign-in or a restore that begins another,
    /// so the next person is shown none of them and the next opening asks.
    @Test func theLinksGoWhenTheSessionChangesHands() async {
        chats.linkResults = [.success(first), .success(third)]
        _ = await loaded()

        links.sessionDidEnd()
        let afterTheEnd = makeViewModel()
        #expect(afterTheEnd.link == nil)
        await afterTheEnd.load()
        #expect(afterTheEnd.link == third && chats.linkRequests == ["c", "c"])

        links.sessionDidSignIn(overShell: true, isNewAccount: false)
        #expect(links.link(of: "c") == nil && makeViewModel().link == nil)
        links.keep(first, of: "c")
        links.sessionDidRestore()
        #expect(links.link(of: "c") == nil)
    }

    /// A failed ask keeps nothing, and the retry's answer is what is kept.
    @Test func aFailedAskKeepsNothing() async {
        chats.linkResults = [.failure(.network), .success(first)]
        let viewModel = makeViewModel()

        await viewModel.load()
        #expect(links.link(of: "c") == nil)

        await viewModel.load()
        #expect(links.link(of: "c") == first)
    }

    /// The ask has an allowance of its own, and its refusal names a wait of a few seconds: over it, the popup
    /// says so in its rate-limit words, with the wait or without, the sheet stands on its retry, and the log
    /// takes it as the refusal any write can meet.
    @Test(arguments: [nil, 6] as [TimeInterval?])
    func anAskOverItsAllowanceIsSaidByThePopup(retryAfter: TimeInterval?) async {
        let refusal = AppError.rateLimited(retryAfter: retryAfter)
        chats.linkResults = [.failure(refusal), .success(first)]
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.link == nil && viewModel.phase == .failed && harness.presentedError == refusal)
        #expect(harness.logs(.error).isEmpty && harness.logs(.warning).count == 1)
        let said = harness.presentedError.map { ErrorMessageMapper.message(for: $0).spoken }
        #expect(said == "Slow down a moment. Too many requests. Try again in a few seconds.")
        await viewModel.load()
        #expect(viewModel.link == first && viewModel.phase == .arrived)
    }

    /// An ask that loses a race for the chat's links twice (other asks or a reset wrote them at the same
    /// moments) reaches the popup and leaves the retry, whose ask is answered a link.
    @Test func anAskThatLosesTheRaceTwiceLeavesTheRetry() async {
        chats.linkResults = [.failure(.tryAgain), .failure(.tryAgain), .success(first)]
        let viewModel = makeViewModel()

        await viewModel.load()
        #expect(viewModel.link == nil && viewModel.phase == .failed && harness.presentedError == .tryAgain)
        #expect(chats.linkRequests.count == 2 && links.link(of: "c") == nil)

        await viewModel.load()
        #expect(viewModel.link == first && chats.linkRequests.count == 3 && links.link(of: "c") == first)
    }

    /// A reset that loses a race for the chat's links is repeated once like any write, and the repeat's answer
    /// is the link shown and kept: the only one that joins.
    @Test func aLostRaceOnTheResetIsRepeatedOnce() async {
        let viewModel = await loaded()
        chats.resetResults = [.failure(.tryAgain), .success(second)]

        await viewModel.reset()

        #expect(viewModel.link == second && links.link(of: "c") == second && harness.presentedError == nil)
        #expect(chats.resetRequests == ["c", "c"] && chats.linkRequests == ["c"], "nothing is asked for meanwhile")
    }

    /// Two lost races are a refusal: this reset wrote nothing, so the link on screen stays under the popup and
    /// in the session's memory, and the reset is not made a third time.
    @Test func aResetThatLosesTheRaceTwiceKeepsTheLinkUnderThePopup() async {
        let viewModel = await loaded()
        chats.resetResults = [.failure(.tryAgain), .failure(.tryAgain)]

        await viewModel.reset()

        #expect(viewModel.link == first && links.link(of: "c") == first && harness.presentedError == .tryAgain)
        #expect(chats.resetRequests.count == 2 && chats.linkRequests.count == 1 && viewModel.phase == .arrived)
    }

    /// The backend commits before it answers, and no ask could tell: the reset is made once more, and its answer
    /// is the link that joins. Nothing is asked for meanwhile, and no popup shows.
    @Test(arguments: [AppError.network, .inviteLinkUnavailable])
    func aResetWhoseAnswerWasLostIsMadeOnceMore(error: AppError) async {
        let viewModel = await loaded()
        chats.resetResults = [.failure(error), .success(second)]

        await viewModel.reset()

        #expect(viewModel.link == second && links.link(of: "c") == second && harness.presentedError == nil)
        #expect(chats.resetRequests == ["c", "c"] && chats.linkRequests == ["c"], "a link is never asked for to settle it")
        #expect(harness.logs(.info).contains { $0.contains("group chat c") && $0.contains("resetting once more") })
    }

    /// The repeat loses a race like any write and is tried once more itself.
    @Test func theRepeatedResetRepeatsALostRace() async {
        let viewModel = await loaded()
        chats.resetResults = [.failure(.network), .failure(.tryAgain), .success(second)]

        await viewModel.reset()

        #expect(viewModel.link == second && chats.resetRequests.count == 3 && harness.presentedError == nil)
    }
}
