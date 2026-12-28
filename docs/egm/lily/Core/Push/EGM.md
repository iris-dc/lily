# Push

Source: `lily/Core/Push/`

## Overview

Push notifications for game and match reminders and, since 2026-12-07 (slice Y5 of the coaches plan), for a
booking's updates and its reminder. `PushCoordinator` keeps Laurel's device registry in step with this
device (`PUT`/`DELETE` through `DeviceRepository`), asks for the permission at the right moment (after the user
committed to a game, through `PushOptIn`), and opens the event, the match or the booking's session (its page
over its pane on the Coaches tab since 2026-12-11) behind a tapped
notification. A registration is
repeated only when the token, the user or the app's language changed or the last one is older than
`AppConfig.Push.reregisterInterval`, and is undone before a sign-out while the Bearer is still sent. Failures are
logged, never shown. The system calls (`UNUserNotificationCenter`, APNs registration) sit behind `PushRegistrar`, so
the `-mock-events` run never meets the permission alert.

Since 2026-12-12 (Phase 4, session packs) the coordinator also opens what is behind a tapped notification about
a pack of sessions: the pane the pack stands on for its reader, through a second opener it is handed,
`PackNoticeOpening`. Such a push goes out under the bookings' kind `booking_update` with a `packId` and no
`bookingId`; the payload's reader makes it `PushTap.pack(id:role:)` ([`Models/EGM.md`](Models/EGM.md)). No kind,
no mute and nothing of the registration changed.

