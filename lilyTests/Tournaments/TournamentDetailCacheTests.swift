import Foundation
import Testing
@testable import lily

/// The first-frame hint of a tournament's detail: what the cache keeps, what the detail does with it, and what the
/// preloader fetches ahead.
@MainActor
struct TournamentDetailCacheTests {
    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Tempelhof Sevens")

    private func teamDetail(id: String = "t",
                            members: Int = 2,
                            updatedAt: Date? = nil,
                            myEntryId: String? = "e-mine") -> TournamentDetail {
        let roster = (0..<members).map { EntryMember(userId: $0 == 0 ? TestFixtures.user.id : "m\($0)", displayName: "P\($0)") }
        let mine = TournamentEntry.fixture(id: "e-mine", captainUserId: TestFixtures.user.id, members: roster)
        var tournament = Tournament.fixture(id: id, teamSize: 7, myEntryId: myEntryId)
        if let updatedAt { tournament = tournament.updatingEntries(count: 1, myEntryId: myEntryId, at: updatedAt) }
        return .fixture(tournament: tournament, entries: [mine])
    }

    @Test func theCacheKeepsTheNewestWithinItsLimitAndSweepsWithTheSession() {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger, limit: 2)
        cache.store(teamDetail(id: "a"))
        cache.store(teamDetail(id: "b"))
        cache.store(teamDetail(id: "a", members: 3))
        cache.store(teamDetail(id: "c"))

        #expect(cache.detail(id: "b") == nil, "the least recently stored goes first")
        #expect(cache.detail(id: "a")?.entries.first?.memberCount == 3 && cache.detail(id: "c") != nil)

