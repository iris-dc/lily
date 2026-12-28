# Events: Views, the edit form and the place fields

Source: `lily/Features/Events/Views/` (`EditEventSheet.swift`, `EventDraftSheet.swift`, `EventDraftForm.swift`,
`EventDraftForm+Place.swift`, `EventDetailsFields.swift`, `EventPlayersFields.swift`,
`EventFinishTimeControl.swift`, `HostingGroupRow.swift`, `SkillLevelPicker.swift`, `PriceAmountField.swift`,
`LocationPickerView.swift`, `PlaceFields.swift`, `PlaceNameField.swift`, `PlaceDetailField.swift`,
`PlacePickerRow.swift`). One part of the directory's contract; the index is [`EGM.md`](EGM.md).

The host's edit form of a game, and the fields other forms draw too: the creation wizard's pages draw the same
players, details and finish-time fields, and every form that asks for a spot (a group's, a tournament's, a match's
schedule, a coach's) draws the place fields and pushes the map picker.

A new game is made in the creation wizard, not in this form. The form validates nothing itself: it shows the
first issue its model names. No field rewrites what the draft holds on its own, and the map's own arrival never
chooses a spot. The map picker is a page pushed on the form's stack, never a sheet over a sheet. The accent never
colours a field's text.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

- `EditEventSheet`: the host's game in the event form (`viewModel`, `errorCenter`)
  [`lily/Features/Events/Views/EditEventSheet.swift:EditEventSheet`].
- `EditEventPage`: the same form as a page pushed on a stack (`viewModel`), for a detail that stands in a sheet:
  a `DraftScreen` with no Cancel, left by the bar's back button
  [`lily/Features/Events/Views/EditEventSheet.swift:EditEventPage`].
- `EventDraftSheet<Model>`: the event form in the shared draft sheet (`viewModel`, `title`, `submitTitle`,
  `errorCenter`) [`lily/Features/Events/Views/EventDraftSheet.swift:EventDraftSheet`].
- `EventDraftForm<Model>`: every field of the host's own game over an `EventDraftEditing` model
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm`].
- `EventPlayersFields<Model>`: the player limit and its number
  [`lily/Features/Events/Views/EventPlayersFields.swift:EventPlayersFields`].
- `EventDetailsFields<Model>`: the description, the host's wish, the level and the price
  [`lily/Features/Events/Views/EventDetailsFields.swift:EventDetailsFields`].
- `EventFinishTimeControl<Model>`: the optional finish time
  [`lily/Features/Events/Views/EventFinishTimeControl.swift:EventFinishTimeControl`].
- `HostingGroupRow`: which group hosts a game or a tournament (`lockedGroup`, `showsNoEligibleGroups`,
  `eligibleGroups`, `selection`) [`lily/Features/Events/Views/HostingGroupRow.swift:HostingGroupRow`].
- `SkillLevelPicker`: the one list of levels (`selection`); callers style it from outside
  [`lily/Features/Events/Views/SkillLevelPicker.swift:SkillLevelPicker`].
- `PriceAmountField`: a typed price with its currency; made with
  `init(text:placeholder:currencyCode:label:identifier:currencyIdentifier:currencySelection:focus:)`
  [`lily/Features/Events/Views/PriceAmountField.swift:PriceAmountField`].
- `LocationPickerView`: the map that picks a spot; made with `init(coordinate:drawsBackground:confirmsOnDone:)`
  [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView`].
- `PlaceFields<Field>`: the name row, the optional detail row and the map row of a form that asks for a spot;
  `PlaceFields.Detail` carries the detail line's binding and identifier; one `init` takes the form's focus
  (`focus:equals:`), the other none [`lily/Features/Events/Views/PlaceFields.swift:PlaceFields`].
- `PlaceNameField<Field>`: the place name's field; four inits, with or without the form's focus and with or
  without the suggestion seam (`suggestions:query:search:`)
  [`lily/Features/Events/Views/PlaceNameField.swift:PlaceNameField`].
- `PlaceSuggestionRows`: the geocoder's rows (`suggestions`, `pick`)
  [`lily/Features/Events/Views/PlaceNameField.swift:PlaceSuggestionRows`].
- `PlaceDetailField`: the optional detail line under the address (`detail`, `identifier`)
  [`lily/Features/Events/Views/PlaceDetailField.swift:PlaceDetailField`].
