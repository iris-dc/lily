# Core: UI Layout

Source: `lily/Core/UI/Layout/`

The layout and motion rules every screen shares: which layout a window draws (`LayoutMode`), whether anything may
move by itself (`MotionPreference`), how the tab bar fades with a push, how a page stands on the window's foot, the
fades of a load and of a segment, the settle of a column of cards, the grids and the readable column, and the pure
arithmetic behind the wrapping, honeycomb, floating-button and pull-up-panel layouts. Each rule that can be pure is
a `nonisolated` type with a test; the view modifier beside it only applies it.

This directory must never decide by device (only by size class and measured width), read
`accessibilityReduceMotion` anywhere but in `MotionProvider`, send a request, read or write disk, or log.

## Interface

### Layout mode, width and motion

- `lily/Core/UI/Layout/LayoutMode.swift:LayoutMode`: `compact`, `regular` or `wide`;
  `lily/Core/UI/Layout/LayoutMode.swift:LayoutMode.resolve(sizeClass:width:)` and
  `lily/Core/UI/Layout/LayoutMode.swift:LayoutMode.isRegular`.
- `lily/Core/UI/Layout/LayoutMode.swift:layoutMode`: the environment value every adaptive view reads.
- `lily/Core/UI/Layout/LayoutMode.swift:layoutModeProvider()`: goes on the root view once; publishes `layoutMode`,
  `windowWidth`, `windowHeight` and `windowBottomInset`.
- `lily/Core/UI/Layout/UsableWidth.swift:UsableWidth.of(leading:trailing:frameInWindow:windowWidth:)`: the width
  of a view that lies inside the window's horizontal safe area.
- `lily/Core/UI/Layout/UsableWidth.swift:windowWidth`, `lily/Core/UI/Layout/UsableWidth.swift:windowHeight`,
  `lily/Core/UI/Layout/UsableWidth.swift:windowBottomInset`: the window as the root measured it.
- `lily/Core/UI/Layout/MotionPreference.swift:MotionPreference`: `full` or `reduced`;
  `lily/Core/UI/Layout/MotionPreference.swift:MotionPreference.resolve(reduceMotion:)` and
  `lily/Core/UI/Layout/MotionPreference.swift:MotionPreference.allowsMovement`.
- `lily/Core/UI/Layout/MotionPreference.swift:motion`: the environment value every animation site reads.
- `lily/Core/UI/Layout/MotionPreference.swift:motionProvider()`: goes on the root view once, outside its sheets.

### The tab bar and the window's foot

- `lily/Core/UI/Layout/TabBarHiding.swift:animatesTabBar(depth:)`: goes on a `NavigationStack` bound to a path;
  owns the tab bar's visibility for the whole stack.
- `lily/Core/UI/Layout/TabBarHiding.swift:TabBarHiding`: the registry of the screens of one stack that hide the
  bar (`hide(_:at:)`, `prune(above:)`, `release(_:)`, `hides(at:)`).
- `lily/Core/UI/Layout/TabBarHiding.swift:tabBarHiding`, `lily/Core/UI/Layout/TabBarHiding.swift:navigationDepth`,
  `lily/Core/UI/Layout/TabBarHiding.swift:tabBarHideToken`: the environment values of that stack.
- `lily/Core/UI/Layout/HidesTabBarOnCompact.swift:hidesTabBarOnCompact()`: goes on a screen that fills a phone.
- `lily/Core/UI/Layout/TabBarFade.swift:TabBarFade`: a representable that sets the system tab bar's opacity;
  `lily/Core/UI/Layout/TabBarFade.swift:TabBarFadeAnchor` is its UIKit view (`setFaded(_:)`).
- `lily/Core/UI/Layout/PinnedBottomBar.swift:pinnedBottomBar(_:)`: pins a bar at the foot of a screen that hides
  the tab bar.
- `lily/Core/UI/Layout/PinnedBottomBar.swift:standsOnTheWindow()`: lays such a screen out against the window's own
  bottom inset.
- `lily/Core/UI/Layout/PinnedBottomBar.swift:WindowFoot`: the two rules behind it
  (`applies(onAnimatedStack:layoutMode:)`, `room(windowInset:over:)`).

