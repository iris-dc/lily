import Foundation
import Testing
@testable import lily

/// A session's page across the app's going to the background and coming back (`AppStays`, which the root view
/// tells). Nothing tells a page what happened to its booking while the app was away, so the return reads it,
/// once, and until that read has answered nothing is written on the copy from before: a cancel, an answer or a
/// new time's accept is the caller's word on what they see, and what they see must be no older than the
/// return.
@MainActor
struct SessionPageReturnTests {
    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.coaches.logger }
    private var changes: ChangeTracker { harness.coaches.changes }

    /// The page of `booking`, read once, with the app then away and back: what the view's task runs is the
    /// test's to call.
    private func makeReturnedPage(for booking: Booking, role: BookingRole = .booker) async -> SessionPageViewModel {
        let viewModel = harness.makeViewModel(for: booking, role: role)
        await viewModel.loadIfStale()
        harness.coaches.stays.appWentToBackground()
        return viewModel
    }

    /// The view's task runs again when the app comes back, and may run more than once for one return.
    @Test func aReturnReadsTheBookingOnceHoweverOftenTheTaskRuns() async {
        let viewModel = harness.makeViewModel(for: harness.seed())
        await viewModel.loadIfStale()
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 1, "the premise: nothing changed and the app never left")

        harness.coaches.stays.appWentToBackground()
        await viewModel.loadIfStale()
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2, "one read for the return, none after it")

        harness.coaches.stays.appWentToBackground()
        harness.coaches.stays.appWentToBackground()
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 3 && changes.version == 0, "the same booking is no news to the lists")
    }

    /// The coach approved while the app was away: the return shows it, and the lists behind the page, which
    /// no notice reached either, are told.
    @Test func whatHappenedWhileTheAppWasAwayShowsAtTheReturnAndTheListsAreTold() async {
        let request = harness.seed()
        let viewModel = await makeReturnedPage(for: request)
        repository.stored["session"] = request.approving(at: harness.clock.now)

        await viewModel.loadIfStale()

        #expect(viewModel.booking?.status == .approved && viewModel.cancel == .session)
        #expect(changes.version == 1 && logger.count(in: .cache, at: .debug, mentioning: "moved behind its page") == 1)
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2, "the change the page recorded leads to no read of its own")
    }

    /// The booker left the app on a request's page, the coach approved, and they are back with the page as it
    /// was: "Cancel request" and its yes come before the return's read has answered. The request is not
    /// called off on a copy that old: the read is waited for, and the question is put again, by the name of
    /// the session the request has become.
    @Test func noCancelIsSentOnACopyOlderThanTheReturn() async {
        let request = harness.seed()
        let viewModel = await makeReturnedPage(for: request)
        repository.stored["session"] = request.approving(at: harness.clock.now)
        harness.reads.holdsRequests = true
        let returned = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }

        viewModel.askToCancel()
        #expect(viewModel.confirmation == .cancelRequest, "the page still shows the request")
        let word = Task { await viewModel.confirm(.cancelRequest) }
        await drain()
        #expect(repository.cancelledIDs.isEmpty && viewModel.isWriting, "nothing is sent while the copy is that old")

        harness.reads.releaseRequests()
        await returned.value
        await word.value

        #expect(repository.cancelledIDs.isEmpty && viewModel.booking?.status == .approved, "the session stands")
        #expect(repository.lookedUpIDs.count == 2, "the word waited for the return's read and sent none beside it")
        #expect(viewModel.confirmation == .cancelSession && !viewModel.isWriting, "asked again, by the session's name")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "changed behind its cancel's question") == 1)
        #expect(harness.presentedError == nil)
    }

    /// The same word on a booking that still stands as the caller saw it is sent once the read has answered.
    @Test func aWordOnWhatStillStandsIsSentOnceTheReturnWasRead() async {
        let session = harness.seed(approved: true)
        let viewModel = await makeReturnedPage(for: session)

        viewModel.askToCancel()
        await viewModel.confirm(.cancelSession)

        #expect(repository.lookedUpIDs.count == 2, "read first: the page's own read, then the one before the write")
        #expect(repository.cancelledIDs == ["session"] && viewModel.booking?.status == .cancelled)
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2, "and the writer's answer is the booking for this stay")
    }

    /// The return's read fails: the page keeps what it shows and says why, and a word given on it sends
    /// nothing, once more saying why. Once the booking can be read the same word is sent.
    @Test func aWordGivenWhileTheBookingCannotBeReadSendsNothing() async {
        let session = harness.seed(approved: true)
        let viewModel = await makeReturnedPage(for: session)
        repository.lookupError = AppError.network

        await viewModel.loadIfStale()
        viewModel.askToCancel()
        await viewModel.confirm(.cancelSession)

        #expect(repository.cancelledIDs.isEmpty && viewModel.booking == session && !viewModel.isWriting)
        #expect(harness.presentedError == .network, "the read that failed said why")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "session", "not read since the app's return") == 1)

        repository.lookupError = nil
        viewModel.askToCancel()
        await viewModel.confirm(.cancelSession)
        #expect(repository.cancelledIDs == ["session"] && viewModel.booking?.status == .cancelled)
    }

    /// The answers that ask nothing first are held the same way: an approval of a request the booker withdrew
    /// meanwhile, and the accept of a new time the coach replaced with another while the app was away.
    @Test func anAnswerGivenAfterTheReturnIsJudgedOnAFreshCopy() async {
        let request = harness.seedAsCoach()
        let coach = await makeReturnedPage(for: request, role: .coach)
        repository.stored["request"] = request.cancelling(by: .booker)

        await coach.approve()
        #expect(repository.approvedIDs.isEmpty && coach.booking?.status == .cancelled && !coach.offersAnswer)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "request", "changed behind its approval") == 1)

        let proposed = harness.seedProposed(by: .coach)
        let booker = await makeReturnedPage(for: proposed)
        let second = BookingProposal.fixture(id: "9e771e00-0000-4000-8000-000000000002",
                                             startsAt: proposed.startsAt + 2 * .day,
                                             for: proposed)
        repository.stored["session"] = proposed.proposing(second)

        await booker.acceptProposal()

        #expect(repository.sessionChanges.isEmpty, "the time the caller saw is not the one that stands")
        #expect(booker.proposedTime?.proposal == second && booker.proposedTime?.part == .answers, "which the page now shows")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "changed behind its new time's accept") == 1)

        await booker.acceptProposal()
        #expect(repository.sessionChanges == [.accepted(id: "session")], "the tap on what they now see is sent")
    }

    /// A read sent before the app left answers what was true then: it is shown, and the return still reads.
    /// One that answers after the return's own read is older than what is on screen, and is dropped.
    @Test func aReadSentBeforeTheAppLeftDoesNotStandForTheReturn() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        harness.reads.holdsRequests = true
        let first = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }

        harness.coaches.stays.appWentToBackground()
        harness.reads.releaseRequests()
        await first.value
        repository.stored["session"] = request.approving(at: harness.clock.now)
        await viewModel.loadIfStale()

        #expect(repository.lookedUpIDs.count == 2 && viewModel.booking?.status == .approved)
    }
}
