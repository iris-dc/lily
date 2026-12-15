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
  `"changed elsewhere"` or `"never loaded"`. A store that records a change for its own write on the counter it is
  judged by takes the counter before and after and calls this one (`MyBookingsStore.apply`, its one caller).
  `MyCoachStore` is judged by a counter of its own (`ownChanges`, since 2026-12-08), on which its save records
  nothing: it calls the plain form with the version taken before the save was sent, since the answer is the whole
  coach as the backend held it then (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save`)
  (`ContentFreshness.swift:acknowledge(version:after:)`, `StoreLoader.swift:acknowledge(version:after:)`).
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
