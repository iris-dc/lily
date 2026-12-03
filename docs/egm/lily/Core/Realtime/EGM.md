# Realtime

Source: `lily/Core/Realtime/`

## Overview

The one realtime connection of a signed-in, foregrounded app. `RealtimeSessionController` subscribes to the caller's own
channel (`users/<sub>`) plus the open chat room and the most recently active groups of Mine, applies what arrives to the
shared chat room cache and the stores, and hands every room envelope to whoever listens through `envelopes(for:)`. It
opens when the app is active with a user and an endpoint, closes on background and sign-out, renews itself with a fresh
token before the token expires, follows channel epochs (a room is `rooms/<groupId>/<epoch>`, bumped on every leave,
removal and ban), and recovers over REST whatever the socket missed. Since 2026-12-01 it is also the `RoomEnding` a
screen tells that the caller left or deleted a room on this device, so the room goes everywhere at once without
waiting for the backend's echo. The socket carries only what the backend
committed; every write is REST. The class is split into the main file (state, desired set, shell inputs),
`+Connection.swift` (open, renew, back off, close, resume protocol) and `+Routing.swift` (subscriptions and what
arrives on them).

## Interface

- Children: [Interfaces](./Interfaces/EGM.md) (`RealtimeTransport`, `RealtimeEndpointProvider`, `EventsSocket`,
  `RoomEnding`),
  [Models](./Models/EGM.md) (`RealtimeEnvelope`, `RealtimeChannel`, `RealtimeConnectionState`,
  `RealtimeTransportError`, `Backoff`, `RenewalDelay`, and the AppSync wire: `EventsIncomingFrame`,
  `EventsOutgoingFrame`, `AppSyncEndpoints`, `EventsSocketFailure`), [Implementations](./Implementations/EGM.md)
  (the production `AppSyncRealtimeTransport` over `URLSessionEventsSocket`, the mock bus, endpoint providers).
- `final class RealtimeSessionController: SessionObserver` (main-actor; not `@Observable`: no view reads it; its holders call its
  methods, `ChatViewModel+History` asking `isOpenRoom(_:heldBy:)` in an async method). State: `var state: RealtimeConnectionState` (starts `.disconnected`), `var subscribedRooms: [String: Int]` (the
  epoch each room is subscribed at), `var openRoom: RoomSubscription?`, `private(set) var openRoomHolders: Set<UUID>` (the screens that have it open), `var lastOpenRoomID: String?` (the room last
  opened, whose pages stay until another opens)
  [`lily/Core/Realtime/RealtimeSessionController.swift:RealtimeSessionController`].
- Internal state shared with the extensions: `isActive`, `user: AuthUser?`, `wantedRooms`, `knownEpochs: [String: Int]`,
  `connectionGeneration`, the tasks `connectionTask: Task<Bool, Never>?`, `renewalTask`, `reconnectTask`,
  `subscriptions: [RealtimeChannel: Subscription]`, `pendingResubscribes: [String: Task<Void, Never>]`,
  `consumers: [UUID: Consumer]`, `locallyEndedRoomIDs: Set<String>` (2026-12-01: the rooms the caller left or
  deleted on this device), and `lastExpiry`, `backoff: Backoff`, `reconnectsWithoutToken`,
  `reportedExpiredSession`; nested `Consumer { groupID, continuation }` and `Subscription { id: UUID, task }`
  [`RealtimeSessionController.swift:RealtimeSessionController`].
- Dependencies (init): `transport: any RealtimeTransport`, `endpointProvider: any RealtimeEndpointProvider`,
  `tokenProvider: (any AuthTokenProvider)?` (`nil` under mock auth), `identity: any IdentityProvider`,
  `store: MyGroupsStore`, `cache: any ChatHistoryCache`, `catchUp: ChatCatchUp`, `unread: UnreadCenter`,
  `inbox: InboxStore`, `groupChanges: ChangeTracker`, `tournamentChanges: ChangeTracker`,
  `groupRepository: any GroupRepository`, `errorCenter: ErrorCenter`, `logger: any Logging`, and the injectable
  `now: () -> Date`, `sleep: Sleep`, `random: (ClosedRange<Double>) -> Double`
  [`RealtimeSessionController.swift:RealtimeSessionController.init`].
