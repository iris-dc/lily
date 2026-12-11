# Changes

Source: `lily/Core/Changes/`

## Overview

The rules every cached backend answer follows: when content can be reused and when it must be fetched again
(`ContentFreshness`), the app-wide change counters a list compares itself against (`ChangeTracker`), what a list screen
shows for a given state (`ListState`), where something read once stands without what it carries (`LoadPhase`), and
the load bookkeeping the app-lifetime stores share (`StoreLoader`: freshness,
one request at a time through `SingleFlight`, answers for a departed caller dropped, failures reported). The snapshot
layer that keeps a list's last answer on the device is in `Interfaces/` and `Implementations/`.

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

## Side Effects

- `ErrorCenter.report(_:)` on a failed, non-cancelled load; the `apply` closure runs on the main actor with the fetched
  value (`StoreLoader.swift:loadOnce`).
- Spawned work: `SingleFlight.run` (`lily/Core/Concurrency/SingleFlight.swift`) runs the fetch in its own task.
- Logging: `.cache` debug for the reuse, reload, not-retrying and version-moved decisions; `category` debug for a
  cancelled load and error for a failed one (`StoreLoader.swift`). `ChangeTracker` and `ContentFreshness` log nothing.
- Observable state: `ChangeTracker.version`; `StoreLoader.isLoading`, `loadFailed`, `hasLoaded`.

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
