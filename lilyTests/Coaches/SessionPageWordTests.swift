import Foundation
import Testing
@testable import lily

/// The caller's word on a session's page holds for what they saw when they gave it. A question stands open
/// while the page reads behind it: a yes to "Decline the new time?" turns down the proposal the question was
/// raised over and no other, and a word given without a question sends nothing.
@MainActor
struct SessionPageWordTests {
    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.coaches.logger }

    /// A second proposal for `booking`, a day after the first one's time.
    private func nextProposal(for booking: Booking, by side: BookingRole = .coach) -> BookingProposal {
        .fixture(id: "9e771e00-0000-4000-8000-000000000002", startsAt: booking.startsAt + 2 * .day, for: booking, by: side)
    }

    /// The backend holds `booking` otherwise and the page hears of it, as a row or a notice has it read the
    /// booking again while a question stands.
    private func lands(_ booking: Booking, on viewModel: SessionPageViewModel) async {
        repository.stored[booking.id] = booking
        harness.coaches.changes.recordChange()
        await viewModel.loadIfStale()
    }

    /// The coach takes the proposed time back and proposes another while "Decline the new time?" stands. The
    /// yes was for the first: the second is not declined on it, the question is dropped, and the page shows
    /// the time the caller is now asked about.
    @Test func aNewTimeProposedBehindTheDeclinesQuestionIsNotDeclinedOnIt() async {
        let proposed = harness.seedProposed(by: .coach)
        let viewModel = harness.makeViewModel(for: proposed)
        await viewModel.loadIfStale()
        viewModel.askToDeclineProposal()
        #expect(viewModel.confirmation == .declineProposal && viewModel.asked == proposed)
        // The alert clears its item as the caller answers it.
        viewModel.confirmation = nil

        let second = nextProposal(for: proposed)
        await lands(proposed.proposing(second), on: viewModel)
        await viewModel.confirm(.declineProposal)

        #expect(repository.sessionChanges.isEmpty, "the second proposal is not declined on a word about the first")
        #expect(viewModel.confirmation == nil && viewModel.asked == nil && !viewModel.isWriting)
        #expect(viewModel.proposedTime?.proposal == second && viewModel.proposedTime?.part == .answers)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "session", "declineProposal", "nothing is sent") == 1)
        #expect(harness.presentedError == nil)

        viewModel.askToDeclineProposal()
        await viewModel.confirm(.declineProposal)
        #expect(repository.sessionChanges == [.declined(id: "session")], "a yes to the question about the second is sent")
    }

    /// The coach is asked about taking a proposed time back on one device and has replaced it with another
    /// on a second: the yes was for the first, so the time that now stands is not taken back on it.
    @Test func aWithdrawalWhoseProposalWasReplacedBehindItsQuestionSendsNothing() async {
        let proposed = harness.seedProposed(by: .coach, coached: true)
        let viewModel = harness.makeViewModel(for: proposed, role: .coach)
        await viewModel.loadIfStale()
        viewModel.askToWithdrawProposal()

        let second = nextProposal(for: proposed)
        await lands(proposed.proposing(second), on: viewModel)
        await viewModel.confirm(.withdrawProposal)

        #expect(repository.sessionChanges.isEmpty && viewModel.proposedTime?.proposal == second)
        #expect(viewModel.proposedTime?.part == .waits && !viewModel.saysNewTimeWasTaken(at: harness.clock.now))
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "request", "withdrawProposal", "nothing is sent") == 1)
    }

    /// What changes behind a question without touching what it was about leaves the word standing: notes the
    /// coach wrote, or a count that moved, do not undo a decline.
    @Test func aWordOnAProposalThatStillStandsIsSent() async {
        let proposed = harness.seedProposed(by: .coach)
        let viewModel = harness.makeViewModel(for: proposed)
        await viewModel.loadIfStale()
        viewModel.askToDeclineProposal()

        await lands(proposed, on: viewModel)
        await viewModel.confirm(.declineProposal)

        #expect(repository.sessionChanges == [.declined(id: "session")] && viewModel.proposedTime == nil)
    }

    /// Every write that asks first is sent only on the caller's word: a confirm that follows no question, or
    /// follows one a second time, sends nothing.
    @Test func aWordWithoutAQuestionSendsNothing() async {
        let proposed = harness.seedProposed(by: .coach)
        let viewModel = harness.makeViewModel(for: proposed)
        await viewModel.loadIfStale()

        await viewModel.confirm(.declineProposal)
        await viewModel.confirm(.cancelSession)
        #expect(repository.sessionChanges.isEmpty && repository.cancelledIDs.isEmpty)

        viewModel.askToDeclineProposal()
        await viewModel.confirm(.declineProposal)
        await viewModel.confirm(.declineProposal)
        #expect(repository.sessionChanges == [.declined(id: "session")], "one word, one write")
    }

    /// The rule both the pages and the lists judge a word by: the booking itself for a cancel or an answer,
    /// and the proposal as well for a word about a new time.
    @Test func aWordAboutANewTimeHoldsForThatProposalAlone() {
        let session = Booking.fixture(id: "b1").approving(at: .now)
        let first = session.proposed(by: .coach)
        let second = session.proposing(nextProposal(for: session))

        #expect(first.standsAs(first, about: .proposal) && second.standsAs(first), "a cancel's word is about the session")
        #expect(!second.standsAs(first, about: .proposal), "another proposal by now")
        #expect(!session.standsAs(first, about: .proposal), "none any more")
        #expect(!first.acceptingProposal(at: .now).standsAs(first, about: .proposal), "taken: the session moved")
        #expect(SessionConfirmation.declineProposal.word == .proposal && SessionConfirmation.withdrawProposal.word == .proposal)
        #expect([SessionConfirmation.cancelSession, .cancelRequest, .declineRequest].allSatisfy { $0.word == .booking })
    }
}
