import Foundation
import Testing
@testable import lily

/// The cancel's question on a session's page holds for the booking it named. One that the coach answered, or
/// that moved, while the question stood is not called off on the caller's word: the question is put again in
/// the words of what the booking now is, or dropped where nothing is left to cancel.
@MainActor
struct SessionPageCancelQuestionTests {
    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }

    /// The backend holds `booking` otherwise and the page hears of it, as the approval's row and notice have it
    /// read the booking again while the question stands.
    private func lands(_ booking: Booking, on viewModel: SessionPageViewModel) async {
        repository.stored[booking.id] = booking
        harness.coaches.changes.recordChange()
        await viewModel.loadIfStale()
    }

    private func changedBehindTheQuestion(_ outcome: String) -> Int {
        harness.coaches.logger.count(in: .coaches, at: .warning, mentioning: "changed behind its cancel's question", outcome)
    }

    /// The coach approves while "Cancel this request?" stands: the word was for the request, so the confirmed
    /// session is not cancelled on it. The page asks again, by the session's name, and a yes to that cancels.
    @Test func aRequestApprovedBehindItsQuestionIsNotCancelledOnIt() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        await viewModel.loadIfStale()
        viewModel.askToCancel()
        #expect(viewModel.confirmation == .cancelRequest)

        await lands(request.approving(at: harness.clock.now), on: viewModel)
        #expect(viewModel.booking?.status == .approved && viewModel.cancel == .session, "the page shows it confirmed")
        await viewModel.confirm(.cancelRequest)

        #expect(repository.cancelledIDs.isEmpty && viewModel.booking?.status == .approved, "nothing was sent")
        #expect(viewModel.confirmation == .cancelSession, "asked again, by the session's name")
        #expect(changedBehindTheQuestion("put again") == 1 && harness.presentedError == nil)

        await viewModel.confirm(.cancelSession)
        #expect(repository.cancelledIDs == ["session"] && viewModel.booking?.status == .cancelled)
    }

    /// The coach declines behind the question: nothing is left to cancel, so the question is dropped and
    /// nothing is sent; the page already shows how the booking stands.
    @Test func aRequestDeclinedBehindItsQuestionDropsTheQuestion() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        await viewModel.loadIfStale()
        viewModel.askToCancel()

        await lands(request.declining(at: harness.clock.now), on: viewModel)
        await viewModel.confirm(.cancelRequest)

        #expect(repository.cancelledIDs.isEmpty && viewModel.confirmation == nil && viewModel.cancel == nil)
        #expect(viewModel.booking?.status == .declined && changedBehindTheQuestion("nothing is left") == 1)
        await viewModel.confirm(.cancelRequest)
        #expect(repository.cancelledIDs.isEmpty, "a second word on a question that was dropped sends nothing either")
    }

    /// A confirmed session that moved to another start behind "Cancel this session?" is asked about again:
    /// the word was for the session at the time the question named.
    @Test func aSessionMovedBehindItsQuestionIsAskedAboutAgain() async {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session)
        await viewModel.loadIfStale()
        viewModel.askToCancel()
        #expect(viewModel.confirmation == .cancelSession)

        let moved = session.proposed(by: .coach).acceptingProposal(at: harness.clock.now)
        #expect(moved.startsAt != session.startsAt && moved.status == .approved, "the premise: the same session, moved")
        await lands(moved, on: viewModel)
        await viewModel.confirm(.cancelSession)
        #expect(repository.cancelledIDs.isEmpty && viewModel.confirmation == .cancelSession, "asked again, of the moved one")

        await viewModel.confirm(.cancelSession)
        #expect(repository.cancelledIDs == ["session"] && viewModel.booking?.status == .cancelled)
    }

    /// What changed behind the question without answering or moving the booking leaves the word standing: a
    /// time the coach proposed for the request goes with the request.
    @Test func aBookingThatStillStandsAsAskedIsCancelledOnTheCallersWord() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        await viewModel.loadIfStale()
        viewModel.askToCancel()

        await lands(request.proposed(by: .coach), on: viewModel)
        await viewModel.confirm(.cancelRequest)

        #expect(repository.cancelledIDs == ["session"] && viewModel.booking?.status == .cancelled)
        let dropped = harness.coaches.logger.count(in: .coaches, at: .warning, mentioning: "changed behind")
        #expect(dropped == 0 && harness.presentedError == nil)
    }

    @Test func aBookingStandsAsAskedWhileItsStatusAndStartHold() {
        let request = Booking.fixture(id: "b1")
        #expect(request.standsAs(request) && request.proposed(by: .coach).standsAs(request))
        #expect(!request.approving(at: .now).standsAs(request) && !request.cancelling(by: .coach).standsAs(request))
        #expect(!request.proposed(by: .coach).acceptingProposal(at: .now).standsAs(request), "moved, and approved by it")
        #expect(!Booking.fixture(id: "b2").standsAs(request), "another booking")
    }
}
