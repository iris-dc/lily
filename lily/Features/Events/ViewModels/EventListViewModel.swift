import Foundation
import Observation

/// Drives every list and map of events (explore, my events). Scope decides which slice is loaded. The filter, the
/// presentation switch and the statistics they produce live in `EventListViewModel+Filter.swift`.
@Observable
final class EventListViewModel {
    /// Starts from the snapshot the list left; every answer and local change goes through `keep(_:for:)`, which writes
    /// the next snapshot under the caller the content belongs to.
    private(set) var events: [SportEvent] = []
    /// Narrows `events` to `visibleEvents` on device; the map and the list read the same slice.
    private(set) var filter: EventFilter
    private(set) var isLoading = false
    private(set) var userLocation: Coordinate?
    /// The filter as it was when the panel opened, `nil` while it is closed. Written by the filter extension.
    @ObservationIgnored var filterWhenPanelOpened: EventFilter?
    /// The list began as the last launch's answer, an empty one included: content, so the first frame says "nothing yet"
    /// rather than waiting on an empty screen, and the reload behind it changes nothing on screen until it answers
    /// differently (a wait giving way to the same words read as a glitch on the phone).
    @ObservationIgnored var startedFromSnapshot = false
    /// Bumped by `clear()`: a load still out when the session ended must not end the next caller's load or reload.
    @ObservationIgnored private var loadGeneration = 0

    /// Shared with the filter and freshness extensions in the sibling files, hence not `private`.
    let recorder: any InteractionRecorder
    let now: () -> Date
    private let logger: any Logging
    /// What the wait for the first fix sleeps on; injected so a test moves it by hand.
    private let sleep: Sleep
    let scope: EventScope
    private let repository: any EventRepository
    let identity: any IdentityProvider
    private let locationService: any LocationService
    let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    /// Where every filter change is kept for the next launch; a no-op for the lists that start from `.everything`.
    private let filterStore: any EventFilterStore
    /// Where the list's last answer is kept for the first frame of the next launch; a no-op for a list that is no tab's.
    private let snapshots: any ListSnapshotStore
    /// TTL, the change counter, caller and (on Explore) position the content reflects, and the cooldown after a failed
    /// load.
    var freshness = ContentFreshness.standard

    init(scope: EventScope,
         repository: any EventRepository,
         identity: any IdentityProvider,
         locationService: any LocationService,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         recorder: any InteractionRecorder,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         sleep: @escaping Sleep = systemSleep,
         initialFilter: EventFilter = EventFilter(),
         filterStore: any EventFilterStore = NoOpEventFilterStore(),
         snapshots: any ListSnapshotStore = NoOpListSnapshotStore()) {
        self.filter = initialFilter
        self.sleep = sleep
        self.scope = scope
        self.repository = repository
        self.identity = identity
        self.locationService = locationService
        self.changes = changes
        self.errorCenter = errorCenter
        self.filterStore = filterStore
        self.snapshots = snapshots
        self.recorder = recorder
        self.logger = logger
        self.now = now
        // The snapshot is a hint for the first frame, not an answer: `freshness` still says "never loaded".
        let key = ListSnapshotKey(list: scope.snapshotList, userID: identity.currentUserID)
        let snapshot = snapshots.load([SportEvent].self, for: key)
        events = snapshot ?? []
        startedFromSnapshot = snapshot != nil
    }

    /// The list and its snapshot, under the caller the content belongs to: an answer under the caller it was requested
    /// for (a guest's landing after a sign-in is the guest's, not the new user's, who is reloaded by caller), a local
    /// change under the caller who made it. `isJoined` and Home's own games are one caller's.
    private func keep(_ next: [SportEvent], for userID: String?) {
        events = next
        snapshots.save(next, for: ListSnapshotKey(list: scope.snapshotList, userID: userID))
    }

    /// Distance is judged from the user's position; while that is unknown the distance criterion is skipped.
    var visibleEvents: [SportEvent] {
        events.filter { filter.matches($0, from: userLocation) }
    }

    /// The one way views change the filter, so every change is logged, kept for the next launch and the filter stays
    /// `private(set)`.
    func updateFilter(_ change: (inout EventFilter) -> Void) {
        change(&filter)
        filterStore.save(filter)
        logger.debug(.events, "Filter changed; active: \(filter.isActive), visible: \(visibleEvents.count) of \(events.count)")
    }

