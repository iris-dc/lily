import Foundation
import Observation

/// The caller's groups (Mine, direct conversations included), kept for the app's lifetime because more than one screen
/// needs them: the create form's group picker, the invite flow, the room subscriptions and the tab badge. A tab-local
/// view model would exist only once the user visited the tab. Loads through `StoreLoader` (the events lists' staleness
/// rules, one request at a time, judged against the group-changes version), so a tab that reappears reuses what it
/// already has.
@Observable
final class MyGroupsStore: SessionObserver, RoomActivityRecorder {
    /// Most recently active first, as the backend orders Mine. Starts from the snapshot the last run left for the
    /// caller, and every change is kept as the next one (Home, Chats and the event form draw it on their first frame).
    /// No default value: with one, the seeding in `init` would count as a change and write the snapshot back.
    private(set) var groups: [SportGroup] {
        didSet { if writesSnapshotAtOnce { saveSnapshot() } }
    }
    /// False only while a chat line moves a room (`noteMessage`), whose snapshot waits for the lines to pause.
    @ObservationIgnored private var writesSnapshotAtOnce = true
    @ObservationIgnored private var pendingSnapshot: Task<Void, Never>?
    /// Rooms an answer stopped listing while the list held them. The answer says what Mine lists (a game's room
    /// past the backend's window drops out, an index may lag behind a join), not that the caller left: only
    /// `remove(id:)` says that. They have no row, no dot and no subscription; the one reader is a room open beside
    /// the list, which stays open (`heldRoom(id:)`).
    private(set) var unlisted: [SportGroup] = []
    /// Counts the loads that answered. The unread set follows this, not `groups`: a local `add` or `replace` carries
    /// membership flags read before the rooms were, and would bring a read room's dot back; a snapshot is no load either.
    private(set) var loadVersion = 0
    /// Whether `groups` was seeded from a stored snapshot; folded into `isInitialLoad` like the list view models'.
    @ObservationIgnored private var startedFromSnapshot = false
    private let loader: StoreLoader

    private let repository: any GroupRepository
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    /// The group-changes version as of now, for screens that decide staleness against it (Discover behind the carousel).
    var changesVersion: Int { changes.version }
    private let logger: any Logging
    private let snapshots: any ListSnapshotStore
    private let sleep: Sleep
    /// Told of a group the caller is no longer in, as Mine held it: what goes with a membership (a private group's
    /// games, the caller's place in a game) is other stores' to drop. Handed over by the root.
    @ObservationIgnored var onLeft: ((SportGroup) -> Void)?

    init(repository: any GroupRepository,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         snapshots: any ListSnapshotStore = NoOpListSnapshotStore(),
         sleep: @escaping Sleep = systemSleep) {
        self.sleep = sleep
        self.repository = repository
        self.identity = identity
        self.changes = changes
        self.logger = logger
        self.snapshots = snapshots
        loader = StoreLoader(noun: "groups",
                             category: .groups,
                             identity: identity,
                             errorCenter: errorCenter,
                             logger: logger,
                             now: now,
                             version: { changes.version })
        // A hint for the first frame, not a load: the loader still says "never loaded" and `loadVersion` stays.
        let snapshot = snapshots.load([SportGroup].self, for: Self.snapshotKey(for: identity.currentUserID))
        groups = snapshot ?? []
        startedFromSnapshot = snapshot != nil
    }

    /// Mine is the caller's, so the snapshot is kept under the caller it shows to; a guest has none, so the clearing
    /// of a signed-out run writes nothing. A write that was waiting for the lines to pause is made by this one.
    private func saveSnapshot() {
        pendingSnapshot?.cancel()
        pendingSnapshot = nil
        guard let userID = identity.currentUserID else { return }
        snapshots.save(groups, for: Self.snapshotKey(for: userID))
    }

    /// The snapshot of a room a chat line moved: written once no further line has come for
    /// `AppConfig.Lists.snapshotQuiet`, or by the next change that is not a line, whichever is first.
    private func saveSnapshotOnceQuiet() {
        pendingSnapshot?.cancel()
        pendingSnapshot = Task { [weak self, sleep] in
            do { try await sleep(AppConfig.Lists.snapshotQuiet) } catch { return }
            guard !Task.isCancelled else { return }
            self?.saveSnapshot()
        }
    }

