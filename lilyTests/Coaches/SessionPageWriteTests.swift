import Foundation
import Testing
@testable import lily

/// What a session's page writes: the cancel of the person who booked and of the coach, the coach's two answers,
/// and the conversation with the other side. Every write goes through the booking writer; its answer takes the
/// page, and a refusal leaves the page showing the booking as it stands.
@MainActor
struct SessionPageWriteTests {
    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }

    /// A request the coach has not answered is withdrawn at the tap; the answer is the booking, and the view's
    /// task, started again by the write's own change, reads nothing.
    @Test func aRequestIsWithdrawnAtTheTapAndTheAnswerTakesThePage() async {
        let viewModel = harness.makeViewModel(for: harness.seed())
        await viewModel.loadIfStale()
        #expect(viewModel.cancel == .request && !viewModel.offersAnswer)

        await viewModel.askToCancel()

        #expect(viewModel.confirmation == nil && repository.cancelledIDs == ["session"])
        #expect(viewModel.booking?.status == .cancelled && viewModel.booking?.cancelledBy == .booker)
        #expect(viewModel.cancel == nil && !viewModel.isWriting && harness.presentedError == nil)
        #expect(harness.coaches.myBookings.booking(id: "session")?.status == .cancelled, "My sessions follows")

        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs == ["session"], "the answer is the booking; no second read follows it")
    }

    /// A confirmed session asks first: nothing is sent until the caller says so.
    @Test func aConfirmedSessionAsksBeforeItIsCancelled() async {
        let viewModel = harness.makeViewModel(for: harness.seed(approved: true))
        await viewModel.loadIfStale()
        #expect(viewModel.cancel == .session)

        await viewModel.askToCancel()
        #expect(viewModel.confirmation == .cancelSession && repository.cancelledIDs.isEmpty)
        #expect(viewModel.booking?.status == .approved)

        await viewModel.confirm(.cancelSession)
        #expect(repository.cancelledIDs == ["session"] && viewModel.booking?.status == .cancelled)
        #expect(viewModel.actions == [.message], "what is called off keeps the conversation alone")
        #expect(harness.coaches.logger.count(in: .coaches, at: .info, mentioning: "Booking session cancelled by the booker") == 1)
    }

    /// Nothing that has started can be called off, whatever the page still shows.
    @Test func aSessionThatStartedOffersNoCancel() async {
        let viewModel = harness.makeViewModel(for: harness.seed(approved: true))
        await viewModel.loadIfStale()
        harness.clock.advance(by: .day + .minute)

        #expect(viewModel.cancel == nil)
        await viewModel.askToCancel()
        await viewModel.confirm(.cancelSession)
        #expect(viewModel.confirmation == nil && repository.cancelledIDs.isEmpty, "nothing is asked and nothing is sent")
    }

    /// The coach answered meanwhile: the refusal is reported, and the page shows what the backend now holds. The
    /// writer read the booking back and told the lists; the page reads it once more, and the view's task, started
    /// again by the writer's change while that read is out, starts none beside it and none after it.
    @Test func aRefusedCancelIsReportedAndThePageShowsTheBookingAsItStands() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        await viewModel.loadIfStale()
        repository.stored["session"] = request.declining(at: harness.clock.now)
        repository.writeError = AppError.bookingNotActive
        harness.reads.holdsRequests = true

        let cancel = Task { await viewModel.askToCancel() }
        await settle { harness.reads.isHolding }
        let restarted = Task { await viewModel.loadIfStale() }
        await drain()
        #expect(repository.lookedUpIDs.count == 3, "the page's first read, the writer's read-back, the page's read after it")

        harness.reads.releaseRequests()
        await cancel.value
        await restarted.value
        await viewModel.loadIfStale()

        #expect(repository.lookedUpIDs.count == 3, "the view's task, started again by the writer's change, reads nothing")
        #expect(harness.presentedError == .bookingNotActive && viewModel.booking?.status == .declined)
        #expect(viewModel.cancel == nil && !viewModel.isWriting)
        #expect(harness.coaches.changes.version == 1, "the writer told the lists; the read after it records nothing")
    }

    /// The outcome is unknown and the read-back fails too: the page keeps what it shows, free for another try,
    /// and the read that follows the write says nothing over the writer's word.
    @Test func aCancelThatFailsKeepsThePage() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        await viewModel.loadIfStale()
        repository.writeError = AppError.bookingActionFailed
        repository.lookupError = AppError.network

        await viewModel.askToCancel()

        #expect(harness.presentedError == .bookingActionFailed && viewModel.booking == request)
        #expect(viewModel.phase == .arrived && viewModel.cancel == .request && !viewModel.isWriting)
        #expect(harness.coaches.logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "one popup")
    }

    /// The page's first read was sent before the cancel and answers the booking as it stood then: it must not
    /// bring the cancelled session back.
    @Test func anAnswerSentBeforeAWriteLandedDoesNotUndoIt() async {
        let viewModel = harness.makeViewModel(for: harness.seed())
        harness.reads.holdsRequests = true
        let load = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }

        await viewModel.askToCancel()
        #expect(viewModel.booking?.status == .cancelled)

        harness.reads.releaseRequests()
        await load.value
        #expect(viewModel.booking?.status == .cancelled, "the older answer is dropped")

        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2 && viewModel.booking?.status == .cancelled, "and the read is made again")
    }

    @Test func theCoachApprovesARequestFromThePage() async {
        let viewModel = harness.makeViewModel(for: harness.seedAsCoach(), role: .coach)
        await viewModel.loadIfStale()
        #expect(viewModel.role == .coach && viewModel.offersAnswer)
        #expect(viewModel.cancel == nil, "a coach answers a request and does not withdraw it")

        await viewModel.approve()

        #expect(repository.approvedIDs == ["request"] && viewModel.booking?.status == .approved)
        #expect(!viewModel.offersAnswer && viewModel.cancel == .session && harness.presentedError == nil)
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs == ["request"], "the answer is the booking; no second read follows it")

        await viewModel.askToCancel()
        await viewModel.confirm(.cancelSession)
        #expect(viewModel.booking?.cancelledBy == .coach && viewModel.cancel == nil)
    }

    /// A decline cannot be taken back, so it asks first.
    @Test func aDeclineAsksFirst() async {
        let viewModel = harness.makeViewModel(for: harness.seedAsCoach(), role: .coach)
        await viewModel.loadIfStale()

        viewModel.askToDecline()
        #expect(viewModel.confirmation == .declineRequest && repository.declinedIDs.isEmpty)

        await viewModel.confirm(.declineRequest)
        #expect(repository.declinedIDs == ["request"] && viewModel.booking?.status == .declined)
        #expect(!viewModel.offersAnswer && viewModel.actions == [.message])
    }

    /// The person who booked is offered no answer, and an approval asked of the model sends nothing.
    @Test func onlyTheCoachAnswers() async {
        let viewModel = harness.makeViewModel(for: harness.seed())
        await viewModel.loadIfStale()

        await viewModel.approve()
        viewModel.askToDecline()
        await viewModel.confirm(.declineRequest)

        #expect(!viewModel.offersAnswer && viewModel.confirmation == nil)
        #expect(repository.approvedIDs.isEmpty && repository.declinedIDs.isEmpty)
    }

    /// A second tap while an approval is out is dropped: one write, and the buttons free again after it.
    @Test func aSecondTapWhileAWriteIsOutIsDropped() async {
        let viewModel = harness.makeViewModel(for: harness.seedAsCoach(), role: .coach)
        await viewModel.loadIfStale()
        repository.approvalHold.isEnabled = true

        let approval = Task { await viewModel.approve() }
        await settle { repository.approvalHold.isHolding }
        #expect(viewModel.isWriting)
        await viewModel.approve()
        viewModel.askToDecline()
        #expect(viewModel.confirmation == nil, "nothing is asked while an answer is out")

        repository.approvalHold.release()
        await approval.value
        #expect(repository.approvedIDs == ["request"] && !viewModel.isWriting)
    }

    /// Message opens the conversation with the other side, the coach for the person who booked and that person
    /// for the coach, and hands it on to be pushed over the page.
    @Test func messageOpensTheConversationWithTheOtherSide() async {
        let booker = harness.makeViewModel(for: harness.seed(approved: true))
        await booker.message()
        #expect(harness.conversations.startedWith == ["coach-1"])
        #expect(harness.opened.values.count == 1 && harness.opened.values.first == harness.conversations.result)

        let coach = harness.makeViewModel(for: harness.seedAsCoach(), role: .coach)
        await coach.message()
        #expect(harness.conversations.startedWith == ["coach-1", SessionPageHarness.clientID])
        #expect(harness.opened.values.count == 2)

        harness.conversations.result = nil
        let failed = harness.makeViewModel(for: harness.seed())
        await failed.message()
        #expect(harness.opened.values.count == 2, "a conversation that did not start opens nothing")
    }

    /// The calendar's event is the session as the caller's side names it.
    @Test func theCalendarDraftIsTheSessionOnScreen() {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session)
        #expect(viewModel.calendarDraft == session.calendarDraft(for: .booker))
        #expect(harness.makeViewModel(for: session, starting: false).calendarDraft == nil)
    }
}