- `PlacePickerRow`: the form row that opens the picker and reads the spot back (`coordinate`, `placeChosen`)
  [`lily/Features/Events/Views/PlacePickerRow.swift:PlacePickerRow`].

## Invariants

### The edit form

- The sheet is Core's `DraftSheet` around `EventDraftForm`, with the create form's Cancel and submit identifiers
  [`lily/Features/Events/Views/EventDraftSheet.swift:EventDraftSheet.body`].
- The form's sections are the game, where, how many and the optional details
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.body`].
- Under each section stands the first thing still wrong with it, through `viewModel.issue(for:)`: the game's
  footer names a missing or long title, a start too soon, a finish before the start and a time too far ahead
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.gameSection`].
- The Where footer names a missing place, a place not chosen and a long name, and reads the section's hint while
  none holds [`lily/Features/Events/Views/EventDraftForm+Place.swift:EventDraftForm.whereSection`].
- The players' footer carries the limit's hint and names a capacity out of range or below those already in
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.playersSection`].
- The details' footer names a long description or wish and an unreadable or out-of-range price
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.detailsSection`].
- The start's picker runs from `viewModel.earliestStart` to `viewModel.latestTime`, widened to the start the
  draft holds (`holding(_:)`), so the picker shows the time the draft holds and the footer says what is wrong
  with it [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.gameSection`].
- With `viewModel.fixedStart` set the start is a read-only row (`AccessibilityIdentifiers.createFixedStart`) in
  place of the picker, and the footer adds that the start is fixed
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.gameSection`].
- The title's submit moves the focus to the place's name
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.gameSection`].
- The type is the single-choice `EventTypeCompactPicker`, which draws its own caption
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.typeChips`].
- The group row shows only for a game with a `lockedGroup`, read-only: the group a game is hosted in cannot
  change [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.gameSection`].
- Leaving the place name's focus empties the suggestions from the form itself, because a `Form` culls a row that
  is off the viewport [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.body`].