    private static func snapshotKey(for userID: String?) -> ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Lists.mineGroupsSnapshot, userID: userID)
    }

    /// True from a failed load until the next successful one.
    var loadFailed: Bool { loader.loadFailed }
    /// An answer landed at least once since the last reset; `loadFailed` is the other way a load ends.
    var hasLoaded: Bool { loader.hasLoaded }
    var isLoading: Bool { loader.isLoading }

    /// Nothing to show yet: no snapshot and no answer, success or failure, so the screen waits rather than saying
    /// "nothing yet" before Mine was asked; a snapshot, empty or not, is an answer the screen can show meanwhile
    /// (the two list view models' rule).
    var isInitialLoad: Bool { !startedFromSnapshot && !hasLoaded && !loadFailed }

    /// What Home's Groups segment shows now; the pane draws `communities`, so emptiness is judged on them.
    var listState: ListState {
        ListState(isInitialLoad: isInitialLoad, isEmpty: communities.isEmpty, loadFailed: loadFailed)
    }

    /// The communities in Mine (kind `group`): what "your groups" means on Home, in the event form and anywhere else a
    /// group is a community; conversations and rooms of a kind this build does not know stay out. `groups` (everything)
    /// feeds the Chats tab, the unread set and the room subscriptions.
    var communities: [SportGroup] {
        groups.filter(\.isCommunity)
    }

    /// The groups the caller may create a game in, for the create form's picker.
    var eligibleForEvents: [SportGroup] {
        let userID = identity.currentUserID
        return communities.filter { GroupAccess(group: $0, userID: userID).canCreateEvents(in: $0) }
    }

    /// Loads once per `AppConfig.Lists.staleAfter`, or sooner when a group changed elsewhere or the caller
    /// changed; after a failed load it waits `AppConfig.Lists.retryAfterFailure` unless one of those happened.
    /// A guest has no groups: the list is cleared without a request.
    func loadIfStale() async {
        guard identity.currentUserID != nil else {
            clear()
            return
        }
        await loader.loadIfStale(fetch: fetchMine, apply: applyMine)
    }

    /// Always asks the backend (pull-to-refresh, the resume protocol). A call made while one is in flight joins it (one
    /// for another user waits it out and then loads for them); an answer for a caller who signed out or changed is
    /// dropped; a change recorded while the request was out (a local `add`, `remove` or `replace`, a detail's write) is
    /// newer than the answer, so the answer is applied and the load runs once more.
    func reload() async {
        guard identity.currentUserID != nil else {
            clear()
            return
        }
        await loader.reload(fetch: fetchMine, apply: applyMine)
    }

    private func fetchMine() async throws -> [SportGroup] {
        try await repository.groups(in: .mine, cursor: nil, near: nil).items
    }

    /// The answer replaces what is held, in the backend's order, but for a room with a last message noted here after the
    /// request went out: it keeps that message and its place; `loadVersion` tells the unread set a load, not a local
    /// change, did it.
    private func applyMine(_ loaded: [SportGroup]) {
        var next = loaded
        for stored in groups {
            guard let index = next.firstIndex(where: { $0.id == stored.id }) else { continue }
            let kept = next[index].keepingLaterLastMessage(of: stored)
            if kept != next[index] { Self.place(kept, in: &next) }
        }
        let listed = Set(loaded.map(\.id))
        unlisted = (unlisted + groups).filter { !listed.contains($0.id) }
        groups = next
        loadVersion += 1
        logger.info(.groups, "Loaded \(groups.count) groups")
    }

    /// A group the caller just joined or created, placed where a reload would put it under `SportGroup.mineOrder`. The
    /// backend's Mine index is eventually consistent, so a reload right after a join might still miss it; this is what
    /// shows it at once.
    func add(_ group: SportGroup) {
        var next = groups
        Self.place(group, in: &next)
        unlisted.removeAll { $0.id == group.id }
        groups = next
        recordChange("Group \(group.id) added to Mine")
    }

    /// The group as a screen just changed it. One the caller is no longer in leaves the list. One not held is never
    /// inserted (the realtime refetch after a local drop relies on that), but sibling screens still learn of the change.
    func replace(_ group: SportGroup) {
        guard group.isMember, !group.isDeleted else {
            remove(id: group.id)
            return
        }
        guard let index = groups.firstIndex(where: { $0.id == group.id }) else {
            recordChange("Group \(group.id) not in Mine; nothing replaced")
            return
        }
        groups[index] = group
        recordChange("Group \(group.id) replaced in Mine")
    }

    /// A `group_updated` broadcast: the shared fields change, the caller's membership stays. A group not in Mine is
    /// not the caller's to show.
    func apply(_ update: SportGroup) {
        guard let stored = groups.first(where: { $0.id == update.id }) else { return }
        replace(update.keepingMembership(of: stored))
    }

    /// A message landed in a room: a later one than the room knows moves it to where Mine's order puts it, at the top
    /// for the newest line. Nothing else learns of it, since only the order changed, and the snapshot follows once
    /// the lines pause: a busy chat brings many a second.
    func noteMessage(_ message: ChatMessage, in groupID: String) {
        guard let moved = groups.first(where: { $0.id == groupID })?.noting(message) else { return }
        var next = groups
        Self.place(moved, in: &next)
        writesSnapshotAtOnce = false
        groups = next
        writesSnapshotAtOnce = true
        saveSnapshotOnceQuiet()
        logger.debug(.groups, "Group \(groupID) moved by message \(message.id)")
    }

    /// Puts the group where Mine's order puts it, replacing any copy under its id. On a local copy, so `groups` (and
    /// its snapshot) is written once per change, a message burst included.
    private static func place(_ group: SportGroup, in groups: inout [SportGroup]) {
        groups.removeAll { $0.id == group.id }
        groups.insert(group, at: groups.firstIndex { SportGroup.mineOrder(group, $0) } ?? groups.endIndex)
    }

    /// Every room the caller is in as far as this device knows: what Mine lists, then what an answer stopped
    /// listing. For a screen that already shows a room, never for a list.
    var heldRooms: [SportGroup] { groups + unlisted }

    /// The room under `id` among them; `nil` once the caller is out of it.
    func heldRoom(id: String) -> SportGroup? {
        heldRooms.first { $0.id == id }
    }

    func remove(id: String) {
        let left = groups.first { $0.id == id }
        groups.removeAll { $0.id == id }
        unlisted.removeAll { $0.id == id }
        recordChange("Group \(id) removed from Mine")
        if let left { onLeft?(left) }
    }

    func sessionDidEnd() {
        clear()
        logger.debug(.cache, "Groups cleared on sign-out")
    }

    /// Recorded so every other group screen reloads on its next appearance; this store already shows it and does not.
    private func recordChange(_ what: String) {
        changes.recordChange()
        loader.acknowledge(version: changes.version)
        logger.debug(.cache, "\(what); sibling screens invalidated")
    }

    private func clear() {
        groups = []
        unlisted = []
        startedFromSnapshot = false
        loader.reset()
    }
}