The corrections of 2026-12-13 changed no code of the coordinator: the pushes of a request that lapsed or was
taken back, of a proposed time taken back and of a pack request taken back are `booking_update` pushes with a
`bookingId` or a `packId` and the side, so their taps open what a booking's or a pack's tap opens
([`Models/EGM.md`](Models/EGM.md), same date).

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/inbox-people-and-push.md`, the entry of that
date) a tapped notification joins the launch's session check before it opens anything. A tap can open the app, and the
first frame then stands on the session the device remembers, which the check against the pool may yet end or replace:
opened before the check, the screen was read for a session about to end and could land after the shell was reset for
whoever came next, or was left under the tab a restored session starts on. The two openers the coordinator is given
(the game's and the tournament's) also hold the shell's place check now, so what they fetch opens, and a failure is
reported, only for the caller who tapped (`PlaceKeeping`, `lily/Core/Navigation/Interfaces`). `PushCoordinator.swift`
alone changed in this directory.
Since 2026-12-25 (review findings LF-05 and XE-05, the app's half of JE-08; the record:
`docs/notes/inbox-people-and-push.md`, the entry of that date) what a session's end does about the device is a
file of its own, `PushCoordinator+SessionEnd.swift`, which holds the `SessionObserver` conformance. However a
session ends, the system is told to deliver nothing more to the app and what it delivered is removed; a removal
the backend did not hear of is kept as owed (`OwedDeviceRemoval`, [`Models/EGM.md`](Models/EGM.md)) and paid by
that account's next session on this phone, or struck when its token is registered again. `PushRegistrar` gained
the two system calls ([`Interfaces/EGM.md`](Interfaces/EGM.md)).

## Interface

- Children: [Interfaces](./Interfaces/EGM.md) (`DeviceRepository`, `PushRegistrar`, `PushOptIn`, `PushSyncing`),
  [Models](./Models/EGM.md) (`DeviceRegistrationPayload`, `LastDeviceRegistration`, `PushAuthorization`,
  `PushRegistrationError`, `PushEnvironment`, `NotificationKind`, `PushTap`, `PushPayload`),
  [Implementations](./Implementations/EGM.md)
  (`SystemPushRegistrar`, `RemoteDeviceRepository`, `PushEventRelay`, the mocks).
- `@Observable final class NotificationPreferences` (main-actor,
  `lily/Core/Push/NotificationPreferences.swift:NotificationPreferences`, 2026-11-26): the push kinds this device
  muted — `private(set) var mutedKinds: Set<NotificationKind>`, `init(defaults: UserDefaults)` (reads
  `AppConfig.Push.mutedKindsKey`, unknown kinds dropped), `isEnabled(_:)`, `set(_:enabled:)` (persists),
  `mutedWireNames: [String]` (sorted, what the registration payload carries). The mute is per device, like the system
  permission; the backend stores it on the device row and its push sender honours it, so the inbox item still lands.
  The two booking kinds of 2026-12-07 (`booking_update`, `booking_reminder`) are muted, stored and registered like
  the first three; nothing in this class names a kind.
- `final class PushCoordinator: SessionObserver, PushOptIn, PushSyncing` (main-actor): `private(set) var registered: LastDeviceRegistration?`,
  `private(set) var pendingTap: PushTap?`;
  `init(registrar: any PushRegistrar, devices: any DeviceRepository, preferences: NotificationPreferences, identity: any IdentityProvider, opener: EventOpener, tournamentOpener: TournamentOpener, relay: PushEventRelay = .shared, defaults: UserDefaults, appVersion: AppVersion = .current(), languageCode: @escaping () -> String, sleep: @escaping Sleep = systemSleep, logger: any Logging, now: @escaping () -> Date = { .now })` (since 2026-12-18, the fixes before the merge, `confirmSession: @escaping () async -> Void` stands between `identity` and `opener`; the entry of that date)
  [`lily/Core/Push/PushCoordinator.swift:PushCoordinator`].
- `var bookingNotices: (any BookingNoticeOpening)?` (2026-12-07, slice Y5): where a tapped booking notification
  leads. It is a settable property, not an `init` parameter, because the coaches collaborators are built after the
  coordinator; the composition root sets it once in `AppDependencies.wireBookingNotices()`
  (`lily/App/AppDependencies+Coaches.swift:wireBookingNotices`), and the protocol lives with the feature
  (`lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening`)
  [`lily/Core/Push/PushCoordinator.swift:PushCoordinator.bookingNotices`].
- `var packNotices: (any PackNoticeOpening)?` (2026-12-12, Phase 4): where a tapped notification about a pack of
  sessions leads. A settable property for the same reason, set beside `bookingNotices` in
  `AppDependencies.wireBookingNotices()` to `AppDependencies.packNotices`
  (`lily/App/AppDependencies+PackNotices.swift:AppDependencies.packNotices`), which is the object
  `bookingNotices` is set to; the protocol is
  `lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening`
  ([`../../Features/Inbox/Interfaces/EGM.md`](../../Features/Inbox/Interfaces/EGM.md))
  [`lily/Core/Push/PushCoordinator.swift:PushCoordinator.packNotices`].
- `func sync() async` (every shell sync for a signed-in user), `func offerReminders() async`,
  `func handleTap(_ tap: PushTap)`, `func openPendingTap() async`, `func sessionWillEnd() async`,
  `func sessionWillEndWithoutNetwork() async`, `func sessionDidEnd()`
  [`lily/Core/Push/PushCoordinator.swift:PushCoordinator.sync()`].
- `PushCoordinator.init` (2026-12-18, the fixes before the merge): `confirmSession: @escaping () async -> Void` after
  `identity`, the launch's check of the cached session against the pool, which a tap waits for; stored private. The
  composition root passes `{ await sessionController.restore() }` through `PushDependencies`, whose own `init` gained
  the same parameter after `identity` and which builds the two openers with one place keeper
  (`AppDependencies.makePlaces(identity:navigation:logger:)`) [`lily/Core/Push/PushCoordinator.swift:PushCoordinator`;
  `lily/App/AppDependencies+Push.swift:PushDependencies`; `lily/App/AppDependencies.swift:AppDependencies`].
  `handleTap(_:)` and `openPendingTap()` keep their signatures; `pendingTap` is now a notification tapped and not
  opened yet: it waits for the session check, and then for a user.
- Since 2026-12-25: `final class PushCoordinator: PushOptIn, PushSyncing`, with
  `extension PushCoordinator: SessionObserver` in `lily/Core/Push/PushCoordinator+SessionEnd.swift`
  (`sessionWillEnd()`, `sessionWillEndWithoutNetwork()`, `sessionDidEnd()`, signatures unchanged). Stored and
  internal for that file: `registrar`, `devices`, `identity`, `defaults`, `sleep`, `logger`, `now`;
  `private(set) var registration: Task<Void, Never>?` (the round in flight); `var pendingTap: PushTap?` (set by
  the tap, dropped by the session's end); `var isSilenced: Bool` (the system was told to deliver nothing and has
  not been asked for a token since); `func store(_ registration: LastDeviceRegistration?)`
  [`lily/Core/Push/PushCoordinator.swift:PushCoordinator`].
- Since 2026-12-25, in the session end's file: `func silenceDevice()`,
  `func removeOwedDevices(of userID: String, keeping live: String?) async`,
  `func noteOwed(token: String, by userID: String)`, `func strikeOwed(token: String)`,
  `func owesRemoval(of token: String, byOtherThan userID: String?) -> Bool`
  [`lily/Core/Push/PushCoordinator+SessionEnd.swift:PushCoordinator.silenceDevice()`].
- `func sync() async` (2026-12-25): on every shell sync, whoever is in the app; what it does for a signed-in
  user and with nobody signed in is under Invariants [`lily/Core/Push/PushCoordinator.swift:PushCoordinator.sync()`].

- **2026-12-26** (the sweep after a sign-out everywhere). `DeviceRepository.unregisterAll(before moment: Date) async throws`
  (`DELETE /api/me/devices?before=<ISO-8601 instant>`, `204`: the caller's devices last registered before the
  instant) [`lily/Core/Push/Interfaces/DeviceRepository.swift:DeviceRepository`];
  `protocol DeviceSweepDebts: AnyObject` with `owedDeviceSweep(of userID: String) -> Date?` (when the account's
  sessions were ended everywhere, `nil` when no sweep is owed) and
  `settleDeviceSweep(of userID: String, endedAt moment: Date)` [`lily/Core/Push/Interfaces/DeviceSweepDebts.swift:DeviceSweepDebts`];
  `PushCoordinator.init` takes `sweeps: (any DeviceSweepDebts)? = nil` after `devices`
  [`lily/Core/Push/PushCoordinator.swift:PushCoordinator.init`].

## Invariants

- `init` loads `registered` from `defaults.data(forKey: AppConfig.Push.lastRegistrationKey)` (JSON) and installs
  itself as `relay.tapHandler` (the relay is not stored), so a tap held by the relay before the composition root existed is delivered at once
  [`PushCoordinator.swift:PushCoordinator.init`, `PushCoordinator.swift:PushCoordinator.loadRegistration(from:)`].
- `sync()` registers only when `identity.currentUserID` is set, `registrar.authorization()` is `.authorized`, and the
  system has not refused a token in this process (`tokenRefused`); each skip is a debug line
  [`PushCoordinator.swift:PushCoordinator.sync()`].
- `offerReminders()` asks only when signed in and the authorization is `.notDetermined`; a grant calls `sync()` at
  once; the system remembers the answer, so later calls are no-ops [`PushCoordinator.swift:PushCoordinator.offerReminders()`].
- One registration in flight: a `sync()` made meanwhile joins the running `registration` task
  [`PushCoordinator.swift:PushCoordinator.register(for:)`].
- A registration is skipped when `registered.isCurrent(token:userID:locale:now:within: AppConfig.Push.reregisterInterval)`.
  The payload is `platform: AppConfig.Push.platform`, `environment: .current` (sandbox for Debug and Staging,
  production for Release), `appVersion: appVersion.headerValue`,
  `locale: languageCode()`. The answer is stored only if `identity.isStillCaller(userID, orDrop:)` still holds. A
  `PushRegistrationError.refused` sets `tokenRefused` for the rest of the process; a cancellation is silent; any other
  failure is a warning [`PushCoordinator.swift:PushCoordinator.performRegistration(for:)`].
- `handleTap` keeps the tap in `pendingTap` and opens it in a task when a user is signed in (superseded 2026-12-18,
  the fixes before the merge: the task first joins the launch's session check, whoever the device remembers, and opens
  the tap after it; the entry of that date); `openPendingTap` needs a
  signed-in user, clears the tap, and opens `.event` through `opener.open(eventID:from: "a notification")` and `.match`
  through `tournamentOpener.open(tournamentID:matchID:from:)` [`PushCoordinator.swift:PushCoordinator.handleTap(_:)`, `PushCoordinator.swift:PushCoordinator.openPendingTap()`].
- A `.booking(id:role:)` tap (2026-12-07) goes through `bookingNotices?.open(for: role, bookingID:, from: "a
  notification")`, the same opener the inbox's booking card and the conversation's request card use, so the three
  land alike: since 2026-12-11 on the session's own page, over the Coaching pane for the coach and over My
  sessions for the booker (`AppNavigation.showCoaches(_:pushing:)`; the pane alone before)
  ([`../../Features/Coaches/Services/EGM.md`](../../Features/Coaches/Services/EGM.md)). The role handed on is
  the payload's `recipientRole`, for the pushes of a new time and of a session's notes too (2026-12-12, Phase 3:
  they are `booking_update` pushes and changed nothing here); the inbox's card differs from a notification in
  this alone since 2026-12-12, reading the caller's side off the two parties its notice names, which a push
  payload does not carry
  ([`../../Features/Inbox/ViewModels/EGM.md`](../../Features/Inbox/ViewModels/EGM.md)). It waits for a signed-in
  user like a reminder's tap. While `bookingNotices` is `nil` the tap is cleared and opens nothing; the composition
  root always sets it. In a build without the coaches feature no `.booking` tap reaches the coordinator
  (`PushPayload.tap(from:coaches:)` answers `nil`), and the opener refuses one that did with the warning "Booking
  <id> not opened from <source>: coaches are switched off in this build"
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener`)
  [`PushCoordinator.swift:PushCoordinator.openPendingTap()`].
- A `.pack(id:role:)` tap (2026-12-12, Phase 4) goes through `packNotices?.open(for: role, packID:, from: "a
  notification")`, the three-argument form, so a tapped notification is news of its pack as the inbox's card
  is: the opener marks everything of coaches stale and lands on the root of the pane of that side, Coaching for
  the coach's side while the caller is a coach and My sessions for everyone else (`AppNavigation.showCoaches(_:)`);
  no page is pushed, since a pack has none, and the landing is the pane and not the pack
  ([`../../Features/Coaches/Services/EGM.md`](../../Features/Coaches/Services/EGM.md),
  [`../../Features/Inbox/Interfaces/EGM.md`](../../Features/Inbox/Interfaces/EGM.md)). The role handed on is
  the payload's `recipientRole`, as for a booking; the inbox's card reads the same field first
  (`PackNoticePayload.side(of:)`), so the two agree wherever the backend names the side. It waits for a
  signed-in user like a reminder's tap. While `packNotices` is `nil` the tap is cleared and opens nothing; the
  composition root always sets it. In a build without the coaches feature no `.pack` tap reaches the
  coordinator, and the opener refuses one that did with the warning "Pack <id> not opened from <source>:
  coaches are switched off in this build" [`PushCoordinator.swift:PushCoordinator.openPendingTap()`].
- `sessionWillEnd()` runs only when a registration is stored or in flight; it awaits the in-flight registration
  (never cancels it, since a cancelled PUT may have landed), then unregisters the set of the token known before and the
  token stored meanwhile; the whole is bounded by `Deadline.within(AppConfig.Push.unregisterTimeout, sleep:, orThrow: .timedOut)`;
  any failure is a warning; the stored registration is cleared regardless
  [`PushCoordinator+SessionEnd.swift:PushCoordinator.sessionWillEnd()`, `PushCoordinator.swift:PushCoordinator.unregister(tokens:)` (gone 2026-12-25: `PushCoordinator+SessionEnd.swift:PushCoordinator.payOwedRemovals(of:keeping:)` pays the removals, see the entry of that date below)].
- `sessionWillEndWithoutNetwork()` (the account-deleted end, the deletion contract) drops the stored registration with
  no network DELETE: the deletion job removed this device's rows with the account, and no live token could carry the
  request [`PushCoordinator+SessionEnd.swift:PushCoordinator.sessionWillEndWithoutNetwork()`].
- `sessionDidEnd()` clears the stored registration and the pending tap [`PushCoordinator+SessionEnd.swift:PushCoordinator.sessionDidEnd()`].
- `handleTap` and the session check (2026-12-18, the fixes before the merge): the tap is logged and kept in
  `pendingTap`, then one task awaits `confirmSession()` and calls `openPendingTap()`, for every tap, whether or not
  the device remembers a user. After the check the tap is opened for whoever is signed in, once: `openPendingTap`
  clears `pendingTap` before it opens, so the shell sync's own call after a restore
  (`lily/Features/Shell/Services/ShellSync.swift`) and the tap's task open it between them one time. Where nobody is
  signed in after the check the tap is kept for the next sign-in; a session the check ended takes the tap with it
  (`sessionDidEnd()` clears it), so nothing is read for the departed user. With the check already answered
  `confirmSession()` returns at once and nothing is waited for. The wait has no bound of its own: it is the session
  check's, as for every load that joins it [`PushCoordinator.swift:PushCoordinator.handleTap(_:)`,
  `PushCoordinator.swift:PushCoordinator.openPendingTap()`, `PushCoordinator+SessionEnd.swift:PushCoordinator.sessionDidEnd()`].
- What the two fetching openers do with a tap (2026-12-18, the fixes before the merge; their code is not this
  directory's): `EventOpener` and `TournamentOpener` take the place before their fetch and ask
  `PlaceKeeping.isStillCaller` after it, so a game or a tournament fetched for a tap opens only for the caller who
  tapped, and one that is gone is not reported to the next person
  [`lily/Features/Events/Services/EventOpener.swift:EventOpener.open(eventID:from:)`;
  `lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)`;
  `lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping`].
- A session's end and the device (2026-12-25). `sessionDidEnd()` notes a registration still stored as owed
  (one that landed after the last word), clears the stored registration and the pending tap, and calls
  `silenceDevice()`: `registrar.stopDelivery()`, `registrar.removeDelivered()`, `isSilenced = true`, one info
  line. It runs at every end (the user's sign-out, an expired session, a cached session the launch's check drops,
  a deleted account) [`PushCoordinator+SessionEnd.swift:PushCoordinator.sessionDidEnd()`,
  `PushCoordinator+SessionEnd.swift:PushCoordinator.silenceDevice()`].
- `sessionWillEnd()` (2026-12-25, superseding the entry above it): runs only with a signed-in user and a
  registration stored or in flight, or a removal that user owes. The stored registration is written as an
  `OwedDeviceRemoval` before any request; inside `Deadline.within(AppConfig.Push.unregisterTimeout, ...)` the
  round in flight is awaited (never cancelled), the registration it may have stored is noted too, and every
  removal the leaving account owes is sent through `devices.unregister(token:)` and struck as it lands. A
  failure or the deadline is the warning "Device unregistration failed, the removal stays owed: <error>"; the
  stored registration is cleared regardless [`PushCoordinator+SessionEnd.swift:PushCoordinator.sessionWillEnd()`].
- `sessionWillEndWithoutNetwork()` (2026-12-25): besides dropping the stored registration it strikes every
  removal the deleted account owed, with no request
  [`PushCoordinator+SessionEnd.swift:PushCoordinator.sessionWillEndWithoutNetwork()`].
- Who pays a removal (2026-12-25): only a session of the account that owes it. `payOwedRemovals(of:keeping:)`
  reads the notes whose `account` is the digest of `userID`, checks `identity.currentUserID == userID` before
  each request (a request goes out as whoever is signed in when it is sent) and stops at the first that is
  not; a landed `DELETE` strikes its note, and clears the stored registration when that held the same token.
  The token the system hands out now (`live`) is never removed: its note is struck when the stored
  registration holds that token, and otherwise left for the registration to settle
  [`PushCoordinator+SessionEnd.swift:PushCoordinator.payOwedRemovals(of:keeping:)`].
- A registration and the removals are one round (2026-12-25): `settle(for:registering:)` runs
  `performRegistration(for:)` when the permission is granted and no token was refused this launch, then
  `removeOwedDevices(of:keeping:)` with the token the registration got from the system (`nil` when none was
  asked or had); a `sync()` made meanwhile joins the round, a sign-out awaits it
  [`PushCoordinator.swift:PushCoordinator.settle(for:registering:)`].
- A registration that lands settles its token (2026-12-25): for its caller it stores the registration and
  strikes every note for that token, whichever account owed it (the backend moves a token to the account that
  registers it); for an account that left meanwhile it stores nothing and notes the token as owed by that
  account [`PushCoordinator.swift:PushCoordinator.register(_:for:)`].
- A registration that fails after the system handed out a token (2026-12-25): when the account left meanwhile
  the token is noted as owed by it (the request may have landed); and while that token is owed a removal by
  an account other than the one signed in, `registrar.stopDelivery()` is called again and `isSilenced` set,
  with the info line "Delivery stopped again: ..."; with nothing owed for the token, or owed only by the
  signed-in account itself (its own row), nothing is stopped
  [`PushCoordinator.swift:PushCoordinator.settleFailedRegistration(of:for:)`].
- `sync()` with nobody signed in (2026-12-25) calls `silenceDevice()` once until a token is next asked for
  (`isSilenced`), and nothing else [`PushCoordinator.swift:PushCoordinator.sync()`].
- The notes (2026-12-25): a JSON array of `OwedDeviceRemoval` under `AppConfig.Push.owedRemovalsKey`; one note
  per token and account; one older than `AppConfig.Push.deviceRowLifetime` is dropped at the next read; an
  unreadable value is discarded with a warning under `.cache`
  [`PushCoordinator+SessionEnd.swift:PushCoordinator.owedRemovals()`].
- The tap kept where nobody is signed in (2026-12-25, a correction of the 2026-12-18 entry's "kept for the
  next sign-in"): no sign-in opens it. `openPendingTap()` is called by the tap's own task and by the launch's
  restore alone; the next session's end drops it.

- **2026-12-26.** A round for a signed-in user starts with `sweepOwedDevices(of:)`: with a ledger that names the time
  the user's sessions were ended everywhere and while that user is the caller, `devices.unregisterAll(before:)`
  is sent with that time before the registration, however much later the round runs, so a device the account
  signed in on since keeps its row; when it lands that debt is settled (`settleDeviceSweep(of:endedAt:)` with
  the time sent), every `OwedDeviceRemoval` of that account noted before that time is struck without a request
  (one noted since is of a device registered since and is paid by its own request later in the round), the
  stored registration of that user is dropped whenever it was made (so the round registers again) and one info
  line is written; a failure writes one warning ("the sweep stays owed"), settles nothing and the round goes
  on; a cancellation is quiet. With no ledger, nobody signed in or another account's debt, nothing is sent
  [`lily/Core/Push/PushCoordinator+SessionEnd.swift:PushCoordinator.sweepOwedDevices(of:)`].
- **2026-12-26.** `RemoteDeviceRepository.unregisterAll(before:)` sends the instant as the query item `before`, to
  the second in UTC (`APIJSONCoding.instantText(_:)`), reads no body (`NoContent`) and falls back to `.unknown`;
  `MockDeviceRepository.unregisterAll(before:)` refuses a guest with `.sessionExpired` and removes the
  registrations last made before the instant, by its own clock (`now`), leaving the ones made since
  [`lily/Core/Push/Implementations/RemoteDeviceRepository.swift:RemoteDeviceRepository.unregisterAll(before:)`,
  `lily/Core/Push/Implementations/MockDeviceRepository.swift:MockDeviceRepository.unregisterAll(before:)`].

## Side Effects

- `UserDefaults` under `AppConfig.Push.lastRegistrationKey`: JSON of `LastDeviceRegistration` set, or the key removed
  [`PushCoordinator.swift:PushCoordinator.store(_:)`].
- Network through `DeviceRepository`: `register(_:)`, `unregister(token:)`
  [`PushCoordinator.swift:PushCoordinator.performRegistration(for:)`, `PushCoordinator+SessionEnd.swift:PushCoordinator.payOwedRemovals(of:keeping:)`].
- System: `registrar.authorization()`, `requestAuthorization()`, `deviceToken()` (the permission prompt and APNs
  registration behind the seam) [`PushCoordinator.swift:PushCoordinator.offerReminders()`].
- Navigation through `EventOpener`, `TournamentOpener` and, for a booking, the injected `BookingNoticeOpening`;
  since 2026-12-12 (Phase 4), for a pack, the injected `PackNoticeOpening`, whose landing also records one
  change on the coach-changes counter (the opener's, not the coordinator's)
  [`PushCoordinator.swift:PushCoordinator.openPendingTap()`].
- Tasks: the `registration` task; `Task { await openPendingTap() }` from `handleTap` (since 2026-12-18, the fixes
  before the merge, that task awaits `confirmSession()` first, and is started for every tap, signed in or not)
  [`PushCoordinator.swift:PushCoordinator.register(for:)`, `PushCoordinator.swift:PushCoordinator.handleTap(_:)`].
- Logging under `.push`: debug "Device not registered: notifications not authorized", "Device not registered: the
  system refused a token this launch", "Device registration still current"; info "Notification permission granted",
  "Notification permission declined", "Notification tapped for <logName>" (for a booking `booking <id> as the
  <role>`, 2026-12-07; for a pack `pack <id> as the <role>`, 2026-12-12, Phase 4), "Device registered for push
  (<environment>, <locale>)", "Device unregistered for push"; warning "Device registration failed", "Device
  unregistration failed" [`PushCoordinator.swift:PushCoordinator`].
- `handleTap` (2026-12-18, the fixes before the merge): one unstructured `Task` per tap, which calls
  `confirmSession()` (the session controller's `restore()`, one check of the pool per process however many join it)
  and then `openPendingTap()`. No new log line: "Notification tapped for <logName>" is written at the tap, before the
  wait [`PushCoordinator.swift:PushCoordinator.handleTap(_:)`].
- Since 2026-12-25: `UserDefaults` under `AppConfig.Push.owedRemovalsKey` (set, or the key removed when
  nothing is owed) [`PushCoordinator+SessionEnd.swift:PushCoordinator.saveOwedRemovals(_:)`]. System, through
  the seam: `registrar.stopDelivery()` and `registrar.removeDelivered()` at every session's end and once a
  launch with nobody signed in; `stopDelivery()` after a failed registration of an owed token. Network:
  `devices.unregister(token:)` also from a signed-in user's `sync()`, for what that account owes. Logging under
  `.push`: debug "Device removal owed until it lands"; info "Device silenced: nothing is delivered or shown
  while nobody is signed in", "Delivery stopped again: the registration failed while the device is owed a
  removal"; warning "Device unregistration failed, the removal stays owed: <error>" (the fragment
  "unregistration failed" is the older line's); under `.cache`: warning "Stored owed device removals
  unreadable, discarding".

- **2026-12-26.** Network: `DELETE /api/me/devices?before=<instant>` through `DeviceRepository.unregisterAll(before:)`
  [`lily/Core/Push/PushCoordinator+SessionEnd.swift:PushCoordinator.sweepOwedDevices(of:)`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Push`)
- The booking tap (2026-12-07): `lilyTests/Push/BookingPushTests.swift`:
  `BookingPushTests.aTappedBookingNotificationOpensItsPane` (the opener is called once with the role, the id and
  the source "a notification", no event is fetched, one info line `tapped for booking <id> as the coach`),
  `BookingPushTests.aTapBeforeTheSessionIsRestoredWaitsForIt`, `BookingPushTests.theTwoKindsAreMutedByTheirWireNames`
  (the two kinds muted, read back by a second `NotificationPreferences` and carried by the next registration);
  and through the composition root, in `lilyTests/App/AppDependenciesCoachNoticeTests.swift`,
  `AppDependenciesCoachNoticeTests.aConversationCarriesTheRequestAndANotificationOpensItsPane` (a booker's tap
  lands on the Coaches tab's My sessions). Without the feature: `CoachesFlagTests.aBookingNotificationAsksForNothing`
  and `aNoticeOpensNothingAndAsksNothing` (`lilyTests/Coaches/CoachesFlagTests.swift`).
- The pack tap (2026-12-12, Phase 4): `lilyTests/Push/PackPushTests.swift`, over `PushHarness` with
  `SpyPackNoticeOpener` (`lilyTests/Support/PackNoticeDoubles.swift`) and `SpyBookingNoticeOpener`:
  `PackPushTests.aTappedPackNotificationOpensItsPane` (the pack opener is called once with the role, the id and
  the source "a notification", as news; the booking opener is not called, no event is fetched, the pending tap
  is cleared, one info line `tapped for pack <id> as the coach`) and
  `PackPushTests.aTapBeforeTheSessionIsRestoredWaitsForIt` (kept in `pendingTap` without a user, opened once
  one is signed in). Through the composition root, in `lilyTests/App/AppDependenciesPackNoticeTests.swift`,
  `AppDependenciesPackNoticeTests.aConversationCarriesThePacksRowsAndATappedNotificationOpensItsPane` (a
  booker's `.pack` tap from another tab lands on the Coaches tab's My sessions and bumps the coach-changes
  counter by one, where the conversation's card before it bumped nothing). The payload's reader is pinned in
  [`Models/EGM.md`](Models/EGM.md). Not pinned: a `.pack` tap while `packNotices` is `nil`, and a `.pack` tap
  in a build without the coaches feature through the coordinator (the opener's refusal is pinned in
  `PackNoticeOpenerTests.withoutTheCoachesTabANoticeOpensNothing`). No push is ever tapped on a simulator (no
  APNs there). Nothing here was run after the review's fixes of the evening of 2026-12-12: no simulator could
  be reached (`docs/notes/build-test-and-simulator.md`, same date); the tree compiles for all three targets and
  lints, and the unit and UI numbers are owed.
- The corrections of 2026-12-13 added no test of the coordinator: the new pushes are pinned at the payload's
  reader alone ([`Models/EGM.md`](Models/EGM.md), same date), which answers the two taps the coordinator already
  opens. Not pinned: such a tap driven through `PushCoordinator` itself.
- A tap at launch (2026-12-18, the fixes before the merge), under `./scripts/ci.sh unit`:
  `lilyTests/Push/PushTapAtLaunchTests.swift`, over `PushHarness`, `SessionHarness` and a `ShellSync`, with the pool's
  answer to the check held back while the notification is tapped. `aTapAtLaunchOpensNothingForASessionTheCheckEnds`
  (signed out, no game fetched, no page on a stack, `pendingTap` cleared, no popup),
  `aTapAtLaunchOpensAfterARestoredSessionTookItsStartTab` (the pool restores another user than the device remembered:
  the game is fetched once and shows on the Chats stack), `aTapAtLaunchOpensOnceForAVerifiedSession` (one fetch, one
  page, one check of the pool) and `aTapAfterTheCheckOpensAtOnceAndWaitsWhereNobodyIsSignedIn`. The openers' caller
  check: `lilyTests/Navigation/AwaitedAnswerCallerTests.swift`,
  `aGameFetchedForAReminderOpensOnlyForTheCallerWhoTapped`, `aGameThatIsGoneIsNotReportedToTheNextCaller` and
  `aTournamentFetchedForAReminderOpensOnlyForTheCallerWhoTapped`. The harness's `confirmSession` answers at once
  unless a test sets it (`lilyTests/Support/PushDoubles.swift`), so the suites above this entry read as they did. No
  push is ever tapped on a simulator. The gate: the merge gate of 2026-12-18.
- A session's end (2026-12-25), under `./scripts/ci.sh unit`: `lilyTests/Push/PushSessionEndTests.swift`
  (nineteen tests over `PushHarness`; a relaunch is a second coordinator over the same defaults):
  `aSignOutWhoseUnregisterFailedStillStopsDeliveryOnTheDevice`, `aSignOutThatUnregisteredOwesNothingAndSilencesTheDeviceToo`,
  `theRemovalIsOwedBeforeItsRequestGoesOut`, `aSignOutKilledMidwayKeepsTheDeviceRegistered`,
  `theMarkNamesNoAccount`, `anAccountThatReturnsPaysWhatItOwes`, `aRemovalThatFailsAgainStaysOwed`,
  `anotherAccountNeverPaysWithItsOwnSession`, `aRegistrationOfTheTokenSettlesWhatWasOwedForIt`,
  `anAccountThatReturnsOnARotatedTokenRemovesTheOldOne`, `nothingIsPaidForAnAccountThatLeftWhileItsRegistrationWasOut`,
  `aRegistrationThatFailsWhileTheDeviceIsOwedStopsDeliveryAgain`,
  `aRegistrationThatFailsForTheAccountThatOwesTheTokenLeavesDeliveryOn`, `aRegistrationThatFailsWithNothingOwedLeavesDeliveryOn`,
  `aRegistrationThatLandsForAnAccountThatLeftIsOwed`, `aRemovalOwedForLongerThanTheBackendKeepsADeviceIsDropped`,
  `aDeletedAccountOwesNothingAnyMore`, `aSignOutPaysWhatTheAccountOwedFromBefore`,
  `aLaunchWithNobodySignedInSilencesTheDeviceOnce`; and `lilyTests/Push/PushEveryEndingTests.swift`,
  `everyWayASessionEndsSilencesTheDeviceAndSettlesOrOwesItsRemoval` (four cases through the real
  `SessionController`: sign-out, expiry, a cached session dropped at launch, a deleted account). Each rule
  was seen red with its line taken out (six runs; `docs/notes/build-test-and-simulator.md`, same date). Not
  pinned, and not seen on a phone: what the system does on `unregisterForRemoteNotifications()` (no APNs on a
  simulator).

- **2026-12-26**, under `./scripts/ci.sh unit`: `lilyTests/Push/PushDeviceSweepTests.swift` (10:
  `anOwedSweepGoesOutBeforeTheRegistrationAndIsSettled`, `theSweepNamesTheTimeTheSessionsEndedHoweverLateItIsPaid`,
  `aCurrentRegistrationIsMadeAgainAfterTheSweep`, `aSweepThatDoesNotLandStaysOwedAndTheRegistrationStillGoesOut`,
  `whatTheAccountOwedForSingleDevicesIsStruckByTheSweep`, `aRemovalOwedSinceTheSessionsEndedIsPaidByItsOwnRequest`,
  `anotherAccountsSweepIsNotThisSessionsToPay` and three more), `lilyTests/Push/DeviceRepositoryTests.swift`
  (`unregisterAllDeletesTheDevicesRouteBeforeTheNamedInstantAndReadsNoBody`,
  `aRefusedSweepFallsBackToUnknownAndAnExpiredSessionIsItself`,
  `theMockSweepsTheDevicesRegisteredBeforeTheInstantAndRefusesGuests`, `aDeviceRowLivesNinetyDaysAsAtTheBackend`).
  Not called: the backend's route.

- **2026-12-26, the low bucket (T3).** A tap opened where the session check left nobody signed in is dropped, not kept:
  `openPendingTap()` clears `pendingTap` first and, with no caller, logs one info line "Notification for
  <target> not opened: nobody is signed in" and opens nothing; a later sign-in is never shown it (a notification
  names no recipient). This supersedes "the tap is kept" in the entries of 2026-12-18 and 2026-12-25
  [`lily/Core/Push/PushCoordinator.swift:PushCoordinator.openPendingTap()`]. Tests (written, unrun):
  `PushCoordinatorTests`, `BookingPushTests`, `PackPushTests`
  (`aTapWithNobodySignedInIsDroppedAndNeverOpenedForTheNextAccount`),
  `PushTapAtLaunchTests.aTapAfterTheCheckOpensAtOnceAndIsDroppedWhereNobodyIsSignedIn`,
  `ShellSyncTests.restoreWithoutASessionDropsTheTap`.
