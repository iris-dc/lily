# Events: Views, the map and its panel

Source: `lily/Features/Events/Views/` (`EventsMapView.swift`, `EventsMapHost.swift`, `EventMapPanel.swift`,
`EventMapPanelPage.swift`, `MapPanelChrome.swift`, `MapPanelPagesLayout.swift`, `MapPanelPagesRow.swift`,
`MapTapGesture.swift`, `EventLocationMap.swift`). One part of the directory's contract; the index is
[`EGM.md`](EGM.md).

Explore's map: the games the filter leaves and the tournaments taking entries as pins around the user, the tap the
app answers itself, the panel a selected spot pulls up with one game or tournament to a page, and the small map
card a detail page shows.

The map loads nothing: it draws the lists its screen holds. A pin has no tap gesture of its own, and the map
never answers one tap twice. Several things on one spot are pages, never a list. A join or a leave from the panel
is the detail's own, with no rule of the panel's. The map presents nothing itself: sign-in and the invite sheet
go to the screen's one sheet slot through the host.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

- `EventsMapView`: the map of a list's games and the host's tournaments; made with
  `init(viewModel:panelReach:host:showsActiveFilter:)`; `panelReach` tells the screen how far up the panel reaches
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView`].
- `EventMapPin`: the glass pin with its member's glyph; `isSelected`, `count`, `selectionAnimation`
  [`lily/Features/Events/Views/EventsMapView.swift:EventMapPin`].
- `EventsMapHost`: what the map needs from its screen: `dependencies`, `tournaments`, `present`, `openFilter`
  [`lily/Features/Events/Views/EventsMapHost.swift:EventsMapHost`].
- `EventMapPanel`: the panel of the selected spot; made with `init(stack:events:host:onDismiss:)`
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel`].
- `EventMapPanelPage`: one game in the panel; made with `init(event:listing:isExpanded:chrome:)`
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage`].
- `MapPanelChrome`: what a page takes from the panel and the map around it: `host`, `onDismiss`, `pager`,
  `axisLock`; the tournament's page takes it too
  [`lily/Features/Events/Views/MapPanelChrome.swift:MapPanelChrome`].
- `MapPanelPagesLayout`: lays the drawn pages in one row
  [`lily/Features/Events/Views/MapPanelPagesLayout.swift:MapPanelPagesLayout`].
- `MapPanelPagesRow`: the row of pages and what moves between them
  [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow`].
- `MapTapGesture`: a tap on a map, heard when the finger lifts; `onTap` takes the tap's place; its rules are the
  static `isMapSelectionTap(_:)`, `isOnMapFurniture(at:in:)`, `enclosingMap(of:)` and `isOnAControl(_:)`
  [`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture`].
- `MapTapRecognizer`: the UIKit recognizer behind it
  [`lily/Features/Events/Views/MapTapGesture.swift:MapTapRecognizer`].
- `EventLocationMap`: where something is, on its detail (`location`, `symbolName`, `identifier`); an event's, a
  tournament's and a coach's pages draw it
  [`lily/Features/Events/Views/EventLocationMap.swift:EventLocationMap`].

## Invariants

### The map and its pins

- The map opens on the user at the filter's radius (`MapFraming.initialRegion(userLocation:radiusMeters:)`),
  whatever the pins show; with no position it starts on the map's own fix
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.userRegion(for:)`].
- A position that arrives after the map opened moves the camera to the user once, and not at all once the user
  has panned [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.hasCenteredOnUser`].
- The pins are `EventMapStack.stacks(of:)` over the list's `visibleEvents`, then the host's visible tournaments
  as `viewModel.narrowed(_:)` leaves them: the filter is the screen's, and its sports and radius narrow the
  tournaments too [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.stacks`].
- What stands on one spot shares one pin; the pin carries the glyph of the stack's first entry and the stack's
  count, and the selection is the stack's id [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.map`].