### Fades, settles and timing

- `lily/Core/UI/Layout/ArrivalFade.swift:arrivalFade(on:)`: what a screen draws for a load fades in place when
  the load's phase moves; `lily/Core/UI/Layout/ArrivalFade.swift:arrival` is its curve.
- `lily/Core/UI/Layout/SegmentFade.swift:segmentFade(on:)`: the pane under a segmented picker fades in place.
- `lily/Core/UI/Layout/InPlaceFade.swift:InPlaceFade`: the modifier behind both.
- `lily/Core/UI/Layout/CardsSettle.swift:cardsSettle(on:over:)`: a column of cards closes the gap a leaving card
  leaves; `lily/Core/UI/Layout/CardsSettle.swift:cardsSettle` (the curve) and
  `lily/Core/UI/Layout/CardsSettle.swift:withCardsSettle` (the transition of a section that arrives meanwhile).
- `lily/Core/UI/Layout/FootHold.swift:FootHold`, `lily/Core/UI/Layout/FootHold.swift:HeldFoot`,
  `lily/Core/UI/Layout/FootHold.swift:FootReleases`, `lily/Core/UI/Layout/FootHold.swift:HeldFootLayout`: how
  tall a column stands while what it holds grows shorter.
- `lily/Core/UI/Layout/RestsOnItsEnd.swift:restsOnItsEnd(marker:)`: opens a scroll view on its end and keeps it
  there; `lily/Core/UI/Layout/RestsOnItsEnd.swift:ScrollEnd` is its pure rule.
- `lily/Core/UI/Layout/ArrivalReader.swift:onArrival(perform:onDeparture:)`: runs once a navigation transition
  has finished, and when the screen leaves the window.
- `lily/Core/UI/Layout/FrameAfter.swift:FrameAfter` (`run(_:)`, `cancel()`) and
  `lily/Core/UI/Layout/FrameAfter.swift:nextFrame()`: work in the next frame the screen draws.
- `lily/Core/UI/Layout/WithoutAnimation.swift:withoutAnimation(_:)`: a state change with implicit animations off.
- `lily/Core/UI/Layout/KeyboardDismissal.swift:KeyboardDismissal`: `dismiss()` ends editing at once,
  `dismissAndWait(atMost:)` waits for the software keyboard to be gone.

### Grids, columns and arrangements

- `lily/Core/UI/Layout/ReadableColumn.swift:readableColumn(maxWidth:)`: caps a column at a readable measure and
  centres it; `lily/Core/UI/Layout/ReadableColumn.swift:inReadableColumn()` adds the detail margin.
- `lily/Core/UI/Layout/FormSheet.swift:lilyFormSheet()`: the sizing of a sheet that is a form;
  `lily/Core/UI/Layout/FormSheet.swift:lilyFormSheet(errorCenter:lockedWhile:)` for one with a single submit.
- `lily/Core/UI/Layout/AdaptiveCardGrid.swift:AdaptiveCardGrid`: cards in one column on a compact width, adaptive
  columns on a regular one (`singleColumn`, `columns(for:)`).
- `lily/Core/UI/Layout/TileGrid.swift:TileGrid`: the regular-width stand-in for a sideways carousel (`columns`,
  `shown(of:)`).
- `lily/Core/UI/Layout/FlowArrangement.swift:FlowArrangement`: the wrapping arithmetic behind `FlowLayout`
  (`proposedWidth(ideal:lineWidth:)`, `rows(for:in:spacing:)`, `leadingInset(of:in:centered:)`,
  `height(of:rowSpacing:)`).
- `lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement`: the packing arithmetic behind
  `HoneycombLayout` (`Metrics`, `Columns`, `ShortRow`, `metrics(width:targetDiameter:gap:columns:)`,
  `width(of:gap:)`, `rowLengths(count:columns:)`, `height(count:metrics:gap:shortRow:)`,
  `origins(count:metrics:gap:shortRow:)`).
- `lily/Core/UI/Layout/ListFold.swift:ListFold`: how much of a long list a section shows (`visible(of:)`,
  `hasMore(of:)`, `canShowLess`, `isOpen`, `showMore()`, `showLess()`, `toggle()`).
