# Events: Views, the Explore screen

Source: `lily/Features/Events/Views/` (`EventListView.swift`, `EventListView+Content.swift`, `EventCard.swift`,
`EventCardList.swift`, `EventFilterButton.swift`, `EventFilterSheet.swift`, `CreateButton.swift`). One part of the
directory's contract; the index is [`EGM.md`](EGM.md).

The Explore screen: the upcoming games as a list, switchable to a map on a narrow window and beside a permanent map
on a wide one, the caller's header above the list, the filter's form behind the toolbar's button, and the "+" that
starts a creation.

The screen owns one sheet slot and one filter flag; nothing else presents over Explore. It never makes the wizard's
model in a presenter's closure. It puts no opacity, hit-testing or animation of its own on the "+". The list's
column never draws a gap for what is absent. The cards know nothing about scrolling, refreshing or empty states.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

- `EventListView<Header>`: the Explore screen over the upcoming list `ShellLists` owns; made with
  `init(listTitle:viewModel:dependencies:refreshHeader:header:)`
  [`lily/Features/Events/Views/EventListView.swift:EventListView`].
- `ExploreSheet.isWizard`: the conformance to `WizardPresentable` that splits the wizard from the plain sheets
  [`lily/Features/Events/Views/EventListView.swift:isWizard`].
- `EventCard`: one event as a card (`event`, `distance`); the intro's miniature draws it too
  [`lily/Features/Events/Views/EventCard.swift:EventCard`].
- `EventCardList`: the card list alone, one link per event; `horizontalPadding`, `singleColumn` and `onReachEnd`
  are the options of a screen that embeds it (a group's games, Home)
  [`lily/Features/Events/Views/EventCardList.swift:EventCardList`].
- `EventFilterButton`: the toolbar button that presents the filter's form over the screen's own flag
  [`lily/Features/Events/Views/EventFilterButton.swift:EventFilterButton`].
- `EventFilterSheet`: every filter criterion as a form
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet`].
- `CreateButton`: the floating "+"; it reports the chosen `CreationKind` through `onCreate`
  [`lily/Features/Events/Views/CreateButton.swift:CreateButton`].

## Invariants

### The two layouts

- The layout is `EventListLayout.resolve(mode:)` of the window's `LayoutMode`
  [`lily/Features/Events/Views/EventListView.swift:EventListView.layout`].
- `.switchable` draws one column, the list or the map, and the two cross-fade in place when the picker flips
  (`segmentFade(on:)`) [`lily/Features/Events/Views/EventListView.swift:EventListView.screen`].
- `.sideBySide` draws the content column at `DesignTokens.Layout.exploreContentFraction` of the width beside a
  permanent map pane [`lily/Features/Events/Views/EventListView.swift:EventListView.screen`].
- The map pane is a container (`accessibilityElement(children: .contain)`) under
  `AccessibilityIdentifiers.exploreMapPane`; nothing floats over it (`panelReach: .constant(0)`) and it does not
  say the filter is on (`showsActiveFilter: false`), the list beside it saying so
  [`lily/Features/Events/Views/EventListView.swift:EventListView.mapPane`].
- The toolbar holds the profile's corner button and the filter's button in every layout and state, so the filter's
  flag never outlives its presenter [`lily/Features/Events/Views/EventListView.swift:EventListView.body`].
- The list/map picker stands in the toolbar only in `.switchable`, as a segmented `Picker` under
  `.sharedBackgroundVisibility(.hidden)`
  [`lily/Features/Events/Views/EventListView.swift:EventListView.body`;
  `lily/Features/Events/Views/EventListView+Content.swift:EventListView.presentationPicker`].
- The title is inline while the map is the whole content and large otherwise
  [`lily/Features/Events/Views/EventListView.swift:EventListView.showsMapAlone`].
- The stack is bound to `AppNavigation.explorePath` and carries `pushesByValue(onto:)` and
  `animatesTabBar(depth:)` on that path [`lily/Features/Events/Views/EventListView.swift:EventListView.body`].
- The stack registers the `SportEvent` destination with `onChange: viewModel.replace`, and the group screens
  through `groupDestinations(dependencies:onTournamentChange:)` with Explore's tournaments list's `replace`, so a
  join, a leave or an entry made on a pushed page is in the list and on the map's panel on the way back
  [`lily/Features/Events/Views/EventListView.swift:EventListView.body`].

### The "+"

- The "+" is always in the tree, at the bottom trailing corner of the content column, inside the safe area; the one
  padding the screen gives it is `DesignTokens.Layout.floatingButtonTrailingPadding`
  [`lily/Features/Events/Views/EventListView.swift:EventListView.withCreateButton(_:)`].
- Where it rests over the bottom edge, and how it rides above the map's panel, is
  `ridesAbovePanel(reach:in:)`'s; the screen hands it the panel's reach and the height of the area it floats in
  [`lily/Features/Events/Views/EventListView.swift:EventListView.withCreateButton(_:)`;
  `lily/Core/UI/Layout/FloatingButtonLift.swift:ridesAbovePanel(reach:in:)`].
- The reach handed over is the map's only while the map is the whole content on a width that is not regular; on a
  regular width the panel is a column at the leading edge and the two never meet
  [`lily/Features/Events/Views/EventListView.swift:EventListView.panelReachUnderCreateButton`].
- The reach goes back to zero when the map stops being the whole content; the reset stands on the screen's `body`,
  not on the "+", which a change of layout takes away in the same turn
  [`lily/Features/Events/Views/EventListView.swift:EventListView.body`].
- The kinds offered come from `CreationWizardPolicy.kindsOffered(flags:)` alone; several draw a `Menu` in the
  automatic menu style, one draws a plain button [`lily/Features/Events/Views/CreateButton.swift:CreateButton.body`].
- `CreateButton` only reports the kind; the screen decides between the wizard and sign-in through
  `CreateIntentPolicy.sheet(for:isSignedIn:)`
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.presentForUser(_:)`].
- The button is found under `AccessibilityIdentifiers.eventsCreate`
  [`lily/Features/Events/Views/CreateButton.swift:CreateButton.body`].

