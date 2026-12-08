# Interfaces

Source: `lily/Core/UI/Interfaces/`

## Overview

One protocol, `DraftSubmitting`: what the shared `DraftScreen` (the draft page, which `DraftSheet` shows at the root
of a sheet and the profile's editors push as it is, 2026-12-03; see [Components](../Components/EGM.md)) needs from a
create or edit view model: the draft's validation issues for the hints under each section, the request's state for the
submit bar, and the two calls the shell makes on the model's behalf (`prepare()` when the flow appears: a pushed
page's own, or `DraftSheet`'s for its stack; `submit()` on the button). The conformers live in the features
(`EventDraftEditing`, `GroupDraftEditing`, `TournamentDraftEditing` refine it in their `Interfaces/` folders); this
folder holds only the contract.

Since 2026-12-07 (slice Y5 of the coaches plan) the folder holds a second protocol, `PresentationProbing`:
whether something is presented over the app's root right now (a sheet, a cover, an alert), asked by whoever must
not present on top of it. Its one conformer in the app is `WindowPresentationProbe` ([Layout](../Layout/EGM.md));
its one reader is the review prompt (`ReviewPrompt`, `docs/egm/lily/Features/Coaches/State/EGM.md`).

## Interface

- `protocol DraftSubmitting: AnyObject, Observable` [`lily/Core/UI/Interfaces/DraftSubmitting.swift:DraftSubmitting`]:
  main-actor isolated (the app target's default isolation; it is not `nonisolated`). Requirements:
  - `associatedtype Issue: Equatable`: the conformer's validation-issue type.
  - `var issues: [Issue] { get }`: the draft's current issues, shown as hints.
  - `var isSubmitting: Bool { get }`: a request is in flight.
  - `var canSubmit: Bool { get }`: whether the draft may be submitted now; `DraftScreen` enables the bar's submit by
    `canSubmit || isSubmitting`, so a conformer whose `canSubmit` goes false in flight does not dim the button
    through its own request (2026-11-29).
  - `var isDone: Bool { get }`: the backend answered; the page leaves (a sheet closes, a pushed page pops).
  - `func prepare() async`: runs once when the flow appears, before the user types (a create proposes the device's
    position and reads the groups the caller may host in; an edit has nothing to fetch).
  - `func submit() async`: performs the create or edit request.
- `extension DraftSubmitting` [`lily/Core/UI/Interfaces/DraftSubmitting.swift:DraftSubmitting.prepare`]:
  `func prepare() async {}`, the empty default, so an edit model implements nothing.
- `func issue(for candidates: Issue...) -> Issue?` [`lily/Core/UI/Interfaces/DraftSubmitting.swift:DraftSubmitting.issue(for:)`]:
  `issues.first(of: candidates)`, the first of the candidates the draft has, for the hint under the section they
  concern (`Collection.first(of:)` is defined in `lily/Core/Validation`).
- `protocol PresentationProbing` [`lily/Core/UI/Interfaces/PresentationProbing.swift:PresentationProbing`]
  (2026-12-07): main-actor isolated (the app target's default isolation). One requirement:
  - `var isPresenting: Bool { get }`: whether anything is presented over the app's root at the moment it is read
    [`lily/Core/UI/Interfaces/PresentationProbing.swift:PresentationProbing.isPresenting`].

## Invariants

- `prepare()` is declared both as a protocol requirement and as an extension default, so a conformer's own `prepare()`
  is dispatched dynamically; as an extension method alone, the shell's call on `Model` (`DraftScreen`'s or
  `DraftSheet`'s) would bind statically to the empty default and the create model's position proposal would never run
  [`lily/Core/UI/Interfaces/DraftSubmitting.swift:DraftSubmitting.prepare`].
- Conformers are classes (`AnyObject`) and `Observable`, so `DraftScreen` (and `DraftSheet` around it) holds one by
  reference in `@State` and SwiftUI tracks `issues`, `isSubmitting`, `canSubmit` and `isDone`; `Issue: Equatable` is
  what `issue(for:)` matches on [`lily/Core/UI/Interfaces/DraftSubmitting.swift:DraftSubmitting`].
- `prepare()` runs once per flow: `DraftSheet` calls it for its whole stack and tells its page not to
  (`prepares: false`), so a page pushed over the form and popped again never prepares the draft twice; a pushed
  `DraftScreen` calls it itself (2026-12-03) [`lily/Core/UI/Components/DraftSheet.swift:DraftSheet`].
- The protocol itself fetches nothing and holds no state; what `prepare()` and `submit()` do is the conformer's,
  documented in the feature contracts.
- `PresentationProbing` (2026-12-07) is a question, not a notification: `isPresenting` is read each time the
  answer is needed and says nothing about what is presented or when it goes. It exists because the root can
  present only when nothing below it does: SwiftUI drops a sheet asked for from the shell while a descendant's
  sheet, cover or alert is up, so the review prompt looks first and waits
  (`lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.offerWhenFree`). The seam keeps UIKit out of the
  feature and lets a test say what is presented (`FakePresentationProbe`,
  `lilyTests/Support/CoachScreenDoubles.swift`)
  [`lily/Core/UI/Interfaces/PresentationProbing.swift:PresentationProbing`].

## Side Effects

- None in this folder: `prepare()` and `submit()` are the conformers' effects, and reading `isPresenting` is the
  conformer's (the app's reads the windows, [Layout](../Layout/EGM.md)).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). The protocol has no suite of its own; its conformers are
  covered by the feature view-model suites under `lilyTests/Events`, `lilyTests/Groups` and `lilyTests/Tournaments`,
  and the rendered sheet or page is checked by screenshot on a simulator per `AGENTS.md`.
- `PresentationProbing` (2026-12-07) has no suite of its own either; what its answer decides is pinned through
  the fake in `lilyTests/Coaches/ReviewPromptTests.swift`: `ReviewPromptTests.itWaitsForAnotherPresentationToGo`,
  `ReviewPromptTests.itGivesUpAfterAFewLooksAndAsksOnTheNextOccasion` and
  `ReviewPromptTests.aCancelledWaitRaisesNothing`.