- The form's stored state (`suggestions`, `focusedField`) stays in the main file; the Where section is an
  extension in `EventDraftForm+Place.swift`
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.suggestions`].

### The Where section of the form

- The name field asks the geocoder when `draft.placeSuggestionQuery` gives a text, through
  `viewModel.placeSuggestions(for:)`
  [`lily/Features/Events/Views/EventDraftForm+Place.swift:EventDraftForm.whereSection`].
- A spot from the map picker is written through `draft.pickSpot(_:)`, the user's choice
  [`lily/Features/Events/Views/EventDraftForm+Place.swift:EventDraftForm.pickedCoordinate`].
- Picking a suggestion applies it to the draft (name and spot at once), empties the rows and drops the focus
  [`lily/Features/Events/Views/EventDraftForm+Place.swift:EventDraftForm.suggestionRows`].
- The detail line wears the shared `OptionalMarker`
  [`lily/Features/Events/Views/EventDraftForm+Place.swift:EventDraftForm.detailRow`].
- The map row is told whether the draft's place is chosen (`draft.placeChosen`)
  [`lily/Features/Events/Views/EventDraftForm+Place.swift:EventDraftForm.whereSection`].

### The fields the wizard shares

- The player limit is a segmented picker over `PlayerLimit.allCases`; the stepper shows only while the limit has
  a capacity, over `viewModel.capacityRange`
  [`lily/Features/Events/Views/EventPlayersFields.swift:EventPlayersFields.body`].
- Each field of the details that may be left empty wears the `OptionalMarker` under it; the level's picker stays
  unmarked, its "Any level" already saying so
  [`lily/Features/Events/Views/EventDetailsFields.swift:EventDetailsFields.body`].
- The draft holds the price as text (`draft.priceText`) and reads it on every change, so a submit never races a
  pending commit of the decimal pad; the symbol beside it is the currency menu over `draft.currencyCode`
  [`lily/Features/Events/Views/EventDetailsFields.swift:EventDetailsFields.priceRow`].
- While no finish is set the control is an add affordance, which sets `draft.proposedFinish(from:upTo:)` of the
  model's earliest finish and latest time
  [`lily/Features/Events/Views/EventFinishTimeControl.swift:EventFinishTimeControl.body`].
- A set finish is a picker over `draft.finishRange(from:upTo:)` widened to the finish the draft holds, with a
  button that clears it; the control never rewrites the start or the finish by itself. For a game that began
  the range starts at the model's `earliestFinish`, not at the start, and the Game section's footer names a
  finish set further back (`.endsTooFarBack`, "Pick a time no more than 23 hours back")
  [`lily/Features/Events/Views/EventFinishTimeControl.swift:EventFinishTimeControl.offered`;
  `lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm.gameSection`].
- The add affordance is ink text with the accent on its plus mark alone
  [`lily/Features/Events/Views/EventFinishTimeControl.swift:EventFinishTimeControl.body`].
- The group row is the locked group read-only, else "No group" read-only when `showsNoEligibleGroups`, else a
  `Menu` whose label is the whole row over "No group" and the eligible groups
  [`lily/Features/Events/Views/HostingGroupRow.swift:HostingGroupRow.body`].
- All three shapes of the group row answer to `AccessibilityIdentifiers.createGroup`, and the menu's title reads
  in ink, not in the accent [`lily/Features/Events/Views/HostingGroupRow.swift:HostingGroupRow.body`].
- The levels are "Any level" over `SkillLevel.known`: a level this build cannot name is never offered
  [`lily/Features/Events/Views/SkillLevelPicker.swift:SkillLevelPicker.body`].

### The price field

- The field is a trailing decimal-pad field at `DesignTokens.Layout.priceFieldWidth` with the currency's symbol
  beside it [`lily/Features/Events/Views/PriceAmountField.swift:PriceAmountField.body`].
- Given `currencySelection` the symbol is a menu over `AppConfig.Currency.offered`; without it the symbol is a
  plain fact [`lily/Features/Events/Views/PriceAmountField.swift:PriceAmountField.currencyMark`].
- A currency the row does not offer leads the menu while it is the one in force, so the menu always shows the
  choice [`lily/Features/Events/Views/PriceAmountField.swift:PriceAmountField.offeredCodes`].
- The currency's identifier stays on whichever shape renders, so a reader finds one element either way
  [`lily/Features/Events/Views/PriceAmountField.swift:PriceAmountField.currencyMark`].

### The place fields

- `PlaceFields` draws rows and no `Section`: the form keeps its header and footer
  [`lily/Features/Events/Views/PlaceFields.swift:PlaceFields.body`].
- The detail row stands only for a form that hands a `Detail`, and wears the `OptionalMarker`
  [`lily/Features/Events/Views/PlaceFields.swift:PlaceFields.body`].
- The name wears the marker exactly while `nameMarked`, the caller's rule that the place is optional
  [`lily/Features/Events/Views/PlaceFields.swift:PlaceFields.nameRow`].
- The name's focus is the field's own unless the form passes its `FocusState` binding with `equals:`
  [`lily/Features/Events/Views/PlaceNameField.swift:PlaceNameField.isFocused`].
- A suggesting field waits `AppConfig.Events.placeSuggestionDebounce` after the last keystroke, then asks only
  while it holds the focus and `query()` gives a text; otherwise it empties the rows
  [`lily/Features/Events/Views/PlaceNameField.swift:PlaceNameField.refresh(_:)`].
- An answer that comes back after the field lost the focus, the name changed or the task ended is dropped: the
  search does not stop when cancelled [`lily/Features/Events/Views/PlaceNameField.swift:PlaceNameField.refresh(_:)`].
- Losing the focus empties the rows [`lily/Features/Events/Views/PlaceNameField.swift:PlaceNameField.body`].
- The composing view owns the suggestions, because the rows may stand anywhere in its layout; what a pick does
  stays with it too [`lily/Features/Events/Views/PlaceNameField.swift:PlaceSuggestionRows`].
- The suggestion rows use semantic styles only: an asset colour stored in these rows crashes the list's diff, so
  the title takes `Color.primary` and the glyph the button's tint
  [`lily/Features/Events/Views/PlaceNameField.swift:PlaceSuggestionRows.body`].
- A suggestion row is found under `AccessibilityIdentifiers.createPlaceSuggestion(_:)` of its index
  [`lily/Features/Events/Views/PlaceNameField.swift:PlaceSuggestionRows.body`].
- `PlaceDetailField` is the bare field; its callers add the marker in their own layout
  [`lily/Features/Events/Views/PlaceDetailField.swift:PlaceDetailField.body`].
- The map row pushes `LocationPickerView` on the form's stack and reads "Spot set" only for a chosen place with
  a coordinate; a proposed spot never counts as a choice, and the exact coordinates stay on the picker
  [`lily/Features/Events/Views/PlacePickerRow.swift:PlacePickerRow.body`].
- While the place is not chosen the map row's label reads as the explicit alternative
  [`lily/Features/Events/Views/PlacePickerRow.swift:PlacePickerRow.placeChosen`].

### The map picker

- The pin is fixed at the centre of the map's frame, and the point under it is the spot: the frame's centre is
  converted through the map's proxy, the camera's centre being only the fallback before the frame is known
  [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.spotUnderPin(_:fallback:)`].