- `lily/Core/UI/Layout/StackPage.swift:StackPage`: a page a stack's destination builds only for an entry its path
  holds; `lily/Core/UI/Layout/StackPage.swift:StackPageRule` is its pure rule (`Path`, `builds(_:on:hasStood:)`).

### Panels, drags and floating buttons

- `lily/Core/UI/Layout/PullUpPanelDrag.swift:PullUpPanelDrag`: how a `PullUpPanel` reads a drag
  (`outcome(travel:isExpanded:)`, `settledTravel(travel:predicted:)`, `offset(travel:isExpanded:)`).
- `lily/Core/UI/Layout/DragAxis.swift:DragAxis` and `lily/Core/UI/Layout/DragAxis.swift:DragAxisLock`: which way
  a drag set off, kept for the drag's life (`axis(of:)`, `axis(for:)`, `forget()`).
- `lily/Core/UI/Layout/FloatingButtonLift.swift:FloatingButtonLift`: how far a floating button rises over a
  panel (`lift(panelReach:buttonHeight:containerHeight:)`, `move(from:to:isAway:)`, `Move`);
  `lily/Core/UI/Layout/FloatingButtonLift.swift:ridesAbovePanel(reach:in:)` applies it.
- `lily/Core/UI/Layout/DropdownPanelRoom.swift:DropdownPanelRoom.height(windowHeight:footInset:sourceTop:)`: how
  tall a dropdown panel may stand.

### Small helpers

- `lily/Core/UI/Layout/Binding+IsPresent.swift:isPresent()`: a `Bool` binding over an optional.
- `lily/Core/UI/Layout/Binding+IsPresent.swift:alert(item:title:actions:message:)`: the centered alert every
  destructive confirmation asks through.
- `lily/Core/UI/Layout/PresentedFromToolbar.swift:presentedFromToolbar()`: goes on what a toolbar's button
  presents.
- `lily/Core/UI/Layout/SelectedRowBackground.swift:selectedRowBackground(_:)`: marks the row a split view's
  detail shows.
- `lily/Core/UI/Layout/HoverEffects.swift:lilyHoverable()`: the pointer's highlight over a tappable surface.
- `lily/Core/UI/Layout/RoomWatch.swift:watchesRoom(_:through:)`: keeps a room subscribed while the view is on
  screen.
- `lily/Core/UI/Layout/UIApplication+Windows.swift:sceneWindows`,
  `lily/Core/UI/Layout/UIApplication+Windows.swift:keySceneWindow`: the app's windows.
- `lily/Core/UI/Layout/WindowPresentationProbe.swift:WindowPresentationProbe`: `PresentationProbing` read off
  the windows.

## Invariants

### Layout mode, width and motion

- A window is `compact` unless its size class is regular; a regular one is `wide` from
  `DesignTokens.Layout.wideMinWidth` (`lily/Core/UI/Layout/LayoutMode.swift:LayoutMode.resolve(sizeClass:width:)`).
- `layoutMode` defaults to `.compact`; `windowWidth` and `windowHeight` are `nil` until the root has a size, and
  `windowBottomInset` is read with the keyboard's room left out
  (`lily/Core/UI/Layout/LayoutMode.swift:LayoutModeProvider`).
- The window's height is the root's size plus its top and bottom insets, so it holds whatever is up
  (`lily/Core/UI/Layout/LayoutMode.swift:LayoutModeProvider`).
- A view's usable width counts only the part of its frame that lies inside an inset's region of the window; the
  trailing inset is taken to cover the view whole while the window's width is unknown; the result is never
  negative (`lily/Core/UI/Layout/UsableWidth.swift:UsableWidth.of(leading:trailing:frameInWindow:windowWidth:)`).
- Motion that is not the user's own drag is judged by `\.motion`; `reduced` allows a fade in place and nothing
  that travels, grows or springs (`lily/Core/UI/Layout/MotionPreference.swift:MotionPreference.allowsMovement`).

### The tab bar

- A screen registers its hide once, under its token, at its depth; a later registration under the same token
  changes nothing (`lily/Core/UI/Layout/TabBarHiding.swift:TabBarHiding.hide(_:at:)`).
