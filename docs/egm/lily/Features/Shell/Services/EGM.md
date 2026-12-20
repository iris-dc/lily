# Shell: Services

Source: `lily/Features/Shell/Services/`

## Overview

Two app-lifetime services and one renderer behind the shell. `ShellLists` owns the Home and Explore list view models
and, since 2026-12-06 (slice Y2 of the coaches plan), Find's coaches so a tab never opens
empty (each starts from its disk snapshot) and clears them when the session ends. `ShellSync` runs the per-user work
once per scene phase and user in a load-bearing order: the session check against the pool, then the interests check
(2026-12-01: ahead of everything else; the check of a registration on the landing is waited for, so the run knows
whether the interests page is up before anything loads; 2026-12-02: an account that existed and signs in starts no
check and costs no request here), the account, the realtime connection, the caller's groups, the inbox, the block
list, the caller's bookings and own coach (2026-12-06, while `AppConfig.FeatureFlags.coaches` is on), then the push
offer and
registration, with Explore's loads alongside; the two permission alerts (the position Explore's lists ask for, the
notifications offer) wait for the interests page to close instead of landing on top of it. Since 2026-12-19, in a
build with Premium, a run ends with the caller's Premium (`PremiumSettling`: the state once a session, then the
purchases the store holds), and the two alerts wait for the Premium welcome offer too (`ShellSync.Premium`,
`entryIsCovered`).
Both classes are main-actor isolated by the app target's default and depend on collaborators injected by
`AppDependencies`. `TabBadgeRenderer` (2026-11-12) draws the Chats tab's unread count for `MainTabView` — the iOS 26
floating bar honours only a label's title and `UIImage` and never moves its own badge — composited into the glyph
image, cached per count and colour (the in-bar capsule overlay was reverted 2026-11-22; the composite is the one
badge on every width, and `TabBarBareCircle` keeps the minimized circle's mirror plain by `isComposite` identity).

Files: `lily/Features/Shell/Services/ShellLists.swift`, `lily/Features/Shell/Services/ShellSync.swift`,
`lily/Features/Shell/Services/TabBadgeRenderer.swift` and, since 2026-12-18,
`lily/Features/Shell/Services/HomeLoads.swift`.

Since 2026-12-18 (the fix wave before `staging` was merged into `main`) a third app-lifetime service,
`HomeLoads`: what Home reads when it shows, run in a task of its own so that an occasion which follows another
takes none of the first one's reads down.

## Interface

- `[ShellLists.swift:ShellLists]`: `final class ShellLists: SessionObserver` (the protocol is declared in
  `lily/Core/Auth/Interfaces/SessionObserver.swift` with `sessionDidEnd()` required and `sessionDidRestore()` and
  `sessionDidSignIn(overShell:isNewAccount:)` defaulted). Stored: `let homeEvents: EventListViewModel`, `let homeTournaments: TournamentListViewModel`,
  `let exploreEvents: EventListViewModel`, `let discover: DiscoverGroupsViewModel`,
  `let exploreTournaments: TournamentListViewModel`, `let coaches: CoachListViewModel` (2026-12-06; Find's
  coaches, [Coaches ViewModels](../../Coaches/ViewModels/EGM.md)).
- `[ShellLists.swift:ShellLists.init]`:
  `init(homeEvents:homeTournaments:exploreEvents:discover:exploreTournaments:coaches:)` stores the six view models.
- `[ShellLists.swift:ShellLists.loadExploreIfStale]`: `func loadExploreIfStale() async` runs Explore's three
  position-first loads concurrently.
- `[ShellLists.swift:ShellLists.sessionDidEnd]`: `func sessionDidEnd()` calls `clear()` on all six view models.
- `[ShellSync.swift:ShellSync]`: `final class ShellSync`; `init(session: SessionController, me: MeStore, realtime:
  RealtimeSessionController, myGroups: MyGroupsStore, inbox: InboxStore, blocks: BlockListStore, push: PushCoordinator,
  lists: ShellLists, interests: InterestsPrompt, coaching: Coaching)` (the prompt is
  `lily/Features/Interests/State`, 2026-12-01; `coaching` 2026-12-06). Since 2026-12-19 a last parameter,
  `premium: Premium? = nil`: `nil` in a build without Premium (`AppConfig.FeatureFlags.premium`; the composition
  root's `shellPremium`). An active run that was not cancelled ends its per-user steps with
  `offerPushThenSettlePremium()`: `offerAndRegisterPush()`, then `premium?.store.settle()` and
  `premium?.welcome?.dropIfMember()`, before `await explore` (`ShellSyncPremiumTests`, `ShellSyncWelcomeTests`);
  a background run settles nothing.
- `[ShellSync.swift:ShellSync.Premium]` (2026-12-19): `struct Premium { let store: any PremiumSettling; var
  welcome: (any WelcomeOffering)? }`, Premium behind its two protocols
  ([Premium Interfaces](../../Premium/Interfaces/EGM.md)): the caller's state and purchases, and the welcome
  offer that may cover the entry after the interests page; the composition root passes `premium.store` and
  `premium.welcome`. Private `entryIsCovered: Bool`, `interests.isDue || premium?.welcome?.isDue == true`: a
  page drawn over the shell at its entry is up.
- `[ShellSync.swift:ShellSync.Coaching]` (2026-12-06): `struct Coaching { let bookings: any BookingsStore; let
  coach: any CoachProfileStore }`, the caller's side of the coaches feature behind its two store protocols
  ([Coaches Interfaces](../../Coaches/Interfaces/EGM.md)); the composition root passes `myBookings` and `myCoach`.
- `[ShellSync.swift:ShellSync.restore]`: `func restore() async` awaits `session.restore()` then `push.openPendingTap()`.
- `[ShellSync.swift:ShellSync.run]`: `func run(active: Bool, user: AuthUser?) async`, the per-phase sync chain;
  private `enter(active:) async -> Bool` (the session check, then the interests prompt's `refresh()`; false when the
  run was cancelled meanwhile), `loadBlocksThenCoaching()` (2026-12-06: the block list, then the caller's bookings
  and own coach), `offerAndRegisterPush()` (the permission offer unless the interests page is due, then the
  registration) and `loadExploreIfStale(active:)`; private `holdsPushOffer`, whether a run reached its push step
  under the interests page and left the offer for the page's closing (since 2026-12-19 both read
  `entryIsCovered`: the interests page or the Premium welcome offer).
- `[ShellSync.swift:ShellSync.interestsDidSettle]`: `func interestsDidSettle(active: Bool) async` (2026-12-01),
  called by `AppRootView` when the interests page goes, with whether the scene is out of the background: starts
  Explore's loads, which the page held, and makes the permission offer a run held back, if one did; does nothing
  when not active. Since 2026-12-19 the root calls it when the last page over the entry has gone, the interests
  page or the welcome offer that follows it; the name stayed.
- `[TabBadgeRenderer.swift:TabBadgeRenderer]`: `final class`. `static func label(for count: Int) -> String` — the
  count, or "99+" above `DesignTokens.TabBar.badgeCountCap`. `func icon(symbol: String, count: Int, glyphColor:
  UIColor, badgeColor: UIColor) -> UIImage?` — the symbol's glyph (built at `DesignTokens.TabBar.badgeGlyphPointSize`
  and `symbolWeight`, tinted `glyphColor`) with the count's capsule over its top-right corner
  (`DesignTokens.TabBar.badgeCenterOffset`), or `nil` at a count of zero or less. `func isComposite(_ image:
  UIImage?) -> Bool` (2026-11-22) — whether an image is one of the cached composites, by instance or by backing
  `CGImage` (bridging may rewrap): the circle guard's identity rule (`TabBarBareCircle`), never matching a plain
  or foreign glyph, which is what keeps its re-apply from looping.
