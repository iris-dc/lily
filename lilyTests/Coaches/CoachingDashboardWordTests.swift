import Foundation
import Testing
@testable import lily

/// The coach's word on a question of the Coaching pane holds for the booking the question named. The list is
/// read again behind an open question, so a session that moved to a new time, or a request that was withdrawn,
/// is not cancelled or declined on a yes that was given for what it was before; and a copy from before the app
/// was last in the background is read before the word on it is written. What the pane presents goes when the
/// pane leaves the screen.
@MainActor
struct CoachingDashboardWordTests {
    private typealias Harness = CoachingDashboardHarness

    private let harness = Harness()
    private var repository: FakeBookingRepository { harness.repository }

    /// The backend holds `booking` otherwise and the pane hears of it, as a notice has it read its list again.
    private func lands(_ booking: Booking, on viewModel: CoachingDashboardViewModel) async {
        repository.stored[booking.id] = booking
        harness.coaching.changes.recordChange()
        await viewModel.loadIfStale()
    }

    private func changedBehindTheQuestion(_ parts: String...) -> Int {
        harness.logger.messages(in: .coaches, at: .warning).mentioning(["changed behind"] + parts).count
    }

    /// The coach proposed Thursday for a confirmed session and is asked "Cancel this session?"; the client
    /// takes Thursday behind the question. The yes was for the session as it stood: the one both just agreed
    /// on is not cancelled on it. The same question again, word for word, would read as a tap that did not
    /// register: the coach is told to look again, the card shows Thursday, and a cancel of that is a new tap.
    @Test func aSessionMovedBehindItsCancelsQuestionIsNotCancelledAndTheCoachIsTold() async throws {
        repository.cancellingSide = .coach
        let session = harness.seed("mia", "2026-12-09", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        viewModel.askToCancel(session)
        let asked = try #require(viewModel.cancelling)

        let moved = session.proposed(by: .coach).acceptingProposal(at: harness.clock.now)
        #expect(moved.startsAt != session.startsAt && moved.status == .approved, "the premise: the same session, moved")
        await lands(moved, on: viewModel)
        await viewModel.cancel(asked)

        #expect(repository.cancelledIDs.isEmpty && viewModel.bookings.first?.status == .approved, "nothing was sent")
        #expect(viewModel.cancelling == nil, "not asked again in words that name no time")
        #expect(changedBehindTheQuestion("mia", "cancel's question", "moved in time") == 1)
        #expect(harness.presentedError == .tryAgain && viewModel.bookings.first?.startsAt == moved.startsAt)

        viewModel.askToCancel(moved)
        await viewModel.cancel(try #require(viewModel.cancelling))
        #expect(repository.cancelledIDs == ["mia"] && viewModel.bookings.first?.status == .cancelled, "a new tap cancels")
    }

    /// The client cancels behind the coach's question: nothing is left to cancel, the question is dropped and
    /// nothing is sent.
    @Test func aSessionCalledOffBehindItsCancelsQuestionDropsTheQuestion() async throws {
        let session = harness.seed("mia", "2026-12-09", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        viewModel.askToCancel(session)
        let asked = try #require(viewModel.cancelling)

        await lands(session.cancelling(by: .booker), on: viewModel)
        await viewModel.cancel(asked)

        #expect(repository.cancelledIDs.isEmpty && viewModel.cancelling == nil)
        #expect(changedBehindTheQuestion("mia", "nothing is left") == 1)
    }

    /// The coach proposed another time for a request and is asked "Decline this request?"; the person who
    /// booked takes the proposed time behind the question, which confirms the session. It is not declined on
    /// a yes that was given for a request, though the card the question was raised on still said so.
    @Test func aRequestConfirmedBehindItsDeclinesQuestionIsNotDeclinedOnIt() async throws {
        let request = harness.seed("piotr", "2026-12-09", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        viewModel.askToDecline(request)
        let asked = try #require(viewModel.declining)

        await lands(request.proposed(by: .coach).acceptingProposal(at: harness.clock.now), on: viewModel)
        await viewModel.decline(asked)

        #expect(repository.declinedIDs.isEmpty && viewModel.bookings.first?.status == .approved)
        #expect(changedBehindTheQuestion("piotr", "decline's question") == 1 && harness.presentedError == nil)
    }

    /// What changes behind a question without answering or moving the booking leaves the word standing.
    @Test func aBookingThatStillStandsAsAskedIsWrittenOnTheCoachsWord() async throws {
        repository.cancellingSide = .coach
        let session = harness.seed("mia", "2026-12-09", "10:00", approved: true)
        let request = harness.seed("piotr", "2026-12-09", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        viewModel.askToCancel(session)
        viewModel.askToDecline(request)

        await lands(session.proposed(by: .booker), on: viewModel)
        await viewModel.cancel(try #require(viewModel.cancelling))
        await viewModel.decline(try #require(viewModel.declining))

        #expect(repository.cancelledIDs == ["mia"] && repository.declinedIDs == ["piotr"] && changedBehindTheQuestion() == 0)
    }

    // MARK: The app was away

    /// The coach left the app with the pane on screen; the client took the new time, or withdrew, and no
    /// notice reached the suspended app. Back within the list's minute, nothing is read. Each word on a card
    /// from before reads that booking first, and is not written on one that no longer stands as the card said.
    @Test func aWordOnACopyFromBeforeTheAppWasAwayReadsTheBookingFirst() async throws {
        repository.cancellingSide = .coach
        let session = harness.seed("mia", "2026-12-09", "10:00", approved: true)
        let declined = harness.seed("piotr", "2026-12-09", "18:00")
        let approved = harness.seed("felix", "2026-12-10", "18:00")
        let viewModel = harness.makeViewModel(messaging: NoChatMessaging())
        await viewModel.loadIfStale()
        harness.coaching.stays.appWentToBackground()
        repository.stored["mia"] = session.proposed(by: .coach).acceptingProposal(at: harness.clock.now)
        repository.stored["piotr"] = declined.cancelling(by: .booker)
        repository.stored["felix"] = approved.cancelling(by: .booker)

        await viewModel.loadIfStale()
        #expect(repository.listedRoles == [.coach] && repository.lookedUpIDs.isEmpty, "the return itself reads nothing")

        viewModel.askToCancel(session)
        await viewModel.cancel(try #require(viewModel.cancelling))
        viewModel.askToDecline(declined)
        await viewModel.decline(try #require(viewModel.declining))
        await viewModel.askToApprove(approved)

        #expect(repository.lookedUpIDs == ["mia", "piotr", "felix"], "each booking was read for the word on it")
        #expect(repository.cancelledIDs.isEmpty && repository.declinedIDs.isEmpty && repository.approvedIDs.isEmpty)
        #expect(changedBehindTheQuestion("mia", "moved in time") == 1 && changedBehindTheQuestion("piotr", "decline") == 1)
        #expect(changedBehindTheQuestion("felix", "approval") == 1)
        let shown = Dictionary(uniqueKeysWithValues: viewModel.bookings.map { ($0.id, $0) })
        #expect(shown["mia"]?.startsAt == repository.stored["mia"]?.startsAt, "the card shows the new time")
        #expect(shown["piotr"]?.status == .cancelled && shown["felix"]?.status == .cancelled, "and the withdrawals")
    }

    /// A word on what still stands is sent once the booking was read, and the same booking read again is no
    /// news to anyone.
    @Test func aWordOnWhatStillStandsAfterTheAppWasAwayIsSentOnceItWasRead() async throws {
        let request = harness.seed("piotr", "2026-12-09", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        harness.coaching.stays.appWentToBackground()

        viewModel.askToDecline(request)
        await viewModel.decline(try #require(viewModel.declining))

        #expect(repository.lookedUpIDs == ["piotr"] && repository.declinedIDs == ["piotr"])
        #expect(repository.listedRoles == [.coach] && harness.presentedError == nil, "the list was not read again for it")
    }

    /// The booking cannot be read: nothing is sent on the copy from before, the popup says why, and the
    /// invitation's sheet stays for another try.
    @Test func aWordWhoseBookingCannotBeReadAfterTheAppWasAwaySendsNothing() async throws {
        let request = harness.seed("piotr", "2026-12-09", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        await viewModel.askToApprove(request)
        let invited = try #require(viewModel.inviting)
        harness.coaching.stays.appWentToBackground()
        repository.lookupError = AppError.network

        let landed = await viewModel.approve(invited, message: "See you there")

        #expect(!landed && repository.approvedIDs.isEmpty && harness.presentedError == .network)
        #expect(viewModel.inviting == invited && viewModel.busy.isEmpty, "the sheet stays, and the card is free again")
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "piotr", "not read since the app's return") == 1)
    }

    /// A booking the pane does not hold when the coach answers has nothing to be judged against: the
    /// question's own copy would pass on itself, so nothing is sent.
    @Test func aBookingThePaneDoesNotHoldIsNotWrittenOn() async throws {
        repository.cancellingSide = .coach
        let session = harness.seed("mia", "2026-12-09", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        viewModel.askToCancel(session)
        let asked = try #require(viewModel.cancelling)
        repository.stored = [:]
        harness.coaching.changes.recordChange()
        await viewModel.loadIfStale()

        await viewModel.cancel(asked)

        #expect(repository.cancelledIDs.isEmpty && viewModel.bookings.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "mia", "held by its screen no more") == 1)
    }

    /// The pane leaves the screen under its invitation's sheet or a question: they go with it, so none stands
    /// when the pane comes back. The root tells the model (`CoachingPaneQuestionsHostedTests`).
    @Test func whatThePanePresentsGoesWhenThePaneLeaves() async {
        let request = harness.seed("piotr", "2026-12-09", "18:00")
        let session = harness.seed("mia", "2026-12-10", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        await viewModel.askToApprove(request)
        viewModel.askToDecline(request)
        viewModel.askToCancel(session)
        #expect(viewModel.inviting == request && viewModel.declining == request && viewModel.cancelling == session)

        viewModel.paneLeft()

        #expect(viewModel.inviting == nil && viewModel.declining == nil && viewModel.cancelling == nil)
        #expect(repository.approvedIDs.isEmpty && repository.declinedIDs.isEmpty && repository.cancelledIDs.isEmpty)
        #expect(viewModel.agenda.requests == [request], "nothing was answered by it")
    }
}
