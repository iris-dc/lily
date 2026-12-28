import Foundation

/// The one realtime connection of a signed-in, foregrounded app: `users/<sub>` plus the open room and the most
/// recently active groups of Mine. Opens when the app is active with a user and an endpoint, closes on background
/// and sign-out, renews itself with a fresh token before the token expires, and recovers over REST whatever the socket
/// missed (`RealtimeSessionController+Connection.swift`). Envelopes are applied to the shared room cache and handed to
/// whoever listens through `news(for:)` (`RealtimeSessionController+Routing.swift`); which rooms are heard, and
/// what follows a subscription's confirmation, is in `RealtimeSessionController+Feed.swift`.
final class RealtimeSessionController: SessionObserver {
    var state: RealtimeConnectionState = .disconnected
    /// The epoch each room is subscribed at.
    var subscribedRooms: [String: Int] = [:]
    /// The subscription the API confirmed for each room: from that moment what is published there arrives.
    var heardRooms: [String: UUID] = [:]
    var openRoom: RoomSubscription?
    /// The screens that have `openRoom` open: the room closes when the last of them leaves.
    private(set) var openRoomHolders: Set<UUID> = []
    /// The room last opened, which keeps every page its reader loaded until another room opens.
    var lastOpenRoomID: String?
    /// The room each screen that watches one asked for (`RoomWatching`), by the screen's hold.
    var watchedRoomIDs: [UUID: String] = [:]

    /// Someone reading `news(for:)` for one room.
    struct Consumer {
        let groupID: String
        let continuation: AsyncStream<RoomNews>.Continuation
    }

    /// A live stream; the id tells a stream's own end from the end of a cancelled predecessor on the same channel (a
    /// same-channel unsubscribe and resubscribe in one turn).
    struct Subscription {
        let id: UUID
        let task: Task<Void, Never>
    }

    var isActive = false
    var user: AuthUser?
    /// Mine, most recently active first; the subscription set is cut from it.
    var wantedRooms: [RoomSubscription] = []
    /// The newest epoch learned for a group from any source; an epoch only ever grows.
    var knownEpochs: [String: Int] = [:]
    var connectionGeneration = 0
    /// The connect in flight; it answers whether a `close()` superseded it while a connection was still wanted.
    var connectionTask: Task<Bool, Never>?
    var renewalTask: Task<Void, Never>?
    var reconnectTask: Task<Void, Never>?
    var subscriptions: [RealtimeChannel: Subscription] = [:]
    var pendingResubscribes: [String: Task<Void, Never>] = [:]
    var consumers: [UUID: Consumer] = [:]
    /// Rooms the caller left or deleted on this device: a chat coming back on screen reads it (`hasEndedLocally`).
    var locallyEndedRoomIDs: Set<String> = []
    var lastExpiry: Date?
    /// The reconnect wait; a connection that lasted `stableConnectionAge` starts it over when it closes.
    var backoff = Backoff()
    /// When the connection in place opened.
    var connectedAt: Date?
    /// Connects that could not start (no token, no endpoint named yet) since one last did;
    /// `maxReconnectsWithoutToken` bounds it.
    var reconnectsWithoutToken = 0
    var reportedExpiredSession = false

    let transport: any RealtimeTransport
    let endpointProvider: any RealtimeEndpointProvider
    /// `nil` under the mock auth: no token exists, and the mock transport needs none.
    let tokenProvider: (any AuthTokenProvider)?
    let identity: any IdentityProvider
    let store: MyGroupsStore
    let cache: any ChatHistoryCache
    let catchUp: ChatCatchUp
    let unread: UnreadCenter
    /// Where an `inbox_item` off the user channel lands.
    let inbox: InboxStore
    let groupChanges: ChangeTracker
    /// Bumped on a room's `tournament_changed` and `match_updated`; the tournament screens refetch on it.
    let tournamentChanges: ChangeTracker
    /// Bumped on a session's or a pack's row that arrives for a room that is not open, so the coaches' lists and the
    /// packs read again without waiting; handed over once the coaches' collaborators exist, which is after this.
    var coachChanges: ChangeTracker?
    /// Told the id of every room that is removed here, so what else is kept for it (its unsent messages) goes with
    /// it; handed over once the chat's collaborators exist.
    var onRoomRemoved: ((String) -> Void)?
    let groupRepository: any GroupRepository
    let errorCenter: ErrorCenter
    let logger: any Logging
    let now: () -> Date
    let sleep: Sleep
    /// A number in the range, for jitter; tests pin it.
    let random: (ClosedRange<Double>) -> Double

    init(transport: any RealtimeTransport,
         endpointProvider: any RealtimeEndpointProvider,
         tokenProvider: (any AuthTokenProvider)?,
         identity: any IdentityProvider,
         store: MyGroupsStore,
         cache: any ChatHistoryCache,
         catchUp: ChatCatchUp,
         unread: UnreadCenter,
         inbox: InboxStore,
         groupChanges: ChangeTracker,
         tournamentChanges: ChangeTracker,
         groupRepository: any GroupRepository,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         sleep: @escaping Sleep = systemSleep,
         random: @escaping (ClosedRange<Double>) -> Double = { Double.random(in: $0) }) {
        self.transport = transport
        self.endpointProvider = endpointProvider
        self.tokenProvider = tokenProvider
        self.identity = identity
        self.store = store
        self.cache = cache
        self.catchUp = catchUp
        self.unread = unread
        self.inbox = inbox
        self.groupChanges = groupChanges
        self.tournamentChanges = tournamentChanges
        self.groupRepository = groupRepository
        self.errorCenter = errorCenter
        self.logger = logger
        self.now = now
        self.sleep = sleep
        self.random = random
        // The catch-up asks this controller which rooms are heard while it reads them.
        catchUp.feed = self
    }