    /// Loads once per `AppConfig.Lists.staleAfter`, or sooner when another screen changed an event meanwhile,
    /// the caller changed (sign-in or sign-out; `isJoined` is per caller) or the position is not the one Explore
    /// content was loaded for (it became known after a load without one, or the user moved; the backend orders by
    /// distance), so a tab that reappears reuses what it already has.
    /// A failed load is retried only after `AppConfig.Lists.retryAfterFailure`, so switching tabs while the backend
    /// is down does not hammer it, unless an event changed elsewhere or the caller changed meanwhile, which proves
    /// the backend is up and the answer different; `load()` (pull-to-refresh) never waits.
    func loadIfStale() async {
        let decision = freshness.decision(now: now(),
                                          version: changes.version,
                                          userID: identity.currentUserID,
                                          position: requestPosition)
        switch decision {
        case .waitAfterFailure:
            logger.debug(.cache, "Events for scope \(scope) failed to load recently; not retrying yet")
        case .fresh:
            logger.debug(.cache, "Events for scope \(scope) are fresh; skipping reload")
        case .stale(let reason):
            logger.debug(.cache, "Events for scope \(scope) are stale (\(reason)); reloading")
            await load()
        }
    }

    /// Always asks the repository (pull-to-refresh); a call made while one is in flight is dropped. Whatever landed
    /// while the request was out (a join or create through `replace`/`add`, a sign-in, on Explore a position that
    /// arrived or moved) may be missing from the answer, so it earns one reload right away. Bounded: only such a
    /// landing leaves a fresh answer stale, and a failed or cancelled load earns nothing.
    func load() async {
        guard !isLoading else { return }
        isLoading = true
        let generation = loadGeneration
        let succeeded = await performLoad(near: requestPosition)
        // Cleared meanwhile: the next caller's load owns the flag, and nothing of this one is reloaded.
        guard generation == loadGeneration else { return }
        isLoading = false
        if succeeded, let reason = stalenessReason {
            logger.debug(.cache, "Events for scope \(scope): \(reason) while loading; reloading")
            await load()
        }
    }

    /// Takes the event the detail screen just changed, so the list is right on the way back without a round trip:
    /// Explore updates the row in place (its relevance order cannot be guessed on device, so it never takes a game it
    /// does not hold); a list in start order re-inserts the row by start, drops a game it no longer lists and inserts
    /// one it lists but did not hold yet (a join made from a group's segment on the Home stack reaches Home's games at
    /// once). Every other list reloads on its next appearance; this one already shows the change.
    func replace(_ event: SportEvent) {
        var next = events
        if let index = next.firstIndex(where: { $0.id == event.id }) {
            if scope == .upcoming {
                next[index] = event
            } else {
                next.remove(at: index)
                if listsByStart(event) { Self.insertByStart(event, into: &next) }
            }
        } else if listsByStart(event) {
            Self.insertByStart(event, into: &next)
        }
        keep(next, for: identity.currentUserID)
        recordOwnChange("Event \(event.id) replaced in scope \(scope)")
    }

    /// Takes an event just created from this screen so it shows without a round trip: first on Explore, whose order
    /// is the backend's relevance for the caller and where their own new game belongs on top, unless its group is
    /// private (the backend never lists one there, so neither does this list); by start time on a joined-only list,
    /// which stays chronological and takes it only when the caller participates (the host always does), and on a
    /// group's list, which takes only that group's games. Recorded like `replace`, so every other list reloads on its
    /// next appearance; repeated for one id, a no-op.
    func add(_ event: SportEvent) {
        guard !events.contains(where: { $0.id == event.id }) else {
            logger.debug(.cache, "Event \(event.id) already in scope \(scope); add ignored")
            return
        }
        var next = events
        switch scope {
        case .upcoming where event.isListed:
            next.insert(event, at: 0)
        case .upcoming:
            break
        case .joined, .group:
            if listsByStart(event) { Self.insertByStart(event, into: &next) }
        case .past:
            // A game just created or joined is never history.
            break
        }
        keep(next, for: identity.currentUserID)
        recordOwnChange("Event \(event.id) added to scope \(scope)")
    }

    /// The session ended: the next caller starts from nothing, and the first load is theirs (`ShellLists` calls it). No
    /// snapshot is written: the store sweeps its directory right after. A load still out is disowned, so its answer
    /// neither shows nor ends the next caller's load.
    func clear() {
        loadGeneration += 1
        isLoading = false
        events = []
        startedFromSnapshot = false
        freshness.reset()
    }

