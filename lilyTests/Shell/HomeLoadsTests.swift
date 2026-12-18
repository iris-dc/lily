import Foundation
import Testing
@testable import lily

/// Home's reads, asked on every occasion Home has. An occasion that follows another while the first one's reads
/// are out takes none of them down: they answer, and what the second one made stale is read after. A read that
/// outlives its caller tells nobody of its failure, and the position holds no later occasion back.
@MainActor
struct HomeLoadsTests {
    private let realtime = RealtimeHarness()
    private let session = SessionHarness()
    private let bookings = SpyBookingsStore()
    private let location = FakeLocationService()
    private let lists: ShellLists
    private let loads: HomeLoads
    private let games = MockEventFixtures.make(now: .now, count: 2)

    init() {
        // Home's two lists over the harness' popup and log and a position of the test's own.
        let others = ShellLists.make(realtime: realtime)
        let homeEvents = makeEventListViewModel(scope: .joined,
                                                repository: realtime.events,
                                                identity: realtime.identity,
                                                locationService: location,
                                                errorCenter: realtime.errorCenter,
                                                logger: realtime.logger)
        let homeTournaments = TournamentListViewModel(scope: .mine,
                                                      repository: realtime.tournaments,
                                                      identity: realtime.identity,
                                                      locationService: location,
                                                      changes: realtime.tournamentChanges,
                                                      errorCenter: realtime.errorCenter,
                                                      logger: realtime.logger)
        let lists = ShellLists(homeEvents: homeEvents,
                               homeTournaments: homeTournaments,
                               exploreEvents: others.exploreEvents,
                               discover: others.discover,
                               exploreTournaments: others.exploreTournaments,
                               coaches: others.coaches)
        self.lists = lists
        loads = HomeLoads(session: session.controller, lists: lists, myGroups: realtime.store, bookings: bookings)
        session.auth.restoreResult = .success(TestFixtures.session)
        realtime.events.result = .success(games)
    }

    /// The reads of a signed-in caller, alongside, after the session check; a guest is asked for nothing.
    @Test func anOccasionReadsTheCallersListsAfterTheSessionCheck() async {
        session.auth.holdsRequests = true
        let loads = loads
        let occasion = Task { await loads.loadIfStale(for: 0) }
        await settle(until: { session.auth.restoreCount == 1 })
        #expect(realtime.events.requestedScopes.isEmpty && bookings.loadIfStaleCount == 0)

        session.auth.releaseRequests()
        await occasion.value

        #expect(lists.homeEvents.events == games && realtime.events.requestedScopes == [.joined])
        #expect(realtime.tournaments.requestedScopes == [.mine] && realtime.groups.requestedScopes == [.mine])
        #expect(bookings.loadIfStaleCount == 1)

        let guest = SessionHarness()
        let none = HomeLoads(session: guest.controller, lists: lists, myGroups: realtime.store, bookings: bookings)
        guest.controller.continueAsGuest()
        await none.loadIfStale(for: 0)
        #expect(realtime.events.requestedScopes == [.joined] && bookings.loadIfStaleCount == 1, "nothing for a guest")
    }

    /// A booking changes elsewhere while Home's reads are out, and the view's task starts over for it: the
    /// first task is cancelled and the second asks at once. The games that were being read still answer, by
    /// the one request made for them, and the bookings are read again for the change.
    @Test func anOccasionThatFollowsAnotherTakesDownNoReadThatIsOut() async {
        realtime.events.holdsRequests = true
        let loads = loads
        let first = Task { await loads.loadIfStale(for: 0) }
        // The four reads start alongside, in no order: the games' is out and the bookings were asked.
        await settle(until: { realtime.events.hold.isHolding && bookings.loadIfStaleCount == 1 })
        #expect(lists.homeEvents.isLoading)

        first.cancel()
        let second = Task { await loads.loadIfStale(for: 1) }
        await drain()
        #expect(realtime.events.requestedScopes == [.joined], "the second occasion waits for the reads that are out")

        realtime.events.releaseRequests()
        await first.value
        await second.value

        #expect(lists.homeEvents.events == games && !lists.homeEvents.isLoading && lists.homeEvents.hasLoaded)
        #expect(realtime.events.requestedScopes == [.joined], "read once: the answer is fresh for the second occasion")
        #expect(bookings.loadIfStaleCount == 2, "the store decides what the change made stale")
        #expect(realtime.errorCenter.current == nil)
    }

    /// The session ends under Home's reads, which are no longer cancelled with the screen, and they then fail.
    /// The failure is the departed caller's: no popup on the landing, no list marked failed for whoever comes
    /// next, who reads for themselves.
    @Test func aReadThatFailsAfterItsCallerSignedOutIsToldToNobody() async {
        realtime.events.holdsRequests = true
        realtime.tournaments.holdsRequests = true
        let loads = loads
        let first = Task { await loads.loadIfStale(for: 0) }
        await settle(until: { realtime.events.hold.isHolding && realtime.tournaments.hold.isHolding })

        realtime.identity.currentUserID = nil
        lists.sessionDidEnd()
        realtime.events.result = .failure(.network)
        realtime.tournaments.result = .failure(.network)
        realtime.events.releaseRequests()
        realtime.tournaments.releaseRequests()
        await first.value

        #expect(realtime.errorCenter.current == nil, "nothing is told on the landing")
        #expect(!lists.homeEvents.loadFailed && !lists.homeTournaments.loadFailed && lists.homeEvents.events.isEmpty)
        #expect(realtime.logger.count(in: .cache, at: .debug, mentioning: "failed for a caller who signed out") == 2)

        realtime.identity.currentUserID = "u-2"
        realtime.events.result = .success(games)
        realtime.tournaments.result = .success([])
        await loads.loadIfStale(for: 1)
        #expect(lists.homeEvents.events == games && realtime.events.requestedScopes == [.joined, .joined])
        #expect(realtime.errorCenter.current == nil)
    }

    /// The position may wait on a first fix for seconds. It is asked after the reads, outside their task: the
    /// occasion that follows reads at once.
    @Test func anOccasionDoesNotWaitForThePositionOfTheOneBefore() async {
        location.holdsRequests = true
        let loads = loads
        let first = Task { await loads.loadIfStale(for: 0) }
        await settle(until: { location.hold.isHolding })
        #expect(lists.homeEvents.events == games && bookings.loadIfStaleCount == 1, "the reads answered already")

        let second = Task { await loads.loadIfStale(for: 1) }
        await settle(until: { bookings.loadIfStaleCount == 2 })
        #expect(location.hold.isHolding, "while the first occasion's position is still awaited")

        location.releaseRequests()
        await first.value
        await second.value
    }

    /// The same occasion asked twice while its reads are out shares them.
    @Test func theSameOccasionAskedAgainSharesTheReads() async {
        realtime.events.holdsRequests = true
        let loads = loads
        let first = Task { await loads.loadIfStale(for: 0) }
        await settle(until: { realtime.events.hold.isHolding })
        let again = Task { await loads.loadIfStale(for: 0) }
        await drain()

        realtime.events.releaseRequests()
        await first.value
        await again.value

        #expect(realtime.events.requestedScopes == [.joined] && bookings.loadIfStaleCount == 1)
    }
}
