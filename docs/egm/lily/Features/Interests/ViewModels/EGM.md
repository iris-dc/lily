# Interests ViewModels

Source: `lily/Features/Interests/ViewModels/`

## Overview

`InterestsViewModel`, the interests choice on the page a new account sees once and in the editor Profile opens: what
is ticked, a save that replaces the stored choice, and the page's Skip, which closes the page at once and stores the
answer none for an account the backend says never answered (the page stays closed whether or not that write lands:
[`../State/EGM.md`](../State/EGM.md), 2026-12-02). It conforms to Core's `DraftSubmitting`
(`lily/Core/UI/Interfaces`), so the editor rides the shared `DraftScreen` (`DraftSheet` until 2026-12-03); the page
drives it directly. The write is `ProfileStore.updateInterests(to:)`
([`../../Profile/State/EGM.md`](../../Profile/State/EGM.md)), which settles a lost answer by reading the profile back;
a refusal, or an outcome the store could not settle, reaches the popup and keeps the choice. One model is built per
presentation by `AppDependencies.makeInterestsViewModel()` (`lily/App/AppDependencies+Profile.swift`).

## Interface

- `@Observable final class InterestsViewModel: DraftSubmitting`
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:InterestsViewModel]`:
  `init(store: ProfileStore, errorCenter: ErrorCenter, logger: any Logging, onSaved: @escaping () -> Void)`;
  `private(set) var selection: Set<EventType>`, `private(set) var isSubmitting`, `private(set) var isDone`,
  `let offered = AppConfig.Interests.offered`; `issues: [Never]` (always empty), `canSubmit`, `canContinue`;
  `isSelected(_:) -> Bool`, `toggle(_:)`, `prepare() async`, `submit() async`, `skip() async`; private `stored`,
  `outgoing`, `openingSelection`, `save(_:reportsFailure:)`.

## Invariants

- `init` starts `selection` and `openingSelection` from `Set(store.interests ?? [])`: the stored choice, or nothing
  for an account that never answered `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:InterestsViewModel.init]`.
- `canSubmit`, the editor's Save, is `!isSubmitting && selection != stored`, the stored choice read from the store at
  the moment it is judged: nothing to save until the choice differs. `canContinue`, the page's Continue, is
  `!isSubmitting && !selection.isEmpty`: something is ticked
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:canSubmit]`,
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:canContinue]`.
- `toggle(_:)` ticks or unticks one type and is ignored while a save runs, so the choice is frozen during its own
  request `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:toggle]`.
- `prepare()` awaits `store.loadIfNeeded()` (the editor may open before the profile answered) and then `rebase()`s:
  what the user ticked and unticked since `openingSelection`, the stored choice the ticks were last laid over, is
  replayed over the current stored choice (`stored ∪ ticked − unticked`) and `openingSelection` moves to it. An
  untouched choice is so refilled, and one touched meanwhile keeps the user's changes on top of the answer
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:prepare]`,
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:rebase]`.
- A save replaces the whole stored choice, so it only goes out over the backend's answer (2026-12-02, the merge
  review: ticks made in the editor before the profile answered, or after its read failed, were sent in place of
  interests the user never saw). `submit()` calls `holdsTheAnswer()` first: with `store.isLoaded` it rebases (the
  answer may have landed after the ticks, a turn before `prepare()` resumed) and passes; otherwise it holds
  `isSubmitting`, awaits `store.loadIfNeeded()` once more and either rebases over the answer or,
  still without one, reports `AppError.interestsUpdateFailed` and sends nothing. A choice that equals the stored
  one once the answer is known sets `isDone` without a write or `onSaved()`
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:holdsTheAnswer]`,
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:submit]`.
- `submit()` guards on `canSubmit`, whatever the button's state said: it is ignored while a save runs or while the
  choice equals the stored one. It sends `outgoing`: the ticked types in the order they are offered, then any stored
  type this build does not offer (a newer build's, or Other), which the user cannot untick here and so keeps. A save
  that landed calls `onSaved()` once and sets `isDone`; a failure changes nothing but `isSubmitting`, so the choice
  stays for a repeat `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:submit]`,
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:outgoing]`.
- `skip()` is ignored while a save runs. It sets `isDone` first, so the page closes at once and Skip never waits on
  the network; then it awaits `store.loadIfNeeded()` and sends the empty list, the answer none, only when
  `store.isLoaded && store.interests == nil`: for an account the backend says never answered. A page raised on the
  device's word may be behind an answer given elsewhere, and one saved meanwhile (from Profile's editor) stands too;
  neither is written over, and a Skip that cannot reach the backend writes nothing. The write's outcome changes
  nothing: the page's closing is final either way (2026-12-02; the page calls `InterestsPrompt.settle()` on
  `isDone`, which drops the device's note that the account is still to be asked), so when the write did not land
  the profile keeps no answer and no later launch asks. It never calls `onSaved()` and never reports a failure
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:skip]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:settle]`.
- `canContinue` is the page's button state only: `submit()` does not read it, so the page's Continue saves by
  `canSubmit` like the editor's Save ([`../Views/EGM.md`](../Views/EGM.md)).
- `save(_:reportsFailure:)` holds `isSubmitting` for the request (reset by `defer` on every path) and answers whether
  the write landed; a cancellation is silent, neither logged nor reported
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:save]`.
- `isDone` is never reset: a model serves one presentation.

## Side Effects

- `ProfileStore.updateInterests(to:)` on `submit()` and, for an account the backend says never answered, on `skip()`
  (`PUT /api/profile` with the interests alone, one such write at a time in the order asked, and the store's
  read-back after an unknown outcome); `ProfileStore.loadIfNeeded()` on `prepare()` and on `skip()`, before it
  decides
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:InterestsViewModel]`.
- `onSaved()` after a `submit()` that landed; the composition root's closure records a change on `eventChanges`,
  `groupChanges` and `tournamentChanges`, so every events, groups and tournaments list reloads into the new order
  `[lily/App/AppDependencies+Profile.swift:makeInterestsViewModel]`.
- `ErrorCenter.report(_:)` on a failed `submit()` only: the write's error, or `.interestsUpdateFailed` when the
  stored choice could not be read first (error line "Interests update failed: the stored choice could not be read
  first") `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:save]`,
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:holdsTheAnswer]`.
- Logging under `.auth`, the error and never the choice: error "Interests update failed: <error>" for a failed
  `submit()`, before the popup; warning "Skipping the interests was not saved: <error>" for a failed `skip()`, which
  the page expects and does not show. The success line is the store's ("Interests updated for user <id>")
  `[lily/Features/Interests/ViewModels/InterestsViewModel.swift:save]`.
- No tasks, timers or disk of its own.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Interests/InterestsViewModelTests.swift`; the saved change reaching the
  three change trackers in `lilyTests/App/AppDependenciesInterestsTests.swift`); the page and the editor end to end:
  `LilySignInTests.testANewAccountPicksItsInterestsAndFindsThemOnProfile` and
  `testSkippingTheInterestsPageLeavesThemToProfile` in `./scripts/ci.sh ui`.