### The one sheet slot

- `presentedSheet` is the screen's one slot: the wizard, sign-in and the two invite sheets go through
  `creationWizardPresenter`, which hosts the wizard itself and draws the rest from `sheetContent(for:)`
  [`lily/Features/Events/Views/EventListView.swift:EventListView.body`;
  `lily/Features/Events/Views/EventListView+Content.swift:EventListView.sheetContent(for:)`].
- The wizard's model is made once per presentation, in `present(_:)`, and held by the screen above both of the
  presenter's hosts, so a change of width class in the middle of a flow re-hosts the same flow
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.present(_:)`;
  `lily/Features/Events/Views/EventListView.swift:EventListView.wizardModel`].
- A real dismissal books the flow's close (`noteClosed()`) and then drops the model
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.wizardDismissed()`].
- A created game is added to the list and opened through `AppNavigation.open(event:)`; a created group opens
  through `open(group:)`; a created tournament records `tournamentChanges` and opens
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.present(_:)`].
- The map's panel reaches the slot through `presentFromMap(_:)`, which does nothing while a sheet is up and never
  presents the wizard [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.presentFromMap(_:)`].
- A create intent waiting on `AppNavigation.pendingCreate` is taken here, one that arrived while another tab
  showed included (`initial: true`); `CreateIntentPolicy.decide(intent:presentedSheet:isSignedIn:)` decides, and
  a consumed intent is cleared
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.consumePendingCreate()`;
  `lily/Features/Events/Views/EventListView.swift:EventListView.body`].
- The map's host carries `presentFromMap`, `openFilter` and Explore's tournaments list, the last only while
  `AppConfig.FeatureFlags.tournaments` [`lily/Features/Events/Views/EventListView.swift:EventListView.mapHost`].

### The list's column

- The list's part switches on `viewModel.screenState`: `.loading` a `LoadingSpace`, `.failed`, `.empty` and
  `.filteredOut` an `EmptyStateView`, `.list` the title and the cards
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.listStates`].
- Each state stands in a `refreshableScroll` of its own, so a change of state starts the scroll afresh, and the
  switch wears `arrivalFade(on:)` keyed by the state alone, so rows that change under `.list` swap nothing
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.listContent`].
- The filtered-out state offers `viewModel.showEverything`: the defaults alone can hide every game while no
  criterion is active [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.filteredOutState`].
