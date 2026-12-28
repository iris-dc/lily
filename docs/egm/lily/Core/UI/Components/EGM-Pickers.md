# Core: UI Components, type pickers and filters

Source: `lily/Core/UI/Components/` (13 of its files). Part of the directory's contract; the index and the rules all
parts share are in [EGM.md](EGM.md).

The app's one way to pick an event type (a honeycomb of bubbles, chips at the accessibility text sizes, folded among
other fields or whole on a page, with a search), and what a filter shows of itself: its toolbar button, its dropdown
panel and the section that says a filter is on. The two `Layout` adapters the pickers stand on are here too.

The caller always owns the choice and the query: nothing here stores a selection, reads a view model or decides
what a filter narrows. This part must never draw filter criteria as a chip row on a screen, hide a chosen type behind
a fold or a search, or move a bubble when a list unfolds.

## Interface

### The type picker

- `lily/Core/UI/Components/TypeBubblePicker.swift:TypeBubblePicker`: every offered type as a honeycomb of bubbles,
  optionally led by an "any" bubble (`nil` in the closures) and headed by a search. It takes `anyTitle`,
  `anyIdentifier`, `types`, `isSelected`, `onSelect`, `identifier`, `size` and `search`.
- `lily/Core/UI/Components/TypeBubblePicker.swift:TypePickerSize`: `.page` (a screen that is all choices) or
  `.form` (a row among other fields); `shortRow` and `maximumColumns(in:)` follow from it.
- `lily/Core/UI/Components/TypeBubblePicker.swift:TypeSearch`: the search over the choices: the caller's query
  binding, the field's identifier, the fold toggle and `matchesNothing`.
- `lily/Core/UI/Components/TypeBubblePicker.swift:TypeFold`: the toggle that unfolds a list offered folded
  (`title`, `symbol`, `identifier`, `isEnabled`, `action`).
- `lily/Core/UI/Components/TypeBubble.swift:TypeBubble`: one choice: a glass circle with a glyph over a name,
  filled with the sport red once chosen; `init(type:isSelected:action:)` is a sport's bubble.
- `lily/Core/UI/Components/TypeSelection.swift:TypeSelection`: what a picker holds chosen: `.one`, `.oneOrAny` or
  `.many`; `types` and `isSelected(_:)`.
- `lily/Core/UI/Components/EventTypeChips.swift:EventTypeChips`: the same choices as wrapping `ChoiceChip`s, how
  the picker draws them at the accessibility text sizes.
- `lily/Core/UI/Components/EventTypeChips.swift:TypeFoldToggle`: the fold toggle as a quiet text control with an
  accent chevron.
