import Foundation
import Testing
@testable import lily

/// The answers to a proposed time on a session's page when they do not simply land: refused because the booking
/// moved meanwhile, failed with nothing learnt, landed with the answer lost, and tapped twice. The fixture
/// proposal would move the session a day on.
@MainActor
struct SessionPageProposalOutcomeTests {
    private static let start = SessionPageHarness.start
    private static let newStart = start + .day

    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.coaches.logger }

    /// The proposer withdrew meanwhile: the refusal is reported once, and the page shows the booking as it
    /// stands, at its own time and without the card.
    @Test func aRefusedAcceptIsReportedAndThePageShowsTheBookingAsItStands() async {
        let proposed = harness.seedProposed(by: .coach)
        let viewModel = harness.makeViewModel(for: proposed)
        await viewModel.loadIfStale()
        repository.stored["session"] = proposed.droppingProposal()
        repository.writeError = AppError.proposalNotFound

        await viewModel.acceptProposal()

        #expect(harness.presentedError == .proposalNotFound && !viewModel.isWriting)
        #expect(viewModel.booking?.proposal == nil && viewModel.booking?.startsAt == Self.start)
        #expect(viewModel.proposedTime == nil && viewModel.actions.last == .newTime)
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "one popup")
    }

    /// The coach took the proposal on the card back and made another, behind a page that has read the booking
    /// and heard nothing since: Accept names the one the card shows, so the newer one is never taken unseen.
    /// The refusal is reported, nothing moves, and the page shows the proposal that stands.
    @Test func anAcceptNamesTheProposalOnTheCardAndNeverTakesANewerOne() async {
        let shown = harness.seedProposed(by: .coach)
        let viewModel = harness.makeViewModel(for: shown)
        await viewModel.loadIfStale()
        let newer = BookingProposal.fixture(id: "newer", startsAt: Self.start + 2 * .day, for: shown, by: .coach)
        repository.stored["session"] = shown.droppingProposal().proposing(newer)

        await viewModel.acceptProposal()

        #expect(repository.namedProposalIDs == [shown.proposal?.id], "the card's own proposal is the one named")
        #expect(harness.presentedError == .proposalNotFound && viewModel.booking?.startsAt == Self.start)
        #expect(viewModel.proposedTime?.proposal == newer && !viewModel.isWriting)
    }

    /// The coach called the session off meanwhile: the decline is refused and reported, and the page shows the
    /// session as it stands, cancelled and without the card.
    @Test func aRefusedDeclineIsReportedAndThePageShowsTheBookingAsItStands() async {
        let proposed = harness.seedProposed(by: .coach)
        let viewModel = harness.makeViewModel(for: proposed)
        await viewModel.loadIfStale()
        repository.stored["session"] = proposed.cancelling(by: .coach)
        repository.writeError = AppError.bookingNotActive

        viewModel.askToDeclineProposal()
        await viewModel.confirm(.declineProposal)

        #expect(harness.presentedError == .bookingNotActive && !viewModel.isWriting)
        #expect(viewModel.booking?.status == .cancelled && viewModel.proposedTime == nil)
        #expect(viewModel.actions == [.message], "what is called off keeps the conversation alone")
    }

    /// The client accepted while the coach was asked about the withdrawal: the backend answers the booking as
    /// it stands, and the page shows the session at its new time and says in a line why, where the question
    /// had said the session would keep its time. No popup: nothing failed. The line goes with the next change
    /// to the booking and does not come back.
    @Test func aWithdrawalThatFindsTheTimeAcceptedShowsTheSessionWhereItMovedAndSaysSo() async {
        let proposed = harness.seedProposed(by: .coach, coached: true)
        let viewModel = harness.makeViewModel(for: proposed, role: .coach)
        await viewModel.loadIfStale()
        #expect(!viewModel.saysNewTimeWasTaken(at: harness.clock.now))
        let moved = proposed.acceptingProposal(at: harness.clock.now)
        repository.stored["request"] = moved

        viewModel.askToWithdrawProposal()
        await viewModel.confirm(.withdrawProposal)

        #expect(viewModel.booking?.startsAt == Self.newStart && viewModel.proposedTime == nil)
        #expect(harness.presentedError == nil && !viewModel.isWriting)
        #expect(viewModel.saysNewTimeWasTaken(at: harness.clock.now), "the page says why the session moved")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "moved before its new time was taken back") == 1)

        repository.stored["request"] = moved.cancelling(by: .booker)
        harness.coaches.changes.recordChange()
        await viewModel.loadIfStale()
        #expect(viewModel.booking?.status == .cancelled && !viewModel.saysNewTimeWasTaken(at: harness.clock.now))
        repository.stored["request"] = moved
        harness.coaches.changes.recordChange()
        await viewModel.loadIfStale()
        #expect(viewModel.booking == moved && !viewModel.saysNewTimeWasTaken(at: harness.clock.now), "said once")
    }

    /// The outcome is unknown and the read-back fails too: the page keeps the card, free for another try.
    @Test func aDeclineThatFailsKeepsTheCard() async {
        let proposed = harness.seedProposed(by: .coach)
        let viewModel = harness.makeViewModel(for: proposed)
        await viewModel.loadIfStale()
        repository.writeError = AppError.bookingActionFailed
        repository.lookupError = AppError.network

        viewModel.askToDeclineProposal()
        await viewModel.confirm(.declineProposal)

        #expect(harness.presentedError == .bookingActionFailed && viewModel.booking == proposed)
        #expect(viewModel.proposedTime?.part == .answers && !viewModel.isWriting)
    }

    /// The accept landed and its answer never arrived: the writer reads the booking back, nothing is reported,
    /// and the page shows the session at its new time.
    @Test func anAcceptWhoseAnswerWasLostStillMovesThePage() async {
        let viewModel = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        await viewModel.loadIfStale()
        repository.lostAnswerError = AppError.network

        await viewModel.acceptProposal()

        #expect(harness.presentedError == nil && viewModel.booking?.startsAt == Self.newStart)
        #expect(viewModel.proposedTime == nil && repository.sessionChanges == [.accepted(id: "session")])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)
    }

    /// The same for the two answers that leave the session where it is.
    @Test func aDeclineAndAWithdrawalWhoseAnswersWereLostAreReadOffTheBooking() async {
        let asked = harness.makeViewModel(for: harness.seedProposed(by: .coach))
        repository.lostAnswerError = AppError.network
        asked.askToDeclineProposal()
        await asked.confirm(.declineProposal)
        #expect(asked.booking?.proposal == nil && asked.booking?.startsAt == Self.start && harness.presentedError == nil)

        let own = harness.makeViewModel(for: harness.seedProposed(by: .coach, coached: true), role: .coach)
        repository.lostAnswerError = AppError.network
        own.askToWithdrawProposal()
        await own.confirm(.withdrawProposal)
        #expect(own.booking?.proposal == nil && own.proposedTime == nil && harness.presentedError == nil)
        #expect(repository.sessionChanges == [.declined(id: "session"), .withdrew(id: "request")])
    }

    /// A second tap while an answer is out is dropped: one write, and nothing is asked meanwhile.
    @Test func aSecondTapWhileAnAnswerIsOutIsDropped() async {
        let viewModel = harness.makeViewModel(for: harness.seedProposed(by: .coach), writer: harness.makeHeldWriter())
        harness.reads.proposalHold.isEnabled = true

        let accept = Task { await viewModel.acceptProposal() }
        await settle { harness.reads.proposalHold.isHolding }
        #expect(viewModel.isWriting)
        await viewModel.acceptProposal()
        viewModel.askToDeclineProposal()
        #expect(viewModel.confirmation == nil, "nothing is asked while an answer is out")

        harness.reads.proposalHold.release()
        await accept.value
        #expect(repository.sessionChanges == [.accepted(id: "session")] && !viewModel.isWriting)
        #expect(viewModel.booking?.startsAt == Self.newStart)
    }

    /// The same for the proposer's side and for the way to the page of starts: while a withdrawal is out no
    /// second question is asked, and while an approval is out "New time" leads nowhere, though the coach of a
    /// request may propose.
    @Test func nothingIsAskedOrOpenedWhileAWriteIsOut() async {
        let own = harness.makeViewModel(for: harness.seedProposed(by: .coach, coached: true),
                                        role: .coach,
                                        writer: harness.makeHeldWriter())
        harness.reads.proposalHold.isEnabled = true
        own.askToWithdrawProposal()
        // The alert clears its item as the caller answers it.
        own.confirmation = nil
        let withdrawal = Task { await own.confirm(.withdrawProposal) }
        await settle { harness.reads.proposalHold.isHolding }
        own.askToWithdrawProposal()
        #expect(own.isWriting && own.withdrawsProposal && own.confirmation == nil, "nothing is asked while it is out")
        harness.reads.proposalHold.release()
        await withdrawal.value
        #expect(repository.sessionChanges == [.withdrew(id: "request")] && !own.isWriting)

        let asked = harness.makeViewModel(for: harness.seedAsCoach("asked"), role: .coach)
        #expect(asked.actions.contains(.newTime), "the coach of a request may propose another time")
        repository.approvalHold.isEnabled = true
        let approval = Task { await asked.approve() }
        await settle { repository.approvalHold.isHolding }
        asked.pickNewTime()
        #expect(asked.isWriting && harness.newTimes.values.isEmpty, "no page of starts while the approval is out")
        repository.approvalHold.release()
        await approval.value
        #expect(asked.booking?.status == .approved && !asked.isWriting)
    }
}
