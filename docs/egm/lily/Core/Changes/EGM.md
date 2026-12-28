# Changes

Source: `lily/Core/Changes/`

## Overview

The rules every cached backend answer follows: when content can be reused and when it must be fetched again
(`ContentFreshness`), the app-wide change counters a list compares itself against (`ChangeTracker`), what a list screen
shows for a given state (`ListState`), where something read once stands without what it carries (`LoadPhase`), and
the load bookkeeping the app-lifetime stores share (`StoreLoader`: freshness,
one request at a time through `SingleFlight`, answers for a departed caller dropped, failures reported). The snapshot
layer that keeps a list's last answer on the device is in `Interfaces/` and `Implementations/`.

Since 2026-12-12 (Phase 4 of the coaches round, session packs) a load through `StoreLoader` can be made
`quietly`: a read made for a title's number, or beside a screen that shows something else, is logged as every
load is and reports nothing to the popup. Its failure is kept and told once by the store's next call that is not
quiet, unless a load answered first. Both entry points take the flag, off by default, so every store that
existed before reads as it did. One store passes it on, the packs' (`MyPacksStore`,
[`../../Features/Coaches/State/EGM.md`](../../Features/Coaches/State/EGM.md)), which has a loader per side
(superseded 2026-12-15: the bookings' and the own-coach stores pass it on too; see the next paragraph).

Since 2026-12-15 (the last fix wave of the corrections round of 2026-12-13) a screen that read quietly and
tells what the failure means itself can take the kept failure from the loader, which then tells it by no
later call (`takeUntoldFailure()`). Why: Activity reads the caller's bookings and own coach quietly and raises
its own popup for a failed read; the stores kept that failure for their next call that was not quiet, which
told it a second time. Besides the packs' store, `MyBookingsStore` and `MyCoachStore` pass `quietly` on and
hand `takeUntoldFailure()` through their protocols (`BookingsStore`, `CoachProfileStore`;
[`../../Features/Coaches/State/EGM.md`](../../Features/Coaches/State/EGM.md),
[`../../Features/Coaches/Interfaces/EGM.md`](../../Features/Coaches/Interfaces/EGM.md)); the one caller is
`SessionHistoryReader` ([`../../Features/Profile/Implementations/EGM.md`](../../Features/Profile/Implementations/EGM.md)).

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/coaches.md`, the entry of that date) the
directory also holds `AppStays`: a count of the times the app went to the background, which names the stay the app is
in now. What reaches the backend while the app is away reaches a screen by no notice, so a copy read in an earlier
stay is older than the app's last return. A screen stamps what it reads with the stay it asked in, and one that writes
on a copy holds the stamp against the stay it is in. What was wrong: a session's page, My sessions and the Coaching
pane wrote the caller's word (a cancel, a decline, an approval, an answer to a new time) on a booking as it stood
before the app was last away. The count is this directory's; the rule that reads it is the coaches'
(`BookingWordGating`, [`../../Features/Coaches/Interfaces/EGM.md`](../../Features/Coaches/Interfaces/EGM.md)).

## Interface

- `ContentFreshness` (`lily/Core/Changes/ContentFreshness.swift:ContentFreshness`): `nonisolated struct: Equatable, Sendable`;
  `init(staleAfter: TimeInterval, retryAfterFailure: TimeInterval)`, `static let standard` (from
  `AppConfig.Lists.staleAfter` and `retryAfterFailure`); `loadFailed: Bool`, `hasLoaded: Bool` (the instant itself is private);
  `mutating recordSuccess(at:version:userID:position: Coordinate? = nil)`, `recordFailure(at:version:userID:)`,
  `acknowledge(version:)`, `acknowledge(version:after:)`, `reset()`; `isWaitingToRetry(now:version:userID:) -> Bool`,
  `decision(now:version:userID:position: = nil) -> LoadDecision` (the one `switch` of `StoreLoader` and of the two list view models, which pass the position their request carries), `stalenessReason(now:version:userID:position:) -> String?`,
  `positionReason(for:) -> String?`. Nested `LoadDecision`: `.waitAfterFailure`, `.fresh`, `.stale(reason: String)`.
- `ChangeTracker` (`lily/Core/Changes/ChangeTracker.swift:ChangeTracker`): `@Observable final class`;
  `private(set) var version = 0`; `recordChange()` increments it. One instance per kind of data, shared through `AppDependencies`.
- `ListState` (`lily/Core/Changes/ListState.swift:ListState`): `nonisolated enum` `.loading`, `.empty`, `.failed`,
  `.content`; `init(isInitialLoad: Bool, isEmpty: Bool, loadFailed: Bool)`.
- `LoadPhase` (`lily/Core/Changes/LoadPhase.swift:LoadPhase`, 2026-12-10): `nonisolated enum: Hashable, Sendable`
  `.waiting` (nothing to draw yet), `.arrived` (it is drawn), `.gone` (no longer there to be had), `.failed` (the
  read failed with nothing to draw in its place). The one name for the state of something read once, without
  what it carries; it replaced the load-phase enum each feature declared (2026-12-10). Each owner maps its own
  state to it in a computed `phase`: `GroupLoaderViewModel`, `EventLoaderViewModel`, `UserProfileViewModel`,
  `ActivityViewModel`, `TournamentDetailViewModel`, `GroupChatInviteLinkViewModel`,
  `JoinGroupChatViewModel.State` and `CandidateListContent`.
- `StoreLoader` (`lily/Core/Changes/StoreLoader.swift:StoreLoader`): `@Observable final class`;
  `init(noun: String, category: LogCategory, identity: any IdentityProvider, errorCenter: ErrorCenter, logger: any Logging, now: @escaping () -> Date, version: @escaping () -> Int)`;
  `isLoading`, `loadFailed`, `hasLoaded`; `loadIfStale(fetch:apply:) async`, `reload(fetch:apply:) async`,
  `acknowledge(version:)`, `acknowledge(version:after:)` (both hand over to `ContentFreshness`), `reset()`.
  Since 2026-12-12 (Phase 4) the two loads are `loadIfStale<Fetched>(quietly: Bool = false, fetch: @escaping ()
  async throws -> Fetched, apply: @escaping (Fetched) -> Void) async` and `reload<Fetched>(quietly: Bool = false,
  fetch:apply:) async` (`StoreLoader.swift:StoreLoader.loadIfStale`, `StoreLoader.reload`); a call written
  without the flag is the call it was. The failure a quiet load kept (`untold`, with the caller it was made for)
  is private and `@ObservationIgnored`: no screen reads or draws from it. Since 2026-12-15:
  `@discardableResult func takeUntoldFailure() -> (any Error)?` (`StoreLoader.swift:StoreLoader.takeUntoldFailure`),
  which hands that failure over, once, to a screen that tells it itself.
- Children: [Interfaces](./Interfaces/EGM.md), [Implementations](./Implementations/EGM.md).
- `AppStays` (`lily/Core/Changes/AppStays.swift:AppStays`, 2026-12-18, the fixes before the merge): `@Observable final
  class`; `private(set) var current = 0`, the stay the app is in; `func appWentToBackground()` adds one. One instance
  for the app's lifetime, `AppDependencies.stays` (`lily/App/AppDependencies.swift:AppDependencies.stays`), handed to
  the bookings store and read by the rule for a word on a booking
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.bookingWords`).
- `View.countsStays(_ stays: AppStays) -> some View` (`lily/Core/Changes/AppStays.swift:View.countsStays`, 2026-12-18,
  the fixes before the merge): tells `stays` each time the scene reaches the background, through the private
  `StayCounter` modifier, which reads `\.scenePhase`. It stands once, on the root view
  (`lily/App/AppRootView.swift:AppRootView`).