- `lily/Core/UI/Components/TypeSearchField.swift:TypeSearchField`: the small search field that narrows what a
  screen already holds (the type pickers, Find's coaches); `prompt` defaults to the type pickers' placeholder.

### The folded picker

- `lily/Core/UI/Components/FoldedTypePicker.swift:FoldedTypePicker`: a type choice among other fields: the head
  of the offered list plus what is chosen, until "See all" appends the rest. It takes `caption`, `anyTitle`,
  `offered`, `selection` (a `TypeSelection`), `onSelect` and `identifiers`
  (`lily/Core/UI/Components/FoldedTypePicker.swift:Identifiers`).
- `lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeCompactPicker`: the edit form's choice, exactly
  one type.
- `lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeMultiCompactPicker`: the filter's choice, any
  number of types, with the "any" bubble clearing them.
- `lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeChipSubset`: the pure rule of which types a
  picker offers: `visible(matching:expanded:selected:among:anyTitle:)`, `selected(matching:chosen:pinned:)`,
  `whole(matching:selected:among:anyTitle:)`, answering a
  `lily/Core/UI/Components/EventTypeCompactPicker.swift:Visible` (`types`, `rest`, `showsExpander`,
  `showsCollapser`, `matchesNothing`, `offersAny`).

### Filters

- `lily/Core/UI/Components/FilterButtonLabel.swift:FilterButtonLabel`: what a filter's toolbar button shows; it
  takes `title`, `activeCount` and `showsCount`.
- `lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection`: the section that says a filter is on:
  the criteria in words and Reset. It takes `text`, `onOpen`, `onReset`, `floats` and `arrivesLast`.
- `lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterLeave`: Reset's moment as a pure rule
  (`isLeaving`, `lifts`, `ask()`, `callOff()`).
- `lily/Core/UI/Components/ActiveFilterSection.swift:filterFormIsUp`: the environment value the screen that
  presents the filter's form sets.
- `lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`: a toolbar button that drops a panel of
  criteria down from itself as a popover; it takes `title`, `isActive`, `identifier`, `footInset` and `panel`.
- `lily/Core/UI/Components/FilterDropdown.swift:DropdownPanel`: the dropdown's panel: a title row with Done over
  the criteria, on clear glass.
- `lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterButton`: Discover's one criterion as a dropdown: a
  single event type or any; `lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterPanel` is its panel.

### Layout adapters

- `lily/Core/UI/Components/HoneycombLayout.swift:HoneycombLayout`: packs equal circles like a honeycomb
  (`targetDiameter`, `gap`, `minimumColumns`, `maximumColumns`, `shortRow`); the rules are
  `HoneycombArrangement`'s ([Layout](../Layout/EGM.md)).
- `lily/Core/UI/Components/FlowLayout.swift:FlowLayout`: lays subviews out in wrapping lines (`spacing`,
  `rowSpacing`, `centersRows`); the rules are `FlowArrangement`'s.

## Invariants

### The type picker

- The caller owns the choice: one picker serves a single choice, a nullable one and a multiple one, and
  `TypeSelection` says what draws chosen; the "any" entry is chosen while no type is
  (`lily/Core/UI/Components/TypeSelection.swift:TypeSelection.isSelected(_:)`).
- At the accessibility text sizes the picker draws the same choices as wrapping chips under the same identifiers
  (`lily/Core/UI/Components/TypeBubblePicker.swift:drawsChips`).
- A page's list is drawn whole with a centred short row; a form's list may unfold, so its short row stands at the
  leading edge and no bubble moves (`lily/Core/UI/Components/TypeBubblePicker.swift:shortRow`).
- A form's bubbles stand at most `DesignTokens.Layout.typeBubbleFormColumns` across on a width that is not
  regular; a regular width and a page hold what fits
  (`lily/Core/UI/Components/TypeBubblePicker.swift:maximumColumns(in:)`).
- The picker says that nothing matches when the search says so, or when it has no "any" entry and no type to offer
  (`lily/Core/UI/Components/TypeBubblePicker.swift:TypeSearch`).
- A bubble and the search field set their glyph's scale themselves (`.imageScale(.medium)`), so a panel raised
  from a toolbar does not enlarge them (`lily/Core/UI/Components/TypeBubble.swift:TypeBubble`,
  `lily/Core/UI/Components/TypeSearchField.swift:TypeSearchField`).
- A fold toggle is never a chip: secondary text beside an accent chevron, with a chip-sized hit area; disabled it
  keeps its place (`lily/Core/UI/Components/EventTypeChips.swift:TypeFoldToggle`).

### What a picker offers

- Without a query the head is the first `DesignTokens.Layout.collapsedTypeChipCount` offered types; collapsed,
  "See all" stands; expanded, the head stays as it is and the rest follows in order, with "Show less"
  (`lily/Core/UI/Components/EventTypeCompactPicker.swift:visible(matching:expanded:selected:among:anyTitle:)`).
- Every selected type that is offered and not among those shown follows them, so a choice is never hidden by a
  fold or by a search; a selected type that is not offered stays unoffered
  (`lily/Core/UI/Components/EventTypeCompactPicker.swift:chosen(_:among:beyond:)`).
- A non-empty query shows every match and neither fold control; the "any" entry is found by its title; where
  nothing answers, `matchesNothing` is true and the "any" entry is not offered
  (`lily/Core/UI/Components/EventTypeCompactPicker.swift:Visible`).
- Without a query the head is read against the selection the list unfolded on (`pinned`), so a pick in the rest
  moves no bubble until a fold; with a query the choice is read as it stands
  (`lily/Core/UI/Components/EventTypeCompactPicker.swift:selected(matching:chosen:pinned:)`).
- A list drawn whole follows the folded list's rule under a query
  (`lily/Core/UI/Components/EventTypeCompactPicker.swift:whole(matching:selected:among:anyTitle:)`).
- The folded picker is one `Form` row whose identity changes with the fold, caption included, so the `Form`
  replaces the cell in one non-animated update (`lily/Core/UI/Components/FoldedTypePicker.swift:typeFold(_:)`).

### Filters

- A filter's button is active while `activeCount` is above zero: the filled glyph in the accent with the count
  beside it (unless `showsCount` is false); otherwise the outline glyph in ink
  (`lily/Core/UI/Components/FilterButtonLabel.swift:FilterButtonLabel`).
- Reset takes the section away first and lifts the filter once it has gone; a second tap meanwhile asks for
  nothing; the filter's form coming up, or criteria named anew, calls the reset off
  (`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterLeave.ask()`,
  `lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterLeave.callOff()`).
- The section's Reset is a card's quiet button and its words open the filter; its margins, and whether it shows,
  are the caller's (`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection`).
- The section carries `AccessibilityIdentifiers.activeFilter`, `activeFilterOpen` and `activeFilterReset`
  (`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection`).
- A dropdown stays a popover on a compact width, ends above the screen's foot (`DropdownPanelRoom`) and wears
  `presentedFromToolbar()` (`lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`).
- The dropdown's room is worked out in the button's `body`, from the window's height, `footInset` and where the
  button stands now, and handed to the popover as a value: the popover's content never reads the button's state
  itself, which outside the body reads as the body's last run left it
  (`lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`).
- A dropdown panel tells its content that it stands on glass (`\.standsOnGlass`) and carries
  `AccessibilityIdentifiers.filterPanel`; its title row stays in reach while the criteria scroll under it
  (`lily/Core/UI/Components/FilterDropdown.swift:DropdownPanel`).
- Discover's type filter is a dropdown, never a row of choices on the page; its panel opens with the chosen type
  in sight (`lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterPanel`).

### Layout adapters

- `HoneycombLayout` proposes every subview the square its circle fills and takes its metrics from
  `HoneycombArrangement` at the proposed width (`lily/Core/UI/Components/HoneycombLayout.swift:HoneycombLayout`).
- `FlowLayout` measures the subviews and leaves wrapping to `FlowArrangement`
  (`lily/Core/UI/Components/FlowLayout.swift:FlowLayout`).

## Side Effects

- None beyond drawing and calling the caller's closures. `ActiveFilterSection` holds its leave in view state and
  calls `onReset` at the end of its fade. `FilterDropdownButton` and `TypeFilterButton` present a popover.
- No network, disk, navigation or log.

## Verification

- `./scripts/ci.sh unit`: `lilyTests/Events/EventTypeChipSubsetTests.swift` (what a picker offers, folded,
  unfolded and under a query), `lilyTests/UI/TypeSelectionTests.swift`, `lilyTests/UI/TypeBubbleSizeTests.swift`
  and `lilyTests/UI/TypeBubbleNameFitTests.swift` (the bubbles' size and that every name fits),
  `lilyTests/UI/ActiveFilterLeaveTests.swift`, `lilyTests/UI/HoneycombArrangementTests.swift`,
  `lilyTests/UI/FlowArrangementTests.swift`, `lilyTests/UI/DropdownPanelRoomTests.swift`.
- `./scripts/ci.sh ui`: `lilyUITests/LilyEventEditTests+TypeSearch.swift` (a type search keeps the chosen type in sight),
  `lilyUITests/LilyDiscoverTests+TypePanel.swift` (Discover's dropdown), `lilyUITests/LilySmokeTests+Filter.swift`
  and `lilyUITests/LilySmokeTests+ActiveFilter.swift` (the filter's button and the section with Reset),
  `lilyUITests/LilySmokeTests+TypeChips.swift` (the choices as chips at the accessibility sizes),
  `lilyUITests/LilySignInTests+Interests.swift` (the picker on a page).
- The honeycomb, the fold and the section's leave are checked as rendered, on a recording for the motion.
