import Foundation
import Observation

/// Drives Find: the listed coaches around the user, as the backend ranks them, narrowed on the device by the search
/// field and the filter. Owned by `ShellLists` for the app's lifetime, so the tab keeps its content; it starts from
/// the last answer kept on the device and reloads on the lists' rules (`ContentFreshness`), when anything about
/// coaches changed (`coachChanges`), and when the filter names another sport, the one criterion the backend applies.
/// Every coach it holds also goes into the session's cache, which a coach's page opened elsewhere starts from.
/// The filter, the search and what the screen shows live in `CoachListViewModel+Filter.swift`.
@Observable
final class CoachListViewModel {
    /// What the device keeps between launches: the answer and the sport it was asked for.
    nonisolated private struct Snapshot: Codable {
        let sport: EventType?
        let coaches: [Coach]
    }

    private(set) var coaches: [Coach] = []
    /// Narrows `coaches` to `visibleCoaches`; changed through `updateFilter`, which keeps it for the next launch.
    private(set) var filter: CoachFilter
    /// What is typed in the search field: judged on the device, never sent.
    var query = ""
    private(set) var isLoading = false
    private(set) var userLocation: Coordinate?
    /// The sport `coaches` was asked for; another one in the filter makes the content stale.
    private(set) var contentSport: EventType?
    /// The list began as the last launch's answer, an empty one included: content, not a load to wait for.
    @ObservationIgnored private(set) var startedFromSnapshot = false
    /// The sport the last request carried, answered or not: a failed load is not repeated for it within the cooldown.
    @ObservationIgnored private var attemptedSport: EventType?
    /// Bumped by `clear()`: a load still out when the session ended must not end the next caller's load or reload.
    @ObservationIgnored private var loadGeneration = 0
    /// The run of loads in flight. The list owns it, not the view's task that asked: that task is keyed on the
    /// sport and cancelled by every change of it, and a load cancelled with it left the new sport unasked.
    @ObservationIgnored private var loadRun: Task<Void, Never>?
    private(set) var freshness = ContentFreshness.standard
    /// The starts the coaches' pages read lately, which a list answer's hints must not take back.
    @ObservationIgnored private var pageStarts = PageReadStarts()

    private let repository: any CoachRepository
    let identity: any IdentityProvider
    private let locationService: any LocationService
    let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    let logger: any Logging
    let now: () -> Date
    /// What the wait for the first fix sleeps on; injected so a test moves it by hand.
    private let sleep: Sleep
    /// The currency the price cap is set and judged in: the user's.
    let currencyCode: () -> String
    private let filterStore: any CoachFilterStore
    private let snapshots: any ListSnapshotStore
    private let cache: any CoachCache

    init(repository: any CoachRepository,
         identity: any IdentityProvider,
         locationService: any LocationService,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         currencyCode: @escaping () -> String,
         now: @escaping () -> Date = { .now },
         sleep: @escaping Sleep = systemSleep,
         filterStore: any CoachFilterStore = NoOpCoachFilterStore(),
         snapshots: any ListSnapshotStore = NoOpListSnapshotStore(),
         cache: any CoachCache = NoOpCoachCache()) {
        self.repository = repository
        self.identity = identity
        self.locationService = locationService
        self.changes = changes
        self.errorCenter = errorCenter
        self.logger = logger
        self.currencyCode = currencyCode
        self.now = now
        self.sleep = sleep
        self.filterStore = filterStore
        self.snapshots = snapshots
        self.cache = cache
        filter = (filterStore.load() ?? CoachFilter()).judged(in: currencyCode())
        // The snapshot is a hint for the first frame, not an answer: `freshness` still says "never loaded". One kept
        // for another sport than the filter names is not this list.
        let snapshot = snapshots.load(Snapshot.self, for: snapshotKey(for: identity.currentUserID))
        if let snapshot, snapshot.sport == filter.sport {
            coaches = snapshot.coaches
            contentSport = snapshot.sport
            startedFromSnapshot = true
            cache.store(snapshot.coaches)
        }
    }

    /// The one way the filter changes, so every change is kept for the next launch and logged. A cap set in another
    /// currency than the user's now goes with it: the slider could neither show nor move it.
    func updateFilter(_ change: (inout CoachFilter) -> Void) {
        var next = filter
        change(&next)
        filter = next.judged(in: currencyCode())
        filterStore.save(filter)
        logger.debug(.coaches, "Coach filter changed; active: \(filter.isActive), visible: \(visibleCoaches.count)")
    }

    /// Loads once per `AppConfig.Lists.staleAfter`, or sooner when something about coaches changed, the caller
    /// changed (the backend ranks around their home area and leaves out whom they blocked), the position is not the
    /// one the content was loaded for, or the filter names another sport. A failed load waits
    /// `AppConfig.Lists.retryAfterFailure` unless one of those happened.
    func loadIfStale() async {
        guard let reason = loadReason else {
            logger.debug(.cache, "Coaches need no reload")
            return
        }
        logger.debug(.cache, "Coaches are stale (\(reason)); reloading")
        await load()
    }

    /// Always asks the repository (pull-to-refresh); a call made while a run is in flight joins it. The run is the
    /// list's own task, so a caller cancelled meanwhile (the root's task, when another sport is picked) takes no
    /// request down with it.
    func load() async {
        if let loadRun {
            await loadRun.value
            return
        }
        let generation = loadGeneration
        let run = Task { [weak self] in
            guard let self else { return }
            await self.runLoads(generation)
        }
        loadRun = run
        await run.value
    }