- `ReadStamp` (`lily/Core/Changes/ReadStamp.swift:ReadStamp`, 2026-12-25, review findings XB-05 and LE-03): `nonisolated
  struct: Equatable, Sendable` of `version: Int` (a `ChangeTracker` count), `stay: Int` (`AppStays.current`) and
  `at: Date`; `staleness(at current: ReadStamp, staleAfter: TimeInterval = AppConfig.Lists.staleAfter) -> String?`
  (`ReadStamp.swift:ReadStamp.staleness`). What a screen's copy of one thing was read for; the one user is the
  tournament detail ([`../../Features/Tournaments/ViewModels/EGM.md`](../../Features/Tournaments/ViewModels/EGM.md)).

## Invariants

- `ContentFreshness.stalenessReason` answers, in order: `"never loaded"` (or `"retry after failure"` when a load failed
  before any success), `"changed elsewhere"` when the version moved, `"caller changed"`, `"retry after failure"`,
  `"older than TTL"` once `staleAfter` has passed, then the position reason. `positionReason` is never a reason before
  the first load; it compares `Coordinate.coarse` values and says `"position became known"` or `"position changed"`
  (`ContentFreshness.swift:stalenessReason`, `positionReason(for:)`).
- `isWaitingToRetry` is true only while `loadFailed`, the failed attempt's version and caller are unchanged, and less
  than `retryAfterFailure` has passed; a change elsewhere or a new caller lifts the cooldown. `recordSuccess` clears the
  failure and stores the version and caller taken before the request, so a change mid-flight makes the answer stale
  (`ContentFreshness.swift:isWaitingToRetry`, `recordSuccess`).
