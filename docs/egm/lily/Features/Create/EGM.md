# lily/Features/Create

Source: `lily/Features/Create/`

## Overview

The paged creation wizard of iskra: the one creation flow for events, groups and tournaments, opened already seeded
with its kind — the "+" menu, the keyboard shortcuts and the group screens all name one, so the first page is always
that kind's Name step (the owner's third design round, 2026-11-11, brought the menu back and removed the in-wizard
kind page) — and stepping through that kind's fields one idea per page (the creation-wizard plan in groups-plan,
2026-11-10; the group and tournament flows are slice 3, 2026-11-11). `Models/` holds the pure decision types the
wizard and its tests pin — the kind, the entry
seed, the flags-by-context opening matrix, the per-kind step lists with their exhaustive issue partitions and Next
gating, and the per-kind issue under one roof (`CreationIssue`). `Interfaces/` holds the seam the pages and the
chrome read, since 2026-12-07 (slice Y4 of the coaches plan) every paged flow's: `WizardStep` and
`WizardControlling<Step>`, with `CreationWizardControlling` as the creation flow's name for it,
so each page stays generic over its own kind's view model alone. `State/` holds the wizard shell's
observable model (generic over the three kind view-model types; only the composition root names them), `Views/` the
chrome — the `NavigationStack` shell (`WizardShell`, which `CreationWizardView` fills), the shared step scaffold
with its progress mark, the caption under every step
title and entrance motion, the searchable type grid (type bubbles since 2026-12-13) and the per-step copy map — and `Views/Event|Group|Tournament`
the kinds' one-idea glass pages
(7, 6 and 9). Since 2026-12-07 the chrome is generic over a flow's step, and the become-a-coach flow of the Coaches
feature is the second flow that wears it (`CoachWizardStep`, `CoachWizardModel`, `CoachWizardView`;
[`../Coaches/EGM.md`](../Coaches/EGM.md)): the shell, the scaffold, the pick-on-map row, the map page and the
cover-or-sheet presenter are shared, while the kinds, the seed, the opening policy and the steps of `Models/` and
the model of `State/` stay the creation flow's own. Every create entry walks the wizard: Explore's "+" (a menu of the offered kinds, a plain one-tap event
button when the flags leave only events), the
⌘N/⌘⇧N/⌘⇧T intents, a group screen's create-game and create-tournament affordances (seeded with the kind and the
locked group), and Home's per-segment create button (seeded with the visible segment's kind; 2026-11-14). The three create view models, their drafts, their validation issues and the
idempotent submit path are reused unchanged by design; this folder owns presentation-side decisions only and never
reads auth — the guest substitution stays with `CreateIntentPolicy` in Events (see
[`../Events/EGM.md`](../Events/EGM.md)).

## Subdirectories & Boundaries

- Models: [./Models/EGM.md](./Models/EGM.md) - the pure `nonisolated` decision types: `CreationKind` (with its
  mapping from `CreateIntent`), `CreationSeed` (kind plus locked hosting group), `CreationWizardPolicy` (the kinds
  the "+" menu offers under the feature flags and the seed normalization — a missing or unoffered kind falls back
  to the event — with the eligible-groups fact carried on the opening; no auth input), `CreationStep`/`CreationSteps`
  (the per-kind ordered one-idea pages, the exhaustive
  issue-to-step partitions and the Next-gating predicates; `offersGroupChoice` shared by the event and tournament
  walks) and `CreationIssue` (one kind's issue under the wizard's roof).
- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `WizardStep` (what the chrome reads of one path entry)
  and `WizardControlling<Step>` (the seam a flow's pages and the step scaffold read), both 2026-12-07, and
  `CreationWizardControlling`, the creation flow's name for `WizardControlling<CreationStep>`;
  `CreationWizardModel` is its one conformer, `CoachWizardModel` the coach flow's over `CoachWizardStep`.
- State: [./State/EGM.md](./State/EGM.md) - `CreationWizardModel` and `CreationWizardFactories`: the one-way kind,
  the lazily created kind view model, the entered-steps path, the user-edit dirty rule over the shared place
  bookkeeping (`PlacePickingDraft.isUserEdit(since:)` since 2026-12-07), the submit lock and the wizard's log lines; built only by `AppDependencies.makeCreationWizardModel`
  ([`../../App/EGM.md`](../../App/EGM.md)).
- Views: [./Views/EGM.md](./Views/EGM.md) - `WizardShell` (2026-12-07: the `NavigationStack` shell of every paged
  flow, presentation-agnostic: the stack, the discard question, the locks, the popup, the one aurora) and
  `CreationWizardView`, which fills it for the creation flow, with `WizardMapPage`, any flow's map page;
  the shared presenter (`CreationWizardPresenter.swift`, 2026-11-14: the cover-on-compact /
  form-sheet-otherwise split and the real-dismissal guard every presenting screen shares; `wizardPresenter` for
  any flow since 2026-12-07, `creationWizardPresenter` over it),
  `WizardStepScaffold` (generic over the flow's step since 2026-12-07) with its shared pieces, `WizardPlaceMapRow`
  with `PlaceMapRowLabel` (which draws the words of Models' `PlaceMapRowText` since 2026-12-14), the
  searchable `WizardTypePicker` (Core's `TypeBubblePicker` since 2026-12-13, a
  grid of cards before; searched by the type pickers' one rule since 2026-12-15, so a chosen type is never
  hidden by a search) and the per-step copy map
  (`WizardStepCopy.swift`, where `CreationStep` conforms to `WizardStep`);
  the step pages under [./Views/Event/EGM.md](./Views/Event/EGM.md), [./Views/Group/EGM.md](./Views/Group/EGM.md)
  and [./Views/Tournament/EGM.md](./Views/Tournament/EGM.md).