- `[HomeLoads.swift:HomeLoads]` (2026-12-18): `final class HomeLoads`; `init(session: SessionController, lists:
  ShellLists, myGroups: MyGroupsStore, bookings: any BookingsStore)`; `func loadIfStale(for occasion: some
  Hashable) async`. One for the app's lifetime, `AppDependencies.homeLoads`
  (`lily/App/AppDependencies+Shell.swift:AppDependencies.makeHomeLoads()`); one caller, `HomeView`'s
  `.task(id: loadKey)` ([Views](../Views/EGM.md)).

## Invariants

- `[ShellLists.swift:ShellLists.loadExploreIfStale]`: `exploreEvents.loadIfStaleNearTheUser()`, the Discover load and
  the tournaments load run as three `async let` children and are all awaited; Discover loads only `if
  AppConfig.FeatureFlags.groups`, the tournaments only `if AppConfig.FeatureFlags.tournaments`.
- `[ShellLists.swift:ShellLists.sessionDidEnd]`: every list is cleared on session end so one account's lists never show
  for the next; the comment notes the snapshot store is registered after this observer and sweeps what clearing wrote.
- `[ShellLists.swift:ShellLists.coaches]` (2026-12-06): Find's list is owned here like the others, but nothing in
  this directory loads it: `loadExploreIfStale()` leaves it alone, so a user who never opens the Coaches tab costs
  no request. The tab's root loads it when it first shows ([Coaches Views](../../Coaches/Views/EGM.md)), and from
  the second launch on the tab opens on the last answer kept on the device. It is cleared with the session; its
  filter stays (the view model's rule).
- `[ShellSync.swift:ShellSync.run]`: order is fixed: `enter(active:)` (`session.restore()`, then, active only,
  `interests.refresh()`), then `async let explore`, `me.loadIfNeeded()` (active only),
  `realtime.setDesired(active:user:)`, `myGroups.loadIfStale()`, `inbox.loadIfStale()`, `loadBlocksThenCoaching()`
  (`blocks.loadIfNeeded()`, then the coaching loads; each
  active only), then `offerAndRegisterPush()` (active only: `push.offerReminders()` unless the interests page is due,
  then `push.sync()`), then (2026-12-19, in a build with Premium) `premium?.store.settle()` and `premium?.welcome?.dropIfMember()`, then `await explore`. The file's comment gives the reasons: the interests check ahead of all
  of it (whether the page is up is known before anything loads or asks for a permission, and the rest of the run
  goes on under it), the account before the connection (the endpoint comes from `me`), the connection before Mine (a connection
  that opens reloads Mine), the inbox after Mine, the block list after the inbox.
- `[ShellSync.swift:ShellSync.enter]`: `interests.refresh()` runs before the account, the connection and Explore's
  loads start. It waits only for the check a registration on the landing started (the prompt bounds that by
  `AppConfig.Interests.entryCheckDeadline`), so the run sees the check's answer; in every other case it returns at
  once and the run is not held. The profile read is started alongside only while a first-frame page is up that the
  backend has not confirmed (a launch into the cached session of an account that registered on this device and has
  not closed the page); for anyone else nothing is started (2026-12-02: an account that existed and signed in, a
  guest who registered inside the shell, a restored session, a launch with no page to raise), so the interests cost
  such a run no request `[lily/Features/Interests/State/InterestsPrompt.swift:refresh]`. A run cancelled during the
  session check or the interests check returns false, so it loads nothing.
- `[ShellSync.swift:ShellSync.loadBlocksThenCoaching]` (2026-12-06): `blocks.loadIfNeeded()` first, then, only
  while `AppConfig.FeatureFlags.coaches` is on and the run was not cancelled, `coaching.bookings.loadIfStale()` and
  then `coaching.coach.loadIfStale()`, one after the other with a cancellation check between. Like every load of
  the chain it runs on an active run alone and after the session check; the two stores answer a guest without a
  request and clear themselves when the session ends ([Coaches State](../../Coaches/State/EGM.md)).
- `[ShellSync.swift:ShellSync.offerAndRegisterPush]`: every run that reaches the push step sets `holdsPushOffer` to
  `interests.isDue` (`entryIsCovered` since 2026-12-19, below); while it is due the run skips `push.offerReminders()`, so a new account's first screen is never
  the permission alert on top of the interests page; `push.sync()` still runs.
  `[ShellSync.swift:ShellSync.interestsDidSettle]` makes the held offer (`push.offerReminders()`, which itself asks
  only a signed-in user whose authorization is undetermined and registers the device on a grant) once `AppRootView`
  reports the page gone, whether it was closed or left with a sign-out, and clears the flag; a page closed before
  the run reached its push step held nothing, so the closing asks nothing and the run makes the offer itself: the
  user is asked once either way. `interestsDidSettle(active: false)`, a page that went while the app was in the
  background, starts nothing and leaves the flag: the next active run loads Explore and, its push step reading
  `interests.isDue` afresh, makes the offer.
- `[ShellSync.swift:ShellSync.run]`: `guard !Task.isCancelled else { return }` sits between every step (inside
  `enter(active:)` too, between the session check and the interests check and after it) and `guard
  !Task.isCancelled, active` before the push steps, so a cancelled run never applies a stale phase; the check before
  `setDesired` keeps a stale run from reopening a connection the background run closed. An early return also cancels
  the `explore` child.
- `[ShellSync.swift:ShellSync.run]`: an inactive run (`active == false`) only verifies the session and tells the realtime
  connection to close; every load is skipped, the interests check with them.
- `[ShellSync.swift:ShellSync.loadExploreIfStale]`: `guard active, session.state != .signedOut, !interests.isDue else
  { return }` (`!entryIsCovered` since 2026-12-19, below), read after `session.restore()` and the interests check, so a signed-out visitor on the landing loads
  nothing and asks for no position, and neither does a run under the interests page (the position alert would land
  on it); `interestsDidSettle(active:)` starts those loads through the same guard when the page goes, so a page
  that went with a sign-out starts none.
- `[ShellSync.swift:ShellSync.run]`: every run first joins `session.restore()`, so nothing loads for a user the pool
  has not confirmed.
- `[TabBadgeRenderer.swift:TabBadgeRenderer.icon]`: `nil` for `count <= 0` (the caller keeps the plain template
  label); the capsule is `badgeHeight` tall and never narrower than it is tall, so a single digit reads as a circle;
  the canvas grows by one symmetric inset around the glyph, so the bar, centring the image, keeps the glyph where
  the template one sits; the composite is `.alwaysOriginal` (a template would tint the badge with the glyph); one
  image per `(symbol, text, colours)` is rendered, then answered from the cache, which the count cap bounds. (The
  2026-11-17 pinned-right-edge growth and circle-fit scan were reverted 2026-11-19 with the owner-tuned offset.)
- `[HomeLoads.swift:HomeLoads.loadIfStale(for:)]` (2026-12-18): the reads run through a `SingleFlight` keyed
  by the occasion, then the position is asked in the caller's own task. Asked again for the same occasion
  while its reads are out, the call shares them; asked for another, it waits them out and reads for that one
  after, each list and store deciding by its own rules what is stale by then. Why: Home asks on every
  occasion it has (a new caller, a game, a tournament or a booking changed elsewhere), and one occasion often
  follows another before the first one's reads have answered. Run in the view's own task, a list's read was
  cancelled with its occasion and ended with nothing, and the read the next occasion asked for was dropped
  while the cancelled one was still on its way out: the list kept its old rows, or its wait, until some
  later occasion [`lily/Features/Shell/Services/HomeLoads.swift:HomeLoads.loadIfStale(for:)`].
- `[HomeLoads.swift:HomeLoads.load]` (2026-12-18): `session.restore()` first, then `guard HomeContent(for:
  session.state) == .overview`: a guest asks for nothing, and nothing is asked before the pool confirmed the
  cached user. The four reads are `async let` children: `lists.homeEvents.loadIfStale()`,
  `myGroups.loadIfStale()` behind `AppConfig.FeatureFlags.groups`, `lists.homeTournaments.loadIfStale()` behind
  `.tournaments` and `bookings.loadIfStale()` behind `.coaches`, so the screen's wait lasts one round trip
  and not four. They are what `HomeView.loadIfStale` ran until then [`lily/Features/Shell/Services/HomeLoads.swift:HomeLoads.load()`].
- `[HomeLoads.swift:HomeLoads.loadPositions]` (2026-12-18): the position the cards say their distance from is
  asked after the reads and outside their flight, guarded by `!Task.isCancelled` and by the overview. It may
  wait on a first fix, or on the permission's prompt, for seconds; inside the flight it held the next
  occasion's reads back that long. In the caller's task it ends with the occasion that asked
  [`lily/Features/Shell/Services/HomeLoads.swift:HomeLoads.loadPositions()`].
- A read that outlives its caller tells nobody of its failure (2026-12-18). The reads are no longer cancelled
  with the view, so one can fail after its caller signed out; the two list view models drop that failure
  (`docs/egm/lily/Features/Events/ViewModels/EGM.md`, `docs/egm/lily/Features/Tournaments/ViewModels/EGM.md`,
  same date), and their answers for a departed caller were dropped already.
- `[ShellSync.swift:ShellSync.offerPushThenSettlePremium]` (2026-12-19): the run's last steps for the caller, on
  an active run alone: `offerAndRegisterPush()`, a cancellation check, then `premium?.store.settle()`, then
  `premium?.welcome?.dropIfMember()`, and only then `await explore`. Premium comes last because nobody waits for
  it: the store reads the caller's state once a session (and again once the record on file ran out, since the
  merge review of 2026-12-20 only where no purchase is owed: a renewal the device holds is claimed instead, and
  its answer is the state) and hands the backend the purchases the App Store holds for them
  ([Premium State](../../Premium/State/EGM.md)); it never throws and raises no popup. The welcome is told right
  after, with no check between the two: who is a member is known by then, and a member is owed no welcome offer:
  what was kept for the next launch goes, and the page that is up too, unless they subscribed on it
  ([Premium State](../../Premium/State/EGM.md)). An offer that covered the entry and is dropped this way stops
  being due, and the root reports the entry clear as it does for a closed page (`interestsDidSettle(active:)`).
  Without `premium` (a build without the feature) the step is skipped.
