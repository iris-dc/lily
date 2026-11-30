# Create Views

Source: `lily/Features/Create/Views/` (the step pages: [./Event/EGM.md](./Event/EGM.md),
[./Group/EGM.md](./Group/EGM.md), [./Tournament/EGM.md](./Tournament/EGM.md))

## Overview

The creation wizard's chrome: `CreationWizardView` owns the `NavigationStack` whose root is the seeded kind's first
step (the kind page left with the owner's third design round, 2026-11-11 — the "+" menu names the kind), with every
Next pushing the next step; `WizardStepScaffold` is the chrome every step shares (what is being created in the bar's
centre, 2026-11-30, the step title, the animated progress mark
with the plural-safe counter as its accessibility label, one caption under every step title, the entrance motion,
Cancel, the transparent bottom bar with the one primary button, the scroll reader and the final-gate hint), with
`WizardCancelItem`, `WizardIssueHint`, `WizardProgressBar`, `WizardChoiceCard`, the searchable `WizardTypePicker`
grid and the `wizardEntrance()` modifier as its shared pieces.
Per-step copy and identifiers live in one map, `WizardStepCopy.swift` (computed switches on `CreationStep`, exempt
from the complexity rule). The shell is generic over the three kind view-model types, mirroring
[`../State/EGM.md`](../State/EGM.md); the scaffold and the step pages read the wizard through
`CreationWizardControlling` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) and bind their own kind's view model
through its draft-editing protocol alone. The wizard view is presentation-agnostic — the presenting screen (Explore, the group detail since slice 3, and
Home since 2026-11-14) injects the model through `AppDependencies.makeCreationWizardModel`; since 2026-11-14 the
cover-or-sheet choice itself is owned by the shared `creationWizardPresenter` modifier
(`CreationWizardPresenter.swift`), which Explore and Home mount (the group detail shares its cover rule but keeps
its own presenters over its six-case sheet enum, `GroupDetailView+Create.swift`).

## Interface

- `CreationWizardView<EventModel: EventDraftEditing, GroupModel: GroupDraftEditing, TournamentModel: TournamentDraftEditing>`
  (`lily/Features/Create/Views/CreationWizardView.swift:CreationWizardView`):
  `init(model: CreationWizardModel<...>, errorCenter: ErrorCenter)` (call sites hold the `AppCreationWizardModel`
  typealias); owns the model in `@State`, wraps the stack in the flow's one `ContentScreen` (the 2026-11-11
  performance pass: one live aurora and grain for the whole flow) and binds the stack's path to `model.path`; its
  `navigationDestination(for: CreationStep.self)` renders the step pages and the place steps' map pickers
  (`.eventMap`/`.groupMap`/`.tournamentMap`: `LocationPickerView` writing through the kind draft's
  `PlacePickingDraft.pickSpot`, hosted with `drawsBackground: false` under the step pages' clear navigation
  container background, so the shell's one aurora shows through the map push too — the 2026-11-11 round-3 review's
  double-aurora catch).
- `CreationWizardPresenter.swift` (2026-11-14): `WizardPresentable` (`Identifiable` plus `isWizard`;
  `presentsAsCover(on: LayoutMode)` is true exactly for the wizard on a compact width), `WizardOnlySheet` (the
  one-case item of a screen whose only sheet is the wizard) and
  `View.creationWizardPresenter(item:model:errorCenter:onDismissed:sheetContent:)` with a `WizardOnlySheet`
  convenience without `sheetContent`
  (`lily/Features/Create/Views/CreationWizardPresenter.swift:creationWizardPresenter`): the private modifier reads
  `\.layoutMode` and splits the one `item` between a `.fullScreenCover(item:)` and a `.sheet(item:)` whose bindings
  each show it only while the other does not claim it; the sheet side hosts `CreationWizardView(model:errorCenter:)`
  under `lilyFormSheet()` with `presentationDragIndicator(.hidden)` — the wizard's dirty-draft lock is not transient,
  so the base grabber would lie (2026-11-15) — the cover hosts it bare, any non-wizard item goes to `sheetContent`,
  and `onDismissed`
  fires from either presenter's `onDismiss` only when the item is already `nil` — a real dismissal, never a
  width-class re-host. Callers: Explore's `EventListView` (`ExploreSheet: WizardPresentable`, sign-in through
  `sheetContent`) and `HomeView` (`WizardOnlySheet`); the group detail conforms its `DetailSheet` and reuses
  `presentsAsCover(on:)` as `presentsWizardAsCover` but mounts its own presenters.
