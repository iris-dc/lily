# Create Views

Source: `lily/Features/Create/Views/` (the step pages: [./Event/EGM.md](./Event/EGM.md),
[./Group/EGM.md](./Group/EGM.md), [./Tournament/EGM.md](./Tournament/EGM.md))

## Overview

The creation wizard's chrome, shared since 2026-12-07 (slice Y4 of the coaches plan) by every paged flow in this
style: `WizardShell` owns the `NavigationStack` over a flow's typed path, the discard question, the locks while a
submit is out, the popup and the one aurora, and `CreationWizardView` fills it for the creation flow, whose root is
the seeded kind's first
step (the kind page left with the owner's third design round, 2026-11-11 — the "+" menu names the kind), with every
Next pushing the next step; `WizardStepScaffold` is the chrome every step shares (what is being created as the bar's
principal item, 2026-11-30, the step title, the animated progress mark
with the plural-safe counter as its accessibility label, one caption under every step title, the entrance motion,
Cancel at the bar's leading edge, the transparent bottom bar with the one primary button, the scroll reader and the
final-gate hint), with
`WizardCancelItem`, `WizardIssueHint`, `WizardProgressBar`, `WizardChoiceCard`, the searchable `WizardTypePicker`
grid and the `wizardEntrance()` modifier as its shared pieces.
Per-step copy and identifiers live in one map, `WizardStepCopy.swift` (computed switches on `CreationStep`, exempt
from the complexity rule), which is also where `CreationStep` conforms to `WizardStep`. `CreationWizardView` is
generic over the three kind view-model types, mirroring
[`../State/EGM.md`](../State/EGM.md); the shell and the scaffold are generic over the flow's step (`WizardStep`),
the scaffold reads the wizard through `WizardControlling<Step>`, and the creation pages name that seam
`CreationWizardControlling` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) and bind their own kind's view model
through its draft-editing protocol alone. The wizard view is presentation-agnostic — the presenting screen (Explore, the group detail since slice 3, and
Home since 2026-11-14) injects the model through `AppDependencies.makeCreationWizardModel`; since 2026-11-14 the
cover-or-sheet choice itself is owned by the shared presenter (`CreationWizardPresenter.swift`): since 2026-12-07
the flow-agnostic `wizardPresenter` with `creationWizardPresenter` over it, which Explore and Home mount (the group
detail shares its cover rule but keeps
its own presenters over its six-case sheet enum, `GroupDetailView+Create.swift`). The become-a-coach flow is the
second flow in this chrome: `CoachWizardView` fills `WizardShell`, its pages stand in `WizardStepScaffold`, its
place page uses `WizardPlaceMapRow` and `WizardMapPage`, and the Coaches root mounts `wizardPresenter`
([`../../Coaches/Views/EGM.md`](../../Coaches/Views/EGM.md)).

## Interface

- `CreationWizardView<EventModel: EventDraftEditing, GroupModel: GroupDraftEditing, TournamentModel: TournamentDraftEditing>`
  (`lily/Features/Create/Views/CreationWizardView.swift:CreationWizardView`):
  `init(model: CreationWizardModel<...>, errorCenter: ErrorCenter)` (call sites hold the `AppCreationWizardModel`
  typealias); owns the model in `@State` and, since 2026-12-07, fills `WizardShell(path: $model.path, first:
  model.steps.first, isSubmitting: model.isSubmitting, isDirty: model.isDirty, isDone: model.isDone, errorCenter:)`
  with its private `stepPage(for:onCancel:)`, which renders the step pages and the place steps' map pickers
  (`.eventMap`/`.groupMap`/`.tournamentMap`: a `WizardMapPage` over the kind's draft, shown while that kind's view
  model exists).
- `WizardShell<Step: WizardStep, Page: View>` (`lily/Features/Create/Views/WizardShell.swift:WizardShell`,
  2026-12-07; the body of `CreationWizardView` before): `path: Binding<[Step]>`, `first: Step?` (the stack's root),
  `isSubmitting`, `isDirty`, `isDone`, `errorCenter`, and `@ViewBuilder page: (_ step: Step, _ onCancel: @escaping
  () -> Void) -> Page`, which draws one entry of the path and is handed the closure that asks the shell to close
  the flow. It wraps the stack in the flow's one `ContentScreen` (the 2026-11-11 performance pass: one live aurora
  and grain for the whole flow), binds the stack's path, renders `first` as the root and every other entry through
  `navigationDestination(for: Step.self)`, tints the flow `Color.lilyAccent` and mounts `.errorPopup(errorCenter)`.