- A settle of the map is written only when `PickerSettlePolicy.isAChoice(_:current:movedByUser:)` holds: the
  map's own arrival, and a move that barely nudged a chosen spot, write nothing and never turn Save on
  [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.settle(under:fallback:)`].
- The camera counts as the person's only once MapKit writes `position` (a gesture or the map's location button);
  the page never writes it after `init`
  [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.movedByUser`].
- With `confirmsOnDone`, Done writes `PickerSettlePolicy.spotConfirmedByDone(underPin:proposal:)` before it
  leaves; without it Done only leaves; the back button never confirms
  [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.confirmSpot()`].
- A spot already set opens as a neighbourhood around it (`AppConfig.Location.pickerRegionMeters`); without one
  the map follows the user, so no fixture coordinate stands in for a real spot
  [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.startPosition(for:)`].
- The footer takes real room under the map instead of insetting the safe area, which keeps the pin on the map's
  centre [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.layout`].
- The picker draws its own `ContentScreen` unless `drawsBackground` is false, for a presenter that already draws
  the aurora [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.screen`].

## Side Effects

- The form and its fields write the model's `draft` through bindings and read its issues; nothing else of the
  model is called but `placeSuggestions(for:)`
  [`lily/Features/Events/Views/EventDraftForm.swift:EventDraftForm`;
  `lily/Features/Events/Views/EventDraftForm+Place.swift:EventDraftForm.whereSection`].
- The sheet hands `errorCenter` to Core's `DraftSheet`, which mounts the popup and holds the page that submits
  [`lily/Features/Events/Views/EventDraftSheet.swift:EventDraftSheet.body`].
- A suggesting name field runs one debounced task per change of the name and calls the caller's `search`
  [`lily/Features/Events/Views/PlaceNameField.swift:PlaceNameField.body`].
- The map row pushes the picker; the picker writes the caller's `coordinate` binding and calls `dismiss()` on
  Done [`lily/Features/Events/Views/PlacePickerRow.swift:PlacePickerRow.body`;
  `lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.footer`].
- MapKit: the picker shows the user's position and the map's own location button
  [`lily/Features/Events/Views/LocationPickerView.swift:LocationPickerView.map`].

## Verification

- Unit tests of what the form draws: `lilyTests/Events/EditEventViewModelTests.swift`,
  `lilyTests/Events/EditEventPlaceTests.swift`, `lilyTests/Events/EditBegunEventTests.swift`,
  `lilyTests/Events/EditEventStartMovesTests.swift`, `lilyTests/Events/EventDraftTests.swift`,
  `lilyTests/Events/EventDraftEditingTests.swift`, `lilyTests/Events/EventDraftPlaceTests.swift`,
  `lilyTests/Events/EventDraftPriceTests.swift`, `lilyTests/Events/EventDraftWindowTests.swift`,
  `lilyTests/Events/PlaceDraftTests.swift`, `lilyTests/Events/SkillLevelTests.swift`,
  `lilyTests/Events/PickerSettlePolicyTests.swift`, `lilyTests/System/ClosedRangeHoldingTests.swift`.
- `lilyTests/Events/EventDateHintTests.swift` reads the form itself as it stands in a window: the game section's
  hint for a time past what the backend takes, and the Starts row showing the time the draft holds.
- UI tests: `lilyUITests/LilyEventEditTests.swift` (the host's edit, Save turning on only after the map is
  dragged, the type picker), `lilyUITests/LilyEventEditTests+Begun.swift` (a begun game keeps its start),
  `lilyUITests/LilyEventEditTests+WizardMap.swift` (the wizard's map chooses no spot by itself),
  `lilyUITests/LilyDiscoverTests.swift` (a public group's place through the shared fields).
- A `Form` row below the fold is not in the accessibility tree: a UI test scrolls to it first.
- A change to the form is checked on a simulator by screenshot, at the largest text size too.
