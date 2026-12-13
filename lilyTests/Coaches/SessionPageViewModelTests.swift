import Foundation
import Testing
@testable import lily

/// A session's own page: what it draws before its read answers, what a read, a failed read and a booking that is
/// gone do to it, when it reads at all, and what it offers at a given moment.
@MainActor
struct SessionPageViewModelTests {
    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.coaches.logger }
    private var changes: ChangeTracker { harness.coaches.changes }

    @Test func thePageOpensOnWhatItsOpenerHoldsAndTheReadTakesItsPlace() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        #expect(viewModel.phase == .arrived && viewModel.booking == request && repository.lookedUpIDs.isEmpty)

        repository.stored["session"] = request.approving(at: harness.clock.now)
        await viewModel.loadIfStale()

        #expect(viewModel.phase == .arrived && viewModel.booking?.status == .approved)
        #expect(repository.lookedUpIDs == ["session"] && harness.presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Session session opened as the booker") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Loaded booking session") == 1)
    }

    /// The view's task runs on every appearance: the booking is read once per change to anything of coaches.
    @Test func theBookingIsReadOncePerChange() async {
        let viewModel = harness.makeViewModel(for: harness.seed())

        await viewModel.loadIfStale()
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 1, "a return to the page with nothing changed reads nothing")

        changes.recordChange()
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "opened as") == 1, "one line per screen")
    }

    /// The view's task starts again while a read sent at the same version is still out: the one answer serves both.
    @Test func anAppearanceWhileTheReadIsOutStartsNoSecondRead() async {
        let viewModel = harness.makeViewModel(for: harness.seed())
        harness.reads.holdsRequests = true
        let first = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }

        let second = Task { await viewModel.loadIfStale() }
        await drain()
        #expect(repository.lookedUpIDs.count == 1, "nothing is read beside the read that is out")

        harness.reads.releaseRequests()
        await first.value
        await second.value
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 1 && viewModel.phase == .arrived)
    }

    /// A page opened by a notice knows the id alone: it waits where the booking will stand, then draws it.
    @Test func aPageOpenedByItsIdAloneWaitsForItsRead() async {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session, starting: false)
        harness.reads.holdsRequests = true

        let load = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }
        #expect(viewModel.phase == .waiting && viewModel.booking == nil)
        #expect(viewModel.actions.isEmpty && viewModel.steps.isEmpty && viewModel.cancel == nil && !viewModel.offersAnswer)

        harness.reads.releaseRequests()
        await load.value
        #expect(viewModel.phase == .arrived && viewModel.booking == session)
        #expect(changes.version == 0, "a page that showed nothing has no news for the lists")
    }

    /// The read runs behind a page that already shows its booking: its failure is told, as the pages beside it
    /// tell theirs, the booking stays on screen, and nothing is recorded.
    @Test func aReadThatFailsBesideABookingOnScreenIsReportedAndKeepsThePage() async {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session)
        repository.lookupError = AppError.network

        await viewModel.loadIfStale()

        #expect(viewModel.phase == .arrived && viewModel.booking == session, "no retry takes the booking's place")
        #expect(harness.presentedError == .network, "the read the page's appearance asked for says that it failed")
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Loading booking session failed") == 1)
        #expect(changes.version == 0)

        repository.lookupError = nil
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2, "a read that failed is made again at the next occasion")
    }

    @Test func aReadThatFailsWithNothingToDrawOffersARetryThatWaitsAgain() async {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session, starting: false)
        repository.lookupError = AppError.network

        await viewModel.loadIfStale()
        #expect(viewModel.phase == .failed && harness.presentedError == .network)

        repository.lookupError = nil
        harness.reads.holdsRequests = true
        let retry = Task { await viewModel.retry() }
        await settle { harness.reads.isHolding }
        #expect(viewModel.phase == .waiting, "the retry gives way to the wait")
        await viewModel.retry()
        #expect(repository.lookedUpIDs.count == 2, "a second tap starts no read beside the one that is out")

        harness.reads.releaseRequests()
        await retry.value
        #expect(viewModel.phase == .arrived && viewModel.booking == session)
    }

    /// `BOOKING_NOT_FOUND`: a request that left the lists, or a booking of other people. The opener's copy goes
    /// with it, the lists that still show it are told, and nothing is asked again.
    @Test func aBookingTheBackendNoLongerHasIsGone() async {
        let viewModel = harness.makeViewModel(for: .fixture(id: "gone"))
        #expect(viewModel.phase == .arrived)

        await viewModel.loadIfStale()
        #expect(viewModel.phase == .gone && harness.presentedError == nil)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Booking gone is gone") == 1)
        #expect(changes.version == 1, "the lists that still show it are owed a read")

        changes.recordChange()
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs == ["gone"], "a booking that is gone is not asked for again")
        #expect(changes.version == 2, "and nothing more is recorded for it")
    }

    /// A change elsewhere reads the booking again; what is on screen stays until the answer takes its place.
    @Test func aBookingReadAgainStaysOnScreenMeanwhile() async {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session)
        await viewModel.loadIfStale()
        repository.stored["session"] = session.cancelling(by: .coach)
        changes.recordChange()
        harness.reads.holdsRequests = true

        let reload = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }
        #expect(viewModel.phase == .arrived && viewModel.booking == session, "the page is not blanked for a read")

        harness.reads.releaseRequests()
        await reload.value
        #expect(viewModel.phase == .arrived && viewModel.booking?.status == .cancelled)
        #expect(viewModel.booking?.cancelledBy == .coach)
    }

    /// An answer for someone who signed out meanwhile is not theirs to see.
    @Test func anAnswerForACallerWhoLeftIsDropped() async {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session, starting: false)
        harness.reads.holdsRequests = true

        let load = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }
        harness.coaches.identity.currentUserID = nil
        harness.reads.releaseRequests()
        await load.value

        #expect(viewModel.booking == nil && viewModel.phase == .waiting)
    }

    /// A page that stays open across the session's start and end: what it offers is judged at the moment its
    /// view hands in, to the second, so the answers and the cancel leave when the start passes and the standing
    /// reads as it then is; a tap is judged by the page's own clock.
    @Test func whatThePageOffersIsJudgedAtTheMomentItIsDrawnAt() {
        let (start, end) = (SessionPageHarness.start, SessionPageHarness.start + .hour)
        let session = harness.makeViewModel(for: harness.seed(approved: true))
        #expect(session.cancel(at: start - 1) == .session && session.cancel(at: start) == nil)
        #expect(session.actions(at: start - 1).last == .newTime && session.actions(at: start).last == .calendar,
                "another time can be asked for until the start")
        #expect(session.actions(at: end - 1) == [.message, .directions, .calendar])
        #expect(session.actions(at: end) == [.message], "a finished session keeps the conversation alone")
        #expect(session.steps(at: end - 1).last?.kind == .confirmed)
        #expect(session.steps(at: end).last?.kind == .ended(.finished))
        #expect(session.cancel == .session, "the page's own clock stands a day before the start")

        let request = harness.makeViewModel(for: harness.seedAsCoach(), role: .coach)
        #expect(request.offersAnswer(at: start - 1) && !request.offersAnswer(at: start))
        #expect(request.steps(at: start - 1).last?.kind == .awaitingAnswer)
        #expect(request.steps(at: start).last?.kind == .ended(.expired))
        #expect(request.actions(at: start - 1) == [.message, .directions, .calendar, .newTime], "its coach may move it")
        #expect(request.actions(at: start) == [.message], "an expired request keeps the conversation alone")

        let unknown = harness.makeViewModel(for: harness.seed("unread"), starting: false)
        #expect(unknown.actions(at: start - 1).isEmpty && unknown.steps(at: start - 1).isEmpty)
        #expect(unknown.cancel(at: start - 1) == nil && !unknown.offersAnswer(at: start - 1))
    }

    /// The side is the booking's own word once it is known, whatever the opener said.
    @Test func theSideIsWhatTheBookingSays() {
        let request = harness.seedAsCoach()
        #expect(harness.makeViewModel(for: request, role: .booker).role == .coach)
        #expect(harness.makeViewModel(for: request, role: .coach, starting: false).role == .coach)
        #expect(harness.makeViewModel(for: harness.seed(), role: .unknown("operator")).role == .booker)
        #expect(harness.makeViewModel(for: harness.seed(), role: .unknown("operator"), starting: false).role
            == .unknown("operator"), "until the booking answers, the opener's word stands")
    }
}