    /// The single input from the shell: whether the scene is in the foreground and who is signed in.
    func setDesired(active: Bool, user: AuthUser?) async {
        if user?.id != self.user?.id {
            await close(reason: "session changed")
            resetSessionState()
        }
        self.user = user
        if active {
            await resume()
        } else {
            await suspend()
        }
    }

    /// `.background`: the connection is closed; nothing is delivered to a suspended app anyway. The close is its own
    /// task, so the shell's sync being cancelled by the next phase change cannot leave the transport half-closed.
    func suspend() async {
        isActive = false
        await Task { await close(reason: "background") }.value
    }

    /// `.active`, and whenever the connection is re-established: connect, subscribe, then recover over REST. When no
    /// connection comes up (no endpoint, no token, the open failed), the open room alone is caught up over REST on a
    /// return from the background, so it still shows what arrived while the app was away. An `.active` <-> `.inactive`
    /// flip re-runs this without a suspend and fetches nothing, because nothing was missed.
    func resume() async {
        let wasSuspended = !isActive
        isActive = true
        await connect(fresh: false)
        if wasSuspended { await catchUpOpenRoomWithoutConnection() }
    }

    /// Takes the room set from Mine; called after every change of the store.
    func syncRooms() {
        setRooms(store.groups.map(RoomSubscription.init))
    }

    func setRooms(_ rooms: [RoomSubscription]) {
        wantedRooms = rooms
        // An answer asked for before the room ended may list it once more; only a settled Mine clears the record.
        if !store.isLoading { locallyEndedRoomIDs.subtract(rooms.map(\.groupID)) }
        rooms.forEach { noteEpoch($0.epoch, for: $0.groupID) }
        reconcileSubscriptions()
    }

    /// The chat on screen, always subscribed whatever its place in Mine. Opening a different room than the last one
    /// compacts that one: a reader who paged deep, pushed a profile and came back still finds every row.
    func setOpenRoom(_ room: RoomSubscription?, heldBy holder: UUID? = nil) {
        if room?.groupID != openRoom?.groupID { openRoomHolders = [] }
        if room != nil, let holder { openRoomHolders.insert(holder) }
        openRoom = room
        if let room {
            noteEpoch(room.epoch, for: room.groupID)
            if let previous = lastOpenRoomID, previous != room.groupID { cache.compact(groupID: previous) }
            lastOpenRoomID = room.groupID
        }
        reconcileSubscriptions()
    }

    /// A screen leaving its room: the room is cleared once no screen holds it. One that another screen registered
    /// before this one left stays open: the next room on an iPad switch, or this room on a second screen.
    func closeRoom(_ groupID: String, heldBy holder: UUID) {
        guard isOpenRoom(groupID, heldBy: holder) else { return }
        openRoomHolders.remove(holder)
        if openRoomHolders.isEmpty { setOpenRoom(nil) }
    }

    /// Whether `groupID` is open and `holder`'s screen is one of those that have it open.
    func isOpenRoom(_ groupID: String, heldBy holder: UUID) -> Bool {
        openRoom?.groupID == groupID && openRoomHolders.contains(holder)
    }

    /// Makes sure the room is subscribed at `room.epoch` (or a newer one already known), waiting out every jittered
    /// resubscribe pending for it, so a caller can catch up afterwards knowing nothing falls in between. A `member_left`
    /// with a newer epoch re-arms the timer while a waiter sleeps on the old one, hence the loop: the waiter must not
    /// return with the old epoch subscribed.
    func ensureSubscribed(_ room: RoomSubscription) async {
        noteEpoch(room.epoch, for: room.groupID)
        while let pending = pendingResubscribes[room.groupID] {
            await pending.value
        }
        reconcileSubscriptions()
    }

    /// Everything that arrives for one room, and word of every read of it over REST; ends when the caller stops
    /// reading.
    func news(for groupID: String) -> AsyncStream<RoomNews> {
        makeConsumerStream(groupID: groupID)
    }

    func sessionDidEnd() {
        user = nil
        wantedRooms = []
        openRoom = nil
        resetSessionState()
        Task { await close(reason: "sign-out") }
    }

    func noteEpoch(_ epoch: Int, for groupID: String) {
        knownEpochs[groupID] = max(epoch, knownEpochs[groupID] ?? 0)
    }

    private func resetSessionState() {
        heardRooms = [:]
        knownEpochs = [:]
        locallyEndedRoomIDs = []
        lastOpenRoomID = nil
        lastExpiry = nil
        connectedAt = nil
        backoff.reset()
        reconnectsWithoutToken = 0
        reportedExpiredSession = false
    }

    private func makeConsumerStream(groupID: String) -> AsyncStream<RoomNews> {
        let id = UUID()
        let (stream, continuation) = AsyncStream<RoomNews>.makeStream()
        consumers[id] = Consumer(groupID: groupID, continuation: continuation)
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor [weak self] in self?.consumers[id] = nil }
        }
        return stream
    }
}
