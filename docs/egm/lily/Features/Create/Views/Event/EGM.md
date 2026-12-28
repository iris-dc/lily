# Create Views: Event pages

Source: `lily/Features/Create/Views/Event/`

## Overview

The event flow's seven one-idea pages (the owner's second design round, 2026-11-10, superseding slice 2's three-step
grouping): custom glass layouts over the aurora (never `Form`s — the substrate the owner picked from the 2026-11-10
side-by-side prototype), composed from the slice-1 shared components, section contents in `GlassCard` containers and
text fields in the `lilyField()` / `lilyMultilineField()` glass capsules. Every page renders inside
`WizardStepScaffold` (progress mark, a caption under every title, entrance motion, transparent bottom bar — the
third design round, 2026-11-11), binds to the view model
through `EventDraftEditing` and reads the wizard through `CreationWizardControlling` (slice 3, 2026-11-11 — a page
is generic over its own kind's view model alone); every create field identifier is byte-identical to the form's, so
the UI tests only change navigation. The walk is Name / Type / When / Hosting group / Place / Players / Details, the hosting-group
page conditional on the opening (`CreationSteps.eventSteps(opening:)`).

## Interface

- `EventNamePage<Model>` (`lily/Features/Create/Views/Event/EventNamePage.swift:EventNamePage`): the title capsule
  (`create-title`) with the keyboard up on entry (`.onAppear` focuses the field; the scaffold's `scrollTarget`
  keeps it visible) and `WizardIssueHint` under it; the partition gives it `titleMissing`/`titleTooLong`.
- `EventTypePage<Model>` (`EventTypePage.swift:EventTypePage`): the shared `WizardTypePicker` — a search field
  (`create-type-search`) over the compact two-column grid (a honeycomb of type bubbles since 2026-12-13,
  Core's `TypeBubblePicker`, the page passing `fadesIntoBar: true`; since 2026-12-15 a search keeps the
  chosen type in sight after its matches, see [the picker's contract](../EGM.md)), one card per `EventType.known`
  (`create-type-<wireName>`, `AccessibilityIdentifiers.createEventType(_:)`), the accent check on the draft's
  current type (the third design round, 2026-11-11: the full-width cards outgrew the longer type list); picking
  writes `draft.type` and auto-advances through `wizard.advance(from:)` — the push animation
  is the stack's own — and re-entering shows the current choice, whose card advances again. No issues by design.
- `EventWhenPage<Model>` (`EventWhenPage.swift:EventWhenPage`): the start `DatePicker` floored at
  `viewModel.earliestStart` and the shared optional finish control (`EventFinishTimeControl`: the add affordance
  `create-ends-at-add`, an ink `lilyTextButton` with the accent on its plus mark alone (the round-3 review,
  2026-11-11), the shared `OptionalMarker` below the add row (2026-11-13, the seventh round: one placement — below
  the control — everywhere), the picker `create-ends-at` floored at the
  start, the clear `create-ends-at-remove`) in one
  `GlassCard`; owns `startsAtTooSoon` and `endsBeforeStart` (2026-11-11).
- `EventGroupPage<Model>` (`EventGroupPage.swift:EventGroupPage`): on the walk exactly when the opening offers the
  choice (groups flag on, no locked seed, a group to host in at opening — `Opening.hasEligibleGroups`); the shared
  `HostingGroupRow` behind an outer label (`create-group`, `labelsHidden()`) in the card, drawn at once: the
  wizard's `.task` reads the groups as it opens (`prepare()` sets `hasLoadedGroups` before its first suspension,
  no request) and this step is never the walk's first, so the placeholder the card showed until
  `viewModel.hasLoadedGroups` could not be drawn and left on 2026-12-10 with its fade
  (`EventGroupPage.swift:EventGroupPage.groupCard` (moved 2026-12-26: `WizardHostingGroupPage.groupCard`, the page
  both wizards' group step draws)), and — should the groups change between the opening and the
  prepare read —
  the read-only "No group" row with the no-eligible-groups explanation under the card, both keyed on the same
  loaded-and-empty read; the scaffold's caption says what hosting in a group means and that No group keeps the
  event open. No issues: an optional choice has nothing to refuse.
- `EventPlacePage<Model>` (`EventPlacePage.swift:EventPlacePage`): the shared `PlaceNameField` in the glass capsule
  (`create-location-name`) owning the debounce and stale-drop rules, its `PlaceSuggestionRows` in one `GlassCard`
  directly under the field (a pick applies the suggestion and clears the rows), the optional detail line
  (`PlaceDetailField`, `create-location-detail`, `OptionalMarker` under the capsule; 2026-11-12), then the shared
  `WizardPlaceMapRow` (`create-pick-on-map`; "Or set the spot on the map" and "Not set" until the place is chosen —
  human copy, never raw coordinates) pushing `LocationPickerView` as the path element `CreationStep.eventMap`
  (named in full since 2026-12-07: the row is generic over the value it pushes) — the
  wizard's stack is bound to the typed `[CreationStep]` path, which disables a link carrying any other value, and
  the shell's `navigationDestination` renders the picker (the shared `WizardMapPage`,
  [`../EGM.md`](../EGM.md)). The round-5 rule is the scaffold caption
  (`eventPlaceCaption`, aliasing the reworded `whereHint`): a place is a tapped suggestion or a spot set on the map,
  typed text alone counts for nothing; the hint slot carries the step's issues alone
  (`placeMissing`/`placeNotChosen`/`locationNameTooLong`). A map spot goes through `EventDraft.pickSpot` (the
  user's choice).
- `EventPlayersPage<Model>` (`EventPlayersPage.swift:EventPlayersPage`): the shared `EventPlayersFields` (segmented
  limit `create-player-limit`, stepper `create-capacity`) in a card with the per-limit hint under it, and the level
  behind an outer label (`SkillLevelPicker`, `lilyMenuPicker`, `labelsHidden`); owns
  `capacityOutOfRange`/`capacityBelowParticipants`.
- `EventDetailsPage<Model>` (`EventDetailsPage.swift:EventDetailsPage`): the final step, all of it optional (the
  scaffold caption says so, and each field wears the shared `OptionalMarker` below it, 2026-11-11; the price marker
  moved out of the card 2026-11-13, the seventh round) — one card with the price label and the shared
  `PriceAmountField`, the marker under the card (`create-price`; `create-price-currency` is the inline
  currency menu, `currencySelection: $draft.currencyCode`, defaulting to the settings currency the draft was seeded
  with — the event keeps its own on the wire), the description (`lilyMultilineField`) and looking-for (`lilyField`)
  capsules each over their marker; `WizardIssueHint` closes the page
  and the scaffold's bottom bar carries the submit button here (`create-submit`). Owns the remaining issues
  (`descriptionTooLong`, `lookingForTooLong`, `priceUnreadable`, `priceOutOfRange`).

## Invariants

- The issue partition renders where it gates: each page shows only `wizard.blockingMessage(on:)` for its own
  step (the model maps the copy through `AppBranding.Events.Create.message(for:)`), in the shared `ValidationHint`
  look; per-page gating refreshes on every render, the final gate stays authoritative in the scaffold.
- Focus and keyboard: the name and details pages pass their focused field as the scaffold's `scrollTarget` and mark
  the fields with `.id`; identifiers are stamped on the fields themselves, before the capsule modifiers, so the
  XCUI queries keep finding the text fields. Every page with a field clears its focus when the wizard's path changes
  (`.onChange(of: wizard.path)` — on disappear the view is already leaving the hierarchy and the focus write is
  ignored): a field left focused keeps the keyboard through a push, and on the pop-back the scaffold's bottom bar
  never picks up that keyboard's inset, leaving Next covered (the slice-2 review's back walk, 2026-11-10). The name
  page focuses its field on entry — the owner's keyboard-up-on-entry rule — which also re-presents the keyboard on
  a pop-return.
- Step captions belong to the scaffold (`AppBranding.Create.event*Caption`), never to the pages, so the one-line
  rule and the secondary-ink style are pinned in one place.
- No new copy and no literals: every string reads through `AppBranding.Events.Create`, `AppBranding.Events` or
  `AppBranding.Create`.
- **2026-12-23.** `EventWhenPage`'s start picker is `in: viewModel.earliestStart...viewModel.latestTime`; the
  page's hint names `.tooFarAhead` through the wizard's `blockingMessage(on:)`
  [`lily/Features/Create/Views/Event/EventWhenPage.swift:EventWhenPage.body`]. The create walks
  (`LilySmokeTests.testCreatingAGameOpensItsDetailAndShowsItOnHome`, the two of `LilyEventEditTests`, the two
  of `LilyGroupsTests`) passed over it the same day.

- **2026-12-24, the last polish.** `EventWhenPage` gives the start picker `earliestStart...latestTime` widened to `draft.startsAt`
  [`lily/Features/Create/Views/Event/EventWhenPage.swift:EventWhenPage`].

## Side Effects

- None beyond the bindings into the view model's draft; the geocoder is only reached through the view model's
  `placeSuggestions(for:)` seam (`PlaceNameField`'s debounced task).

## Verification

- Run: `./scripts/ci.sh build` (zero `/lily/` warnings); the model and partition behind the pages:
  `./scripts/ci.sh unit` (`lilyTests/Create/`). The rendered pass (compact and regular, keyboard up, accessibility
  sizes) runs with the Explore wiring per the plan's verification section; the smoke walk
  (`LilySmokeTests.testCreatingAGameOpensItsDetailAndShowsItOnHome`) asserts the created game's detail landing,
  then Home, and still taps `create-pick-on-map` and asserts the picker's bar on a simulator.

- **2026-12-24, the last polish.** `EventDateHintTests.theWizardsWhenStepDrawsTheHintUnderItsCard` (hosted: the page stands taller by the
  hint's line, the Starts row's label).