- `[ShellSync.swift:ShellSync.entryIsCovered]` (2026-12-19): the two places that asked `interests.isDue`
  above ask this instead: `offerAndRegisterPush()` sets `holdsPushOffer` to it, and `loadExploreIfStale(active:)`
  guards on it, also when `interestsDidSettle(active:)` calls it. So Explore's loads, with the position alert
  they may raise, and the notifications offer wait for the welcome offer as they wait for the interests page,
  and start when the root reports the entry clear (`ShellSyncWelcomeTests.thePermissionOfferWaitsForTheWelcomeOfferToClose`).
  `enter(active:)` is unchanged: only the interests check is waited for, and the welcome offer is read, never
  refreshed. `settle()` is not held back by the offer: the state is read under it.

## Side Effects

- Network and state through collaborators, in `[ShellSync.swift:ShellSync.run]`: `session.restore()` (the Cognito
  check), `interests.refresh()` (waits for a landing registration's check, which may raise the interests page the
  root then draws, or, while a first-frame page is up and the profile is not loaded, starts a `GET /api/profile`
  read through `ProfileStore` alongside; nothing for an account that is not being asked), `me.loadIfNeeded()`,
  `realtime.setDesired(active:user:)`
  (opens or closes the realtime connection),
  `myGroups.loadIfStale()`, `inbox.loadIfStale()`, `blocks.loadIfNeeded()`, `coaching.bookings.loadIfStale()` and
  `coaching.coach.loadIfStale()` (2026-12-06; the caller's bookings and own coach, each a request only when stale
  and signed in), `push.offerReminders()` (may show the
  notification permission prompt; skipped while the interests page is due), `push.sync()` (device registration), and
  `lists.loadExploreIfStale()` (skipped while the interests page is due). Since 2026-12-19 both are also skipped
  while the Premium welcome offer is due, and an active run in a build with Premium ends with
  `premium.store.settle()`: through `PremiumStore`, one `GET /api/me/premium` a session and another once the
  record on file ran out with no purchase owed (2026-12-20), a read of what the App Store holds on the device,
  and one `POST /api/me/premium/apple` per purchase of the caller's that is owed (the record does not reflect
  it, no claim of it is out, and the backend did not take it in this session); nothing for a guest. The
  `dropIfMember()` that follows makes no request: for a member it may save the welcome's pending snapshot as
  false and log one line, the conformer's (`PremiumWelcome`).
