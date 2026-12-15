import Foundation
import Testing
@testable import lily

/// The share in the bar of a coach's page: what it does for whom, that it is there and the same from the
/// opener's copy to the backend's answer, and that a tap in any of those moments reaches the system's share.
@MainActor
struct CoachPageShareTests {
    private let repository = FakeCoachRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let stage = FakeShareStage()
    private let errorCenter: ErrorCenter
    private let cache: InMemoryCoachCache
    private let presenter: SharePresenter
    private let listed = Coach.fixture()
    private let fresh = Coach.fixture(sessionCount: 12)

    init() {
        errorCenter = ErrorCenter(logger: logger)
        cache = InMemoryCoachCache(logger: logger)
        presenter = SharePresenter(stage: stage, logger: logger)
        repository.coaches = ["coach-1": fresh]
    }

    private func makePage(_ destination: CoachDestination) -> CoachPageViewModel {
        CoachPageViewModel(destination: destination,
                           repository: repository,
                           bookings: SpyBookingsStore(),
                           identity: identity,
                           conversations: FakeConversationStarter(),
                           changes: ChangeTracker(),
                           errorCenter: errorCenter,
                           recorder: SpyInteractionRecorder(),
                           logger: logger,
                           cache: cache)
    }

    /// A tap on the bar's share, as the page's view performs it: a link goes to the app's presenter.
    private func tapShare(on page: CoachPageViewModel) {
        if case .link(let request) = page.share {
            presenter.share(request, from: ShareAnchor())
        }
    }

    private var sharedLinks: [String] { stage.links.map { $0.absoluteString } }

    /// A page opened on the list's copy: the share is there before the read, while it is out and after it
    /// answered, one value throughout, and a tap in each of the three puts the page's link up.
    @Test func theShareStandsAndActsFromTheOpenersCopyToTheAnswer() async {
        let page = makePage(CoachDestination(coach: listed))
        let atFirst = page.share
        #expect(atFirst != .none && atFirst != .sheet)
        tapShare(on: page)

        repository.coachHold.isEnabled = true
        let load = Task { await page.load() }
        await settle(until: { repository.coachHold.isHolding })
        #expect(page.share == atFirst, "while the read is out")
        tapShare(on: page)

        repository.coachHold.release()
        await load.value
        #expect(page.coach == fresh && page.share == atFirst, "and once it answered with another copy")
        tapShare(on: page)

        #expect(sharedLinks == Array(repeating: "https://iskra.red/coach/coach-1", count: 3))
        #expect(logger.count(in: .ui, at: .info, mentioning: "share asked", "coach coach-1") == 3)
        #expect(logger.count(in: .ui, at: .error) == 0)
    }

    /// Opened by id with the coach in the session's cache, the share is there before the page's own read.
    @Test func aPageOpenedOnTheCachedCoachSharesBeforeItsRead() async {
        cache.store(listed)
        let page = makePage(CoachDestination(id: "coach-1"))
        let atFirst = page.share
        tapShare(on: page)

        await page.load()
        tapShare(on: page)

        #expect(atFirst != .none && page.share == atFirst && sharedLinks.count == 2)
    }

    /// Opened by id alone there is nobody's page to pass on yet: the action is there and off and a tap does
    /// nothing, until a coach is on screen.
    @Test func aPageOpenedByIdAloneAwaitsItsCoachWithTheActionOff() async {
        let page = makePage(CoachDestination(id: "coach-1"))
        #expect(page.share == .awaited && page.share.isOffered && !page.share.isReady)
        tapShare(on: page)
        #expect(stage.links.isEmpty)

        await page.load()
        tapShare(on: page)

        #expect(page.share.isReady && sharedLinks == ["https://iskra.red/coach/coach-1"])
    }

    /// A first read that failed leaves nobody to pass on: the bar holds no share beside the retry. The retry
    /// awaits the coach again, and its answer brings the share.
    @Test func aPageWhoseFirstReadFailedOffersNoShareUntilItIsReadAgain() async {
        repository.error = .network
        let page = makePage(CoachDestination(id: "coach-1"))

        await page.load()
        #expect(page.loadFailed && page.share == .none && !page.share.isOffered)

        repository.error = nil
        repository.coachHold.isEnabled = true
        let retry = Task { await page.retry() }
        await settle(until: { repository.coachHold.isHolding })
        #expect(page.share == .awaited, "the retry is out: the action is back, and off")

        repository.coachHold.release()
        await retry.value
        tapShare(on: page)
        #expect(page.share.isReady && sharedLinks == ["https://iskra.red/coach/coach-1"])
    }

    /// A read that failed keeps the coach on screen, and with them the share.
    @Test func aFailedReadKeepsTheShare() async {
        repository.error = .network
        let page = makePage(CoachDestination(coach: listed))
        let atFirst = page.share

        await page.load()
        tapShare(on: page)

        #expect(page.share == atFirst && sharedLinks.count == 1)
    }

    /// The caller's own page raises the sheet with the QR code, in every phase, and hands nothing to the
    /// system's share itself.
    @Test func theCallersOwnPageRaisesItsSheetInEveryPhase() async {
        identity.currentUserID = "coach-1"
        let page = makePage(CoachDestination(coach: listed))
        #expect(page.share == .sheet)

        await page.load()
        tapShare(on: page)

        #expect(page.share == .sheet && stage.links.isEmpty)
    }

    /// An account that is gone has no link, for a visitor as for the coach themselves.
    @Test func aCoachWhoseAccountIsGoneHasNothingToPassOn() {
        let gone = Coach.fixture(deleted: true)
        #expect(makePage(CoachDestination(coach: gone)).share == .none)

        identity.currentUserID = "coach-1"
        let own = makePage(CoachDestination(coach: gone)).share
        #expect(own == .none && !own.isOffered, "the bar holds no share at all")
    }
}