- A selection whose stack is gone (the filter hid it, a reload regrouped the pins) is dropped
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.body`].
- Only the map ignores the bottom safe area; the panel stays inside it, and stands above the map for its whole
  life (`zIndex(1)`), so it leaves over the map and not under it
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.body`].
- The selection animates on a snappy curve of `DesignTokens.Duration.fast` while `motion.allowsMovement` and cuts
  otherwise [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.selectionAnimation`].
- The map draws a pin outside the animation of the screen around it, so a pin animates on the animation it is
  handed, and cuts with `nil` [`lily/Features/Events/Views/EventsMapView.swift:EventMapPin.selectionAnimation`].
- A selected pin grows by `DesignTokens.Layout.mapPinSelectedScale` and takes the sport fill
  (`sportSelection(isSelected:in:)`); it wears the count only when several stand on its spot
  [`lily/Features/Events/Views/EventsMapView.swift:EventMapPin.body`].

### One tap, answered by the app

- The map answers every tap itself, as the finger lifts, through `MapTapGesture` on the `Map` inside a
  `MapReader`: MapKit's own selection waits for a double-tap zoom to be ruled out
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.map`].
- A tap selects the stack `MapTap.pin(at:pins:)` names, from one `MapTap.Pin` per stack the proxy can place, or
  clears the selection on bare map [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.answerTap(at:in:)`].
- While the proxy can place no pin though there are stacks, the tap changes nothing
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.answerTap(at:in:)`].
- `Map(position:selection:)` takes the plain selection binding and nothing filters what MapKit reports: MapKit
  learns the app's selection and draws that pin over its neighbours, and a selection MapKit makes unasked (a pin
  activated through VoiceOver) reaches the state
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.map`].
- The recognizer takes a touch only when it is the one touch on screen, fails once the finger is further than
  `DesignTokens.Layout.tapSlop` from where it landed, when a second finger joins or when the touch is cancelled,
  and ends as the finger lifts; it counts no taps and keeps no time
  [`lily/Features/Events/Views/MapTapGesture.swift:MapTapRecognizer`].
- The recognizer cancels no touches in its view and recognises beside every other recognizer
  [`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.makeUIGestureRecognizer(context:)`;
  `lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.Coordinator`].
- A tap the app recognises is its alone: MapKit's selecting tap must wait for the app's to fail
  (`shouldBeRequiredToFailBy` answers `isMapSelectionTap(_:)`), or MapKit answers the same tap later with a pick
  of its own [`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.Coordinator`].
- `isMapSelectionTap(_:)` holds for a tap recognizer of one tap and one touch inside an `MKMapView` whose
  delegate is not itself a gesture recognizer; the tap that arms the one-handed zoom answers to that zoom's
  recognizer and goes on being recognised
  [`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.isMapSelectionTap(_:)`].
- A touch on a control is the control's: `isOnAControl(_:)` holds for a `UIControl`, MapKit's tracking button,
  compass and scale, and anything inside one
  [`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.isOnAControl(_:)`].
- A touch on the map's furniture (the "Legal" link, the logo) is left to MapKit whole: `isOnMapFurniture(at:in:)`
  holds within `DesignTokens.Layout.mapFurnitureMargin` of a visible direct subview of the map that takes no
  touches of its own [`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.isOnMapFurniture(at:in:)`].
- The tap's place is told in the space of the view the gesture is on
  [`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.handleUIGestureRecognizerAction(_:context:)`].

### The filter's section over the map

- What the filter leaves out is not on the map, so the map says the filter is on: a floating
  `ActiveFilterSection` at the top leading corner while `showsActiveFilter` holds and `viewModel.filterLine` is
  set [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.activeFilter`].
- The section is the map's overlay, not the screen's, so a panel that reaches the top stands over it
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.body`].
- It starts at the screen's margin, is no wider than `DesignTokens.Layout.activeFilterFloatingMaxWidth` and keeps
  `mapControlsReserve` clear at the trailing side for the map's location button
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.activeFilter`].
- Nothing moves for it, so it fades in place under either motion preference
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.activeFilter`].
- Its words open the screen's filter (`host.openFilter`) and its Reset is `viewModel.resetFilter`
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.activeFilter`].

### The panel's place and its reach

- Each spot's panel has the stack's id as its identity: another pin's panel takes its place as a whole and opens
  at rest on the spot's first entry [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.selectedStackPanel`].
- The panel is as wide as the map on a width that is not regular and at most
  `DesignTokens.Layout.mapPanelColumnWidth` on a regular one
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.selectedStackPanel`].
- The panel rises in from the bottom; the one leaving fades where it stands over
  `DesignTokens.Duration.mapPanelLeave`; with movement not allowed both are a fade
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.panelTransition`].
- The reach is the panel's height with the air under it while a stack is selected and zero otherwise
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.reach`].
- The height is kept from one pin's panel to the next, so the reach never drops between them, and is forgotten
  when the selection clears [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.panelHeight`].