- The bar is hidden with a screen on top when that screen, or one under it, hides it
  (`lily/Core/UI/Layout/TabBarHiding.swift:TabBarHiding.hides(at:)`).
- Only a pop frees a registration: a shrinking path prunes every deeper screen, and an item push's presenter
  releases its token when the item binding clears; `onDisappear` frees nothing
  (`lily/Core/UI/Layout/TabBarHiding.swift:TabBarHiding.prune(above:)`,
  `lily/Core/UI/Layout/TabBarHiding.swift:TabBarHiding.release(_:)`).
- The bar never hides on a regular width (`lily/Core/UI/Layout/TabBarHiding.swift:AnimatesTabBar`).
- On the way out the bar fades first and is hidden after `DesignTokens.Duration.tabBarFade`; a pop in that time
  cancels the hide; on the way back it is shown and fades in
  (`lily/Core/UI/Layout/TabBarHiding.swift:fadeOutThenHide`, `lily/Core/UI/Layout/TabBarHiding.swift:showThenFadeIn`).
- `animatesTabBar(depth:)` takes the bound path's count: the path is only appended to or shrunk
  (`lily/Core/UI/Layout/TabBarHiding.swift:animatesTabBar(depth:)`).
- On a stack that animates the bar, `hidesTabBarOnCompact()` only registers the screen (under the presenter's
  token when one is set, else its own); elsewhere it sets the visibility itself: hidden on a compact width,
  the system's on a regular one (`lily/Core/UI/Layout/HidesTabBarOnCompact.swift:HidesTabBarOnCompact`).
- `TabBarFadeAnchor` changes the bar's alpha only while it is in a window; joining a window applies its wish
  without animation, a change of wish animates it (`lily/Core/UI/Layout/TabBarFade.swift:TabBarFadeAnchor.setFaded(_:)`).
- The fade sets opacity alone; whether the bar is there and the room it takes stay the system's
  (`lily/Core/UI/Layout/TabBarFade.swift:TabBarFade`).

### The window's foot

- A page stands on the window's own inset only on a stack that animates the tab bar and on a width that is not
  regular (`lily/Core/UI/Layout/PinnedBottomBar.swift:WindowFoot.applies(onAnimatedStack:layoutMode:)`).
- The room added is what the window's inset holds over the inset already at the page's foot, never negative:
  nothing under a keyboard (`lily/Core/UI/Layout/PinnedBottomBar.swift:WindowFoot.room(windowInset:over:)`).
- `standsOnTheWindow()` keeps one tree for both cases and adds the room as a `safeAreaInset`, never
  `safeAreaPadding` (`lily/Core/UI/Layout/PinnedBottomBar.swift:StandsOnTheWindow`).
- A screen with `hidesTabBarOnCompact()` pins its bar with `pinnedBottomBar(_:)`, never a bare
  `safeAreaInset(edge: .bottom)`; an overlay or background that stands with the content goes before
  `standsOnTheWindow()` (`lily/Core/UI/Layout/PinnedBottomBar.swift:pinnedBottomBar(_:)`).

### Fades and settles

- `arrivalFade(on:)` is keyed by the load's phase, never by the content
  (`lily/Core/UI/Layout/ArrivalFade.swift:arrivalFade(on:)`).
- An in-place fade moves nothing, so it runs under either motion preference; each key gets its own identity
  (`lily/Core/UI/Layout/InPlaceFade.swift:InPlaceFade`).
- `cardsSettle(on:over:)` is keyed by which cards stand where, by identity; it animates only while movement is
  allowed (`lily/Core/UI/Layout/CardsSettle.swift:CardsSettle`).
- A column that grows shorter keeps the height that holds the page where it is and gives it up along the settle;
  where nothing may move it keeps nothing (`lily/Core/UI/Layout/FootHold.swift:FootHold.height(natural:stood:reach:under:)`).
- A held height is given up from the height the column rested at, whatever the scroll position
  (`lily/Core/UI/Layout/FootHold.swift:FootHold.height(natural:held:given:)`).
- Only the end of the last release under way hands the column back to what it holds
  (`lily/Core/UI/Layout/FootHold.swift:FootReleases.end()`).
