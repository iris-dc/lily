# Coaches: Views: Find and its filter

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `CoachFindView`, `CoachCard`, `CoachFilterButton`, `CoachFilterSheet`.

The Find pane of the Coaches root: the way into coaching, the search field, the coach cards and the filter's
form. These views draw `CoachListViewModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) and never filter,
rank or load by themselves; scrolling and pull-to-refresh are the root's ([`EGM-Root.md`](EGM-Root.md)).

## Interface

- `lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView`: the pane, built by `CoachesView` with the list's
  model, the door's placement (`CoachDoorPlacement`) and three callbacks (`onBecomeCoach`, `onNotNow`,
  `onOpenFilter`).
- `lily/Features/Coaches/Views/CoachCard.swift:CoachCard`: a coach on Find (`coach`, `distance`, `now`).
- `lily/Features/Coaches/Views/CoachCard.swift:CoachRatingLine`: a coach's rating in a line, or "New" for a coach
  nobody reviewed.
- `lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton`: the toolbar button that presents the
  filter (`viewModel`, `errorCenter`, the root's `isPresented` binding).
- `lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet`: the filter's form (`viewModel`, `onDone`).

## Invariants

- The order on the pane is: the door's card (while placed as `card`), the search field, the active filter's
  section (while `filterLine` is set), the list's state, and the door's quiet row under the list (while placed as
  `row`) (`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.body`).
- The door's card stands only in the states `list` and `empty`; it is not drawn while the list is loading,
  failed or matches nothing (`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.showsCard`).
- The five states of `CoachListViewModel.state` each draw one thing: `list` the cards, `loading` a
  `LoadingSpace`, `failed` the load-failed state under the list route's fallback copy
  (`AppError.coachesUnavailable`), `empty` the empty state, `nothingMatches` the state with "Show all"
  (`viewModel.showEverything`) (`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.content`).
- One state fades into the next (`arrivalFade(on: viewModel.state)`); there is no spinner.
- The card and the filter's section come and go with the arrival animation only while `\.motion` allows movement.
- A coach's card is a `NavigationLink(value: CoachDestination(coach:))`: the page is pushed by value with the
  list's copy as its first frame (`lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination`).
- Cards are laid out by `AdaptiveCardGrid`: one column on a compact width, as many as fit on a regular one.
- Identifiers: the search field `coachesSearch`, a card `coachRow(_:)` with the coach's id, the quiet row
  `coachBecome`.
- The active filter's section opens the same form as the toolbar's button (`onOpenFilter`) and resets through
  `viewModel.clearFilter`.
- `CoachCard` keeps the accent on a glyph beside ink; the next free start is worded against `now`.
- The filter's sheet is presented by the button as a `lilyFormSheet()` with its own `errorPopup`: a sport picked
  there reloads the list, and the root's popup would stand behind the sheet
  (`lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton.body`).
- Every time the sheet is about to show, whoever opened it, the model is told (`filterPanelOpened()`).
- The button's label counts the active criteria (`FilterButtonLabel`) and says its state to VoiceOver as a value.
- In the form every change applies at once; the submit only closes the sheet and says how many coaches match
  (`lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.submit`).
- The submit is pinned under the form, and is the form's last row at the accessibility type sizes and on a
  regular width (`lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.submitsInForm`).
- One sport at a time; picking the chosen sport again lifts it.
- A slider's "any" end lifts its criterion. Without a position the distance slider is replaced by a note; a list
  with no price in the user's currency has no price slider and says why.
- The sliders' ranges and stops come from `AppConfig.Coaches.Filter` (`lily/Config/AppConfig+Coaches.swift:Filter`).
- Weekdays are multi-select; "Any day" is on while none is chosen.
- Identifiers: the button `coachesFilter`; in the form `coachFilterSubmit`, `coachFilterDistance`,
  `coachFilterPrice`, `coachFilterRating`, `coachFilterDayAny`, `coachFilterDay(_:)`.

## Side Effects

- Navigation: a card pushes `CoachDestination` on the Coaches stack.
- The model: the search field writes `viewModel.query`; the form writes the filter through the model, which
  persists it and reloads the list for a new sport ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- The door: the card's and the row's taps go to the tab's `CoachDoor` through the root's callbacks.
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/CoachListViewModelTests.swift`, `lilyTests/Coaches/CoachListFilterTests.swift`,
  `lilyTests/Coaches/CoachListSportChangeTests.swift`, `lilyTests/Coaches/FindFilterFormTests.swift`,
  `lilyTests/Coaches/CoachFilterTests.swift`, `lilyTests/Coaches/CoachFilterLineTests.swift`,
  `lilyTests/Coaches/CoachFilterScalesTests.swift`, `lilyTests/Coaches/CoachPriceScaleTests.swift`,
  `lilyTests/Coaches/CoachFactsTests.swift`: what the pane and the form draw.
- `lilyTests/Coaches/CoachDoorPlacementTests.swift`: where the door stands.
- UI: `lilyUITests/LilyCoachesTests.swift` and `lilyUITests/LilyCoachesTests+ActiveFilter.swift` (the list, the
  search, the filter and its section), `lilyUITests/LilyIPadTests+Coaches.swift` (the form on a regular width),
  `lilyUITests/LilyUITestCase+CoachDoors.swift` (the door).