    /// Whether a list in start order lists `event`, held or not: Home the caller's own games, a group's Events that
    /// group's games (one the caller left stays). Explore's relevance order cannot be guessed on device, so it never
    /// takes a game it does not hold.
    private func listsByStart(_ event: SportEvent) -> Bool {
        switch scope {
        case .upcoming: false
        case .joined: event.participates
        // The history is fetched when its screen opens, never grown on device.
        case .past: false
        case .group(let id): event.group?.id == id
        }
    }

    /// Into a local copy where a change has more than one step, so the list (and its snapshot) is written once.
    private static func insertByStart(_ event: SportEvent, into events: inout [SportEvent]) {
        events.insert(event, at: events.firstIndex { $0.startsAt > event.startsAt } ?? events.endIndex)
    }

    /// This list already shows the change it applied; every other list reloads on its next appearance.
    private func recordOwnChange(_ what: String) {
        changes.recordChange()
        freshness.acknowledge(version: changes.version)
        logger.debug(.cache, "\(what); sibling lists invalidated")
    }

    /// Explore's load as the tab and the launch make it: the position first, for `AppConfig.Location.firstFixWait` at
    /// most, then the load, so the first answer is the one for the user's position and no answer for none shows in
    /// between (one for the Berlin fixtures, filtered to "nothing matches" for a user elsewhere, then the real one). A
    /// fix that takes longer lands through `loadUserLocation`, which reloads once for it as ever.
    func loadIfStaleNearTheUser() async {
        await HeadStart.give(AppConfig.Location.firstFixWait, sleep: sleep, to: loadUserLocation, then: loadIfStale)
    }

    /// Asks for the position on every appearance: the cache in front of CoreLocation answers within its TTL, so a tab
    /// that reappears within minutes costs nothing and one that reappears later follows the user. Location is optional
    /// context: without a fix the UI simply omits distances, and a miss after a fix keeps the last known position rather
    /// than blanking them. Explore content loaded for another position (or none) is stale then (see `loadIfStale`); a
    /// load in flight notices the position itself when it finishes.
    func loadUserLocation() async {
        let before = userLocation
        if let fix = await locationService.currentLocation() {
            userLocation = fix
        }
        if userLocation != before {
            logger.info(.location, before == nil ? "User location available" : "User location changed")
        } else {
            logger.debug(.location, userLocation == nil ? "No user location" : "User location unchanged")
        }
        if positionReason != nil, !isLoading {
            await loadIfStale()
        }
    }

    /// For the return to the foreground, the one moment permission may have changed (Settings): a remembered "no fix"
    /// is dropped first, so the request really asks CoreLocation instead of hitting the cache.
    func refreshUserLocation() async {
        locationService.forgetMissingFix()
        await loadUserLocation()
    }

    /// One request and its bookkeeping; answers whether it succeeded. Version and caller are taken before the request:
    /// a change or a sign-in landing mid-flight may be missing from the answer, and must reload. A signed-in caller's
    /// answer is theirs alone: one landing after they signed out is dropped, since the list outlives the session and
    /// would keep it as the next caller's snapshot, and so is a failure, which is no news for the landing or the next
    /// caller; a guest's answer is anyone's, so it is shown and reloaded by caller.
    private func performLoad(near position: Coordinate?) async -> Bool {
        let version = changes.version
        let userID = identity.currentUserID
        do {
            let loaded = try await repository.events(in: scope, near: position)
            guard userID == nil || identity.currentUserID == userID else {
                logger.debug(.cache, "Events for scope \(scope) answered for a caller who signed out; dropped")
                return false
            }
            keep(loaded, for: userID)
            freshness.recordSuccess(at: now(), version: version, userID: userID, position: position)
            logger.info(.events, "Loaded \(events.count) events for scope \(scope); with position: \(position != nil)")
            return true
        } catch {
            guard !AppError.isCancellation(error) else {
                logger.debug(.events, "Loading events cancelled for scope \(scope)")
                return false
            }
            // A failure is as much one caller's as an answer: whoever signed out meanwhile is told nothing.
            guard userID == nil || identity.currentUserID == userID else {
                logger.debug(.cache, "Events for scope \(scope) failed for a caller who signed out; dropped")
                return false
            }
            freshness.recordFailure(at: now(), version: version, userID: userID)
            logger.error(.events, "Loading events failed for scope \(scope): \(error)")
            errorCenter.report(error)
            return false
        }
    }
}
