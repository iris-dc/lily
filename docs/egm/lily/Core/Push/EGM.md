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
  [`PushCoordinator.swift:PushCoordinator.sessionWillEnd()`, `PushCoordinator.swift:PushCoordinator.unregister(tokens:)`].
- `sessionWillEndWithoutNetwork()` (the account-deleted end, the deletion contract) drops the stored registration with
  no network DELETE: the deletion job removed this device's rows with the account, and no live token could carry the
  request [`PushCoordinator.swift:PushCoordinator.sessionWillEndWithoutNetwork()`].
- `sessionDidEnd()` clears the stored registration and the pending tap [`PushCoordinator.swift:PushCoordinator.sessionDidEnd()`].
- `handleTap` and the session check (2026-12-18, the fixes before the merge): the tap is logged and kept in
  `pendingTap`, then one task awaits `confirmSession()` and calls `openPendingTap()`, for every tap, whether or not
  the device remembers a user. After the check the tap is opened for whoever is signed in, once: `openPendingTap`
  clears `pendingTap` before it opens, so the shell sync's own call after a restore
  (`lily/Features/Shell/Services/ShellSync.swift`) and the tap's task open it between them one time. Where nobody is
  signed in after the check the tap is kept for the next sign-in; a session the check ended takes the tap with it
  (`sessionDidEnd()` clears it), so nothing is read for the departed user. With the check already answered
  `confirmSession()` returns at once and nothing is waited for. The wait has no bound of its own: it is the session
  check's, as for every load that joins it [`PushCoordinator.swift:PushCoordinator.handleTap(_:)`,
  `PushCoordinator.swift:PushCoordinator.openPendingTap()`, `PushCoordinator.swift:PushCoordinator.sessionDidEnd()`].
- What the two fetching openers do with a tap (2026-12-18, the fixes before the merge; their code is not this
  directory's): `EventOpener` and `TournamentOpener` take the place before their fetch and ask
  `PlaceKeeping.isStillCaller` after it, so a game or a tournament fetched for a tap opens only for the caller who
  tapped, and one that is gone is not reported to the next person
  [`lily/Features/Events/Services/EventOpener.swift:EventOpener.open(eventID:from:)`;
  `lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)`;
  `lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping`].

## Side Effects

- `UserDefaults` under `AppConfig.Push.lastRegistrationKey`: JSON of `LastDeviceRegistration` set, or the key removed
  [`PushCoordinator.swift:PushCoordinator.store(_:)`].
- Network through `DeviceRepository`: `register(_:)`, `unregister(token:)`
  [`PushCoordinator.swift:PushCoordinator.performRegistration(for:)`, `PushCoordinator.swift:PushCoordinator.unregister(tokens:)`].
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