- `panelReach` is written in one place, on every change of the reach, and is never taken back on disappearing: a
  page pushed over the map, or another tab, leaves the panel up
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.body`].

### The panel and its pages

- The shown page is held by a `MapPanelSelection` seeded as the panel opens: by the entry's id, so a reload or a
  lifted filter that reorders the spot does not change the page
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.init(stack:events:host:onDismiss:)`].
- Only the pages in `MapPanelPaging.window(around:count:)` are drawn, keyed by the entry's id, so every page holds
  its own view model and one page's join never shows on its neighbour
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.body`].
- A page enters and leaves the drawn window without a transition (`.identity`), out of sight
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.body`].
- Only the shown page takes touches and speaks to VoiceOver
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.body`].
- A game is an `EventMapPanelPage`; a tournament is a `TournamentMapPanelPage`, drawn only while the host has a
  tournaments list [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.page(for:chrome:)`].
- Whether the panel is pulled up is the panel's, one binding for every page, so the height survives a step
  between pages [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.isExpanded`].
- A spot of several hands every page a `MapPanelPager` (the place of the first entry, the page's position, the
  count) and the panel's one `DragAxisLock`; a spot of one hands `nil` for both, and its panel reads every drag
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.chrome(at:)`].
- `show(_:)` is the one way the page changes: the heading's steps, the row's drag and its edge taps
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.show(_:)`].
- The panel is a container (`accessibilityElement(children: .contain)`) under
  `AccessibilityIdentifiers.mapSelectedCard`, so its children keep their own identifiers
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.body`].

### The row of pages

- Each drawn page is proposed the paging's `pageWidth` and placed bottom-leading at the paging's origin for its
  index, bottoms on one line
  [`lily/Features/Events/Views/MapPanelPagesLayout.swift:MapPanelPagesLayout.placeSubviews(in:proposal:subviews:cache:)`].
- The row is as wide as it is offered and as tall as the tallest page in sight: the shown one and the two beside
  it [`lily/Features/Events/Views/MapPanelPagesLayout.swift:MapPanelPagesLayout.sizeThatFits(proposal:subviews:cache:)`].
- The row takes its pages built, so a drag re-runs the row alone and never the pages
  [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.init(count:shown:first:axisLock:onShow:pages:)`].
- The paging drag is a simultaneous gesture, on only with several pages, measured on the screen from
  `DesignTokens.Layout.mapPanelDragSlop` [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.pagingDrag`].
- The row moves with the finger only while the shared lock says the drag is sideways, and at the end of such a
  drag `MapPanelPaging.target(from:count:pull:predicted:)` names the page to show
  [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.pagingDrag`].
- One drag is read by one gesture: the row and each page's `PullUpPanel` ask the same `DragAxisLock` which way
  the drag set off [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.axisLock`].
- The row forgets the lock when a drag on it is over and at the start of every drag, because a drag that began and
  ended within one frame is never seen to end
  [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.body`;
  `lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.pagingDrag`].
- A tap on the edge a neighbour shows, or on the gap before it, steps to that neighbour: a clear strip of the row
  `MapPanelPaging.edgeWidth(leading:shown:count:)` wide, none on a side with no neighbour, hidden from
  accessibility [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.edge(leading:)`].
- A change of the shown page, of the count and the return from a drag animate on a snappy curve of
  `DesignTokens.Duration.normal` while `motion.allowsMovement` and cut otherwise
  [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.pagingAnimation`].
- On a regular width with several pages the row is cut at the sides of its column; the top and the bottom are
  never cut, so a page dragged down leaves whole
  [`lily/Features/Events/Views/MapPanelPagesRow.swift:ColumnSides`].

### A game's page

- The page's view model is the detail's own, made with the list's `replace` as its `onChange`, so the rules, the
  refusals and the list behind are the detail's
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.init(event:listing:isExpanded:chrome:)`].
- The event drawn is the view model's, which takes a join's answer first; the list's newer copy is handed to
  `viewModel.show(_:)` [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.shown`;
  `lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.body`].
- The page has details only when the description or the host's wish holds text; without, the panel has one
  height and a tap on its words does nothing
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.hasDetails`].
- A tap on the heading with the facts, or on the details, pulls the panel up or folds it and never opens the
  event; the pager's steps keep their own taps
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.summary`;
  `lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.details`].
- The subtitle is the group and the host for a group's game and the host alone otherwise; a deleted host reads
  as the placeholder (`Tombstone.displayName(_:deleted:)`)
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.subtitle`;
  `lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.hostName`].
- The spots lead with a `CapacityMeter` only while the game has a capacity, and carry a chip for the price of a
  game that costs something and one for a set level
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.spots`].
- The foot leads with the way to the event's own page, then the main control, the way there and the invite
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.actions`].
- `.join` and `.signIn` are one control, so signing in swaps nothing; a guest's tap asks the host for sign-in, a
  member's joins [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.primary`].