- The column is one stack whose children are, in order, the active filter's section (only while
  `viewModel.filterLine` is set), the caller's header and the state's content, so what draws nothing leaves no gap
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll(_:)`].
- The section is no wider than `DesignTokens.Layout.readableWidth`, starts at the screen's margin, opens the
  filter's form by its words and resets through `viewModel.resetFilter`
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll(_:)`].
- The column makes room for the section and closes over its place on `Animation.arrival` while
  `motion.allowsMovement`, and cuts otherwise
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.filterSectionAnimation`].
- The section is made with `arrivesLast: listTop.stoodWithoutFilterSection`: on a screen last measured without a
  section it shows once what stood in its place has made room
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll(_:)`].
- The state's content reports where it starts, in the stack's own coordinate space (which scrolling does not
  move), as an `ExploreListTop`; the measure is stored under the section's animation only when
  `movedForFilterSection(to:)` says the section made the move, so a state centred under the header moves with it
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll(_:)`].
- A wait or an empty state is centred in what the screen leaves under `listTop.minY`; a state taller than that
  room keeps its own height and scrolls into view
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.stateSlot(_:)`].
- The last card scrolls clear of the "+" (`DesignTokens.Layout.floatingButtonClearance` under the cards)
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.eventList`].
- Pull-to-refresh reloads the header first, then the events
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll(_:)`].
- The screen writes `\.filterFormIsUp` from its filter flag in the two places a section stands: on the list's
  section and on the map [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.content`;
  `lily/Features/Events/Views/EventListView+Content.swift:EventListView.refreshableScroll(_:)`].

### What reloads

- The list loads if stale when the screen appears and again whenever `eventChanges.version` moves, so the list
  behind a pushed detail is right on return [`lily/Features/Events/Views/EventListView.swift:EventListView.body`].
- The user's position is asked for again each time the scene becomes active
  [`lily/Features/Events/Views/EventListView.swift:EventListView.body`].
- A flip of the picker is told to the view model (`presentationChanged(to:)`)
  [`lily/Features/Events/Views/EventListView.swift:EventListView.body`].

### The cards

- A card shows the type's chip always, the price's chip only for a game that costs something, and the group's
  badge for a game hosted in a group; the chips stay whole and the badge is the one that gives way
  [`lily/Features/Events/Views/EventCard.swift:EventCard.chips(badgeCapped:)`].
- The list is one `NavigationLink(value:)` per event in an `AdaptiveCardGrid`: one column on a compact width or
  with `singleColumn`, as many as fit otherwise
  [`lily/Features/Events/Views/EventCardList.swift:EventCardList.body`].
- `onReachEnd` is called when the list's last card appears, so a list that comes a page at a time asks for its
  next page there [`lily/Features/Events/Views/EventCardList.swift:EventCardList.onReachEnd`].

### The filter

- The form is the button's sheet (`lilyFormSheet()`, then `presentedFromToolbar()`), over the screen's flag: the
  toolbar's button, the list's section and the map's section open the same sheet
  [`lily/Features/Events/Views/EventFilterButton.swift:EventFilterButton.body`;
  `lily/Features/Events/Views/EventListView+Content.swift:EventListView.openFilter()`].
- One sheet session is one interaction: `filterPanelOpened()` when the flag turns on and `filterPanelClosed()`
  when it turns off, whoever opened it and whether Done or a swipe closed it
  [`lily/Features/Events/Views/EventFilterButton.swift:EventFilterButton.sheetPresented(_:)`].
- The button's label is `FilterButtonLabel` with the filter's `activeCount`, and its accessibility value says
  whether a filter is on [`lily/Features/Events/Views/EventFilterButton.swift:EventFilterButton.body`].
- Every change applies at once, through `updateFilter`, `toggleType`, `toggleTime` or `clearFilter`; Done only
  closes [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.body`].
- Reset stands in the bar only while `filter.isActive`
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.body`].
- The form's sections are the type, the distance, the attendees and the time of day, then the level, the dates
  and open spots together [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.form`].