- `WizardMapPage<Draft: PlacePickingDraft>` (`lily/Features/Create/Views/CreationWizardView.swift:WizardMapPage`,
  2026-12-07; `CreationWizardView`'s private map page before): `draft: Binding<Draft>`; a `LocationPickerView`
  reading the draft's `coordinate` and writing through `PlacePickingDraft.pickSpot`, hosted with `drawsBackground:
  false` under a clear navigation container background like the step pages', so the shell's one aurora shows
  through the map push too — the 2026-11-11 round-3 review's double-aurora catch. A flow's map path element
  renders it, whatever the flow.
- `CreationWizardPresenter.swift` (2026-11-14): `WizardPresentable` (`Identifiable` plus `isWizard`;
  `presentsAsCover(on: LayoutMode)` is true exactly for the wizard on a compact width), `WizardOnlySheet` (the
  one-case item of a screen whose only sheet is the wizard) and, since 2026-12-07, the flow-agnostic
  `View.wizardPresenter(item:onDismissed:wizard:sheetContent:)`
  (`lily/Features/Create/Views/CreationWizardPresenter.swift:wizardPresenter`), whose `wizard` closure draws the
  flow, under `View.creationWizardPresenter(item:model:errorCenter:onDismissed:sheetContent:)` with a
  `WizardOnlySheet` convenience without `sheetContent`
  (`lily/Features/Create/Views/CreationWizardPresenter.swift:creationWizardPresenter`), which passes
  `CreationWizardView(model:errorCenter:)` as the wizard while it has a model: the private modifier
  (`WizardPresenter`) reads
  `\.layoutMode` and splits the one `item` between a `.fullScreenCover(item:)` and a `.sheet(item:)` whose bindings
  each show it only while the other does not claim it; the sheet side hosts the wizard
  under `lilyFormSheet()` with `presentationDragIndicator(.hidden)` — the wizard's dirty-draft lock is not transient,
  so the base grabber would lie (2026-11-15) — the cover hosts it bare, any non-wizard item goes to `sheetContent`,
  and `onDismissed`
  fires from either presenter's `onDismiss` only when the item is already `nil` — a real dismissal, never a
  width-class re-host. Callers of `creationWizardPresenter`: Explore's `EventListView` (`ExploreSheet:
  WizardPresentable`, sign-in through
  `sheetContent`) and `HomeView` (`WizardOnlySheet`); the group detail conforms its `DetailSheet` and reuses
  `presentsAsCover(on:)` as `presentsWizardAsCover` but mounts its own presenters. The one caller of
  `wizardPresenter` itself is the Coaches root (`CoachesView`, `CoachesSheet: WizardPresentable`, the
  become-a-coach flow as the wizard and the sign-in sheet through `sheetContent`).
- `WizardStepScaffold<Step: WizardStep, Content: View>`
  (`lily/Features/Create/Views/WizardStepScaffold.swift:WizardStepScaffold`; generic over the step since
  2026-12-07): `wizard: any WizardControlling<Step>`, `step: Step`, optional `scrollTarget: AnyHashable?`,
  `fadesIntoBar = false` (2026-12-07), `onCancel`,
  `@ViewBuilder content`. Renders the step title (`.navigationTitle`, large; `step.wizardTitle`) with
  `WizardProgressBar` under it, what the flow creates as a `.principal` toolbar item on every step
  (`step.wizardKindTitle` in `.subheadline` `.secondary`, identifier `AccessibilityIdentifiers.createKind` =
  "create-kind"; 2026-11-30) beside `WizardCancelItem` at the leading edge — the first step's bar reads Cancel, then
  the kind's title; from the second step on Back, Cancel, then the kind's title, off centre in the room the two
  leave — one short `.subheadline` `.secondary` caption under every step title
  (`step.wizardCaption`; the third design round, 2026-11-11), the caption and fields easing in together through
  `wizardEntrance()`, the content scrolling transparently inside the readable column over the shell's aurora
  (`.containerBackground(Color.clear, for: .navigation)` clears the navigation hosting's opaque page background,
  which would otherwise hide it), and a transparent
  bottom safe-area-inset bar carrying the one primary button, its capsule directly over the content and the aurora
  (the same round's supersession of the opaque-bar pin); the scroll content pads its own bottom by
  `DesignTokens.Layout.wizardBarClearance`, because the keyboard's safe area swallows the bar's inset and the last
  rows must stay able to scroll clear of the transparent capsule (round-5 fix pass, 2026-11-12). With
  `fadesIntoBar` the bar is no inset: the page stands above it and fades out where it begins (Invariants).
- `WizardStepCopy.swift` (`nonisolated extension CreationStep: WizardStep` since 2026-12-07; a plain extension
  before): `wizardKindTitle` (2026-11-30: each kind's
  existing `Create.title` — `AppBranding.Events.Create.title`, `Groups.Create.title`, `Tournaments.Create.title` —
  the kind's map case answering like its steps), `wizardTitle`, `wizardCaption?`,
  `wizardSubmitTitle` (each kind's existing submit copy) and `wizardSubmitIdentifier` (`create-submit`,
  `create-group-submit`, `tournament-submit` — the wizard and the edit sheets agree); the map cases answer their
  place step's title for exhaustiveness alone. The first step's `wizardTitle` names the kind since 2026-11-30
  (`AppBranding.Create.eventName` / `groupName` / `tournamentName`: "Event name", "Group name", "Tournament name").
- `WizardPlaceMapRow<MapStep: Hashable>(mapStep:identifier:placeChosen:hasSpot:)`
  (`lily/Features/Create/Views/WizardPlaceMapRow.swift:WizardPlaceMapRow`, 2026-11-12; generic over the pushed
  value since 2026-12-07, a `CreationStep` before): the place pages' shared
  pick-on-map `GlassNavigationRow`, pushing `mapStep`, the flow's map path element (the creation pages pass
  `CreationStep.eventMap`, `.groupMap` and `.tournamentMap`, the coach flow `CoachWizardStep.map`), around a
  `PlaceMapRowLabel`.
- `PlaceMapRowLabel(placeChosen:hasSpot:)` (since 2026-12-13
  `PlaceMapRowLabel(placeChosen:hasSpot:namesSpot: Bool = false, spotName: String? = nil)`, see that date at the
  end of this section) (`lily/Features/Create/Views/WizardPlaceMapRow.swift:PlaceMapRowLabel`,
  2026-12-07; the row's inline label before): what a pick-on-map row says, wherever it stands; until `placeChosen`
  the label is the explicit alternative (`orPickOnMap`, "Or
  set the spot on the map") and the value stays "Not set" — a proposed spot never counts as a choice (round 5) —
  then `pickOnMap` with "Spot set". Read by `WizardPlaceMapRow` and by the coach's profile editor outside a wizard
  (`lily/Features/Coaches/Views/CoachingEditorViews.swift`).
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
  accent `chosen` check on the current choice; superseded 2026-12-13: the grid, the card and the two tokens are
  gone and the picker is Core's `TypeBubblePicker` at a page's size, see that date at the end of this section),
  optionally led by an "Any" entry (`anyTitle`, the group's nullable
  choice; the query filters it like any card); a query no name
  contains shows a one-line `.secondary` empty state (`AppBranding.Create.typeSearchNoMatch`, 2026-11-11) instead
  of a bare grid; tapping calls `pick` and the pages auto-advance.
- `wizardEntrance()` (`lily/Features/Create/Views/WizardEntrance.swift`): the step content's entrance — a fade with
  a `wizardEntranceOffset` slide-up over `Duration.fast`, the slide dropped under reduced motion, state reset on
  disappear so a pop-return eases in again.
- `WizardCancelItem(action:)` (`WizardStepScaffold.swift`): the shared Cancel toolbar item, `AppBranding.Forms.cancel`
  under the existing `create-cancel` identifier, a `ToolbarItem(placement: .cancellationAction)`: the bar's leading
  edge, in every flow that wears the scaffold, the coach flow included; it keeps its look while submitting (its
  `isDisabled` input and the
  `.disabled` it drove left 2026-11-30 — the shell takes no touches then). `WizardIssueHint` (same file): takes
  `message: String?` (`wizard.blockingMessage(on:)`) and renders it in the shared `ValidationHint` look, nothing
  when clean.
- **2026-12-13, the type bubbles** (the owner's "change the sports icons all around the app";
  `docs/notes/design-and-ui.md`, same date). `WizardTypePicker(anyTitle: String? = nil, isSelected: (EventType?)
  -> Bool, pick: (EventType?) -> Void)` keeps its signature and is now one `TypeBubblePicker`
  (`docs/egm/lily/Core/UI/Components/EGM.md`; what a query shows is superseded 2026-12-15, see that date in
  Invariants): the "any" entry while `anyTitle` matches the query
  (`create-type-any`), the known types whose names match (`create-type-<wire name>`), and `search:
  TypeSearch(query:identifier: create-type-search)`, at the picker's default `.page` size
  [`lily/Features/Create/Views/WizardTypePicker.swift:WizardTypePicker.body`]. The three type pages pass
  `TypeSelection.one(draft.type).isSelected` (event, tournament) or `.oneOrAny(draft.type).isSelected` (group)
  and `fadesIntoBar: true` to `WizardStepScaffold` ([Event](./Event/EGM.md), [Group](./Group/EGM.md),
  [Tournament](./Tournament/EGM.md)).
- **2026-12-13.** (Since 2026-12-14 a fifth parameter, `isSetOnMap: Bool = false`, and the words are
  `PlaceMapRowText`'s; see that date below.) `PlaceMapRowLabel(placeChosen: Bool, hasSpot: Bool, namesSpot: Bool = false, spotName: String? =
  nil)` [`lily/Features/Create/Views/WizardPlaceMapRow.swift:PlaceMapRowLabel`]: a row that names its spot (a coach's area) says what
  the chosen spot is called under the title, with room to wrap, instead of "Set" beside it.
- **2026-12-14.** `PlaceMapRowLabel(placeChosen: Bool, hasSpot: Bool, namesSpot: Bool = false, spotName: String? =
  nil, isSetOnMap: Bool = false)` [`lily/Features/Create/Views/WizardPlaceMapRow.swift:PlaceMapRowLabel`]: it draws the words of
  `PlaceMapRowText` ([Models](../Models/EGM.md)) and decides none itself. `WizardPlaceMapRow` is unchanged.

- **2026-12-25** (review finding LC-05). `WizardMapPage(draft: Binding<Draft>, placeChosen: Bool)`
  (`lily/Features/Create/Views/CreationWizardView.swift:WizardMapPage`): the picker confirms on Done while
  `placeChosen` is false. The creation flows pass the draft's `placeChosen`
  (`CreationWizardView.swift:CreationWizardView.mapPage`), the coach flow `CoachAreaDraft.isChosen`
  (`lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.pushedPage`).

## Invariants

- One-way kind, trivially: the kind's first step is the stack root (2026-11-11), so back stops there and no kind
  choice exists inside the wizard to revisit — a mispick is corrected by cancelling and reopening from the menu.
  While a submit is in flight the shell's `NavigationStack` is `.allowsHitTesting(!isSubmitting)`
  (`WizardShell.body`): the whole flow takes no touches, so Back, Cancel and the fields stay where they are
  and as they look, and nothing pages back or edits the draft under the request — the locked-while-busy contract,
  beside `requestClose`'s `guard !isSubmitting` and the refused interactive dismissal. (Before 2026-11-30 the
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
  only when the flow `isDirty`, closing silently otherwise; interactive dismissal is refused while a submit is in
  flight *or* the draft is dirty, so a dirty draft is never swiped away silently and a write's outcome is never
  unknown (`WizardShell.body`); while submitting Cancel takes no touch and the close it asks for is refused
  (`WizardShell.requestClose` returns early), its look unchanged. Since 2026-12-07 these rules are the shell's, so
  every flow that fills it keeps them; what counts as dirty and as done is the flow's own model's.
- Lifecycle: `.task(id: model.kind)` runs `model.prepare()` when a kind is entered; `.onChange(of: model.draft)`
  (one `CreationDraft` value for every kind) reports edits to `model.noteDraftChanged()` (both on
  `CreationWizardView.body`); the shell dismisses itself
  when its `isDone` turns true (`WizardShell.body`). The flow's close is booked by the presenter after the real dismissal
  (`model.noteClosed()` in Explore's and Home's `wizardDismissed`, run by the shared presenter's real-dismissal
  guard, and in the group detail's `clearWizardAfterDismiss`), never on disappear, which a
  width-class re-host also fires. The error popup is mounted by the shell (`.errorPopup`), the one mount of this
  presentation.
- The scaffold's scroll reader brings `scrollTarget` (the page's focused field) into view, animated only when
  `\.motion` allows movement; the bottom bar is transparent — the primary capsule sits directly over the content
  and the aurora (the owner's third design round, 2026-11-11, superseding the 2026-11-10 opaque-bar pin, which the
  owner read as a dark grey slab); the step content's `wizardBarClearance` bottom padding keeps the last rows able
  to scroll clear of the capsule with the keyboard up. The place pages pass the focused field like every other
  page: the round-5 reveal of the detail line while suggestions showed (2026-11-12) was removed the same day (the
  sixth round — the owner read the scroll as a jump to the bottom), so the typed name and its suggestion card stay
  at the top and the map row scrolls clear of the capsule by hand in the clearance's room.
- A page that fades into the bar (`fadesIntoBar`, 2026-12-07; `WizardStepScaffold.layout`): for a page that is all
  content to its last row (a honeycomb of choices), where rows under the button would only blur through the
  capsule. The page and the bar are stacked instead of the bar being an inset: the scrolling page ends above the
  bar under the shared `BottomEdgeFade` mask ([`../../../Core/UI/Effects/EGM.md`](../../../Core/UI/Effects/EGM.md)),
  which reaches under the navigation bar so only the bottom edge fades, and its content pads its bottom by
  `DesignTokens.Layout.pinnedBarFadeHeight` instead of the bar's clearance, so the last row can be scrolled clear
  of the fade. Every other page keeps the inset. The pages that ask for it today are the coach flow's five steps
  (`lily/Features/Coaches/Views/CoachWizardPages.swift`: the honeycomb of the first, and on a page with a field
  the button, lifted by the keyboard, never stands over the row under the field); no creation page does, so the
  three creation flows draw as they did before the option existed.
- One live aurora per flow (the 2026-11-11 performance pass, after the owner's lag report): the shell's
  `ContentScreen` (`WizardShell.body`) is the only aurora in the wizard, a step page draws no background of its
  own, and a push
  composites one live aurora instead of two full aurora-and-grain layers — the pushed map picker included
  (`WizardMapPage`: `LocationPickerView(drawsBackground: false)` plus the cleared navigation container background; the round-3
  review caught the map push still drawing its own `ContentScreen`, fixed 2026-11-11); the per-push film numbers
  are in `docs/notes/design-and-ui.md`.
- Every added motion reads `\.motion`, never raw reduce-motion: the progress fill and the entrance slide are
  movement and settle instantly under reduced motion (the entrance fade stays — a fade in place is allowed either
  way); the auto-advancing pages (type, format, visibility) push with the stack's own transition.
- **2026-12-13, `WizardTypePicker`.** (Superseded 2026-12-15 for a search: the chosen type stays in sight
  after the matches, and the "any" entry stands while anything answers the query; see that date at the end
  of this section.) The search is the picker's own line and the list under it is every
  match at once as a honeycomb (chips at the accessibility text sizes); a query no name contains, with no
  "any" entry left, shows the picker's one-line empty state. The identifiers are the ones the grid had, so
  the walks are unchanged. A type page is a honeycomb to its last row and therefore ends above the bar's
  button and fades out into it (`fadesIntoBar`), like the interests page [`lily/Features/Create/Views/WizardTypePicker.swift:WizardTypePicker.body`].
- **2026-12-13, `PlaceMapRowLabel`.** (Superseded 2026-12-14 in what the naming form says once the spot was
  set on the map; see that date below.) Without `namesSpot` it is the `LabeledContent` it was (the title, and
  "Set" or "Not set"). With it, the title stands over the value in `.subheadline`, `.secondary`, wrapping
  (`fixedSize(horizontal: false, vertical: true)`), the two read as one element; the value is `spotName` once
  a spot is chosen and its name known, the "Set" wording while the name is not known, and "Not set" until a
  spot is chosen [`lily/Features/Create/Views/WizardPlaceMapRow.swift:PlaceMapRowLabel.body`].
- **2026-12-14, `PlaceMapRowLabel` draws, `PlaceMapRowText` says.** On a row that names its spot the title
  stands over the value, and the value's line is drawn only while there is one: after the spot was set on the
  map the title reads "Spot set on the map" with the spot's name under it, or alone while no name is known.
  A row that names no spot is the `LabeledContent` of the title and the value as before
  [`lily/Features/Create/Views/WizardPlaceMapRow.swift:PlaceMapRowLabel.body`, `PlaceMapRowLabel.words`].
- **2026-12-15, the type steps search by the pickers' one rule.** `WizardTypePicker.body` asks
  `EventTypeChipSubset.whole(matching: query, selected: chosen, anyTitle: anyTitle)`
  (`docs/egm/lily/Core/UI/Components/EGM.md`, same date), where `chosen` is every known type the caller draws
  selected. With no query the page is every known type in the known order, as before. With one: every match
  by `String.matchesSearch`, then the chosen type when it is no match, so a step entered again never hides
  its choice behind a search; the "any" entry (the group's) leads while anything answers the query, its own
  title included; and a query nothing answers shows the picker's one line over the choice, where the page
  was bare (`matchesNothing`). Until then the step filtered the known types itself and a chosen type that
  did not match was gone from the page [`lily/Features/Create/Views/WizardTypePicker.swift:WizardTypePicker.body`, `WizardTypePicker.chosen`].

## Side Effects

- None beyond presentation: the views call the model's actions and mount the shared popup; no storage, network or
  logging of their own (the model logs).

## Verification

- Run: `./scripts/ci.sh build` (zero `/lily/` warnings) and `./scripts/ci.sh unit` (the model behind every control:
  `lilyTests/Create/`). The wizard is reached through the "+" menu's items, the parked create intents, the group
  screen's create buttons and Home's per-segment create button (2026-11-14); the walks are pinned on a simulator by `LilySmokeTests`, `LilyGroupsTests`,
  `LilyEventEditTests`, `LilyProfileTests`, `LilyDiscoverTests`, `LilyTournamentTests` and `LilyIPadTests`
  (the seven UI classes of the third round's gate). The shell, the scaffold and the presenter under a second flow
  are walked by `lilyUITests/LilyCoachingTests.testBecomingACoachLandsOnCoaching` (2026-12-07): the coach flow's
  five steps, each a page that fades into the bar, to the submit, Next off on a blocked step, the flow closing on
  the Coaches root (its model: `lilyTests/Coaches/CoachWizardModelTests.swift`). That walk takes the place from a
  suggestion and never cancels, so no test pushes `WizardMapPage` from the coach flow, and the discard question is
  walked in the creation flow alone (`LilyGroupsTests`).
- **2026-12-13.** The type steps are walked by every creation walk that passes them (the identifiers
  `create-type-search`, `create-type-any` and `create-type-<wire name>` are unchanged); the picker's rules are
  pinned in Core (`lilyTests/UI/TypeSelectionTests.swift`, `TypeBubbleSizeTests.swift`). `PlaceMapRowLabel`'s
  naming form is drawn only by the coach's area row (`PlaceMapRowLabel(editor:)`,
  `lily/Features/Coaches/Views/CoachProfileFields.swift`, on the flow's place step and the coach profile page);
  no walk asserts the name under the title, and no unit test reads either view.
- **2026-12-14.** The row's words are pinned as a value (`lilyTests/Create/PlaceMapRowTextTests.swift`); the
  type steps' picker gained no rule of its own (a page-sized picker's short last row and its glyph size are
  Core's, `docs/egm/lily/Core/UI/Layout/EGM.md` and `Components/EGM.md`, same date).
- **2026-12-15.** `LilyEventEditTests.testTheWizardsTypeSearchKeepsTheChosenTypeInSight`
  (`lilyUITests/LilyEventEditTests+TypeSearch.swift`): the Type step entered again with padel chosen, "ten"
  typed (tennis and padel stand, football does not), then "zzz" ("No types match your search" over padel).
  The rule itself: `EventTypeChipSubsetTests.aListDrawnWholeIsSearchedByTheSameRule` and
  `theAnyEntryStandsWhileAnythingAnswersTheQuery` (`lilyTests/Events`). No walk searches the group's or the
  tournament's type step.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `WizardPlacePage<Draft: PlacePickingDraft>` (the place step of the three flows: the name field with
  its suggestions, the detail line, "Pick on the map"; the caller hands over its identifiers and, for a group,
  whether the name is marked optional) [`lily/Features/Create/Views/WizardPlacePage.swift:WizardPlacePage`] and
  `WizardHostingGroupPage` (the hosting-group step of a game and a tournament)
  [`lily/Features/Create/Views/WizardHostingGroupPage.swift:WizardHostingGroupPage`]. `EventPlacePage`,
  `TournamentPlacePage`, `GroupPlacePage`, `EventGroupPage` and `TournamentGroupPage` are thin callers.
- Invariants: the bodies were moved, not redrawn: the same views in the same order with the same modifiers and
  the callers' own accessibility identifiers.
- Side Effects: none.
- Verification: the wizards' walks (`LilyCreateWizardTests`; not run in this step).
