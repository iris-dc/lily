import Foundation
import Testing
@testable import lily

/// The backend ends links without a word to whoever holds them: the owner's reset on another device, the chat's
/// cap. So a sheet that opens on a link the session held asks once, with the preview, whether it still joins.
extension GroupChatInviteLinkViewModelTests {
    private func token(_ letter: Character) -> String {
        String(repeating: letter, count: 22)
    }

    /// A link as the backend spells one, which the app can read the token of.
    private func link(_ letter: Character) -> URL {
        GroupChatInviteLink.url(carrying: token(letter))!
    }

    /// The held link is on screen at once and asked about once an opening, whatever calls `load()` again (the
    /// sheet's content appearing once more, a retry). A link that joins is kept, and none is asked for.
    @Test func aHeldLinkThatStillJoinsIsCheckedOnceAnOpeningAndKept() async {
        links.keep(link("a"), of: "c")
        let viewModel = makeViewModel(role: .member)
        #expect(viewModel.link == link("a") && viewModel.phase == .arrived, "before anything is asked")

        await viewModel.load()
        await viewModel.load()

        #expect(viewModel.link == link("a") && links.link(of: "c") == link("a"))
        #expect(chats.previewedTokens == [token("a")] && chats.linkRequests.isEmpty && harness.presentedError == nil)

        await makeViewModel(role: .member).load()
        #expect(chats.previewedTokens == [token("a"), token("a")], "the next opening asks again")
    }

    /// A link the sheet itself was just answered is not asked about.
    @Test func aLinkAnsweredInThisOpeningIsNotChecked() async {
        chats.linkResults = [.success(link("a"))]
        let viewModel = await loaded()

        await viewModel.load()

        #expect(viewModel.link == link("a") && chats.previewedTokens.isEmpty && chats.linkRequests == ["c"])
    }

    /// The backend says the held link is not found: it leaves the screen and the session's memory, and the ask
    /// that follows is answered one that joins. Nothing is shown of it, and no line names a token.
    @Test func aHeldLinkThatDiedIsForgottenAndAnotherAskedFor() async {
        links.keep(link("a"), of: "c")
        chats.previewResults = [.failure(.inviteLinkNotFound)]
        chats.linkResults = [.success(link("b"))]
        let viewModel = makeViewModel(role: .member)

        await viewModel.load()

        #expect(viewModel.link == link("b") && links.link(of: "c") == link("b") && viewModel.phase == .arrived)
        #expect(chats.previewedTokens == [token("a")] && chats.linkRequests == ["c"] && harness.presentedError == nil)
        #expect(harness.logs(.info).contains { $0.contains("group chat c") && $0.contains("joins no longer") })
        #expect(!harness.logger.entries.contains { $0.message.contains(token("a")) || $0.message.contains(token("b")) })
    }

    /// The dead link is gone whatever becomes of the ask: one that fails leaves the retry, never the dead link,
    /// and the retry asks for a link without asking about the old one again.
    @Test func aDeadLinkWhoseReplacementFailsLeavesTheRetry() async {
        links.keep(link("a"), of: "c")
        chats.previewResults = [.failure(.inviteLinkNotFound)]
        chats.linkResults = [.failure(.rateLimited(retryAfter: nil)), .success(link("b"))]
        let viewModel = makeViewModel(role: .member)

        await viewModel.load()
        #expect(viewModel.link == nil && viewModel.phase == .failed && links.link(of: "c") == nil)
        #expect(harness.presentedError == .rateLimited(retryAfter: nil) && viewModel.shareRequest == nil)

        await viewModel.load()
        #expect(viewModel.link == link("b") && chats.previewedTokens.count == 1 && chats.linkRequests == ["c", "c"])
    }

    /// A check that could not be made says nothing of the link: offline, over the preview's allowance, an answer
    /// without a known code. The link stays on screen and in memory, nothing is asked for, no popup, no warning.
    @Test(arguments: [AppError.network, .rateLimited(retryAfter: 30), .inviteLinkUnavailable, .unknown])
    func aCheckThatCouldNotBeMadeKeepsTheLinkAndSaysNothing(error: AppError) async {
        links.keep(link("a"), of: "c")
        chats.previewResults = [.failure(error)]
        let viewModel = makeViewModel(role: .member)

        await viewModel.load()

        #expect(viewModel.link == link("a") && links.link(of: "c") == link("a") && viewModel.phase == .arrived)
        #expect(chats.previewedTokens.count == 1 && chats.linkRequests.isEmpty && harness.presentedError == nil)
        #expect(harness.logs(.warning).isEmpty && harness.logs(.error).isEmpty)
    }

    /// The sheet went away while the check was out: the link is kept, quietly, and the next opening asks again.
    @Test func aCheckCutShortByTheSheetKeepsTheLink() async {
        links.keep(link("a"), of: "c")
        chats.thrownError = CancellationError()
        let viewModel = makeViewModel(role: .member)

        await viewModel.load()

        #expect(viewModel.link == link("a") && links.link(of: "c") == link("a") && chats.linkRequests.isEmpty)
        #expect(harness.presentedError == nil && !harness.logs().contains { $0.contains("group chat c") })
        chats.thrownError = nil
        await makeViewModel(role: .member).load()
        #expect(chats.previewedTokens.count == 2)
    }

    /// The owner reset the link while the check was out, and the check then says the old one is dead: the link
    /// the reset answered is the one on screen and in memory, and it is left alone.
    @Test func aCheckAnsweredAfterAResetLeavesTheResetsLinkAlone() async {
        links.keep(link("a"), of: "c")
        chats.previewResults = [.failure(.inviteLinkNotFound)]
        chats.resetResults = [.success(link("b"))]
        let viewModel = makeViewModel()
        chats.holdsRequests = true

        let resetting = Task { await viewModel.reset() }
        await settle(until: { chats.resetRequests.count == 1 })
        let loading = Task { await viewModel.load() }
        await settle(until: { chats.previewedTokens.count == 1 })
        chats.hold.releaseFirst()
        await resetting.value
        chats.releaseRequests()
        await loading.value

        #expect(viewModel.link == link("b") && links.link(of: "c") == link("b") && chats.linkRequests.isEmpty)
    }
}
