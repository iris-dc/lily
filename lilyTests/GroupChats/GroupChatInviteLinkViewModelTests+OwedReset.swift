import Foundation
import Testing
@testable import lily

/// A reset the owner asked for whose answer and repeat both went unanswered, typically tapped with no connection:
/// nothing says the links were ended. The reset is owed for the session: the sheet shows no link as the chat's,
/// at this opening or the next, and its retry makes the reset, never an ask, which would end no link.
extension GroupChatInviteLinkViewModelTests {
    private var third: URL { FakeGroupChatRepository.link("third") }

    /// A sheet whose reset and its repeat both failed, the second with `repeatFailure`.
    private func unsettled(by repeatFailure: AppError = .network) async -> GroupChatInviteLinkViewModel {
        let viewModel = await loaded()
        chats.resetResults = [.failure(.network), .failure(repeatFailure)]
        await viewModel.reset()
        return viewModel
    }

    /// Neither reset was answered, or the second was refused for now: the link is held no longer, the first
    /// failure reaches the popup, and the retry resets. No link is asked for in the reset's place.
    @Test(arguments: [AppError.network, .inviteLinkUnavailable, .rateLimited(retryAfter: nil)])
    func aResetThatWentUnansweredIsOwedAndTheRetryMakesIt(second repeatFailure: AppError) async {
        let viewModel = await unsettled(by: repeatFailure)

        #expect(viewModel.link == nil && viewModel.phase == .failed && links.link(of: "c") == nil && links.owesReset(of: "c"))
        #expect(harness.presentedError == .network && chats.resetRequests.count == 2 && chats.linkRequests.count == 1)
        #expect(viewModel.shareRequest == nil && !viewModel.isResetting)
        #expect(harness.logs(.warning).contains { $0.contains("group chat c") && $0.contains("held no longer") })

        harness.errorCenter.dismiss()
        chats.resetResults = [.success(third)]
        await viewModel.retry()

        #expect(viewModel.link == third && viewModel.phase == .arrived && links.link(of: "c") == third)
        #expect(!links.owesReset(of: "c") && harness.presentedError == nil && !viewModel.isResetting)
        #expect(chats.resetRequests.count == 3 && chats.linkRequests.count == 1, "the retry resets and asks for no link")
        #expect(harness.logs(.info).contains { $0.contains("group chat c") && $0.contains("the reset owed is settled") })
    }

    /// The retry's reset can fail like any write: each failure reaches the popup, the sheet stays on its retry
    /// with no link, and the reset stays owed until one is answered.
    @Test func anOwedResetThatFailsAgainStaysOwed() async {
        let viewModel = await unsettled()
        harness.errorCenter.dismiss()
        chats.resetResults = [.failure(.network), .failure(.rateLimited(retryAfter: 6)), .success(third)]

        await viewModel.retry()
        #expect(harness.presentedError == .network && viewModel.phase == .failed && links.owesReset(of: "c"))
        harness.errorCenter.dismiss()
        await viewModel.retry()
        #expect(harness.presentedError == .rateLimited(retryAfter: 6) && viewModel.link == nil && links.owesReset(of: "c"))
        harness.errorCenter.dismiss()
        await viewModel.retry()

        #expect(viewModel.link == third && !links.owesReset(of: "c") && harness.presentedError == nil)
        #expect(chats.resetRequests.count == 5 && chats.linkRequests.count == 1)
    }

    /// The sheet was closed with the reset owed. Opened again it stands on its retry from the first frame and
    /// its opening asks and writes nothing; the retry resets, and the opening after that shows the reset's link.
    @Test func aSheetOpenedAgainWithTheResetOwedStandsOnItsRetry() async {
        _ = await unsettled()

        let again = makeViewModel()
        #expect(again.link == nil && again.phase == .failed && again.shareRequest == nil, "before anything runs")
        await again.load()
        #expect(again.phase == .failed && chats.linkRequests.count == 1 && chats.resetRequests.count == 2)

        chats.resetResults = [.success(third)]
        await again.retry()
        #expect(again.link == third && again.phase == .arrived && chats.resetRequests.count == 3)
        #expect(chats.linkRequests.count == 1 && makeViewModel().link == third)
    }

    /// The backend's word that this person resets nothing in the chat ends the debt: the retry then asks, as a
    /// member's does. It may come from the repeat itself or from a later retry.
    @Test(arguments: [AppError.groupNotFound, .insufficientRole, .notAMember])
    func aResetRefusedForGoodIsOwedNoLonger(refusal: AppError) async {
        let viewModel = await unsettled(by: refusal)
        #expect(viewModel.phase == .failed && links.link(of: "c") == nil && !links.owesReset(of: "c"))

        let later = await unsettled()
        #expect(links.owesReset(of: "c") && later.link == nil)
        harness.errorCenter.dismiss()
        chats.resetResults = [.failure(refusal)]
        await later.retry()
        #expect(harness.presentedError == refusal && later.phase == .failed && !links.owesReset(of: "c"))

        chats.linkResults = [.success(third)]
        await later.retry()
        #expect(later.link == third && chats.linkRequests.last == "c" && chats.resetRequests.count == 5)
    }

    /// The debt is the owner's: somebody who is no longer one asks for a link of their own as any member does.
    /// It is the session's too: its end drops it with the links.
    @Test func theDebtIsTheOwnersAndTheSessions() async {
        _ = await unsettled()

        let member = makeViewModel(role: .member)
        #expect(member.phase == .waiting)
        chats.linkResults = [.success(third)]
        await member.load()
        #expect(member.link == third && !links.owesReset(of: "c"), "a link is held again")

        _ = await unsettledAgain()
        links.sessionDidEnd()
        #expect(!links.owesReset(of: "c") && makeViewModel().phase == .waiting)
    }

    /// The owner resets the link now held, and loses both answers once more.
    private func unsettledAgain() async -> GroupChatInviteLinkViewModel {
        let viewModel = makeViewModel()
        chats.resetResults = [.failure(.network), .failure(.network)]
        await viewModel.reset()
        #expect(links.owesReset(of: "c"))
        return viewModel
    }
}
