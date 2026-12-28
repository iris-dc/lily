import Foundation
import Testing
@testable import lily

/// The fetch-ahead of the coaches the cards of My sessions open: who is asked for, how often, and what becomes of
/// the answers.
@MainActor
struct CoachPreloaderTests {
    /// The fixture session's start; the clock of My sessions stands a day before it.
    nonisolated private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private let repository = FakeCoachRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let changes = ChangeTracker()
    private let logger = SpyLogger()
    private let cache: InMemoryCoachCache
    private let preloader: CoachPreloader
    private let marta = Coach.fixture()
    private let jonas = Coach.fixture(id: "coach-2", displayName: "Jonas Weber")

    init() {
        cache = InMemoryCoachCache(logger: logger)
        preloader = CoachPreloader(repository: repository,
                                   cache: cache,
                                   identity: identity,
                                   changes: changes,
                                   logger: logger)
        repository.coaches = ["coach-1": marta, "coach-2": jonas]
    }

    private func booking(_ id: String, with coach: Coach, startsAt: Date = CoachPreloaderTests.start) -> Booking {
        .fixture(id: id, coach: coach, startsAt: startsAt)
    }

    /// Only a coach the cache lacks is asked for, and once, however many cards name them and however often the
    /// list is offered.
    @Test func eachCoachTheCacheLacksIsFetchedOnce() async {
        let bookings = [booking("b1", with: marta), booking("b2", with: jonas), booking("b3", with: marta)]
        cache.store(jonas)

        preloader.preload(coachesOf: bookings)
        preloader.preload(coachesOf: bookings)
        await settle(until: { cache.coach(id: "coach-1") != nil })
        await drain()

        #expect(repository.fetchedIDs == ["coach-1"], "one request: the coach the cache lacks, asked once")
        #expect(cache.coach(id: "coach-1") == marta)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "coach-1", "fetched ahead") == 1)

        preloader.preload(coachesOf: bookings)
        await drain()
        #expect(repository.fetchedIDs == ["coach-1"], "what the cache holds is not asked for")
    }

    /// A failure is logged as the fault it is and not tried again this session: the page reads the coach itself
    /// when it opens. The next session asks for itself.
    @Test func aCoachWhoCouldNotBeFetchedIsLoggedAndNotAskedForAgain() async {
        repository.coachError = .network
        preloader.preload(coachesOf: [booking("b1", with: marta)])
        await settle(until: { repository.fetchedIDs.count == 1 })
        await drain()

        #expect(cache.coach(id: "coach-1") == nil)
        #expect(logger.count(in: .coaches, at: .error, mentioning: "coach-1", "fetched ahead") == 1)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "fetched ahead") == 0)

        repository.coachError = nil
        preloader.preload(coachesOf: [booking("b1", with: marta)])
        await drain()
        #expect(repository.fetchedIDs == ["coach-1"], "a failure is not tried again this session")

        preloader.sessionDidEnd()
        preloader.preload(coachesOf: [booking("b1", with: marta)])
        await settle(until: { cache.coach(id: "coach-1") != nil })
        #expect(repository.fetchedIDs == ["coach-1", "coach-1"], "the next session's failures are its own")
    }

    /// A coach who is gone since the booking is a refusal the fetch-ahead expects, no fault, and is not asked for
    /// again either.
    @Test func aCoachWhoIsGoneIsLoggedAsARefusal() async {
        repository.coaches = [:]
        preloader.preload(coachesOf: [booking("b1", with: marta)])
        await settle(until: { repository.fetchedIDs.count == 1 })
        await drain()

        #expect(logger.count(in: .coaches, at: .warning, mentioning: "coach-1", "fetched ahead") == 1)
        #expect(logger.count(in: .coaches, at: .error, mentioning: "fetched ahead") == 0)

        preloader.preload(coachesOf: [booking("b1", with: marta)])
        await drain()
        #expect(repository.fetchedIDs == ["coach-1"])
    }

    /// The cache remembers a coach fetched ahead, the fetch-ahead does not: one the cache let go since (pushed
    /// out by newer ones) is asked for again.
    @Test func aCoachTheCacheLetGoIsFetchedAheadAgain() async {
        preloader.preload(coachesOf: [booking("b1", with: marta)])
        await settle(until: { cache.coach(id: "coach-1") != nil })
        cache.remove(id: "coach-1")

        preloader.preload(coachesOf: [booking("b1", with: marta)])
        await settle(until: { cache.coach(id: "coach-1") != nil })

        #expect(repository.fetchedIDs == ["coach-1", "coach-1"])
    }

    /// A guest has no bookings to open, and a coach whose account is gone has no page.
    @Test func aGuestAndADeletedCoachAskForNothing() async {
        preloader.preload(coachesOf: [booking("b1", with: .fixture(id: "coach-3")).withCoachGone()])
        identity.currentUserID = nil
        preloader.preload(coachesOf: [booking("b2", with: marta)])
        await drain()

        #expect(repository.fetchedIDs.isEmpty)
    }

