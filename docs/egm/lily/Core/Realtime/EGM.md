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

Since 2026-12-12 (Phase 4 of the coaches round, session packs) the controller also tells the coaches' lists of a
row of the coaches feature (`MessageKind.isCoachingNote`: a session's `booking_requested` and `booking_update`, a
pack's `pack_update`) that someone else posted into a room that is not open: it records one change on the
coach-changes counter, which My sessions, the Coaching pane and the packs' stores read on. It was built for the
one event nothing else told: until 2026-12-13 a pack request taken back had a row and no inbox notice and no push,
so the row's arrival was the only word that reached the coach (since 2026-12-13 the backend also files a
`pack_cancelled` notice, `InboxItemKind.packCancelled`, and a live notice records the same change through
`InboxStore.onLiveItem`; the comment over `applyMessage` called the row the only word until 2026-12-14, since
when it says that the row is news for the coaches' lists, "which no inbox read refreshes"). Since 2026-12-13 one
row in the caller's own name counts as well: a request that reached its start unanswered is told by a
`booking_update` row of event `expired` that nobody posted (`ChatMessage.isUnprompted`), which is unread for the
person it is named for and records the change for them too. The counter is the optional `coachChanges`, handed over by the
composition root after the controller is built (`lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`),
since the coaches' collaborators are built later. The open room's rows are left to its chat
([`../../Features/Chat/ViewModels/EGM.md`](../../Features/Chat/ViewModels/EGM.md), `ChatViewModel.handle`), so each
row counts once. The record is `docs/notes/chat.md` and `docs/notes/coaches.md` ("Phase 4"), both 2026-12-12.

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
- One more collaborator, set after `init` (2026-12-12, Phase 4): `var coachChanges: ChangeTracker?`, `nil` until
  the composition root hands over the coach-changes counter; the `init` did not change
  [`RealtimeSessionController.swift:RealtimeSessionController.coachChanges`].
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

- **2026-12-24, the last polish.** `RealtimeSessionController.onRoomRemoved: ((String) -> Void)?`, set once by the composition root
  [`lily/Core/Realtime/RealtimeSessionController.swift:RealtimeSessionController.onRoomRemoved`].
- Since 2026-12-26: `news(for:) -> AsyncStream<RoomNews>` replaces `envelopes(for:)` (an event off the room's
  channel, or `.caughtUp`) [`lily/Core/Realtime/RealtimeSessionController.swift:RealtimeSessionController.news(for:)`];
  `RoomFeed`: `hearing(of:) -> RoomHearing`, `roomCaughtUp(_:)`, with `subscriptionConfirmed(_:id:)` and
  `stopHearing(_:)` [`lily/Core/Realtime/RealtimeSessionController+Feed.swift:RealtimeSessionController`]; `RoomWatching`:
  `watchRoom(_:heldBy:)`, `unwatchRoom(heldBy:)`, and `desiredRooms()` moved beside them
  [`lily/Core/Realtime/RealtimeSessionController+Watching.swift:RealtimeSessionController`]; stored `heardRooms: [String: UUID]`,
  `watchedRoomIDs: [UUID: String]`, `connectedAt: Date?`; `scheduleReconnect(reason:fresh:)`,
  `reconnect(reason:fresh:)` [`lily/Core/Realtime/RealtimeSessionController+Connection.swift:RealtimeSessionController`].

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
  connect that gets no token increments `reconnectsWithoutToken` and backs off along the table while it is at
  most `AppConfig.Realtime.maxReconnectsWithoutToken`, the first connect of a foreground included (until
  2026-12-26 a first connect's missing token armed nothing, and the function was `noteMissingToken(fresh:)`;
  the backoff's entry below has the rule as it stands, with the connect that lacks an endpoint)
  [`+Connection.swift:RealtimeSessionController.token(fresh:)`, `+Connection.swift:RealtimeSessionController.retryStart(lacking:fresh:)`].
  (2026-12-25: the provider answers an `AccessToken`; the connection reads its `value` and treats no token as
  before, whatever the reason.)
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
  [`RealtimeSessionController+Watching.swift:RealtimeSessionController.desiredRooms()`, `RealtimeSessionController.swift:RealtimeSessionController.noteEpoch(_:for:)`].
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
  store; a room that is not open is marked unread unless the caller sent it (since 2026-12-13: unless the caller
  sent it and somebody posted it, see `isUnprompted` in the bullet after the user-channel events), and compacted
  unless it is `lastOpenRoomID` (since 2026-12-12, Phase 4, such a row may also be news for the coaches' lists, see the
  bullet after the user-channel events); `messageDeleted` marks the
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
- A coaching row is news for the coaches' lists (2026-12-12, Phase 4). After a `message` is in the cache and
  noted in the store, `applyMessage` returns for the open room, whose chat records its own rows; for any other
  room it compacts as before, returns for a message the caller sent (so their own row lights no dot and
  records nothing: their write told the lists when it was answered), marks the room unread, and then, only for
  a kind that `isCoachingNote` and only while `coachChanges` is set, records one change on it and logs one debug
  line. So a pack's row and a session's row count alike and words never do; a row counts once wherever it
  lands; and a controller that was handed no counter still caches the row and lights its dot. The row's event
  is not looked at: every `pack_update` counts, one this build cannot name included. Nothing here reads the
  coaches' lists or the packs: the stores read again at their next occasion, on the counter
  [`+Routing.swift:RealtimeSessionController.applyMessage(_:groupID:)`, `RealtimeSessionController.swift:RealtimeSessionController.coachChanges`;
  `lily/Features/Chat/Models/MessageKind.swift:MessageKind.isCoachingNote`].
- A row nobody posted is news in the caller's own name (2026-12-13). The guard that returns for the caller's own
  message is `guard message.isUnprompted || !message.isSent(by: identity.currentUserID) else { return }`:
  `ChatMessage.isUnprompted` is true for a `booking_update` row whose event is `expired`, the request that reached
  its start unanswered, which the backend posts in the booker's name because a row needs a sender and for which
  it moves no read marker. So for a room that is not open such a row lights the dot and, being a coaching note,
  records one change on `coachChanges`, for the person it is named for as for the coach. Every other row in the
  caller's own name still lights nothing and records nothing, a `withdrawn` row included: taking a request back
  is the caller's own act, whose write told the lists; the same row from the other person is unread and records
  the change, as any coaching row of theirs does. The open room is untouched by this: its chat records its own
  rows whoever they are named for (`SystemRowLinks`)
  [`+Routing.swift:RealtimeSessionController.applyMessage(_:groupID:)`;
  `lily/Features/Chat/Models/ChatMessage+BookingSide.swift:ChatMessage.isUnprompted`].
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
- `message_deleted` since 2026-12-25: the cached room takes `ChatRoomState.applyDeleted(id:)` (the tombstone, the held
  quotes of that id without their words, its pin removed), also for a message the device does not hold
  [`lily/Core/Realtime/RealtimeSessionController+Routing.swift:RealtimeSessionController`].
- Hearing (2026-12-26). A room is `heard(id)` from the `.subscribed` delivery of the stream still held for its
  channel at the epoch subscribed, `awaited` while connected with a subscribe out or a jittered resubscribe
  pending (and, while connecting, for every room of `desiredRooms()`), `unheard` otherwise. `unsubscribe`, a
  stream's end and `close()` call `stopHearing`, which also writes `noteFollowing(false)` into a cached room
  that followed. The controller makes itself the `feed` of the `ChatCatchUp` it is given, in `init`
  [`lily/Core/Realtime/RealtimeSessionController+Feed.swift:RealtimeSessionController.hearing(of:)`].
- A confirmation for the open room whose cached room holds history and does not follow, with no read of it
  under way, asks for one quiet read of that room, which also adopts the epoch it answers. The read waits for
  the connect in flight, whose resume protocol may still read the room, heard this time, and is made only if
  the room is then still heard under the confirmed subscription, still the open one, still not following and
  not being read: so a room the protocol read before the confirmation came, or does not read at all (Mine no
  longer lists it), is read once more, and one the protocol read while it was heard is not. Its debug line
  ("Subscription confirmed for the open room <id>; reading what it missed") is written only when the read is made
  [`lily/Core/Realtime/RealtimeSessionController+Feed.swift:RealtimeSessionController.subscriptionConfirmed(_:id:)`].
- `desiredRooms()` (2026-12-26): the open room, then the rooms of Mine that a screen watches (at most
  `maxRoomSubscriptions`), then Mine's first `maxRoomSubscriptions` rows less one from their end for every
  watched room that is not among them. A watch of a room Mine does not list subscribes nothing
  [`lily/Core/Realtime/RealtimeSessionController+Watching.swift:RealtimeSessionController.desiredRooms()`].
- The backoff (2026-12-26) is reset in `close()` when the connection closed had lived
  `AppConfig.Realtime.stableConnectionAge`, and with the session state; never by a good token. A connect without
  a token (first or not) and one without an endpoint while `endpointProvider.mayLearnEndpoint` arm
  `scheduleReconnect` through `retryStart`, counted in `reconnectsWithoutToken` up to
  `maxReconnectsWithoutToken`; the endpoint's retry reconnects with `fresh: false`
  [`lily/Core/Realtime/RealtimeSessionController+Connection.swift:RealtimeSessionController.close(reason:)`].
- The resume protocol and the offline catch-up name the open room to `ChatCatchUp.catchUpRooms(_:openRoomID:maxConcurrent:)`,
  so only its newest page is read again [`lily/Core/Realtime/RealtimeSessionController+Connection.swift:RealtimeSessionController`].
- **2026-12-26 (part 11).** A subscription's loop routes nothing once its task is cancelled or the controller has no
  user: an envelope handed over as the session ended is dropped
  [`lily/Core/Realtime/RealtimeSessionController+Routing.swift:subscribe(to:)`]. `arm` checks cancellation
  after its sleep: a timer replaced as its sleep ended neither acts nor clears its successor's slot
  [`lily/Core/Realtime/RealtimeSessionController+Connection.swift:arm`]. `RealtimeTransportError.unavailable`
  is documented as what it is today (no transport, an unusable endpoint, no token, a refused handshake that is
  the client's fault, a subscribe refused without a named reason).

## Side Effects

- Transport: `connect`, `subscribe(to:)` (one stream task per channel), `disconnect`
  [`+Connection.swift:RealtimeSessionController.open(_:generation:)`, `+Routing.swift:RealtimeSessionController.subscribe(to:)`].
- REST through collaborators: `store.reload()`, `catchUp.catchUpMovedRooms` and `catchUpRooms`,
  `groupRepository.group(id:)` after a refused subscribe
  [`+Connection.swift:RealtimeSessionController.runResumeProtocol()`, `+Routing.swift:RealtimeSessionController.refetchAndResubscribe(_:refusedEpoch:)`].
- Writes: `ChatHistoryCache` (`insert`, `markDeleted`, `noteEpoch`, `compact`, `drop`), `MyGroupsStore` (`apply`,
  `replace`, `remove`, `noteMessage`), `UnreadCenter` (`markUnread`, `markRead`), `InboxStore.apply`,
  `ChangeTracker.recordChange` on both trackers (since 2026-12-12, Phase 4, on a third as well, `coachChanges`,
  while one was handed over: once per coaching row someone else posted into a room that is not open and, since
  2026-12-13, once per row nobody posted, `ChatMessage.isUnprompted`, whoever it is named for; `UnreadCenter.markUnread`
  follows the same rule),
  `ErrorCenter.report(.sessionExpired)`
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
  debug for renewal scheduling, unsubscribes, jittered resubscribes, ignored and superseded events and, since
  2026-12-12 (Phase 4), "A <kind's wire name> row in group <id> marked the coaches' lists stale", one per change
  recorded on `coachChanges` (the kind and the group's id; nothing of the row). Tests pin these as
  count plus fragment [`RealtimeSessionController+Connection.swift`, `RealtimeSessionController+Routing.swift`].

- **2026-12-24, the last polish.** `removeGroupLocally(_:reason:)` calls `onRoomRemoved` with the group id after the cache dropped the room,
  whichever way the caller left it [`lily/Core/Realtime/RealtimeSessionController+Routing.swift:RealtimeSessionController.removeGroupLocally`].
- Log lines since 2026-12-26: debug "Subscription confirmed for the open room <id>; reading what it missed",
  debug "Group <id> is watched by a screen", info "Chat reconnecting in <n>s (no endpoint)", warning
  "No endpoint after <n> reconnects; waiting for the next foreground" (the token's sentence is unchanged).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Realtime`; an unknown
  membership change kind is pinned by `RealtimeMembershipChangeRoutingTests`; the room endings by
  `lilyTests/GroupChats/GroupChatRoomTests`: `endingARoomLocallyClosesItsOpenChatAndDropsItEverywhere`,
  `aRoomMineListsAgainIsNoLongerEnded`, `endingARoomNobodyHasOpenOnlyDropsIt`)
- A coaching row for a room that is not open (2026-12-12, Phase 4), under the same command:
  `lilyTests/Realtime/RealtimeCoachingRowRoutingTests.swift`, suite `RealtimeCoachingRowRoutingTests`, five tests
  over `RealtimeHarness` (`lilyTests/Support/RealtimeHarness.swift`, which hands the controller its
  `coachChanges`) and the mock transport. `aPacksRowForARoomThatIsNotOpenMarksTheCoachesListsStaleOnce` (a
  `pack_update` from the other person: the counter at 1, the room unread, the tournaments' counter untouched,
  one debug line mentioning `pack_update`, `group d1` and `coaches`),
  `aSessionsRowsCountAsAPacksAndAMessageDoesNot` (two words, a `booking_requested` and a `booking_update`: the
  counter at 2, two debug lines), `theCallersOwnRowMarksNothingStale` (the counter at 0 and no dot),
  `aPacksRowForTheOpenRoomIsCountedByItsChatAlone` (a chat open on the room: the counter at 1, "once, not
  twice", and no line of the controller's) and `withoutACounterTheRowStillLandsAndLightsItsDot` (`coachChanges
  = nil`: the row reaches its consumer, the dot is lit, nothing is recorded or logged). The open room's side is
  `PackUpdateRowTests.aRowThatArrivesInTheOpenConversationMarksTheCoachesListsStale`
  (`lilyTests/Chat/PackUpdateRowTests.swift`). That the composition root hands the coaches' own counter over
  (`wireBookingNotices()`): `AppDependenciesPackNoticeTests.theOpenerAndTheCounterAreTheCoachesOwn`
  (`lilyTests/App/AppDependenciesPackNoticeTests.swift`; [`../../App/EGM.md`](../../App/EGM.md)). Not pinned by
  a test: a coaching row that arrives for `lastOpenRoomID`, and an end-to-end read of the Coaching pane after a
  withdrawn request's row arrived. After the
  review's fixes of the evening of 2026-12-12 nothing could be run on a simulator: the tree compiles for all
  three targets and lints, and the unit and UI numbers are owed (`docs/notes/coaches.md`, "Phase 4",
  Verification).
- A row nobody posted (2026-12-13), under the same command: `lilyTests/Realtime/RealtimeUnpromptedRowRoutingTests.swift`,
  suite `RealtimeUnpromptedRowRoutingTests`, four tests (superseded 2026-12-15: three, under the names of
  the last item here; of the four names that follow only the first stands) over `RealtimeHarness` and the
  mock transport, each a `booking_update` row for a conversation that is not open:
  `aLapsesRowInTheCallersNameIsUnreadAndMarksTheCoachesListsStale` (event `expired`, sent as the caller: the dot
  lit, the counter at 1), `aRowOfWhatTheCallerDidIsStillNoNews` (`cancelled` in the caller's name: no dot, the
  counter at 0), `aWithdrawalsRowInTheCallersNameIsTheirOwnDoingAndNoNews` (`withdrawn` in the caller's name: the
  same) and `aWithdrawalsRowFromTheOtherPersonIsUnreadAndMarksTheCoachesListsStale` (`withdrawn` from the other
  person: the dot lit, the counter at 1). What a row says of itself is pinned in the chat's suites
  (`BookingExpiredRowTests.theRowStandsInTheBookersNameAndIsNobodysPost`,
  `BookingWithdrawnRowTests.theRowIsTheBookersOwnPostAndNotNobodys`, `lilyTests/Chat/`). Not pinned by a test: an
  `expired` row that arrives for `lastOpenRoomID`. A mock run cannot show any of this: the mock chat adds a
  lapse's row when the conversation is read and posts nothing on the live channel
  ([`../../Features/Chat/Implementations/EGM.md`](../../Features/Chat/Implementations/EGM.md)). No run of this
  suite is recorded here.
- The same rule, pinned so that it fails without its guard (2026-12-15, the last wave), under the same
  command. Nothing in the routing changed: the guard in
  `[lily/Core/Realtime/RealtimeSessionController+Routing.swift:RealtimeSessionController.applyMessage]` is the
  one of 2026-12-13. Of the four tests of that date three passed with the guard removed, by the second-look
  review's finding (N3 of `LAST-FIX-BRIEF.md`). `RealtimeUnpromptedRowRoutingTests` has three tests now, and
  each ends on the lapse:
  `aLapsesRowInTheCallersNameIsUnreadAndMarksTheCoachesListsStale` (unchanged);
  `whatTheCallerDidIsNoNewsWhereTheLapseInTheirNameIs` (a `cancelled` row in the caller's name: no dot, the
  counter at 0; then an `expired` row in the same name: the dot lit, the counter at 1), in the place of
  `aRowOfWhatTheCallerDidIsStillNoNews`; and `aWithdrawalIsNewsToTheCoachAloneWhereTheLapseIsNewsToBoth` (a
  `withdrawn` row from the other person is news to the coach; in the caller's name it is none, and the
  `expired` row that follows is), in the place of `aWithdrawalsRowInTheCallersNameIsTheirOwnDoingAndNoNews`
  and `aWithdrawalsRowFromTheOtherPersonIsUnreadAndMarksTheCoachesListsStale`. So each fails where a row in
  the caller's name is never news, and the two that begin with the caller's own act fail where every row is.
  Still not pinned: an `expired` row that arrives for `lastOpenRoomID`. That the suite fails without the
  guard is its own comment's claim and was not tried here; no run of it is recorded here.

- **2026-12-24, the last polish.** `ChatViewModelHeldSendTests.leavingTheRoomDuringTheWaitSendsNothingMore`;
  `ChatViewModelDeadEndTests.aRoomTheSenderIsOutOfTakesTheBubbleWithIt`.
- 2026-12-25: `DeletedQuoteTests.aLiveDeleteOfAMessageNotHeldMarksTheQuoteTheNoteAndThePin`.
- 2026-12-26: `RealtimeFeedTests`, `RealtimeFirstConnectTests`, `RealtimeWatchedRoomTests`; changed:
  `RealtimeSessionControllerTests.aSignedInUserWithoutATokenStaysDisconnected`,
  `RealtimeReconnectTests.aChangedUserStartsTheTokenlessReconnectBudgetOver`, `RenewalDelayTests`.
- 2026-12-26 (part 11): `RealtimeLateDeliveryTests`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `applyMembershipChange` records no group change for a `joined` whose room Mine already holds as the caller's
  (the echo of a join this device made, or one a load answered): the epoch is still noted and the subscriptions
  reconciled, with one debug line "is in Mine already; no reload asked for". A `joined` for a room Mine does not
  hold as the caller's, a role change and an unknown kind mark Mine stale as before
  [`lily/Core/Realtime/RealtimeSessionController+Routing.swift:RealtimeSessionController.isEchoOfAJoinMineShows`].
  Tests (unrun): `RealtimeConversationRoutingTests.theEchoOfAJoinMineAlreadyShowsAsksForNoReload`,
  `.aJoinOfARoomMineHoldsWithoutTheCallerStillMarksMineStale`.