- `acknowledge(version:)` stamps the content as current for `version` whatever it had loaded before.
  `acknowledge(version:after:)` is for the one change that moved the counter from `previous` to `version`: it stamps
  the content only when the loaded version is `previous`, so content that was already behind (a change recorded
  elsewhere and not read yet, or nothing loaded at all) stays stale and the next `decision` still answers
  `"changed elsewhere"` or `"never loaded"`. Whoever records a change for its own write on the counter it is
  judged by takes the counter before and after and calls this one. The callers, by rule (the entry named
  `MyBookingsStore.apply` as "its one caller" and said the coach's save "records nothing" until 2026-12-26;
  neither was so by then):
  - an own write on the judged counter, the feature's shared one: `MyBookingsStore.apply(_:)`, and
    `MyPacksStore.apply(_:)` and `countSession(_:was:sentAfter:recordedAfter:)`
    (`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.apply`,
    `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.apply`, `MyPacksStore.countSession`);
  - an own write on a private counter while a read of the same thing may be out: `MyCoachStore` is judged by a
    counter of its own (`ownChanges`, since 2026-12-08). Its save and its photo writes first call the plain form
    with the version taken before the write was sent, since the answer is the whole coach as the backend held
    it then, and then record the write on `ownChanges` and call this form: a read that left before the write
    and answers after it is dropped and runs once more, and with none out the store stays current. The usual
    invitation's save, whose answer is one field, records and calls this form alone
    (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save`,
    `lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.writePhotos`,
    `lily/Features/Coaches/State/MyCoachStore+Invitation.swift:MyCoachStore.saveInvitation`);
  - a view model's own write, on its own `ContentFreshness`: `CoachingDashboardViewModel.write(on:_:)` calls
    this form only when its write moved the shared counter by exactly one, so a change that arrived while the
    write was out is still owed a read
    (`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.write`).
  A new store copies the rule that fits its counter, never "the plain form alone" for a write a read can
  overtake (`ContentFreshness.swift:acknowledge(version:after:)`, `StoreLoader.swift:acknowledge(version:after:)`).
- `ListState`: `.content` whenever not empty; else `.loading` during the initial load; else `.failed` when the load
  failed, else `.empty`. A failed reload keeps what is on screen (`ListState.swift:init(isInitialLoad:isEmpty:loadFailed:)`).
- `LoadPhase` carries no rule: the mapping from a state is its owner's, and an owner that can never be gone never
  answers `.gone`. What a screen's fades are keyed by (`arrivalFade(on:)`, `LoaderScreen`), so it names the state
  and never the content: something read again in place keeps its phase (`LoadPhase.swift:LoadPhase`).
- `StoreLoader`: a guest (`identity.currentUserID == nil`) is asked nothing. `loadIfStale` switches on
  `freshness.decision`; `reload` always runs, keyed by user id in `SingleFlight` (the same user joins the flight, another
  user waits it out). An answer whose caller is no longer current is dropped (`IdentityProvider.isStillCaller`). If
  `version()` moved while the request was out, the answer is still applied and the load runs exactly once more inside the
  same flight, so `isLoading` stays true through the repeat. A cancellation is logged at debug and neither recorded nor
  reported; any other failure is recorded, logged at error under `category` and reported
  (`StoreLoader.swift:loadIfStale`, `reload`, `loadOnce`).
- `StoreLoader`, a quiet load (2026-12-12, Phase 4). A load made `quietly` is every other load in what it asks,
  records and logs: the same freshness decision and cooldown, the same flight, the failure recorded and logged
  at error under `category`, `loadFailed` set. The one difference is the popup: its failure is not reported but
  kept, one at a time, with the user id it was made for (`StoreLoader.swift:StoreLoader.loadOnce`). A failure
  of a load that is not quiet is reported at once and leaves nothing kept; an answer, quiet or not, clears what
  was kept; so does `reset()` (`StoreLoader.swift:StoreLoader.reset`). The repeat that follows a version moved
  mid-flight is as quiet as the load it repeats.
- `StoreLoader`, who tells a kept failure (2026-12-12, Phase 4; since 2026-12-15 a kept failure can also be
  taken by the screen that asked, after which no call tells it: see the next item). A call that is not quiet
  tells it, once, in two places: `loadIfStale` when the decision is `.waitAfterFailure` (the cooldown keeps it from asking, and it
  still says why nothing is there), and `reload` after its flight, which covers both a call that asked for
  itself (what it met is what is told, since a failure of its own was reported and cleared the kept one) and a
  call that joined a quiet load in flight (`SingleFlight` runs one request; the joiner is looking, so it tells
  what that load met). A quiet call never tells. The kept failure is told only to the caller it was made for
  and only while the telling task is not cancelled: a screen dismissed meanwhile is told nothing and the
  failure waits for the next call; another user's call does not get it, and that user's own load, once it
  answers or fails loudly, clears it (`StoreLoader.swift:StoreLoader.tellUntoldFailure`). `.fresh` tells
  nothing: content that is fresh has no failure kept, because an answer cleared it.
- `StoreLoader`, a kept failure taken (2026-12-15). `takeUntoldFailure()` returns the failure a quiet load
  kept and clears it, so neither `loadIfStale` inside the wait after a failure nor `reload` after its flight
  has anything left to tell. It answers `nil`, and leaves what is kept as it is, where nothing is kept or
  where what is kept was made for another user than `identity.currentUserID` (a guest included): a failure
  is handed only to the caller it was kept for. A failure that was reported, one an answer cleared and one a
  `reset()` forgot are not kept, so they are not handed over; a second take answers `nil`. Taking changes
  nothing else: `loadFailed` stays set and the wait after a failure runs on, so the list still says its last
  read failed and the next `loadIfStale` inside the wait asks nothing (`lily/Core/Changes/StoreLoader.swift:StoreLoader.takeUntoldFailure`).
- `AppStays` (2026-12-18, the fixes before the merge). Only the background counts: `StayCounter` calls
  `appWentToBackground()` when the scene's phase becomes `.background` and for no other phase. While the scene is
  merely inactive (Control Centre, a system alert, the app switcher's peek) the app keeps its realtime connection and
  hears what changes, so no stay is counted and nothing is read for it. The count only grows and is never reset, a
  sign-out included: it is held against a stamp, never read as a number of anything. `AppStays` reads nothing and asks
  nothing itself; what a copy from an earlier stay costs (one read of the booking before a word is written on it) is
  its readers' rule (`lily/Core/Changes/AppStays.swift:AppStays`, `StayCounter`;
  `lily/Features/Coaches/Implementations/BookingWordGate.swift:BookingWordGate.standing`).
- Why the count stands on the root view (2026-12-18, the fixes before the merge): the scene's phase is read there for
  the app's whole life. A page under a pushed one, or under a sheet, is told nothing by its own view (SwiftUI runs no
  `onChange` for a page under a pushed chat), so a page that counted the app's leaving itself would never hear of one
  that happened while it was covered, and would take its old copy for fresh on the way back
  (`lily/Core/Changes/AppStays.swift:View.countsStays`).

- **2026-12-25.** A copy stamped with a `ReadStamp` is owed a read at `current` when, in this order, the change
  count differs ("changed elsewhere"), the stay differs ("read before the app's last return"), or `current.at` is
  `staleAfter` or more after the stamp's `at` ("older than TTL"); else `staleness` is `nil`
  (`ReadStamp.swift:ReadStamp.staleness`). The type asks nothing by itself and runs no timer: a screen holds its
  stamp against the stamp of the occasion it is asked on.

## Side Effects

- `ErrorCenter.report(_:)` on a failed, non-cancelled load; the `apply` closure runs on the main actor with the fetched
  value (`StoreLoader.swift:loadOnce`).
- Spawned work: `SingleFlight.run` (`lily/Core/Concurrency/SingleFlight.swift`) runs the fetch in its own task.
- Logging: `.cache` debug for the reuse, reload, not-retrying and version-moved decisions; `category` debug for a
  cancelled load and error for a failed one (`StoreLoader.swift`). `ChangeTracker` and `ContentFreshness` log nothing.
- Observable state: `ChangeTracker.version`; `StoreLoader.isLoading`, `loadFailed`, `hasLoaded`.
- A quiet load (2026-12-12, Phase 4) calls `ErrorCenter.report(_:)` never; the call that tells its failure later
  calls it once, with the error the quiet load met, and logs one line at debug under `category`: `Telling the
  failure a quiet load of <noun> kept`. The error line of the failed load itself (`Loading <noun> failed:
  <error>`, at error) is written when it fails, quiet or not, so a failure nobody is ever told of is still in
  the log (`StoreLoader.swift:StoreLoader.loadOnce`, `StoreLoader.tellUntoldFailure`). Nothing of it is kept on
  disk or outlives the loader.
- `takeUntoldFailure()` (2026-12-15) reports nothing and asks nothing. When it hands a failure over it logs
  one line at debug under `category`: `The failure a quiet load of <noun> kept was taken by the screen that
  tells it`; when it answers `nil` it logs nothing (`lily/Core/Changes/StoreLoader.swift:StoreLoader.takeUntoldFailure`).
- `AppStays` (2026-12-18, the fixes before the merge): `appWentToBackground()` writes the observed `current`;
  `countsStays(_:)` installs one `onChange(of: scenePhase)` on the view it modifies. No network, disk, timers, tasks
  or logging (`lily/Core/Changes/AppStays.swift:AppStays`, `StayCounter`).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Changes`).