- The types are the multi-select `EventTypeMultiCompactPicker`; "Any type" is on while nothing is chosen
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.typeChips`].
- The distance is a slider over `AppConfig.Events.filterRadiusRangeKilometers` stepping
  `filterRadiusStepKilometers`; a filter that holds no radius shows at the far end
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.distanceChoice`;
  `lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.distanceMeters`].
- Without a position the distance cannot be judged, and a note stands in place of the slider
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.distanceChoice`].
- The attendees are one floor at a time over `AppConfig.Events.filterAttendeeChoices`; "Any" lifts it, and so does
  a tap on the chosen floor [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.attendeeChips`].
- The times of day are multi-select over `TimeOfDay.allCases`; "Any" is on while nothing is chosen
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.timeChips`].
- Switching dates on proposes `DateWindow.proposal()`; each end is edited as whole days through
  `DateWindow.days(from:to:)`, which keeps the window valid
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.datesEnabled`;
  `lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.dateBinding(_:in:)`].
- A date row is its title on the left and the compact picker at its natural size on the right
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.dateRow(_:selection:)`].
- The open-spots switch carries a line under it saying what it hides
  [`lily/Features/Events/Views/EventFilterSheet.swift:EventFilterSheet.openSpotsRow`].

## Side Effects

- View-model calls: `loadIfStaleNearTheUser()`, `load()`, `refreshUserLocation()`, `presentationChanged(to:)`,
  `add(_:)`, `replace`, `showEverything`, `resetFilter`, and the filter's writes and session reports
  [`lily/Features/Events/Views/EventListView.swift:EventListView.body`;
  `lily/Features/Events/Views/EventFilterButton.swift:EventFilterButton.sheetPresented(_:)`].
- Navigation: `AppNavigation.pendingCreate` is cleared when consumed; `open(event:)`, `open(group:)` and
  `open(tournament:)` run after a create; `tournamentChanges.recordChange()` after a created tournament
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.present(_:)`].
- Presents: the creation wizard through the shared presenter, `SignInSheet`, `InvitePeopleSheet` for a game or a
  tournament, and the filter's form
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.sheetContent(for:)`].
- Logs, `.auth` at info: "Guest asked to create from Explore; showing sign-in" when a guest's "+" is answered
  with sign-in, and "Guest asked to join from the map; showing sign-in" when the map's panel asks for it
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.present(_:)`;
  `lily/Features/Events/Views/EventListView+Content.swift:EventListView.presentFromMap(_:)`].
- Logs, `.ui` at debug: "Create shortcut dropped: a sheet is already up"
  [`lily/Features/Events/Views/EventListView+Content.swift:EventListView.consumePendingCreate()`].

## Verification

- Unit tests of the rules these views draw by: `lilyTests/Events/CreateIntentPolicyTests.swift`,
  `lilyTests/Events/ExploreListTopTests.swift`, `lilyTests/Events/EventListScreenStateTests.swift`,
  `lilyTests/Events/EventFilterTests.swift`, `lilyTests/Events/EventFilterLineTests.swift`,
  `lilyTests/UI/RegularWidthLayoutTests.swift` (the layout), `lilyTests/UI/FloatingButtonLiftTests.swift` (the
  "+" over the panel), `lilyTests/UI/ActiveFilterLeaveTests.swift` (the section's leave).
- UI tests: `lilyUITests/lilyUITests.swift` (`LilySmokeTests`: the feed, the filter narrowing list and map, a
  guest's "+", a created game), `lilyUITests/LilySmokeTests+ActiveFilter.swift`,
  `lilyUITests/LilySmokeTests+Filter.swift`, `lilyUITests/LilySmokeTests+CreateButton.swift`,
  `lilyUITests/LilySmokeTests+TypeChips.swift`, `lilyUITests/LilyStateTests.swift` (a failed load),
  `lilyUITests/LilyIPadTests.swift` (the side-by-side layout and the map pane).
- Run `./scripts/ci.sh unit`, and the UI classes with `-only-testing:lilyUITests/LilySmokeTests`.
- A change to how the screen draws is checked on a simulator by screenshot, on a compact and on a wide window.