- `[ShellSync.swift:ShellSync.interestsDidSettle]`, when active: `lists.loadExploreIfStale()` (asks for the position
  and may hit the backend), and `push.offerReminders()` when a run held the offer (may show the notification
  permission prompt, and registers the device on a grant).
- `[ShellSync.swift:ShellSync.restore]`: `push.openPendingTap()` may navigate to the screen a tapped notification
  named.
- `[ShellLists.swift:ShellLists.loadExploreIfStale]`: `loadIfStaleNearTheUser()` on the three Explore view models (each
  asks for the position and may hit the backend when its content is stale).
- `[ShellLists.swift:ShellLists.sessionDidEnd]`: mutates the six view models (`clear()`); any snapshot writes are theirs.
- `[TabBadgeRenderer.swift:TabBadgeRenderer.composite]`:
  UIKit drawing only (`UIGraphicsImageRenderer`, `UIImage(systemName:)`); no network, disk or `UserDefaults` access.
- No logging is done in these files.
- `[HomeLoads.swift:HomeLoads.loadIfStale(for:)]` (2026-12-18): `SingleFlight.run` runs the reads in a task of
  its own (`lily/Core/Concurrency/SingleFlight.swift`); the requests are the lists' and the stores'
  (`GET /api/events?scope=joined`, the caller's groups, their tournaments, `GET /api/me/bookings`, each only
  when stale); `loadUserLocation()` on the two Home lists may raise the system's location prompt. The class
  logs nothing and keeps no state but the flight [`lily/Features/Shell/Services/HomeLoads.swift:HomeLoads`].

