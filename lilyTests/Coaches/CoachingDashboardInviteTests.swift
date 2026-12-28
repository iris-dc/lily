import Foundation
import Testing
@testable import lily

/// Approve on the Coaching pane: the invitation's sheet where the person who booked can be written to, and the
/// approval the sheet sends through the pane's own write.
@MainActor
struct CoachingDashboardInviteTests {
    private typealias Harness = CoachingDashboardHarness
    private static let message = "See you at the clubhouse door."

    private let harness = Harness()
    private var repository: FakeBookingRepository { harness.repository }

    /// The pane, loaded, with Piotr's request waiting and its sheet up.
    private func makeViewModelAskingToApprove(_ piotr: Booking) async -> CoachingDashboardViewModel {
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        await viewModel.askToApprove(piotr)
        return viewModel
    }

    @Test func approveRaisesTheInvitationAndSendsNothingYet() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = await makeViewModelAskingToApprove(piotr)

        #expect(viewModel.inviting == piotr && repository.approvedIDs.isEmpty && viewModel.busy.isEmpty)
        #expect(viewModel.agenda.requests == [piotr], "still a request to answer")
    }

    @Test func theSheetsApprovalCarriesTheMessageAndClosesTheSheet() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        harness.seed("sara", "2026-12-10", "17:00")
        let viewModel = await makeViewModelAskingToApprove(piotr)

        let landed = await viewModel.approve(piotr, message: Self.message)

        #expect(landed && viewModel.inviting == nil && repository.approvalMessages == [Self.message])
        #expect(viewModel.agenda.requests.map(\.id) == ["sara"] && viewModel.agenda.later.map(\.id) == ["piotr"])
        #expect(harness.presentedError == nil && viewModel.busy.isEmpty)
        await viewModel.loadIfStale()
        #expect(repository.listedRoles.count == 1, "the answer took the card's place: the list is not read again")
    }

    @Test func theSheetsApprovalWithoutAMessageSendsNone() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = await makeViewModelAskingToApprove(piotr)

        let landed = await viewModel.approve(piotr, message: nil)

        #expect(landed && viewModel.inviting == nil && repository.approvalMessages == [nil])
        #expect(viewModel.agenda.requests.isEmpty)
    }

    /// Someone who cannot be written to gets no invitation: Approve approves at once, as it did before there
    /// was a sheet.
    @Test func whereNoConversationIsOfferedApproveApprovesAtOnce() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel(messaging: NoChatMessaging())
        await viewModel.loadIfStale()

        await viewModel.askToApprove(piotr)

        #expect(viewModel.inviting == nil && repository.approvedIDs == ["piotr"] && repository.approvalMessages == [nil])
        #expect(viewModel.agenda.requests.isEmpty && harness.presentedError == nil)
    }

    /// An approval refused for a reason that says nothing of the request (one write too many): the popup says
    /// why, nothing is approved, and the sheet stays with the message for another try.
    @Test func aRefusedApprovalKeepsTheSheetForAnotherTry() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = await makeViewModelAskingToApprove(piotr)
        let refusal = AppError.rateLimited(retryAfter: 60)
        repository.writeError = refusal

        let refused = await viewModel.approve(piotr, message: Self.message)
        #expect(!refused && viewModel.inviting == piotr && harness.presentedError == refusal)
        #expect(viewModel.canAnswer(piotr) && viewModel.agenda.requests == [piotr])

        repository.writeError = nil
        let landed = await viewModel.approve(piotr, message: Self.message)
        #expect(landed && viewModel.inviting == nil && viewModel.agenda.requests.isEmpty)
    }

    /// The request was withdrawn while the sheet was up: the popup says so, and the sheet goes with the request.
    @Test func aRequestThatMovedUnderTheSheetClosesIt() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = await makeViewModelAskingToApprove(piotr)
        repository.stored["piotr"] = piotr.cancelling(by: .booker)
        repository.writeError = AppError.bookingNotPending

        let landed = await viewModel.approve(piotr, message: Self.message)

        #expect(!landed && viewModel.inviting == nil && harness.presentedError == .bookingNotPending)
        #expect(viewModel.agenda.requests.isEmpty && viewModel.bookings.first?.status == .cancelled)
    }

    /// The start passed while the sheet was up: nothing is sent, and the sheet goes with the request.
    @Test func aStartThatPassedUnderTheSheetSendsNothingAndClosesIt() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = await makeViewModelAskingToApprove(piotr)
        harness.clock.advance(by: 3 * .day)

        let landed = await viewModel.approve(piotr, message: Self.message)

        #expect(!landed && viewModel.inviting == nil && repository.approvedIDs.isEmpty && harness.presentedError == nil)
        await viewModel.askToApprove(piotr)
        #expect(viewModel.inviting == nil, "nor is the sheet raised for a request past its start")
    }

    /// A tap that reaches the sheet on its way out carries the request as the sheet was raised with it, still
    /// waiting. It is judged as the list holds it now, approved, so nothing is sent again.
    @Test func aTapOnASheetOnItsWayOutSendsNothingAgain() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = await makeViewModelAskingToApprove(piotr)
        let landed = await viewModel.approve(piotr, message: Self.message)

        let again = await viewModel.approve(piotr, message: Self.message)

        #expect(landed && !again && repository.approvedIDs == ["piotr"] && repository.approvalMessages == [Self.message])
        #expect(viewModel.inviting == nil && harness.presentedError == nil && viewModel.busy.isEmpty)
    }

    /// While the approval is out the sheet waits, and a second tap on it or on the card is dropped.
    @Test func aSecondTapWhileTheApprovalIsOutIsDropped() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let writer = ParkedBookingWriter()
        let viewModel = harness.makeViewModel(writer: writer)
        await viewModel.loadIfStale()
        await viewModel.askToApprove(piotr)

        writer.holdsRequests = true
        let first = Task { await viewModel.approve(piotr, message: Self.message) }
        await settle(until: { writer.isHolding })
        #expect(viewModel.busy == ["piotr"] && viewModel.inviting == piotr, "the sheet waits for the answer")
        let second = await viewModel.approve(piotr, message: "Again")
        await viewModel.askToApprove(piotr)
        #expect(!second && writer.approvedIDs == ["piotr"] && writer.approvalMessages == [Self.message])

        writer.releaseRequests()
        let landed = await first.value
        #expect(landed && viewModel.inviting == nil && viewModel.busy.isEmpty)
    }
}