- `WizardStepScaffold<Content>` (`lily/Features/Create/Views/WizardStepScaffold.swift:WizardStepScaffold`):
  `wizard: any CreationWizardControlling`, `step`, optional `scrollTarget: AnyHashable?`, `onCancel`,
  `@ViewBuilder content`. Renders the step title (`.navigationTitle`, large; `step.wizardTitle`) with
  `WizardProgressBar` under it, what the flow creates as a `.principal` toolbar item on every step
  (`step.wizardKindTitle` in `.subheadline` `.secondary`, identifier `AccessibilityIdentifiers.createKind` =
  "create-kind"; 2026-11-30), one short `.subheadline` `.secondary` caption under every step title
  (`step.wizardCaption`; the third design round, 2026-11-11), the caption and fields easing in together through
  `wizardEntrance()`, the content scrolling transparently inside the readable column over the shell's aurora
  (`.containerBackground(Color.clear, for: .navigation)` clears the navigation hosting's opaque page background,
  which would otherwise hide it), and a transparent
  bottom safe-area-inset bar carrying the one primary button, its capsule directly over the content and the aurora
  (the same round's supersession of the opaque-bar pin); the scroll content pads its own bottom by
  `DesignTokens.Layout.wizardBarClearance`, because the keyboard's safe area swallows the bar's inset and the last
  rows must stay able to scroll clear of the transparent capsule (round-5 fix pass, 2026-11-12).
- `WizardStepCopy.swift` (`nonisolated extension CreationStep`): `wizardKindTitle` (2026-11-30: each kind's
  existing `Create.title` — `AppBranding.Events.Create.title`, `Groups.Create.title`, `Tournaments.Create.title` —
  the kind's map case answering like its steps), `wizardTitle`, `wizardCaption?`,
  `wizardSubmitTitle` (each kind's existing submit copy) and `wizardSubmitIdentifier` (`create-submit`,
  `create-group-submit`, `tournament-submit` — the wizard and the edit sheets agree); the map cases answer their
  place step's title for exhaustiveness alone. The first step's `wizardTitle` names the kind since 2026-11-30
  (`AppBranding.Create.eventName` / `groupName` / `tournamentName`: "Event name", "Group name", "Tournament name").
- `WizardPlaceMapRow(mapStep:identifier:placeChosen:hasSpot:)`
  (`lily/Features/Create/Views/WizardPlaceMapRow.swift:WizardPlaceMapRow`, 2026-11-12): the place pages' shared
  pick-on-map `GlassNavigationRow`; until `placeChosen` the label is the explicit alternative (`orPickOnMap`, "Or
  set the spot on the map") and the value stays "Not set" — a proposed spot never counts as a choice (round 5) —
  then `pickOnMap` with "Spot set".
- `WizardProgressBar` (`lily/Features/Create/Views/WizardProgressBar.swift:WizardProgressBar`): `number` (from one),
  `count`; a `wizardProgressBarHeight` capsule track (`lilyInk` at `wizardProgressTrack`) whose accent fill grows to
  `number/count` of the width on appear, starting from the previous step's share so entering a step is seen filling
  the difference; animated (`.smooth`, `Duration.normal`) only while `\.motion` allows movement, settled otherwise;
  the plural-safe `AppBranding.Create.step(_:of:)` stays as its accessibility label.
- `WizardChoiceCard` (`lily/Features/Create/Views/WizardChoiceCard.swift:WizardChoiceCard`): the single-choice glass
  card of the wizard's auto-advancing pages — the label, and the accent `chosen` check on the current choice (accent
  on the mark, never the words); whole-card tap target, `.isSelected` trait on the selection.
- `WizardTypePicker` (`lily/Features/Create/Views/WizardTypePicker.swift:WizardTypePicker`): the type steps' picker
  (the third design round, 2026-11-11) — the shared `TypeSearchField` (`create-type-search`), filtering by
  localized name through the shared `String.matchesSearch` (case- and diacritic-insensitive in the app's locale
  (`AppLocale`); both extracted 2026-11-15 for the edit form's compact picker), as you type, over a `wizardTypeColumns`-column `LazyVGrid` of compact glass type cards
  (its private `WizardTypeCard`: `Radius.md` glass at least `wizardTypeCardHeight` tall, symbol and name with the
  accent `chosen` check on the current choice), optionally led by an "Any" entry (`anyTitle`, the group's nullable
  choice; the query filters it like any card); a query no name
  contains shows a one-line `.secondary` empty state (`AppBranding.Create.typeSearchNoMatch`, 2026-11-11) instead
  of a bare grid; tapping calls `pick` and the pages auto-advance.
- `wizardEntrance()` (`lily/Features/Create/Views/WizardEntrance.swift`): the step content's entrance — a fade with
  a `wizardEntranceOffset` slide-up over `Duration.fast`, the slide dropped under reduced motion, state reset on
  disappear so a pop-return eases in again.
- `WizardCancelItem(action:)` (`WizardStepScaffold.swift`): the shared Cancel toolbar item, `AppBranding.Forms.cancel`
  under the existing `create-cancel` identifier; it keeps its look while submitting (its `isDisabled` input and the
  `.disabled` it drove left 2026-11-30 — the shell takes no touches then). `WizardIssueHint` (same file): takes
  `message: String?` (`wizard.blockingMessage(on:)`) and renders it in the shared `ValidationHint` look, nothing
  when clean.

## Invariants

- One-way kind, trivially: the kind's first step is the stack root (2026-11-11), so back stops there and no kind
  choice exists inside the wizard to revisit — a mispick is corrected by cancelling and reopening from the menu.
  While a submit is in flight the shell's `NavigationStack` is `.allowsHitTesting(!model.isSubmitting)`
  (`CreationWizardView.body`): the whole flow takes no touches, so Back, Cancel and the fields stay where they are
  and as they look, and nothing pages back or edits the draft under the request — the locked-while-busy contract,
  beside `requestClose`'s `guard !model.isSubmitting` and the refused interactive dismissal. (Before 2026-11-30 the
  lock was `navigationBarBackButtonHidden` on every step, `CreationWizardView.hidesBack`, with a disabled Cancel:
  the chevron vanished and the bar moved on submit.)
- The step container rule: the scaffold marks its screen `.accessibilityElement(children: .contain)` *before*
  stamping `create-step`, so children keep their own identifiers; every pre-existing create field identifier is
  unchanged across all three kinds, the final step keeps its kind's submit identifier, Next carries `create-next`.
- Gating: Next is disabled exactly while `wizard.allowsNext(from: step)` is false and the final step's button keeps
  the whole-draft rule through `DraftSubmitButton(isEnabled: wizard.canSubmit || wizard.isSubmitting)` — disabled
  while the draft is blocked, and unchanged through its own request since 2026-11-29: no spinner, the title stays,
  and the `|| isSubmitting` keeps it enabled-looking while the active view model's `canSubmit` is false in flight
  (the model drops a second submit; spinner-and-disabled before). The request locks the flow by touch alone, with
  no control changing its look (the first invariant above). When the final gate is blocked by an
  earlier step's stale issue, the hint names that step
  (`wizard.blockingMessage(on:)` plus `blocked.wizardTitle`) and tapping it pops back
  (`WizardStepScaffold.blockedHint(step:message:)` over `wizard.pop(to:)`).
- Abandon: Cancel asks through a centered `.alert` (`AppBranding.Create.discardTitle`/`discard`/`keepEditing`; an
  alert since 2026-11-29 with the app-wide centered confirmations — `keepEditing` carries the `.cancel` role the
  alert honours, retiring the dialog era's plain-role workaround of 2026-11-10; the alert mounts under an outer
  `.tint(Color.lilyInk)`, because it paints its plain action from the inherited tint and the accent would read as
  red as Discard — the fourth round, 2026-11-11, `round4/discard-dialog.png`)
  only when `model.isDirty`, closing silently otherwise; interactive dismissal is refused while a submit is in
  flight *or* the draft is dirty, so a dirty draft is never swiped away silently and a write's outcome is never
  unknown (`CreationWizardView.body`); while submitting Cancel takes no touch and the close it asks for is refused
  (`CreationWizardView.requestClose` returns early), its look unchanged.
- Lifecycle: `.task(id: model.kind)` runs `model.prepare()` when a kind is entered; `.onChange(of: model.draft)`
  (one `CreationDraft` value for every kind) reports edits to `model.noteDraftChanged()`; the view dismisses itself
  when `model.isDone` turns true. The flow's close is booked by the presenter after the real dismissal
  (`model.noteClosed()` in Explore's and Home's `wizardDismissed`, run by the shared presenter's real-dismissal
  guard, and in the group detail's `clearWizardAfterDismiss`), never on disappear, which a
  width-class re-host also fires. The error popup is mounted here (`.errorPopup`), the one mount of this presentation.
- The scaffold's scroll reader brings `scrollTarget` (the page's focused field) into view, animated only when
  `\.motion` allows movement; the bottom bar is transparent — the primary capsule sits directly over the content
  and the aurora (the owner's third design round, 2026-11-11, superseding the 2026-11-10 opaque-bar pin, which the
  owner read as a dark grey slab); the step content's `wizardBarClearance` bottom padding keeps the last rows able
  to scroll clear of the capsule with the keyboard up. The place pages pass the focused field like every other
  page: the round-5 reveal of the detail line while suggestions showed (2026-11-12) was removed the same day (the
  sixth round — the owner read the scroll as a jump to the bottom), so the typed name and its suggestion card stay
  at the top and the map row scrolls clear of the capsule by hand in the clearance's room.
- One live aurora per flow (the 2026-11-11 performance pass, after the owner's lag report): the shell's
  `ContentScreen` is the only aurora in the wizard, a step page draws no background of its own, and a push
  composites one live aurora instead of two full aurora-and-grain layers — the pushed map picker included
  (`LocationPickerView(drawsBackground: false)` plus the cleared navigation container background; the round-3
  review caught the map push still drawing its own `ContentScreen`, fixed 2026-11-11); the per-push film numbers
  are in `docs/notes/design-and-ui.md`.
- Every added motion reads `\.motion`, never raw reduce-motion: the progress fill and the entrance slide are
  movement and settle instantly under reduced motion (the entrance fade stays — a fade in place is allowed either
  way); the auto-advancing pages (type, format, visibility) push with the stack's own transition.

## Side Effects

- None beyond presentation: the views call the model's actions and mount the shared popup; no storage, network or
  logging of their own (the model logs).

## Verification

- Run: `./scripts/ci.sh build` (zero `/lily/` warnings) and `./scripts/ci.sh unit` (the model behind every control:
  `lilyTests/Create/`). The wizard is reached through the "+" menu's items, the parked create intents, the group
  screen's create buttons and Home's per-segment create button (2026-11-14); the walks are pinned on a simulator by `LilySmokeTests`, `LilyGroupsTests`,
  `LilyEventEditTests`, `LilyProfileTests`, `LilyDiscoverTests`, `LilyTournamentTests` and `LilyIPadTests`
  (the seven UI classes of the third round's gate).