- Shell inputs: `setDesired(active: Bool, user: AuthUser?) async`, `suspend() async`, `resume() async`,
  `syncRooms()`, `setRooms(_ rooms: [RoomSubscription])`, `setOpenRoom(_ room: RoomSubscription?, heldBy: UUID? = nil)`,
  `closeRoom(_ groupID: String, heldBy: UUID)` (lets go of the open room for that holder; clears it once nobody holds it),
  `isOpenRoom(_ groupID: String, heldBy: UUID) -> Bool`,
  `ensureSubscribed(_ room: RoomSubscription) async`, `envelopes(for groupID: String) -> AsyncStream<RealtimeEnvelope>`,
  `sessionDidEnd()`, `desiredRooms() -> [String: Int]`, `noteEpoch(_ epoch: Int, for groupID: String)`
  [`RealtimeSessionController.swift:RealtimeSessionController`].
- Connection (`+Connection.swift`): `connect(fresh: Bool) async`, `scheduleRenewal(for token: String?, fresh: Bool)`,
  `scheduleReconnect(reason: String)`, `arm(_ slot: ReferenceWritableKeyPath<RealtimeSessionController, Task<Void, Never>?>, after: TimeInterval, then: @MainActor (RealtimeSessionController) async -> Void)`
  (the one timer shape of the renewal, the reconnect and a jittered resubscribe), `reconnect(reason: String) async`, `close(reason: String) async`,
  `catchUpOpenRoomWithoutConnection() async`, `adoptCachedEpochs() -> Set<String>`
  [`lily/Core/Realtime/RealtimeSessionController+Connection.swift:RealtimeSessionController.connect(fresh:)`].
- Routing (`+Routing.swift`): `reconcileSubscriptions()`, `subscribe(to channel: RealtimeChannel)`,
  `@discardableResult moveEpoch(of groupID: String, to epoch: Int?) -> Bool`,
  `removeGroupLocally(_ groupID: String, reason: String)`
  [`lily/Core/Realtime/RealtimeSessionController+Routing.swift:RealtimeSessionController.reconcileSubscriptions()`].
- Room endings (`+Routing.swift`, 2026-12-01): `extension RealtimeSessionController: RoomEnding` with
  `endRoomLocally(_ groupID: String, reason: String)`, `hasEndedLocally(_ groupID: String) -> Bool` and, beside the
  protocol's two, `roomInMine(_ groupID: String) -> SportGroup?` (the room as Mine holds it now, for a chat catching
  up with what other screens did to it)
  [`lily/Core/Realtime/RealtimeSessionController+Routing.swift:RealtimeSessionController.endRoomLocally(_:reason:)`].

## Invariants

- A connect runs only when `isActive`, `user != nil` and `state` is neither `.connected` nor `.connecting`. No endpoint
  settles `state = .unavailable`; a `tokenProvider` that answers no token leaves the controller disconnected
  [`+Connection.swift:RealtimeSessionController.connectIfWanted(fresh:)`].
- One connect at a time: `connect(fresh:)` awaits any `connectionTask` in flight before making its own attempt; an
  attempt that a `close()` superseded while a connection is still wanted is followed by another in a task of its own.
  `connectionGeneration` moves on every attempt and every `close()`; `isSuperseded` is a moved generation or
  `Task.isCancelled` [`+Connection.swift:RealtimeSessionController.connect(fresh:)`, `+Connection.swift:RealtimeSessionController.isSuperseded(_:)`].
- State machine: `.disconnected` to `.connecting` once a token is in hand, to `.connected` when `transport.connect`
  returns. `RealtimeTransportError.unauthorized` sets `.disconnected`, reports `AppError.sessionExpired` once per
  session (skipped when `errorCenter.current?.error` already is it) and arms no reconnect; `.unavailable` sets
  `.unavailable`; any other error sets `.disconnected` and schedules a reconnect unless the attempt was superseded.
  `close()` moves `state` to `.disconnected` unless it is `.unavailable`, and calls `transport.disconnect()` only when
  it was `.connected` or `.connecting`
  [`+Connection.swift:RealtimeSessionController.open(_:generation:)`, `+Connection.swift:RealtimeSessionController.close(reason:)`, `+Connection.swift:RealtimeSessionController.reportExpiredSessionOnce()`].