## Verification

- `HomeLoads` (2026-12-18): `lilyTests/Shell/HomeLoadsTests.swift` (suite `HomeLoadsTests`):
  `anOccasionReadsTheCallersListsAfterTheSessionCheck`, `anOccasionThatFollowsAnotherTakesDownNoReadThatIsOut`
  (the games being read still answer by the one request made for them, and the bookings are read again for
  the change), `aReadThatFailsAfterItsCallerSignedOutIsToldToNobody`,
  `anOccasionDoesNotWaitForThePositionOfTheOneBefore`, `theSameOccasionAskedAgainSharesTheReads`. Not pinned: a
  caller who changes while the reads are out and then answers successfully (the lists' own suites pin that a
  departed caller's answer is dropped). The merge gate of 2026-12-18.
- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites are `lilyTests/Shell/ShellListsTests.swift`,
  `lilyTests/Shell/ShellSyncTests.swift`, `lilyTests/Shell/ShellSyncExploreTests.swift`,
  `lilyTests/Shell/ShellSyncInterestsTests.swift` (a landing registration's check waited for before the account, a
  run cancelled during it loading nothing, Explore's loads and the permission offer held back until the page closes
  — `aNewAccountSeesThePageBeforeEitherPermissionAlert` —, the offer made once whether the page closed before or
  after the push step, a page closed in the background left to the next active run, a sign-in that raises no page
  (a registration inside the shell, an account that existed) running as usual with no profile request —
  `aSignInThatRaisesNoPageRunsAsUsual(isNewAccount:)` —, no alert after a sign-out under the page, nothing asked on
  a background run), `lilyTests/Shell/ShellSyncCoachingTests.swift` (2026-12-06: an active run loads the caller's
  bookings and own coach once, after the session check; a background run loads neither) and
  `lilyTests/Shell/TabBadgeRendererTests.swift`). `ShellListsTests` also pins that Find's list is not asked at
  launch and that the session's end clears it (`theSessionEndingClearsFindsCoaches`).
- Premium (2026-12-19): `lilyTests/Shell/ShellSyncPremiumTests.swift`, two suites over
  `lilyTests/Support/PremiumDoubles.swift` (`SpyPremiumSettling`, `StubWelcomeOffering`). `ShellSyncPremiumTests`:
  `anActiveRunSettlesPremiumOnce`, `aBackgroundRunSettlesNothing`. `ShellSyncWelcomeTests`:
  `thePermissionOfferWaitsForTheWelcomeOfferToClose` (with the offer due a run asks for no notification
  permission and loads none of Explore's lists; once it is no longer due, `interestsDidSettle(active: true)`
  asks once and loads them; the run told the welcome once, `dropCount == 1`). `ShellSync.make`
  (`lilyTests/Support/ShellDoubles.swift`) takes `premium:` and builds a sync without it by default. Not pinned:
  that `settle()` runs after the push step and before Explore's loads are awaited, that `dropIfMember()` comes
  after `settle()`, and a run cancelled between the push step and Premium.