    /// One list of bookings asks for a bounded few, the first cards' coaches first; the rest follow with a list
    /// offered once those answered, none twice. What is out together: `CoachPreloaderInFlightTests`.
    @Test func oneListAsksForABoundedFew() async {
        let limit = AppConfig.Coaches.pagePreloadLimit
        let coaches = (1...limit + 2).map { Coach.fixture(id: "c-\($0)") }
        repository.coaches = Dictionary(uniqueKeysWithValues: coaches.map { ($0.id, $0) })
        let bookings = coaches.map { booking("b-\($0.id)", with: $0) }

        preloader.preload(coachesOf: bookings)
        await settle(until: { repository.fetchedIDs.count == limit })
        await drain()
        #expect(Set(repository.fetchedIDs) == Set(coaches.prefix(limit).map(\.id)))

        preloader.preload(coachesOf: bookings)
        await settle(until: { repository.fetchedIDs.count == limit + 2 })
        await drain()
        #expect(repository.fetchedIDs.count == limit + 2 && Set(repository.fetchedIDs).count == limit + 2)
    }

    /// A page opened while the fetch was out read the coach itself, later than the fetch was asked: its copy stays.
    @Test func anAnswerThatAPageReadOvertookIsDropped() async {
        let newer = Coach.fixture(sessionCount: 9)
        preloader.preload(coachesOf: [booking("b1", with: marta)])
        cache.store(newer)
        await settle(until: { repository.fetchedIDs.count == 1 })
        await drain()

        #expect(cache.coach(id: "coach-1") == newer)
    }

    /// What is out when the session ends is nobody's answer, and the next caller's coaches are asked for anew.
    @Test func theSessionsEndDropsWhatIsOutAndTheNextCallerAsksAnew() async {
        preloader.preload(coachesOf: [booking("b1", with: marta)])
        preloader.sessionDidEnd()
        cache.sessionDidEnd()
        await drain()
        #expect(cache.coach(id: "coach-1") == nil, "an answer for the caller who left is not kept")

        preloader.preload(coachesOf: [booking("b1", with: marta)])
        await settle(until: { cache.coach(id: "coach-1") != nil })
        #expect(repository.fetchedIDs == ["coach-1", "coach-1"])
    }

    /// An answer that lands for another caller than the one who asked is dropped.
    @Test func anAnswerForAnotherCallerIsDropped() async {
        preloader.preload(coachesOf: [booking("b1", with: marta)])
        identity.currentUserID = "u-other"
        await settle(until: { repository.fetchedIDs.count == 1 })
        await drain()

        #expect(cache.coach(id: "coach-1") == nil)
    }

    /// My sessions offers the coaches of the cards it draws, as the cards stand: what waits and what is
    /// confirmed at first, and what is over once its folded section is opened, which offers them itself.
    @Test func mySessionsOffersTheCoachesOfTheCardsItDraws() async {
        let harness = CoachHarness()
        let spy = SpyPreloader()
        let finished = booking("finished", with: marta, startsAt: Self.start - 3 * .day).approving(at: Self.start - 4 * .day)
        let confirmed = booking("confirmed", with: marta, startsAt: Self.start + .hour).approving(at: Self.start - 2 * .day)
        harness.bookings.stored = ["finished": finished, "confirmed": confirmed, "waiting": booking("waiting", with: jonas)]
        let sessions = MySessionsViewModel(store: harness.myBookings,
                                           writer: harness.writer,
                                           words: harness.words,
                                           logger: harness.logger,
                                           preloader: spy,
                                           now: { Self.start - .day })
        await sessions.reload()

        sessions.preloadCoaches()
        #expect(spy.offered == [["waiting", "confirmed"]], "a folded section draws no card")

        sessions.toggle(.past)
        #expect(spy.offered == [["waiting", "confirmed"], ["waiting", "confirmed", "finished"]])
    }

    /// Through the real fetch-ahead: each coach of the cards is asked for once, however often the pane shows.
    @Test func mySessionsFetchesEachCoachOfItsCardsOnce() async {
        let harness = CoachHarness()
        harness.bookings.stored = ["b1": booking("b1", with: marta),
                                   "b2": booking("b2", with: jonas, startsAt: Self.start + .hour),
                                   "b3": booking("b3", with: marta, startsAt: Self.start + 2 * .hour)]
        let sessions = MySessionsViewModel(store: harness.myBookings,
                                           writer: harness.writer,
                                           words: harness.words,
                                           logger: harness.logger,
                                           preloader: preloader,
                                           now: { Self.start - .day })
        await sessions.reload()

        sessions.preloadCoaches()
        sessions.preloadCoaches()
        await settle(until: { cache.coach(id: "coach-1") != nil && cache.coach(id: "coach-2") != nil })
        await drain()

        #expect(repository.fetchedIDs.sorted() == ["coach-1", "coach-2"])
    }

    @MainActor
    private final class SpyPreloader: CoachPreloading {
        private(set) var offered: [[String]] = []

        func preload(coachesOf bookings: [Booking]) {
            offered.append(bookings.map(\.id))
        }
    }
}