- A first connect uses `tokenProvider.accessToken()`; every reconnect (`fresh: true`) uses `freshAccessToken()`. A
  fresh connect that gets no token increments `reconnectsWithoutToken` and backs off along the table while it is at
  most `AppConfig.Realtime.maxReconnectsWithoutToken`; a first connect's missing token arms nothing
  [`+Connection.swift:RealtimeSessionController.token(fresh:)`, `+Connection.swift:RealtimeSessionController.noteMissingToken(fresh:)`].
- Renewal follows `RenewalDelay` from the token's `exp` (`JWTClaims.expiration`), `lastExpiry` and `now()`; the
  previous `renewalTask` is cancelled; the task clears its slot before `reconnect(reason: "token renewal")`
  [`+Connection.swift:RealtimeSessionController.scheduleRenewal(for:fresh:)`]. All three timers go through `arm(_:after:then:)`:
  cancel the slot's occupant, sleep, clear the slot, then act, so a `close()` inside the action never cancels the task doing it
  [`+Connection.swift:RealtimeSessionController.arm(_:after:then:)`].
- `scheduleReconnect` needs `isActive`, a user and no `reconnectTask` already armed; the delay is `backoff.next`. A
  connect that lands cancels a stale reconnect timer [`+Connection.swift:RealtimeSessionController.scheduleReconnect(reason:)`].
- After a connect: subscribe `.user(sub: user.id)`, reconcile rooms, then the resume protocol: `store.reload()`, bail
  unless still `.connected`, `syncRooms()`, `catchUp.catchUpMovedRooms(store.groups, openRoomID:, maxConcurrent: AppConfig.Chat.maxConcurrentCatchUps)`,
  `adoptCachedEpochs()`, and a second `catchUpRooms` for the rooms whose epoch moved
  [`+Connection.swift:RealtimeSessionController.runResumeProtocol()`].
- `resume()` after a suspend with no connection catches up the open room alone over REST and remembers the epoch its
  page answered; an `.active` to `.inactive` flip fetches nothing [`+Connection.swift:RealtimeSessionController.catchUpOpenRoomWithoutConnection()`].
- A user id change in `setDesired` closes ("session changed") and resets `knownEpochs`, `locallyEndedRoomIDs`,
  `lastExpiry`, `backoff`,
  `reconnectsWithoutToken`, `reportedExpiredSession`; `suspend()` closes in a task of its own ("background");
  `sessionDidEnd()` clears user, wanted rooms and open room, resets, and closes ("sign-out")
  [`RealtimeSessionController.swift:RealtimeSessionController.setDesired(active:user:)`, `RealtimeSessionController.swift:RealtimeSessionController.sessionDidEnd()`].
- Desired set: the open room first, then `wantedRooms.prefix(AppConfig.Realtime.maxRoomSubscriptions)`, each at
  `knownEpochs[groupID] ?? room.epoch`. An epoch only grows (`noteEpoch` keeps the max)
  [`RealtimeSessionController.swift:RealtimeSessionController.desiredRooms()`, `RealtimeSessionController.swift:RealtimeSessionController.noteEpoch(_:for:)`].
- `reconcileSubscriptions()` is a no-op unless `.connected`; it unsubscribes rooms no longer desired and subscribes
  rooms whose epoch differs, except a room whose jittered resubscribe is pending keeps its old subscription
  [`+Routing.swift:RealtimeSessionController.reconcileSubscriptions()`].