    /// One request after another until the list is the one the filter names. What landed while a request was out
    /// (a sport picked, a sign-in, a position that arrived or moved) may be missing from its answer and earns the
    /// next request at once; a failed one earns another only when the filter has since named another sport than
    /// the one that failed.
    private func runLoads(_ generation: Int) async {
        isLoading = true
        var goesOn = true
        while goesOn {
            let succeeded = await performLoad(near: userLocation, sport: filter.sport)
            // Cleared meanwhile: the next caller's run owns the flag, and nothing of this one is reloaded.
            guard generation == loadGeneration else { return }
            goesOn = succeeded ? stalenessReason != nil : attemptedSport != filter.sport
            if goesOn { logger.debug(.cache, "Coaches changed while loading; reloading") }
        }
        isLoading = false
        loadRun = nil
    }

    /// The tab's load: the position first, for `AppConfig.Location.firstFixWait` at most, then the list, so the
    /// first answer is the one ranked around the user (see `EventListViewModel.loadIfStaleNearTheUser`).
    func loadIfStaleNearTheUser() async {
        await HeadStart.give(AppConfig.Location.firstFixWait, sleep: sleep, to: loadUserLocation, then: loadIfStale)
    }

    /// Asks for the position on every appearance (the cache answers within its TTL): the distances need it, and
    /// content loaded for another position, or none, is stale then; a load in flight notices it when it finishes.
    func loadUserLocation() async {
        if let fix = await locationService.currentLocation() { userLocation = fix }
        if freshness.positionReason(for: userLocation) != nil, !isLoading {
            await loadIfStale()
        }
    }

    /// Takes a coach as their page just read them (a rating that moved, another next free start), so the card is
    /// right on the way back without a round trip, and stays right through a list answer that comes within the
    /// minute (`PageReadStarts`); one who paused meanwhile leaves the list, as on the backend. A
    /// coach the list does not hold is not added: the backend's order cannot be guessed on the device.
    func replace(_ coach: Coach) {
        pageStarts.note(coach, at: now())
        guard let index = coaches.firstIndex(where: { $0.id == coach.id }), coaches[index] != coach else { return }
        var next = coaches
        if coach.listed {
            next[index] = coach
        } else {
            next.remove(at: index)
        }
        keep(next, for: identity.currentUserID)
        logger.debug(.cache, "Coach \(coach.id) replaced on Find")
    }

    /// The session ended: the next caller starts from nothing, and the first load is theirs (`ShellLists` calls
    /// it). No snapshot is written: the store sweeps its directory right after. A load still out is disowned. The
    /// filter stays, like Explore's: it is the device's, not the account's.
    func clear() {
        loadGeneration += 1
        loadRun?.cancel()
        loadRun = nil
        isLoading = false
        coaches = []
        query = ""
        contentSport = nil
        attemptedSport = nil
        startedFromSnapshot = false
        freshness.reset()
        pageStarts.reset()
    }

    /// Road distance from the user to where the coach works, formatted, no finer than the coach's spot is kept
    /// (`Coach.shownDistance`); `nil` while the position is unknown.
    func distanceText(for coach: Coach) -> String? {
        coach.shownDistance(from: userLocation)?.roadText()
    }

    /// Why the content must be reloaded, or `nil` while it can be reused: the lists' shared rules, then the sport.
    var stalenessReason: String? {
        let shared = freshness.stalenessReason(now: now(),
                                               version: changes.version,
                                               userID: identity.currentUserID,
                                               position: userLocation)
        return shared ?? (contentSport == filter.sport ? nil : "sport changed")
    }

    /// Why `loadIfStale` asks now, or `nil`: as `stalenessReason`, except that a failed load is left alone for its
    /// cooldown unless the filter has since named another sport than the one that failed.
    private var loadReason: String? {
        let decision = freshness.decision(now: now(),
                                          version: changes.version,
                                          userID: identity.currentUserID,
                                          position: userLocation)
        switch decision {
        case .stale(let reason): return reason
        case .waitAfterFailure: return attemptedSport == filter.sport ? nil : "sport changed"
        case .fresh: return contentSport == filter.sport ? nil : "sport changed"
        }
    }

    /// One request and its bookkeeping; answers whether it succeeded. Version, caller and sport are taken before
    /// the request: what changed mid-flight may be missing from the answer, and must reload. A signed-in caller's
    /// answer is theirs alone: one landing after they signed out is dropped, since the list outlives the session.
    private func performLoad(near position: Coordinate?, sport: EventType?) async -> Bool {
        let version = changes.version
        let userID = identity.currentUserID
        attemptedSport = sport
        do {
            let answered = try await repository.coaches(near: position, type: sport)
            guard userID == nil || identity.currentUserID == userID else {
                logger.debug(.cache, "Coaches answered for a caller who signed out; dropped")
                return false
            }
            // A card's next free start is a hint that may trail a booking just made; a page's is exact.
            let loaded = pageStarts.applied(to: answered, at: now())
            contentSport = sport
            keep(loaded, for: userID)
            cache.store(loaded)
            freshness.recordSuccess(at: now(), version: version, userID: userID, position: position)
            logger.info(.coaches, "Loaded \(loaded.count) coaches; with position: \(position != nil), sport: \(sport != nil)")
            return true
        } catch {
            guard !AppError.isCancellation(error) else {
                logger.debug(.coaches, "Loading coaches cancelled")
                return false
            }
            freshness.recordFailure(at: now(), version: version, userID: userID)
            logger.error(.coaches, "Loading coaches failed: \(error)")
            errorCenter.report(error)
            return false
        }
    }

    /// The list and its snapshot, under the caller the content belongs to (see `EventListViewModel.keep`).
    private func keep(_ next: [Coach], for userID: String?) {
        coaches = next
        snapshots.save(Snapshot(sport: contentSport, coaches: next), for: snapshotKey(for: userID))
    }

    private func snapshotKey(for userID: String?) -> ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Lists.coachesSnapshot, userID: userID)
    }
}
