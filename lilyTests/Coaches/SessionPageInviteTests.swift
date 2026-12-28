import Foundation
import Testing
@testable import lily

/// Approve on a session's page: the invitation's sheet where the person who booked can be written to, and the
/// approval the sheet sends through the page's own write.
@MainActor
struct SessionPageInviteTests {
    private static let message = "See you at the clubhouse door."

    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }

    /// A request's page as its coach reads it, loaded, with the invitation's sheet up.
    private func makeCoachPageAskingToApprove() async -> SessionPageViewModel {
        let viewModel = harness.makeViewModel(for: harness.seedAsCoach(), role: .coach)
        await viewModel.loadIfStale()
        await viewModel.askToApprove()
        return viewModel
    }

    @Test func approveRaisesTheInvitationAndSendsNothingYet() async {
        let viewModel = await makeCoachPageAskingToApprove()

        #expect(viewModel.inviting?.id == "request" && repository.approvedIDs.isEmpty && !viewModel.isWriting)
        #expect(viewModel.offersAnswer, "still a request to answer")
    }

    @Test func theSheetsApprovalCarriesTheMessageAndClosesTheSheet() async {
        let viewModel = await makeCoachPageAskingToApprove()

        let landed = await viewModel.approve(message: Self.message)

        #expect(landed && viewModel.inviting == nil && repository.approvalMessages == [Self.message])
        #expect(viewModel.booking?.status == .approved && !viewModel.offersAnswer && viewModel.cancel == .session)
        #expect(harness.presentedError == nil)
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs == ["request"], "the answer is the booking; no second read follows it")
    }

    @Test func theSheetsApprovalWithoutAMessageSendsNone() async {
        let viewModel = await makeCoachPageAskingToApprove()

        let landed = await viewModel.approve(message: nil)

        #expect(landed && viewModel.inviting == nil && repository.approvalMessages == [nil])
    }

    /// The person who booked answers nothing: no sheet, and an approval asked of the model sends nothing.
    @Test func onlyTheCoachIsOfferedTheInvitation() async {
        let viewModel = harness.makeViewModel(for: harness.seed())
        await viewModel.loadIfStale()

        await viewModel.askToApprove()
        let landed = await viewModel.approve(message: Self.message)

        #expect(!landed && viewModel.inviting == nil && repository.approvedIDs.isEmpty)
    }

    /// Someone who cannot be written to gets no invitation: Approve approves at once, as it did before there
    /// was a sheet.
    @Test func whereNoConversationIsOfferedApproveApprovesAtOnce() async {
        let request = harness.seedAsCoach()
        let viewModel = SessionPageViewModel(destination: SessionDestination(bookingID: request.id, role: .coach),
                                             starting: request,
                                             repository: harness.reads,
                                             writer: harness.coaches.writer,
                                             messaging: NoChatMessaging(),
                                             identity: harness.coaches.identity,
                                             changes: harness.coaches.changes,
                                             words: harness.coaches.words,
                                             errorCenter: harness.coaches.errorCenter,
                                             logger: harness.coaches.logger,
                                             now: { [clock = harness.clock] in clock.now })

        await viewModel.askToApprove()

        #expect(viewModel.inviting == nil && viewModel.booking?.status == .approved)
        #expect(repository.approvedIDs == ["request"] && repository.approvalMessages == [nil])
    }

    /// An approval refused for a reason that says nothing of the request (one write too many): the popup says
    /// why, nothing is approved, and the sheet stays with the message for another try.
    @Test func aRefusedApprovalKeepsTheSheetForAnotherTry() async {
        let viewModel = await makeCoachPageAskingToApprove()
        let refusal = AppError.rateLimited(retryAfter: 60)
        repository.writeError = refusal

        let refused = await viewModel.approve(message: Self.message)
        #expect(!refused && viewModel.inviting != nil && harness.presentedError == refusal)
        #expect(viewModel.offersAnswer && viewModel.booking?.status == .pending)

        repository.writeError = nil
        let landed = await viewModel.approve(message: Self.message)
        #expect(landed && viewModel.inviting == nil && viewModel.booking?.status == .approved)
    }

    /// The request was withdrawn while the sheet was up: the popup says so, and the sheet goes with the request.
    @Test func aRequestThatMovedUnderTheSheetClosesIt() async {
        let viewModel = await makeCoachPageAskingToApprove()
        repository.stored["request"] = viewModel.booking?.cancelling(by: .booker)
        repository.writeError = AppError.bookingNotPending

        let landed = await viewModel.approve(message: Self.message)

        #expect(!landed && viewModel.inviting == nil && harness.presentedError == .bookingNotPending)
        #expect(viewModel.booking?.status == .cancelled && !viewModel.offersAnswer)
    }

    /// The booking is gone for the caller: the page says so, and the sheet goes.
    @Test func aRequestThatIsGoneClosesTheSheet() async {
        let viewModel = await makeCoachPageAskingToApprove()
        repository.stored["request"] = nil
        repository.writeError = AppError.bookingNotFound

        let landed = await viewModel.approve(message: Self.message)

        #expect(!landed && viewModel.inviting == nil && viewModel.phase == .gone)
        #expect(harness.presentedError == .bookingNotFound)
    }

    /// The start passed while the sheet was up: nothing is sent, and the sheet goes.
    @Test func aStartThatPassedUnderTheSheetSendsNothingAndClosesIt() async {
        let viewModel = await makeCoachPageAskingToApprove()
        harness.clock.advance(by: 2 * .day)

        let landed = await viewModel.approve(message: Self.message)

        #expect(!landed && viewModel.inviting == nil && repository.approvedIDs.isEmpty && harness.presentedError == nil)
    }

    /// While the approval is out the sheet waits, and a second tap on it or on the page's button is dropped.
    @Test func aSecondTapWhileTheApprovalIsOutIsDropped() async {
        let viewModel = await makeCoachPageAskingToApprove()
        repository.approvalHold.isEnabled = true

        let first = Task { await viewModel.approve(message: Self.message) }
        await settle { repository.approvalHold.isHolding }
        #expect(viewModel.isWriting && viewModel.inviting != nil, "the sheet waits for the answer")
        let second = await viewModel.approve(message: "Again")
        await viewModel.askToApprove()
        #expect(!second)

        repository.approvalHold.release()
        let landed = await first.value
        #expect(landed && viewModel.inviting == nil && !viewModel.isWriting)
        #expect(repository.approvedIDs == ["request"] && repository.approvalMessages == [Self.message])
    }
}