- A stream that ends counts only if it is still the one held for its channel (`Subscription.id`). A stream ending
  `.unavailable` (the API refuses the channel outright: the kill switch flipped under the open socket) closes
  ("realtime refused"), settles `state = .unavailable`, catches up the open room over REST and arms no reconnect, so
  the connection falls to catch-up until the next foreground; it never resubscribes. `subscribeRefused`
  on a room costs one `groupRepository.group(id:)` read: not a member or deleted drops the group locally; an epoch not
  newer than the refused one is not retried; a newer one resubscribes and catches that room up. `groupNotFound` drops
  the group. A refused user channel is only logged. Any other end closes ("connection lost") and schedules a reconnect
  [`+Routing.swift:RealtimeSessionController.streamEnded(_:id:error:)`, `+Routing.swift:RealtimeSessionController.refetchAndResubscribe(_:refusedEpoch:)`].
- A room envelope naming another group is dropped. Room events: `message` inserts into the cache and notes it in the
  store; a room that is not open is marked unread unless the caller sent it, and compacted unless it is
  `lastOpenRoomID`; `messageDeleted` marks the
  row; `memberLeft` for the caller drops the group, for anyone else resubscribes with a jitter of
  `random(0...min(memberCount * AppConfig.Realtime.resubscribeJitterPerMember, AppConfig.Realtime.resubscribeJitterMax))`;
  `groupDeleted` drops the group; `groupUpdated` applies to the store and adopts the epoch; `memberJoined` adopts the
  epoch; `tournamentChanged` and `matchUpdated` bump `tournamentChanges` and adopt the epoch; `membershipChanged`,
  `inboxItem` and `unknown` on a room are ignored
  (the two ignore lines name the channel's `path`) [`+Routing.swift:RealtimeSessionController.route(_:from:)`, `+Routing.swift:RealtimeSessionController.applyRoomEvent(_:groupID:on:)`, `+Routing.swift:RealtimeSessionController.resubscribeJittered(_:to:memberCount:)`].
- User-channel events: `membershipChanged` that ends the membership drops the group, otherwise (a join, a role change
  or a kind this build does not know, `MembershipChange.Kind.unknown`) notes the epoch, bumps `groupChanges` and
  reconciles, so Mine refetches and the room stays; the log lines name the kind by `wireName`; `inboxItem` goes to
  `inbox.apply`; everything else is ignored [`+Routing.swift:RealtimeSessionController.applyUserEvent(_:)`].
- `setOpenRoom` with a room whose id differs from `lastOpenRoomID` compacts that previous room and records the new
  id (the same room re-set, as `adoptEpoch` does, compacts nothing); `resetSessionState` (a user change, sign-out)
  clears `lastOpenRoomID`. `setOpenRoom` adds the holder it is given (a screen's own UUID) to `openRoomHolders`,
  which start empty with every other room; `closeRoom` is a no-op for a holder that is not among them or for
  another room, removes the holder, and clears the room only when none is left, so of two screens of one room
  neither's leaving closes it under the other, in any order
  (`ChatViewModelRoomSwitchTests.aSecondScreenOfTheSameRoomKeepsItOpenWhenTheFirstLeaves`,
  `theRoomStaysOpenWhileEitherOfItsTwoScreensIsUp`). A different room opened over a chat that stays on screen (a
  chat pushed in the profile sheet) still replaces the open room and leaves none when it goes
  [`RealtimeSessionController.swift:RealtimeSessionController.setOpenRoom(_:heldBy:)`, `RealtimeSessionController.swift:RealtimeSessionController.closeRoom(_:heldBy:)`].
- `moveEpoch` writes the cache's room epoch when newer and answers whether the controller's knowledge moved;
  `removeGroupLocally` removes from the store, drops the cached room, marks it read, forgets its epoch and wanted
  entry, clears the open room and `lastOpenRoomID` if either was that one, cancels its pending resubscribe and
  unsubscribes
  [`+Routing.swift:RealtimeSessionController.moveEpoch(of:to:)`, `+Routing.swift:RealtimeSessionController.removeGroupLocally(_:reason:)`].
- `ensureSubscribed` waits out every pending resubscribe for the room in a loop before reconciling
  [`RealtimeSessionController.swift:RealtimeSessionController.ensureSubscribed(_:)`].
- Room endings (2026-12-01): `endRoomLocally` records the id in `locallyEndedRoomIDs`, yields
  `.groupDeleted(groupID:)` to every consumer of the room (an open chat is told as the room's own `group_deleted`
  would tell it), then runs `removeGroupLocally`, in that order; the echo, when a connection delivers one, finds
  nothing left to do. `hasEndedLocally` is true while the id is recorded and Mine does not hold the room
  (`roomInMine(groupID) == nil`) or is mid-load (`store.isLoading`: an answer asked for before the room ended may
  list it once more, and is not believed): a room a settled Mine lists again is the caller's again, whatever was
  recorded. The record is pruned by `setRooms`, which subtracts every listed room's id (`syncRooms()` passes all of
  Mine) unless Mine is mid-load, and cleared with the session state (a user change, sign-out)
  [`+Routing.swift:RealtimeSessionController.endRoomLocally(_:reason:)`, `+Routing.swift:RealtimeSessionController.hasEndedLocally(_:)`, `RealtimeSessionController.swift:RealtimeSessionController.setRooms(_:)`].

## Side Effects

- Transport: `connect`, `subscribe(to:)` (one stream task per channel), `disconnect`
  [`+Connection.swift:RealtimeSessionController.open(_:generation:)`, `+Routing.swift:RealtimeSessionController.subscribe(to:)`].
- REST through collaborators: `store.reload()`, `catchUp.catchUpMovedRooms` and `catchUpRooms`,
  `groupRepository.group(id:)` after a refused subscribe
  [`+Connection.swift:RealtimeSessionController.runResumeProtocol()`, `+Routing.swift:RealtimeSessionController.refetchAndResubscribe(_:refusedEpoch:)`].
- Writes: `ChatHistoryCache` (`insert`, `markDeleted`, `noteEpoch`, `compact`, `drop`), `MyGroupsStore` (`apply`,
  `replace`, `remove`, `noteMessage`), `UnreadCenter` (`markUnread`, `markRead`), `InboxStore.apply`,
  `ChangeTracker.recordChange` on both trackers, `ErrorCenter.report(.sessionExpired)`
  [`+Routing.swift:RealtimeSessionController.applyMessage(_:groupID:)`, `+Connection.swift:RealtimeSessionController.reportExpiredSessionOnce()`].
- Room endings: `endRoomLocally` yields one `groupDeleted` envelope to the room's consumer streams and then makes
  every write of `removeGroupLocally` (Mine, the cache, the unread dot, the subscription), logging its "Group <id>
  dropped (<reason>)" line with the caller's reason
  [`+Routing.swift:RealtimeSessionController.endRoomLocally(_:reason:)`].
- Tasks and timers: `connectionTask`, `renewalTask`, `reconnectTask`, one `pendingResubscribes` task per group,
  detached close tasks in `suspend()` and `sessionDidEnd()`, a `Task { @MainActor }` per ended consumer stream; all
  waits go through the injected `sleep` [`RealtimeSessionController.swift:RealtimeSessionController.suspend()`].
- Logging under `.chat`, ids only: info for the connection opened, closed, reconnecting, renewing ("Chat connection
  opened to <host>", "Chat connection closed (<reason>)", "Chat reconnecting in <N>s (<reason>)"), "Realtime disabled;
  catch-up only", "Subscribed to <path>", "Epoch changed for group <id>: <old> -> <new>", "Group <id> dropped
  (<reason>)"; warning for every failure the screen does not show ("Chat connection failed", "No access token for the
  realtime connection", "Realtime connection refused the token", "Stream ended on <path>" ("... refused by the API;
  catch-up only" for the `.unavailable` end), "Dropped an envelope of
  another group", "Subscribe refused for group <id> at the current epoch", the stale-token and inside-margin renewals);
  debug for renewal scheduling, unsubscribes, jittered resubscribes, ignored and superseded events. Tests pin these as
  count plus fragment [`RealtimeSessionController+Connection.swift`, `RealtimeSessionController+Routing.swift`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Realtime`; an unknown
  membership change kind is pinned by `RealtimeMembershipChangeRoutingTests`; the room endings by
  `lilyTests/GroupChats/GroupChatRoomTests`: `endingARoomLocallyClosesItsOpenChatAndDropsItEverywhere`,
  `aRoomMineListsAgainIsNoLongerEnded`, `endingARoomNobodyHasOpenOnlyDropsIt`)