- `acknowledge(version:after:)` is pinned through the one store that calls it:
  `CoachesFreshStampTests.theBookingsStoreStillReadsAChangeRecordedBeforeItsOwnWrite`; the plain form as the own-coach
  store's save uses it by `theOwnCoachStoreIsCurrentAfterItsSaveButForAChangeRecordedWhileItWasOut`
  (`lilyTests/Coaches/CoachesFreshStampTests.swift`). Under `lilyTests/Changes` the plain form has
  `ContentFreshnessTests.acknowledgingAVersionKeepsTheContentFresh` and
  `StoreLoaderTests.acknowledgeKeepsTheContentFreshAndResetForgetsIt`; the `after:` form has no case there.
- `LoadPhase` has no suite of its own; each mapping is pinned in its owner's suite
  (`GroupLoaderViewModelTests`, `EventLoaderViewModelTests`, `UserProfileViewModelTests`, `ActivityViewModelTests`,
  `TournamentDetailPreviewTests`, `GroupChatInviteLinkViewModelTests`, `JoinGroupChatViewModelTests`,
  `CandidateListContentTests`).
- The quiet load (2026-12-12, Phase 4; ten tests since 2026-12-15, see the next item): `StoreLoaderQuietTests`
  in `lilyTests/Changes/StoreLoaderQuietTests.swift`, eight tests over a real `StoreLoader` and `ErrorCenter` with `FakeIdentityProvider`, `SpyLogger` and
  `RequestHold`, counting the popup by its `Presenting error` line: `aQuietFailureIsLoggedAndReportsNothing`
  (`loadFailed` set, one error line mentioning the noun and `failed`, no popup; a second quiet call inside the
  cooldown asks nothing and stays quiet), `theNextCallThatIsNotQuietTellsTheFailureOnce` (told while the
  cooldown keeps it from asking, and not a second time), `aFailureThatWasReportedIsNotToldAgain`,
  `anAnswerLeavesNothingToTell`, `aReloadThatFailsAgainTellsItsOwnFailureOnce` (the later failure is the one on
  the popup, one report), `aCallThatJoinsAQuietLoadTellsItsFailure` (one fetch, one report),
  `aResetForgetsTheFailureNobodyWasToldOf` and `anotherCallerIsNotToldTheFirstOnesFailure`. Not pinned by a
  test: the debug line of the telling, that a cancelled task tells nothing and leaves the failure for the next
  call, and the quiet repeat after a version moved mid-flight. The store that passes the flag on and the screens
  that choose it are pinned in their own suites (`MyPacksStoreTests`, `CoachingPaneReadsTests`,
  `CoachSchedulePackReadTests`; [`../../Features/Coaches/State/EGM.md`](../../Features/Coaches/State/EGM.md),
  [`../../Features/Coaches/ViewModels/EGM.md`](../../Features/Coaches/ViewModels/EGM.md)). After the review fixes
  of the evening of 2026-12-12 nothing could be run on a simulator (`docs/notes/build-test-and-simulator.md`,
  same date): the tree compiles for all three targets and lints, and the unit and UI numbers of Phase 4 are
  owed.