        cache.remove(id: "c")
        #expect(cache.detail(id: "c") == nil)
        cache.sessionDidEnd()
        #expect(cache.detail(id: "a") == nil, "one account's rosters never open for the next")
    }

    /// A detail the cache holds is the first frame: the caller's team is on screen before the fetch answers, and the
    /// load still runs and replaces it.
    @Test func aCachedDetailIsTheFirstFrameAndTheLoadStillRuns() async {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        cache.store(teamDetail(members: 2))
        harness.repository.details["t"] = teamDetail(members: 3)
        let viewModel = harness.makeDetailViewModel(for: destination, cache: cache)

        #expect(viewModel.detail != nil && !viewModel.isPreviewing, "no preview, nothing arrives late")
        #expect(viewModel.myTeam?.memberCount == 2)

        await viewModel.loadIfNeeded()
        #expect(harness.repository.fetchedIDs == ["t"], "the hint is never the truth")
        #expect(viewModel.myTeam?.memberCount == 3 && cache.detail(id: "t")?.entries.first?.memberCount == 3)
    }

    /// The opener's copy wins over an older cached detail; a gone tournament leaves the cache; a guest's read is not kept.
    @Test func theCacheLosesToANewerPreviewAndDropsWhatIsGone() async {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        let old = Date(timeIntervalSince1970: 1_700_000_500)
        cache.store(teamDetail(updatedAt: old))
        let newer = teamDetail(updatedAt: old.addingTimeInterval(60)).tournament
        let fromList = harness.makeDetailViewModel(for: newer.destination, cache: cache)
        #expect(fromList.isPreviewing, "the list knows better than an older detail")

        harness.repository.details["t"] = teamDetail()
        await fromList.load()
        harness.repository.details["t"] = nil
        await fromList.load()
        #expect(fromList.isGone && cache.detail(id: "t") == nil)

        harness.identity.currentUserID = nil
        harness.repository.details["t"] = teamDetail(myEntryId: nil)
        let guest = harness.makeDetailViewModel(for: destination, cache: cache)
        await guest.load()
        #expect(cache.detail(id: "t") == nil, "a guest's rosterless read is nobody's first frame")
    }

    /// Only the caller's own team tournaments are fetched ahead, once each, and only what the cache lacks or holds older.
    @Test func thePreloaderFetchesTheCallersTeamTournamentsOnce() async {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        let preloader = TournamentDetailPreloader(repository: harness.repository,
                                                  cache: cache,
                                                  identity: harness.identity,
                                                  logger: harness.logger)
        harness.repository.details["t"] = teamDetail()
        let mine = teamDetail().tournament
        let solo = Tournament.fixture(id: "solo", myEntryId: "e")
        let notEntered = Tournament.fixture(id: "other", teamSize: 5)

        preloader.preload([mine, solo, notEntered])
        preloader.preload([mine])
        await settle(until: { cache.detail(id: "t") != nil })
        await drain()

        #expect(harness.repository.fetchedIDs == ["t"], "one request: a team the caller is in, asked once")

        preloader.preload([mine])
        await drain()
        #expect(harness.repository.fetchedIDs == ["t"], "the cached copy is as new as the list's")

        let changed = mine.updatingEntries(count: 2, myEntryId: "e-mine", at: Date(timeIntervalSince1970: 1_900_000_000))
        preloader.preload([changed])
        await settle(until: { harness.repository.fetchedIDs.count == 2 })
        #expect(harness.repository.fetchedIDs == ["t", "t"], "a newer list copy asks again")
    }

    /// A cached first frame is not a loaded detail: its first load's 404 is a stale opener's, shown as the empty state,
    /// and neither dismisses the screen nor tells the lists; after a fresh answer the same 404 is a deletion.
    @Test func aCachedFirstFramesNotFoundIsTheEmptyStateNotADeletion() async {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        cache.store(teamDetail())
        let stale = harness.makeDetailViewModel(for: destination, cache: cache)
        #expect(stale.detail != nil)

        await stale.load()

        #expect(stale.state == .notFound && !stale.isGone && harness.changes.version == 0)
        #expect(cache.detail(id: "t") == nil, "what is gone leaves the cache")

        cache.store(teamDetail())
        harness.repository.details["t"] = teamDetail()
        let seen = harness.makeDetailViewModel(for: destination, cache: cache)
        await seen.load()
        harness.repository.details["t"] = nil
        await seen.load()
        #expect(seen.isGone, "deleted after the backend answered this screen")
    }

    /// A finished tournament is never fetched ahead, and an answer older than what the cache took meanwhile is dropped.
    @Test func thePreloaderSkipsFinishedTournamentsAndNeverOverwritesANewerDetail() async {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        let preloader = TournamentDetailPreloader(repository: harness.repository,
                                                  cache: cache,
                                                  identity: harness.identity,
                                                  logger: harness.logger)
        let finished = Tournament.fixture(id: "done", status: .completed, teamSize: 5, myEntryId: "e")
        preloader.preload([finished])
        await drain()
        #expect(harness.repository.fetchedIDs.isEmpty, "only open tournaments are fetched ahead")

        let old = Date(timeIntervalSince1970: 1_700_000_500)
        harness.repository.details["t"] = teamDetail(members: 2, updatedAt: old)
        harness.repository.holdsRequests = true
        preloader.preload([teamDetail(updatedAt: old).tournament])
        await settle(until: { harness.repository.fetchedIDs == ["t"] })
        cache.store(teamDetail(members: 3, updatedAt: old.addingTimeInterval(60)))
        harness.repository.releaseRequests()
        await drain()

        #expect(cache.detail(id: "t")?.entries.first?.memberCount == 3, "the detail screen's newer answer stays")
    }

    /// A guest fetches nothing ahead, and a list answer hands its tournaments to the preloader.
    @Test func aListAnswerOffersItsTournamentsAndAGuestFetchesNothing() async {
        let spy = SpyPreloader()
        harness.repository.result = .success([teamDetail().tournament])
        let list = harness.makeListViewModel(scope: .mine, preloader: spy)
        await list.load()
        #expect(spy.offered.map { $0.map(\.id) } == [["t"]])

        harness.identity.currentUserID = nil
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        let preloader = TournamentDetailPreloader(repository: harness.repository,
                                                  cache: cache,
                                                  identity: harness.identity,
                                                  logger: harness.logger)
        preloader.preload([teamDetail().tournament])
        await drain()
        #expect(harness.repository.fetchedIDs.isEmpty)
    }

    @MainActor
    private final class SpyPreloader: TournamentDetailPreloading {
        private(set) var offered: [[Tournament]] = []

        func preload(_ tournaments: [Tournament]) {
            offered.append(tournaments)
        }
    }
}
