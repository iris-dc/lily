import Foundation
import Observation
import Testing
@testable import lily

/// The first frame of a coach's page: what the session's cache keeps, who fills it, and what the page draws from
/// it, while it is open too, and from what its opener knew.
@MainActor
struct CoachCacheTests {
    private let repository = FakeCoachRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let changes = ChangeTracker()
    private let logger = SpyLogger()
    private let errorCenter: ErrorCenter
    private let cache: InMemoryCoachCache
    private let cached = Coach.fixture(sessionCount: 3)
    private let fresh = Coach.fixture(sessionCount: 12)

    init() {
        errorCenter = ErrorCenter(logger: logger)
        cache = InMemoryCoachCache(logger: logger)
        repository.coaches = ["coach-1": fresh]
    }

    private func makePage(_ destination: CoachDestination) -> CoachPageViewModel {
        CoachPageViewModel(destination: destination,
                           repository: repository,
                           bookings: SpyBookingsStore(),
                           identity: identity,
                           conversations: FakeConversationStarter(),
                           changes: changes,
                           errorCenter: errorCenter,
                           recorder: SpyInteractionRecorder(),
                           logger: logger,
                           cache: cache,
                           geocoder: MockGeocodingService())
    }

    private func makeList(_ harness: CoachListHarness, cache: any CoachCache) -> CoachListViewModel {
        CoachListViewModel(repository: harness.repository,
                           identity: harness.identity,
                           locationService: harness.location,
                           changes: harness.changes,
                           errorCenter: harness.errorCenter,
                           logger: harness.logger,
                           currencyCode: { "EUR" },
                           now: { CoachListHarness.now },
                           filterStore: harness.filterStore,
                           snapshots: harness.snapshots,
                           cache: cache)
    }

    @Test func theCacheKeepsTheNewestWithinItsLimitAndSweepsWithTheSession() {
        let small = InMemoryCoachCache(logger: logger, limit: 2)
        small.store(Coach.fixture(id: "a"))
        small.store(Coach.fixture(id: "b"))
        small.store(Coach.fixture(id: "a", sessionCount: 7))
        small.store([Coach.fixture(id: "c")])

        #expect(small.coach(id: "b") == nil, "the least recently stored goes first")
        #expect(small.coach(id: "a")?.sessionCount == 7 && small.coach(id: "c") != nil)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "Coach b", "left the coach cache") == 1)

        small.remove(id: "c")
        #expect(small.coach(id: "c") == nil)
        small.sessionDidEnd()
        #expect(small.coach(id: "a") == nil, "the next caller's pages start from their own reads")
        #expect(logger.count(in: .cache, at: .debug, mentioning: "cleared with the session") == 1)
    }

    /// A page whose opener holds no copy opens on the coach the cache holds; the read still runs and replaces it.
    @Test func aCachedCoachIsTheFirstFrameAndTheReadStillRuns() async {
        cache.store(cached)
        let page = makePage(CoachDestination(booking: .fixture()))

        #expect(page.coach == cached && page.intro == nil && page.state == .content)
        #expect(page.title == "Marta Kowalska" && page.booking == .open, "the bar is whole from the first frame too")

        await page.load()
        #expect(repository.fetchedIDs == ["coach-1"], "the hint is never the truth")
        #expect(page.coach == fresh && cache.coach(id: "coach-1") == fresh)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "coach-1", "opens on the cached coach") == 1)
    }

    /// The list that opened the page knows its coach better than an older read does.
    @Test func theOpenersCopyWinsOverTheCache() async {
        cache.store(cached)
        let listed = Coach.fixture(sessionCount: 5)
        let page = makePage(CoachDestination(coach: listed))
        #expect(page.coach == listed)

        await page.load()
        #expect(logger.count(in: .cache, mentioning: "coach-1", "opens") == 0, "a copy handed over is no cache matter")
    }

    /// With nothing cached the header is drawn from what the booking knew, and nothing is offered before the coach
    /// is read.
    @Test func aPageWithNothingCachedDrawsWhatItsOpenerKnew() async {
        let booking = Booking.fixture(coach: .fixture(types: [.tennis, .padel]))
        let page = makePage(CoachDestination(booking: booking))

        #expect(page.coach == nil && page.state == .loading && page.title == "Marta Kowalska")
        #expect(page.intro == CoachIntro(displayName: "Marta Kowalska", deleted: nil, types: [.tennis, .padel]))
        #expect(page.chat == .none && page.booking == .none)

        await page.load()
        #expect(page.coach == fresh && page.intro == nil && page.state == .content)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "coach-1", "no cached coach", "header known: true") == 1)
    }

    /// A read that fails with no coach keeps the header and offers the retry under it.
    @Test func aFailedReadKeepsTheOpenersHeader() async {
        repository.error = .network
        let page = makePage(CoachDestination(booking: .fixture()))

        await page.load()
        #expect(page.coach == nil && page.intro != nil && page.state == .failed && page.loadFailed)

        repository.error = nil
        await page.load()
        #expect(page.coach == fresh && page.state == .content && !page.loadFailed)
    }