- `HeldFootLayout` keeps its cache through a change of what the column holds
  (`lily/Core/UI/Layout/FootHold.swift:HeldFootLayout.updateCache(_:subviews:)`).
- A list stands on its end while its shortfall is at most `DesignTokens.Layout.atBottomThreshold`
  (`lily/Core/UI/Layout/RestsOnItsEnd.swift:ScrollEnd.isAtEnd`).
- A change of size decides nothing about following the end; a scroll decides by where it leaves the list
  (`lily/Core/UI/Layout/RestsOnItsEnd.swift:ScrollEnd.follows(after:followed:)`).
- `restsOnItsEnd(marker:)` watches the content height, the visible height and the insets with one observer each
  (`lily/Core/UI/Layout/RestsOnItsEnd.swift:RestsOnItsEnd`).
- `onArrival` runs `arrived` when the transition completes with the view still in a window, or at once without a
  transition; `departed` runs when the view leaves the window
  (`lily/Core/UI/Layout/ArrivalReader.swift:ReaderView.didMoveToWindow`).
- `FrameAfter.run(_:)` runs its work once, in the next frame, and drops work an earlier call left waiting
  (`lily/Core/UI/Layout/FrameAfter.swift:FrameAfter.run(_:)`).
- `dismissAndWait(atMost:)` waits only when ending editing sent a software keyboard down, and never longer than
  its timeout (`lily/Core/UI/Layout/KeyboardDismissal.swift:KeyboardDismissal.dismissAndWait(atMost:)`).

### Grids, columns and arrangements

- `readableColumn` changes nothing on a screen narrower than `DesignTokens.Layout.readableWidth`
  (`lily/Core/UI/Layout/ReadableColumn.swift:readableColumn(maxWidth:)`).
- A form sheet shows its grabber on every width; the form with a single submit refuses the swipe while the write
  is out and mounts `.errorPopup` (`lily/Core/UI/Layout/FormSheet.swift:lilyFormSheet(errorCenter:lockedWhile:)`).
- The card grid is one flexible column unless the width is regular, where columns adapt between
  `DesignTokens.Layout.cardMinWidth` and `cardMaxWidth`; cells align at the top
  (`lily/Core/UI/Layout/AdaptiveCardGrid.swift:AdaptiveCardGrid.columns(for:)`).
- The tile grid shows the first `DesignTokens.Layout.regularTileCount` items
  (`lily/Core/UI/Layout/TileGrid.swift:TileGrid.shown(of:)`).
- A flow row never drops an item: one wider than the line takes a row of its own, and its proposed width is the
  line's (`lily/Core/UI/Layout/FlowArrangement.swift:FlowArrangement.rows(for:in:spacing:)`,
  `lily/Core/UI/Layout/FlowArrangement.swift:FlowArrangement.proposedWidth(ideal:lineWidth:)`).
- A honeycomb has at least two columns; wide and narrow rows alternate; a centred short row with an odd number
  of free places stands a full step under the row above
  (`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.rowLengths(count:columns:)`,
  `lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.lastRowDrop`).
- A fold shows `batch` rows, a batch more per "Show more" and the first batch again on "Show less"; a section
  that starts closed shows none until toggled (`lily/Core/UI/Layout/ListFold.swift:ListFold`).
- A stack page is built for an entry the path holds and stays once it has stood; with the path empty it is not
  built, and while the path holds a landing's one page only that page is built
  (`lily/Core/UI/Layout/StackPage.swift:StackPageRule.builds(_:on:hasStood:)`).

### Panels, drags and floating buttons

- A drag of at least `DesignTokens.Layout.mapPanelDragThreshold` up expands a resting panel; down it folds a
  pulled-up one and dismisses a resting one (`lily/Core/UI/Layout/PullUpPanelDrag.swift:PullUpPanelDrag.outcome(travel:isExpanded:)`).
- A resting panel follows the finger down whole; any other drag moves it by
  `DesignTokens.Layout.mapPanelDragResistance` (`lily/Core/UI/Layout/PullUpPanelDrag.swift:PullUpPanelDrag.offset(travel:isExpanded:)`).