- `.leave` is a glass button with no confirmation, `.full` a prominent button with no action, `.hosting` a
  notice, `.none` nothing [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.primary`].
- The invite is offered only while `permissions.canInvite`, and asks the host for `.inviteToEvent`
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.actions`].
- What a join or a leave changes morphs in place: `detailMorph(on:)` keyed on a `MapPanelMorphKey` of the event
  drawn, the action as drawn (`panelAction.drawn`) and whether the caller may invite
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.body`].
- The page hands its `PullUpPanel` the chrome's `axisLock`: on a spot of several the panel's own drag reads only
  a drag that set off up or down [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.body`].

### The map card of a detail

- The card's map takes no gesture (`interactionModes: []`); the whole card is one button that hands the spot to
  Apple Maps [`lily/Features/Events/Views/EventLocationMap.swift:EventLocationMap.body`].
- The spot is framed at neighbourhood scale, `AppConfig.Location.pickerRegionMeters` across
  [`lily/Features/Events/Views/EventLocationMap.swift:EventLocationMap.region`].
- The map is rebuilt when the coordinate changes (its identity is the coordinate), because the initial position is
  read once per identity [`lily/Features/Events/Views/EventLocationMap.swift:EventLocationMap.body`].
- The pin is a selected `EventMapPin` with the caller's glyph; the card is found under `identifier`,
  `AccessibilityIdentifiers.eventDetailMap` unless the caller names another
  [`lily/Features/Events/Views/EventLocationMap.swift:EventLocationMap.identifier`].

## Side Effects

- The map writes its screen's `panelReach` and its own selection; it reads the list's `visibleEvents`,
  `userLocation`, `filter` and `filterLine` and loads nothing
  [`lily/Features/Events/Views/EventsMapView.swift:EventsMapView.body`].
- A page makes an `EventDetailViewModel` through `makeEventDetailViewModel(for:onChange:)` and calls its `join()`,
  `leave()` and `show(_:)`; it never records a view of the event or loads its roster
  [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage`].
- A page that leaves the drawn window takes its view model with it, and one that comes into it makes a new one
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.body`].
- The panel owns one `DragAxisLock`; the row and the pages' panels write it by asking, and the row clears it
  [`lily/Features/Events/Views/EventMapPanel.swift:EventMapPanel.axisLock`].
- Sign-in and the invite sheet are asked of the host's `present`; the page link pushes the event by value on the
  stack the map stands on [`lily/Features/Events/Views/EventMapPanelPage.swift:EventMapPanelPage.actions`].
- UIKit: the app's recognizer stands on the map, and through its delegate MapKit's selecting taps wait for it to
  fail [`lily/Features/Events/Views/MapTapGesture.swift:MapTapGesture.Coordinator`].
- The map card leaves the app for Apple Maps through `EventLocation.openInMaps()`
  [`lily/Features/Events/Views/EventLocationMap.swift:EventLocationMap.body`].

## Verification

- Unit tests: `lilyTests/Events/MapTapGestureTests.swift` (the control filter, MapKit's selecting taps and the
  furniture over a real `MKMapView`), `lilyTests/Events/MapTapTests.swift` (which pin a tap is for),
  `lilyTests/Events/EventMapStackTests.swift` (what shares a pin, the page a panel holds),
  `lilyTests/Events/MapPanelPagingTests.swift`, `lilyTests/Events/MapFramingTests.swift`,
  `lilyTests/Events/EventPanelActionTests.swift`, `lilyTests/Events/EventListNarrowingTests.swift`,
  `lilyTests/UI/PullUpPanelDragTests.swift`, `lilyTests/UI/DragAxisTests.swift`.
- UI tests: `lilyUITests/LilySmokeTests+Map.swift` (a tap on bare map, the "Legal" link, the panel's pull, its
  join, leave and invite, a guest's sign-in, a tournament's page), `lilyUITests/LilySmokeTests+MapPages.swift` (a
  stacked pin's pages, the map card of a detail), `lilyUITests/LilySmokeTests+MapPagesFilter.swift` (the page kept
  when the filter is lifted), `lilyUITests/lilyUITests.swift` (the panel above the tab bar, the map with every
  game filtered out), `lilyUITests/LilyIPadTests+Map.swift` (the panel's column on a wide map); the helpers are
  in `lilyUITests/LilyUITestCase+Map.swift`.
- Map annotations are queried from `app`, not from `app.maps`.
- A change to the panel's motion is filmed on a simulator (`xcrun simctl io <udid> recordVideo`) and judged frame
  by frame; a green test run does not cover motion.
