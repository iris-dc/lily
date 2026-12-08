# Create Interfaces

Source: `lily/Features/Create/Interfaces/`

## Overview

Two protocols and one name for them (2026-12-07, slice Y4 of the coaches plan; one protocol,
`CreationWizardControlling`, before): `WizardStep`, what a wizard's chrome reads of one entry on its path, and
`WizardControlling<Step>`, the seam between a wizard's pages and its shell model, whatever the flow
(`WizardControlling.swift`); `CreationWizardControlling` is now the typealias `WizardControlling<CreationStep>`, the
kind-agnostic seam of the creation wizard. The concrete `CreationWizardModel` is generic over the three kind
view-model types; a step page is generic over its own kind's draft-editing view model alone, so it reads the wizard
through this existential instead of carrying the other kinds' parameters. The become-a-coach flow walks the same
chrome over its own step and model (`CoachWizardStep`, `CoachWizardModel`;
[`../../Coaches/EGM.md`](../../Coaches/EGM.md)). Observation rides the conforming `@Observable` class — views
reading through the existential still track, because tracking is the concrete class's accessors, not the static
type.

## Interface

- `WizardStep` (`lily/Features/Create/Interfaces/WizardControlling.swift:WizardStep`, 2026-12-07):
  `nonisolated protocol`, `Hashable, Sendable`. `wizardKindTitle` (what the flow makes, shown in the bar on every
  step), `wizardTitle`, `wizardCaption: String?` (`nil` for a step that carries none), `wizardSubmitTitle`,
  `wizardSubmitIdentifier`. Conformers: `CreationStep` (`lily/Features/Create/Views/WizardStepCopy.swift`) and
  `CoachWizardStep` (`lily/Features/Coaches/Models/CoachWizardStep.swift`).
- `WizardControlling<Step>` (`lily/Features/Create/Interfaces/WizardControlling.swift:WizardControlling`,
  2026-12-07): `AnyObject, Observable`, with the primary associated type `Step: WizardStep`. Read: `path: [Step]`
  (read-only here; the shell alone binds it), `steps: [Step]`, `isSubmitting`, `canSubmit`. Act:
  `advance(from:)`, `pop(to:)`, `allowsNext(from:) -> Bool`, `blockingMessage(on:) -> String?`,
  `blockedEarlierStep(before:) -> Step?`, `submit() async`.
- `CreationWizardControlling` (`lily/Features/Create/Interfaces/CreationWizardControlling.swift`):
  `typealias CreationWizardControlling = WizardControlling<CreationStep>` since 2026-12-07 (a protocol of its own
  with the same members before), so every creation page still names it. (`opening` and `enter(_:)` left the
  protocol with the kind page, 2026-11-11: every flow is seeded, so only the model's `init` enters a kind.)

## Invariants

- One conformer per flow: `CreationWizardModel` for `CreationStep`
  (`lily/Features/Create/State/CreationWizardModel+Gating.swift`) and, since 2026-12-07, `CoachWizardModel` for
  `CoachWizardStep` (`lily/Features/Coaches/ViewModels/CoachWizardModel.swift`). The protocol never exposes a
  flow's view model or draft — pages bind those through their own generic parameter or their own model — and never
  a typed issue: the hint copy crosses as `blockingMessage(on:)`, already localized by the flow's branding.
- What the shell alone needs is not on the protocol: whether the draft was edited and whether the flow is done
  reach `WizardShell` as plain values from the flow's own view ([`../Views/EGM.md`](../Views/EGM.md)).
- No auth, storage or network: the protocols are presentation state and actions only.

## Side Effects

- None; protocols and a typealias. Conformer side effects are the State contract's
  ([`../State/EGM.md`](../State/EGM.md)) and, for the coach flow, the Coaches view models'
  ([`../../Coaches/ViewModels/EGM.md`](../../Coaches/ViewModels/EGM.md)).

## Verification

- Run: `./scripts/ci.sh build` (zero `/lily/` warnings); the conformers' behavior is pinned by
  `lilyTests/Create/CreationWizardModelTests.swift` and `CreationWizardModelKindsTests.swift` and, for the coach
  flow, `lilyTests/Coaches/CoachWizardModelTests.swift`.