- A drag is sideways only where the finger went further sideways than up or down; a tie is vertical; the lock
  gives one answer for the drag's whole life (`lily/Core/UI/Layout/DragAxis.swift:DragAxis.of(_:)`,
  `lily/Core/UI/Layout/DragAxis.swift:DragAxisLock.axis(for:)`).
- A floating button has no lift without a panel and gives way (`nil`) where the room above the panel cannot
  hold it (`lily/Core/UI/Layout/FloatingButtonLift.swift:FloatingButtonLift.lift(panelReach:buttonHeight:containerHeight:)`).
- The button is moved or faded, never taken out of the tree, and takes no touch while it is out of sight
  (`lily/Core/UI/Layout/FloatingButtonLift.swift:RidesAbovePanel`).
- A dropdown panel has no room before the window is measured or where none is left
  (`lily/Core/UI/Layout/DropdownPanelRoom.swift:DropdownPanelRoom.height(windowHeight:footInset:sourceTop:)`).

### Small helpers

- `isPresent()` set to false clears the value; set to true it changes nothing
  (`lily/Core/UI/Layout/Binding+IsPresent.swift:isPresent()`).
- The item alert is attached to a zero-size host tinted ink, so a plain action is not painted in the accent
  (`lily/Core/UI/Layout/Binding+IsPresent.swift:alert(item:title:actions:message:)`).
- The selected row's wash is a plain fill, never glass, and adds the selected trait for VoiceOver
  (`lily/Core/UI/Layout/SelectedRowBackground.swift:SelectedRowBackground`).
- A room is watched from `onAppear` to `onDisappear` under one holder id per view
  (`lily/Core/UI/Layout/RoomWatch.swift:RoomWatch`).
- Something is presented when any scene window's root view controller presents a view controller
  (`lily/Core/UI/Layout/WindowPresentationProbe.swift:WindowPresentationProbe.isPresenting`).

## Side Effects

- UIKit: `TabBarFadeAnchor` writes the tab bar's `alpha`; `KeyboardDismissal` ends editing in the key window and
  observes the keyboard's notifications; `FrameAfter` adds a `CADisplayLink` to the main run loop and invalidates
  it after one frame; `ArrivalReader` asks the hosting view controller's transition coordinator.
- Realtime: `watchesRoom(_:through:)` calls `RoomWatching.watchRoom` and `unwatchRoom`.
- Tasks: `AnimatesTabBar` holds one task that sleeps for the fade before it hides the bar.
- No network, disk, navigation or log anywhere in the directory.

## Verification

- `./scripts/ci.sh unit`, the suites under `lilyTests/UI/`: `LayoutModeTests.swift` (the mode and the card grid),
  `RegularWidthLayoutTests.swift` (the tile grid), `UsableWidthTests.swift`, `MotionPreferenceTests.swift`,
  `TabBarHidingTests.swift`, `TabBarFadeTests.swift`, `WindowFootTests.swift`, `CardsSettleTests.swift`,
  `FootHoldTests.swift`, `HeldFootLayoutTests.swift`, `ScrollEndTests.swift`, `FrameAfterTests.swift`,
  `FlowArrangementTests.swift`, `HoneycombArrangementTests.swift`, `ListFoldTests.swift`,
  `StackPageRuleTests.swift`, `PullUpPanelDragTests.swift`, `DragAxisTests.swift`,
  `FloatingButtonLiftTests.swift`, `DropdownPanelRoomTests.swift`, `BindingIsPresentTests.swift`.
- No unit test covers `InPlaceFade`, `ArrivalReader`, `KeyboardDismissal`, `WindowPresentationProbe`,
  `withoutAnimation(_:)`, `RoomWatch` or the view modifiers themselves: they are checked as rendered.
- `./scripts/ci.sh ui`: `lilyUITests/LilyChatTests+TabBar.swift` and `lilyUITests/LilyGroupsTests+TabBar.swift`
  (the bar stays hidden inside a room's flow), `lilyUITests/LilySmokeTests+CreateButton.swift` (the floating
  button stands clear of the tab bar). `./scripts/ci.sh ui-ipad`: `lilyUITests/LilyIPadTests.swift` (the regular
  layouts).
- Motion (the tab bar's fade, the settle, a page's foot during a push) is checked on a recording
  (`docs/notes/build-test-and-simulator.md`).
