# Concurrency

Source: `lily/Core/Concurrency/`

## Overview

Seven small helpers (six until 2026-12-11, Phase 2) that give the app's async code its cancellation and ordering
rules: a deadline whose loser is cancelled but not awaited (`Deadline`), a head start whose loser is left to finish
(`HeadStart`), one run at a time keyed by caller (`SingleFlight`), at most N at a time in order (`SlotGate`),
off-main-actor work that dies with its caller (`DetachedWork`), the injectable pause tests hold instead of waiting
on a clock (`Sleep`, `systemSleep`), and, since 2026-12-11 (Phase 2), a flag that comes down by itself once its
time has passed (`MomentaryFlag`).

## Interface

- `Sleep` (`lily/Core/Concurrency/Sleep.swift:Sleep`): `typealias Sleep = @Sendable (Duration) async throws -> Void`;
  `nonisolated let systemSleep: Sleep` wraps `Task.sleep(for:)`.
- `Deadline` (`lily/Core/Concurrency/Deadline.swift:Deadline`): `enum` with `nonisolated struct Expired: Error`;
  `static within(_ timeout: Duration, sleep: @escaping Sleep = systemSleep, orThrow expired: any Error = Expired(), _ work: @escaping () async throws -> Void) async throws`.
- `HeadStart` (`lily/Core/Concurrency/HeadStart.swift:HeadStart`):
  `static give(_ timeout: Duration, sleep: @escaping Sleep = systemSleep, to work: @escaping () async -> Void, then: @escaping () async -> Void) async`.
- `SingleFlight` (`lily/Core/Concurrency/SingleFlight.swift:SingleFlight`): `@Observable final class`; `isRunning: Bool`;
  `run(key: AnyHashable? = nil, _ work: @escaping () async -> Void) async`.
- `SlotGate` (`lily/Core/Concurrency/SlotGate.swift:SlotGate`): `final class`; `init(limit: Int)`;
  `private(set) var active: Int`, `waiting: Int`; `acquire() async throws`, `release()`.
- `DetachedWork` (`lily/Core/Concurrency/DetachedWork.swift:DetachedWork`): `nonisolated enum`;
  `static run<T: Sendable>(priority: TaskPriority = .userInitiated, _ work: @escaping @Sendable @concurrent () async throws -> T) async throws -> T`.
- `MomentaryFlag` (`lily/Core/Concurrency/MomentaryFlag.swift:MomentaryFlag`) (2026-12-11, Phase 2): `@Observable
  final class`, main-actor by the target's default;
  `init(lasting duration: Duration, sleep: @escaping Sleep = systemSleep)`; `private(set) var isRaised = false`;
  `raise() async`.

## Invariants

- `Deadline.within`: the first outcome wins (`Deadline.swift:FirstOutcome.settle` ignores a second result); when the
  timer wins it throws `expired` and cancels the worker without awaiting it, so a request that ignores cancellation (a
  stalled socket) cannot hold a sign-out; when the worker finishes first the timer is cancelled. Not for races whose
  loser must finish.
- `HeadStart.give`: `then` runs once `work` returned or `timeout` passed, whichever is first; only the timer is cancelled
  (`group.cancelAll()` after `work` wins), a `work` still running goes on to its end. When the calling task is cancelled
  `then` does not run (`Task.isCancelled` guard): the timer's early return is not the time being up (`HeadStart.swift:give`).
- `SingleFlight.run`: a call with the same key, or with no key, joins the run in flight and returns when it ends; a
  call for another key waits it out and then starts its own (the loop re-reads `task` because another waiter may have
  started a run meanwhile). The work runs in its own `Task`, so a cancelled caller does not take the request down;
  `task` and `runningKey` reset in a `defer` when the work ends (`SingleFlight.swift:run`).