- The kept failure taken (2026-12-15): `StoreLoaderQuietTests` gained
  `aFailureTheAskingScreenTookIsToldByNoLaterCall` (the failure handed over once, the debug line counted by
  its noun and "taken by the screen", a later call that is not quiet inside the wait asking nothing and
  raising no popup, `loadFailed` still set) and `nothingIsTakenThatIsNotKeptForTheCaller` (nothing after a
  failure told aloud, nothing for another user, the failure still there for the user it was kept for). Through
  the real stores: `ActivitySessionsRetryTests.tryAgainAsksForTheCallersBookingsInsideTheWaitAfterAFailure`
  (a loud `loadIfStale` of the bookings store after Activity's popup raises no second one) and
  `aFailedReadOfTheOwnCoachRaisesOnePopupAndTheRetryAsksAgain` (the same for the own-coach store), in
  `lilyTests/Profile/ActivitySessionsRetryTests.swift`. Not pinned by a test: a take by a guest.
- `AppStays` (2026-12-18, the fixes before the merge) has no suite of its own under `lilyTests/Changes`; it is pinned
  through its readers, under `./scripts/ci.sh unit`. The count as a stamp: `BookingWordGateTests`,
  `MyBookingsStoreRereadTests`, `SessionPageReturnTests` and `CoachingDashboardWordTests` (`lilyTests/Coaches`), which
  call `appWentToBackground()` themselves. The modifier, hosted on a phone's screen over `CoachesRootHost`
  (`lilyTests/Support/CoachesRootHost.swift`, which mounts `countsStays` as the root view does):
  `SessionPageReturnHostedTests.thePageReadsOnceWhenTheAppComesBackFromTheBackground` (inactive and back: no read and
  `current` 0; the background: `current` 1 and nothing read while away; back: one read) and
  `aPageUnderAChatWhileTheAppWasAwayReadsOnceForThatReturn` (the page covered by a chat while the app was away reads
  once by the time it shows again), and
  `CoachesRootReturnHostedTests.theCallersLoadsRunAgainWhenTheAppComesBackToTheRoot`. Not pinned by a test: that
  `AppRootView` mounts the modifier (no test hosts the root view). The gate: the merge gate of 2026-12-18.

- **2026-12-25.** `ReadStampTests` (`lilyTests/Changes/ReadStampTests.swift`): each reason, the TTL's boundary, and
  the order in which reasons are named.

- **2026-12-26, the low bucket (T3).** `ContentFreshness`: a `now` before the stamp (a device clock set back) is stale, reason
  "clock moved back", and ends the wait after a failure
  [`lily/Core/Changes/ContentFreshness.swift:ContentFreshness.stalenessReason(now:version:userID:position:)`,
  `ContentFreshness.isWaitingToRetry(now:version:userID:)`]. New `PendingEntryFlag(list:snapshots:)`:
  `isPending(_:)` and `set(_:for:)` keep one Bool per user under `list` in the session's snapshots; held by
  `InterestsPrompt` and `PremiumWelcome` [`lily/Core/Changes/PendingEntryFlag.swift:PendingEntryFlag`]. Tests
  (unrun): `ContentFreshnessTests.aClockThatMovedBackMakesContentStaleAndEndsTheCooldown`.