    /// The fetch-ahead may answer between the tap and the page's first read: the page takes it, so a read that
    /// then fails has something to keep.
    @Test func aCoachCachedAfterThePageWasMadeIsShownWhenItLoads() async {
        let page = makePage(CoachDestination(id: "coach-1"))
        #expect(page.coach == nil && page.intro == nil && page.title.isEmpty)
        cache.store(cached)
        repository.error = .network

        await page.load()

        #expect(page.coach == cached && !page.loadFailed && page.state == .content)
    }

    /// A page whose read failed keeps the cached coach it draws as its own: the cache letting them go (pushed out
    /// by newer ones, swept with the session) takes nothing off the screen.
    @Test func aCachedCoachOnScreenAfterAFailedReadOutlivesTheCache() async {
        cache.store(cached)
        repository.error = .network
        let page = makePage(CoachDestination(booking: .fixture()))
        await page.load()
        #expect(page.coach == cached && !page.loadFailed)

        cache.sessionDidEnd()

        #expect(cache.coach(id: "coach-1") == nil)
        #expect(page.coach == cached && page.state == .content && !page.loadFailed)
    }

    /// The fetch-ahead may also answer while the page is open and its own read is still out: whoever draws the
    /// page is told, and the coach shows with the bar before that read lands, which still decides.
    @Test func aCoachStoredWhileThePageReadsShowsBeforeItsOwnAnswer() async {
        repository.coachHold.isEnabled = true
        let page = makePage(CoachDestination(booking: .fixture()))
        let load = Task { await page.load() }
        await settle(until: { repository.coachHold.isHolding })
        #expect(page.coach == nil && page.state == .loading)

        await confirmation { told in
            withObservationTracking {
                _ = page.coach
            } onChange: {
                told()
            }
            cache.store(cached)
        }
        #expect(page.coach == cached && page.intro == nil && page.state == .content && page.booking == .open)

        repository.coachHold.release()
        await load.value
        #expect(page.coach == fresh && repository.fetchedIDs == ["coach-1"], "one read, the page's own")
    }

    /// A read that failed with nothing to show offers the retry only until a coach is stored.
    @Test func aCoachStoredAfterAFailedReadTakesTheRetrysPlace() async {
        repository.error = .network
        let page = makePage(CoachDestination(booking: .fixture()))
        await page.load()
        #expect(page.loadFailed && page.state == .failed)

        cache.store(cached)

        #expect(page.coach == cached && !page.loadFailed && page.state == .content)
    }

    /// The page closes on what it was drawing, and the cache hands the coach to no later page.
    @Test func aCoachWhoIsGoneLeavesTheCache() async {
        cache.store(cached)
        repository.coaches = [:]
        let page = makePage(CoachDestination(id: "coach-1"))

        await page.load()

        #expect(page.isGone && cache.coach(id: "coach-1") == nil)
        #expect(page.coach == cached && makePage(CoachDestination(id: "coach-1")).coach == nil)
    }

    /// A tombstoned coach is named as every surface names one.
    @Test func aBookingOfADeletedCoachIntroducesTheTombstone() {
        let booking = Booking.fixture(coach: .fixture(displayName: "Player")).withCoachGone()
        let destination = CoachDestination(booking: booking)

        #expect(destination.id == "coach-1" && destination.preview == nil)
        #expect(destination.intro?.shownName == AppBranding.DeletedUser.name)
    }

    /// Find's answers fill the cache, and so does the answer the last launch left, before any request.
    @Test func findsListFillsTheCacheFromItsAnswersAndItsSnapshot() async {
        let harness = CoachListHarness()
        let jonas = Coach.fixture(id: "coach-2", displayName: "Jonas Weber")
        harness.repository.listed = [cached, jonas]

        await makeList(harness, cache: cache).load()
        #expect(cache.coach(id: "coach-1") == cached && cache.coach(id: "coach-2") == jonas)

        let next = InMemoryCoachCache(logger: logger)
        _ = makeList(harness, cache: next)
        #expect(next.coach(id: "coach-2") == jonas && harness.repository.listRequests.count == 1)
    }

    /// The list outlives the session: an answer that lands for a caller who signed out is not kept for the next.
    @Test func aListAnswerForACallerWhoLeftIsNotCached() async {
        let harness = CoachListHarness()
        harness.repository.listed = [cached]
        harness.repository.holdsRequests = true
        let list = makeList(harness, cache: cache)
        let load = Task { await list.load() }
        await settle(until: { harness.repository.isHolding })

        harness.identity.currentUserID = nil
        harness.repository.releaseRequests()
        await load.value

        #expect(list.coaches.isEmpty && cache.coach(id: "coach-1") == nil)
    }
}