- `SlotGate.acquire`: checks cancellation first; takes a slot when `active < limit`, else parks a `CheckedContinuation`
  in FIFO order. A waiter cancelled before a slot came is removed and thrown `CancellationError` (`cancelWaiter`); one
  that already received the slot returns holding it. `release()` hands the slot to the next waiter (the count stays) or
  decrements `active`. Every return from `acquire` pairs with one `release()` (`SlotGate.swift:acquire`, `release`).
- `DetachedWork.run`: throws before starting for an already-cancelled caller (`Task.checkCancellation`); the detached
  task is cancelled when the awaiting task is (`withTaskCancellationHandler`); `@concurrent` keeps a closure formed on the
  main actor from being inferred as isolated to it (`DetachedWork.swift:run`).
- `MomentaryFlag.raise` (2026-12-11, Phase 2): sets `isRaised` at once, sleeps `duration` on the injected `Sleep`
  and then lowers the flag only when no later raise began meanwhile: `raises` counts the raises, and a raise lowers
  the flag only while its own number is still the latest. So a raise while the flag stands starts the moment again,
  and the earlier raise's timer ends nothing. The call returns when its own moment is over, whether or not the flag
  came down with it. The sleep's error is dropped (`try?`), so a cancelled caller's moment is over at once: the flag
  comes down then, unless a later raise holds it up. Down again, the flag takes its next raise like its first
  (`MomentaryFlag.swift:raise`). Two models hold one, each built with `AppConfig.AssociatedLinks.copiedDuration`
  (2 s, `lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks`) and the `sleep` they were given,
  and each reads it as `justCopied`, the moment Copy says "Copied" on a sheet that hands a link out:
  `lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:GroupChatInviteLinkViewModel` (which kept
  a count of its copies and a flag of its own until then) and
  `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel`.

## Side Effects

- Spawned tasks: `Deadline.within` (worker, timer and a settling task); `SingleFlight.run` (one `Task` per run);
  `DetachedWork.run` (`Task.detached` at `priority`); `SlotGate.cancelWaiter` (a `Task { @MainActor }` from the
  cancellation handler); `HeadStart.give` (a two-task group). `MomentaryFlag.raise` spawns none: the moment is
  slept in the caller's own task.
- Sleeps: the injected `Sleep` (`systemSleep` in production) for the deadline and head-start timers and, since
  2026-12-11 (Phase 2), one per `MomentaryFlag.raise()`.
- Observable state: `SingleFlight.isRunning` and, since 2026-12-11 (Phase 2), `MomentaryFlag.isRaised`. No I/O, no
  logging.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Concurrency`).
- `lilyTests/Concurrency/MomentaryFlagTests.swift` (suite `MomentaryFlagTests`, 2026-12-11, Phase 2), on a held
  clock (`HeldSleep`): `theFlagStandsUntilItsTimeHasPassed` (down before the raise, up while the one sleep of the
  given duration is held, down once it is released), `anEarlierRaisesTimerDoesNotLowerTheFlagALaterOneHoldsUp`
  (the earlier of two raises cancelled: the flag stands until the later one's sleep is released),
  `theFlagIsRaisedAgainAfterItCameDown` and `aCancelledRaiseLowersTheFlagAtOnce`. The two holders pin their own
  moment: `lilyTests/GroupChats/GroupChatInviteLinkViewModelTests.swift`
  (`copyPutsTheLinkOnThePasteboardAndConfirmsInPlace`, `anEarlierCopysTimerDoesNotEndALaterOnesConfirmation`) and
  `lilyTests/Coaches/CoachShareViewModelTests.swift` (`copyPutsTheLinkOnThePasteboardAndConfirmsInPlace`).

- **2026-12-26, the low bucket (T3).** `HeadStart.give`: correction of "nothing is cancelled but the timer": when the caller
  is cancelled `work`, a child of the call, is cancelled with it and is waited for; it goes on only as far as it
  does not listen [`lily/Core/Concurrency/HeadStart.swift:HeadStart.give(_:sleep:to:then:)`]. `Deadline` has its
  suite: `lilyTests/Concurrency/DeadlineTests.swift` (5, unrun).
