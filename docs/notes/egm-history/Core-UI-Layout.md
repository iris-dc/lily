> History, not a contract: the contract of `lily/Core/UI/Layout` as it stood on 2026-12-26, an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Core/UI/Layout/EGM.md`.

# Layout

Source: `lily/Core/UI/Layout/`

## Overview

How every adaptive view decides and measures, and the one motion preference. `LayoutMode` (compact, regular, wide) is
resolved from the window's horizontal size class and width and published through the environment by
`layoutModeProvider()` together with `windowWidth`, `windowHeight` and `windowBottomInset` (the last 2026-12-05);
`MotionPreference` (full, reduced) is resolved
once from the system's Reduce Motion by `motionProvider()` and read as `\.motion` by every animation site (the aurora,
the intro, the attachment viewer, the transcript); `UsableWidth` is the width a row may use once the window's safe-area regions (the
iPad sidebar) are subtracted; `FlowArrangement` is the pure row-packing arithmetic behind `FlowLayout` (in
[Components](../Components/EGM.md)) and `PullUpPanelDrag` the pure reading of a drag on `PullUpPanel` (also there;
2026-12-04); `FloatingButtonLift` is how far a floating button rises to stand above a panel that came up under
it and how it gets there, and `ridesAbovePanel(reach:in:)` rests the button over its container's bottom edge and
carries it there and back (2026-12-05, the "+" on the Explore map);
the grids (`AdaptiveCardGrid`, `TileGrid`), the readable column and the form-sheet
sizing shape the regular widths; and the tab bar's hide-and-show across a `NavigationStack` is owned by `TabBarHiding`
(`animatesTabBar(depth:)`, `hidesTabBarOnCompact()`), which fades the bar by its opacity before the system hides
it (`TabBarFade`; 2026-12-04) and lays nothing under it: the bar is the system's own (2026-12-10, when the dark
band `TabBarUnderlay` was removed);
`standsOnTheWindow()` lays a screen that hides the tab bar out against the window's own bottom inset from the
first frame of its push, whatever room the fading tab bar still holds, `pinnedBottomBar(_:)` pins a bar at such a
screen's foot, and `WindowFoot` holds the two rules under both, where a page stands on the window and what the
window's inset adds there (2026-12-05). Four UIKit seams:
`onArrival` (a screen's navigation transition has finished), `KeyboardDismissal` (end editing and wait for the
keyboard to be gone), `TabBarFadeAnchor` (the system tab bar's opacity) and, since 2026-12-07 (slice Y5 of the
coaches plan), `WindowPresentationProbe` (whether a window's root presents anything, behind `PresentationProbing`
of [Interfaces](../Interfaces/EGM.md)). `withoutAnimation(_:)`
runs a state change with implicit animations disabled (2026-11-26); `segmentFade(on:)` cross-fades the pane under a
segmented picker when the selection changes (2026-11-30) and `arrivalFade(on:)` fades what a load brings into the
space it was awaited in, both over the one modifier `InPlaceFade` (2026-12-10, when the app stopped drawing
spinners); `DragAxis` with `DragAxisLock` is which way a drag set off, for two gestures that share a surface and
read one axis each (2026-12-10, the pages of the map's panel); `restsOnItsEnd(marker:)` opens a scroll view on its
end and keeps it there while the content or the room around it changes size, by the pure rule `ScrollEnd`
(2026-12-07, for the inbox); `StackPage` builds a stack's page only for an entry its path holds, by the pure
rule `StackPageRule` (2026-12-08, for the coach destinations; since 2026-12-11 the rule knows the one page a
landing left on the path and builds that page alone); `ListFold` is how much of a long list a folded section
shows, a batch at first and a batch more for every "Show more" (2026-12-12, Phase 3 of the coaches contact plan,
for the Coaching pane's "Recent sessions"; the two buttons under such a section are `ShowMoreControls` in
[Components](../Components/EGM.md)). Nothing here looks at the
device; the mode is the only switch. Widths, counts and durations come from `DesignTokens` in `lily/Config`.

Since 2026-12-14 (the fix waves after the judges looked at the round's films and stills;
`docs/notes/design-and-ui.md`, same date) the folder also holds `FootHold` with `HeldFootLayout` (a column of a
scrolling page that grows shorter keeps the height that keeps the page where it is; `cardsSettle(on:)` lays
its column out through it; how long it keeps it is superseded 2026-12-15, see the next paragraph), `DropdownPanelRoom` (how tall a dropdown panel may stand above the screen's foot)
and `presentedFromToolbar()` (the image scale reset for what a toolbar's button presents); and
`HoneycombArrangement` takes a cap on its columns and centres a short row exactly.

Since 2026-12-15 (the last fix wave of that round; `docs/notes/design-and-ui.md`, same date) a held height is
never kept at rest: whatever makes the column shorter (a card that leaves, a section folded, a list shown
shorter), `cardsSettle(on:over:)` keeps what the page needs for that layout and gives it up along the settle,
so the page glides to its new end and never rests on empty room; where nothing may move the column keeps
nothing and the page cuts there. `FootHold.swift` gained `HeldFoot` (what a held column remembers) and
`FootReleases` (the releases under way), and the transition of a section that arrives among settling cards is
`withCardsSettle`.

Since 2026-12-15 (the improvements round after the owner tried the committed corrections on the phone: "add
animation to the 'Called off' and 'Past' sessions so that it expands/shrinks with animation too";
`docs/notes/design-and-ui.md`, that round's entry) the folder also holds `FrameAfter`: a piece of work run in
the next frame the screen draws, by which a page is asked to scroll in the frame its cards start moving in,
and `nextFrame()`, that frame awaited. `cardsSettle(on:over:)` is unchanged; My sessions now also gives it
the cards its folding sections draw, so a section that is opened, folded or shown longer or shorter moves on
the settle's clock.

## Interface

- `nonisolated enum LayoutMode: Equatable, Sendable { case compact, regular, wide }`
  [`lily/Core/UI/Layout/LayoutMode.swift:LayoutMode`]: `static func resolve(sizeClass: UserInterfaceSizeClass?, width: CGFloat) -> LayoutMode`;
  `var isRegular: Bool` (`self != .compact`). `@Entry var layoutMode: LayoutMode = .compact` on `EnvironmentValues`
  [`lily/Core/UI/Layout/LayoutMode.swift:EnvironmentValues.layoutMode`]. `func layoutModeProvider() -> some View`
  [`lily/Core/UI/Layout/LayoutMode.swift:View.layoutModeProvider`]: measures the root with `onGeometryChange` and
  publishes `\.layoutMode`, `\.windowWidth`, `\.windowHeight` and, since 2026-12-05, `\.windowBottomInset` to every
  descendant (`DesignTokens.Layout.wideMinWidth`).
- `nonisolated enum MotionPreference: Equatable, Sendable { case full, reduced }`
  [`lily/Core/UI/Layout/MotionPreference.swift:MotionPreference`]: `static func resolve(reduceMotion: Bool) -> MotionPreference`;
  `var allowsMovement: Bool` (`self == .full`). `@Entry var motion: MotionPreference = .full` on `EnvironmentValues`
  [`lily/Core/UI/Layout/MotionPreference.swift:EnvironmentValues.motion`]. `func motionProvider() -> some View`
  [`lily/Core/UI/Layout/MotionPreference.swift:View.motionProvider`]: reads `\.accessibilityReduceMotion` once and
  publishes `\.motion` to every descendant; it goes on the root outside its sheets, so a presentation reads it too.
- `nonisolated enum UsableWidth` [`lily/Core/UI/Layout/UsableWidth.swift:UsableWidth`]:
  `static func of(leading: CGFloat, trailing: CGFloat, frameInWindow: CGRect, windowWidth: CGFloat?) -> CGFloat`, the
  frame's width less the parts that overlap the window's leading and trailing safe-area regions. `@Entry var windowWidth: CGFloat?`
  and `@Entry var windowHeight: CGFloat?` [`lily/Core/UI/Layout/UsableWidth.swift:EnvironmentValues.windowWidth`,
  `EnvironmentValues.windowHeight`], `nil` until `layoutModeProvider()` sets them.
  `@Entry var windowBottomInset: CGFloat = 0`
  [`lily/Core/UI/Layout/UsableWidth.swift:EnvironmentValues.windowBottomInset`] (2026-12-05): the bottom safe-area
  inset the window itself keeps (the home indicator's room), the keyboard's and any bar's left out; zero above the
  root and until `layoutModeProvider()` has measured it. One reader, `StandsOnTheWindow`.
- `nonisolated enum FlowArrangement` [`lily/Core/UI/Layout/FlowArrangement.swift:FlowArrangement`] (CoreGraphics only):
  `struct Row: Equatable, Sendable { var indices: [Int]; var width: CGFloat; var height: CGFloat }`;
  `static func proposedWidth(ideal: CGFloat, lineWidth: CGFloat) -> CGFloat?`;
  `static func rows(for sizes: [CGSize], in width: CGFloat, spacing: CGFloat) -> [Row]`;
  `static func leadingInset(of row: Row, in width: CGFloat, centered: Bool) -> CGFloat` (2026-11-30, how far a row
  starts from the line's leading edge; `FlowLayout(centersRows:)` reads it);
  `static func height(of rows: [Row], rowSpacing: CGFloat) -> CGFloat`.
- `nonisolated enum HoneycombArrangement` [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement`]
  (2026-12-02, CoreGraphics only; the arithmetic behind `HoneycombLayout`):
  `struct Metrics: Equatable, Sendable { var columns: Int; var diameter: CGFloat }`;
  `static func metrics(width: CGFloat, targetDiameter: CGFloat, gap: CGFloat, minimumColumns: Int) -> Metrics`;
  `static func width(of metrics: Metrics, gap: CGFloat) -> CGFloat`;
  `static func rowLengths(count: Int, columns: Int) -> [Int]`;
  `static func height(count: Int, metrics: Metrics, gap: CGFloat) -> CGFloat`;
  `static func origins(count: Int, metrics: Metrics, gap: CGFloat) -> [CGPoint]` (since 2026-12-13
  `origins(count:metrics:gap:shortRow: ShortRow = .centred)`, with `enum ShortRow: Sendable { centred, leading }`
  [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.ShortRow`]).
- `nonisolated enum PullUpPanelDrag` [`lily/Core/UI/Layout/PullUpPanelDrag.swift:PullUpPanelDrag`] (2026-12-04,
  importing CoreGraphics only; how `PullUpPanel` reads a drag, `travel` being the finger's vertical travel, down
  positive):
  `enum Outcome: Equatable { case expand, fold, dismiss, stay }`;
  `static func outcome(travel: CGFloat, isExpanded: Bool) -> Outcome` (what a finished drag asks for);
  `static func settledTravel(travel: CGFloat, predicted: CGFloat) -> CGFloat` (where a drag is headed when the
  finger lifts);
  `static func offset(travel: CGFloat, isExpanded: Bool) -> CGFloat` (how far the panel follows the finger
  meanwhile).
- `nonisolated enum FloatingButtonLift` [`lily/Core/UI/Layout/FloatingButtonLift.swift:FloatingButtonLift`]
  (2026-12-05): `static func lift(panelReach: CGFloat, buttonHeight: CGFloat, containerHeight: CGFloat) ->
  CGFloat?`, how far a floating button rises to stand clear of a panel that reaches `panelReach` above the bottom
  edge the button and the panel are both laid out from; `nil` where the room above the panel cannot hold the
  button. `enum Move: Equatable { case rise, fall(after: TimeInterval), giveWay, comeBack(after: TimeInterval) }`
  [`lily/Core/UI/Layout/FloatingButtonLift.swift:FloatingButtonLift.Move`], what the button does about a new
  place to stand: up with the panel at once; down once the wait has passed; out of sight, there being no room;
  to its place unseen and into sight once the wait has passed. `static func move(from lift: CGFloat, to target:
  CGFloat?, isAway: Bool) -> Move` [`lily/Core/UI/Layout/FloatingButtonLift.swift:FloatingButtonLift.move`], how
  the button gets from where it stands to `target`, `lift`'s answer.
  `func ridesAbovePanel(reach panelReach: CGFloat, in containerHeight: CGFloat) -> some View`
  [`lily/Core/UI/Layout/FloatingButtonLift.swift:View.ridesAbovePanel(reach:in:)`], backed by the private
  `RidesAbovePanel` modifier: on a floating button in a container `containerHeight` tall, it rests the button
  `DesignTokens.Layout.floatingButtonBottomPadding` above the container's bottom edge and rides it above a panel
  that reaches `panelReach` up from that edge (zero with none). The caller adds no bottom padding of its own.
  One caller, Explore's `CreateButton` (`EventListView.withCreateButton`,
  [Events Views](../../../Features/Events/Views/EGM.md)).
- `struct AdaptiveCardGrid<Data: RandomAccessCollection, Content: View>: View where Data.Element: Identifiable`
  [`lily/Core/UI/Layout/AdaptiveCardGrid.swift:AdaptiveCardGrid`]: `data`, `singleColumn = false`,
  `content: (Data.Element) -> Content`; a `LazyVGrid` whose columns come from
  `nonisolated static func columns(for sizeClass: UserInterfaceSizeClass?) -> [GridItem]`
  (`DesignTokens.Layout.cardMinWidth`, `cardMaxWidth`, `DesignTokens.Spacing.md`).
- `struct TileGrid<Data: RandomAccessCollection, Content: View>: View where Data.Element: Identifiable`
  [`lily/Core/UI/Layout/TileGrid.swift:TileGrid`]: `data`, `content`; `nonisolated static var columns: [GridItem]` (one
  `.adaptive(minimum: DesignTokens.Layout.tileMinWidth)`); `nonisolated static func shown(of data: Data) -> [Data.Element]`;
  horizontal padding `DesignTokens.Layout.screenMargin`.
- `func readableColumn(maxWidth: CGFloat = DesignTokens.Layout.readableWidth) -> some View` and
  `func inReadableColumn() -> some View` (`padding(.horizontal, DesignTokens.Layout.detailMargin)` then `readableColumn()`)
  [`lily/Core/UI/Layout/ReadableColumn.swift:View.readableColumn`, `View.inReadableColumn`].
- `func lilyFormSheet() -> some View` [`lily/Core/UI/Layout/FormSheet.swift:View.lilyFormSheet`]:
  `presentationSizing(.form)` then `presentationDragIndicator(.visible)` (2026-11-15: the grabber moved into the base,
  the one source — it is the hint that a swipe closes the sheet; a caller whose dismissal lock is not transient hides
  it after the call — the creation wizard's two sheet mounts).
- `func lilyFormSheet(errorCenter: ErrorCenter, lockedWhile isBusy: Bool) -> some View`
  [`lily/Core/UI/Layout/FormSheet.swift:View.lilyFormSheet`]: `lilyFormSheet()` then
  `interactiveDismissDisabled(isBusy)` and `errorPopup(errorCenter)`, for a sheet that writes (ReportSheet,
  TeamNameSheet, MatchSheet, AddPlayerSheet, JoinGroupChatSheet, GroupChatInviteLinkSheet); detents stay the
  sheet's own, set before it. Two callers left it 2026-12-03: `DraftSheet` takes the base `lilyFormSheet()` and
  mounts `.errorPopup` itself, its page (`DraftScreen`) holding the lock, so the same page locks a sheet it is
  pushed in; and the contact form, `FeedbackSheet` until then, is a page pushed inside the profile sheet.
- `func lilyHoverable() -> some View` [`lily/Core/UI/Layout/HoverEffects.swift:View.lilyHoverable`]: `hoverEffect(.highlight)`.
- `func selectedRowBackground(_ isSelected: Bool) -> some View`
  [`lily/Core/UI/Layout/SelectedRowBackground.swift:View.selectedRowBackground`]: an accent wash
  (`Color.lilyAccent.opacity(DesignTokens.Opacity.selectedRow)`, radius `DesignTokens.Radius.md`, bleeding
  `DesignTokens.Spacing.sm` horizontally) behind a selected row.
- `@Observable final class TabBarHiding` [`lily/Core/UI/Layout/TabBarHiding.swift:TabBarHiding`]:
  `func hide(_ token: AnyHashable, at depth: Int)`, `func prune(above depth: Int)`, `func release(_ token: AnyHashable)`,
  `func hides(at depth: Int) -> Bool`.
  `@Entry var tabBarHiding: TabBarHiding?`, `@Entry var navigationDepth = 0` and
  `@Entry var tabBarHideToken: AnyHashable?` (set by an item push's presenter on the pushed screen, which registers
  its hide under it; the presenter releases it when its item binding clears)
  [`lily/Core/UI/Layout/TabBarHiding.swift:EnvironmentValues.tabBarHiding`, `EnvironmentValues.navigationDepth`,
  `EnvironmentValues.tabBarHideToken`].
  `func animatesTabBar(depth: Int) -> some View` [`lily/Core/UI/Layout/TabBarHiding.swift:View.animatesTabBar`]: owns
  one `TabBarHiding` for a `NavigationStack`, publishes it and `depth`, and changes the bar with the top screen's
  wish: it fades the bar out by its opacity and then sets `toolbarVisibility(.hidden, for: .tabBar)`, and on the
  way back shows it and fades it in (2026-12-04; one animated `toolbarVisibility` flip before). It mounts
  `TabBarFade` in the stack's background and draws nothing of its own: nothing is laid under the bar
  (2026-12-10).
- `struct TabBarFade: UIViewRepresentable` (`let isFaded: Bool`) and `final class TabBarFadeAnchor: UIView`
  (`func setFaded(_ faded: Bool)`) [`lily/Core/UI/Layout/TabBarFade.swift:TabBarFade`, `TabBarFadeAnchor`]
  (2026-12-04): the opacity of the system's tab bar, the one thing about it SwiftUI does not reach. The anchor
  draws nothing and takes no touch; it finds the `UITabBar` through the nearest view controller's
  `tabBarController` (public API) and sets its `alpha`. Whether the bar is there, and the room it takes, stay the
  system's (`toolbarVisibility`). The file holds nothing else: `struct TabBarUnderlay: View`, the dark band the
  bar floated over from 2026-12-04, was removed 2026-12-10 with `DesignTokens.TabBar.underlayFade`.
- `func hidesTabBarOnCompact() -> some View` [`lily/Core/UI/Layout/HidesTabBarOnCompact.swift:View.hidesTabBarOnCompact`]:
  a screen registers with the stack's `TabBarHiding` at its `navigationDepth`, under `\.tabBarHideToken` when an
  item push's presenter set one and a per-view `UUID` otherwise; nothing is released on disappear (a tab switch and
  a cover fire it too). With no `TabBarHiding` in the environment it sets `toolbarVisibility` itself.
- `nonisolated enum WindowFoot` [`lily/Core/UI/Layout/PinnedBottomBar.swift:WindowFoot`] (2026-12-05), the rules
  of a page that stands on the window's own bottom inset:
  `static func applies(onAnimatedStack: Bool, layoutMode: LayoutMode) -> Bool`
  [`lily/Core/UI/Layout/PinnedBottomBar.swift:WindowFoot.applies(onAnimatedStack:layoutMode:)`], where a page
  stands on the window: only where a tab bar comes and goes under it;
  `static func room(windowInset: CGFloat, over inset: CGFloat) -> CGFloat`
  [`lily/Core/UI/Layout/PinnedBottomBar.swift:WindowFoot.room(windowInset:over:)`], what the window's own bottom
  inset still adds to a page's safe area over the inset already at its foot.
  `func standsOnTheWindow() -> some View` [`lily/Core/UI/Layout/PinnedBottomBar.swift:View.standsOnTheWindow`]
  (2026-12-05), backed by the private `StandsOnTheWindow` modifier: goes on a screen with `hidesTabBarOnCompact()`
  whose content stands on the bottom safe area (a pinned bar, a composer, a list anchored at its end). On a stack
  whose root animates the tab bar and a compact width the page's bottom safe area is the window's own from the
  first frame of the push, or the keyboard's under a keyboard; elsewhere (a regular width, or a stack whose root
  animates no tab bar, as the profile sheet's) the safe area is left as it is. An overlay or a background that
  stands with the content goes before the modifier: one added after is laid out on the container's safe area and
  moves when the tab bar gives up its room.
  `func pinnedBottomBar(@ViewBuilder _ bar: () -> some View) -> some View`
  [`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`] (2026-12-05): goes on such a screen in place
  of `safeAreaInset(edge: .bottom)`; it is `safeAreaInset(edge: .bottom, content: bar)` under
  `standsOnTheWindow()`, so `bar` is pinned at the screen's foot and stands there from the first frame of the
  push. Callers: `pinnedBottomBar` on `EventDetailView`, `TournamentDetailView`, `GroupDetailView`,
  `GroupChatInfoView`, `UserProfileView` and, since 2026-12-06, `CoachPageView`
  ([Coaches Views](../../../Features/Coaches/Views/EGM.md)) for their `DetailActionBar`
  ([Components](../Components/EGM.md)), on `CoachScheduleView` for its `CoachScheduleBar` (the same folder) and
  on `ChatView` for its `MessageComposer` ([Chat Views](../../../Features/Chat/Views/EGM.md));
  `standsOnTheWindow()` alone on `InboxView`'s list ([Inbox Views](../../../Features/Inbox/Views/EGM.md)).
- `func onArrival(perform arrived: @escaping () -> Void, onDeparture departed: @escaping () -> Void) -> some View`
  [`lily/Core/UI/Layout/ArrivalReader.swift:View.onArrival`]: `arrived` once the hosting controller's navigation
  transition has completed (at once when there is none), `departed` when the view leaves its window; backed by a
  private `UIViewRepresentable`.
- `extension Binding { func isPresent<Wrapped>() -> Binding<Bool> where Value == Wrapped? }`
  [`lily/Core/UI/Layout/Binding+IsPresent.swift:Binding.isPresent`];
  `alert(item:title:actions:message:)`
  [`lily/Core/UI/Layout/Binding+IsPresent.swift:View.alert(item:title:actions:message:)`]: the item-driven form of
  SwiftUI's alert. Since 2026-11-29 every confirmation in the app is this centered `alert(item:)` (each carrying an
  explicit Cancel button); the two item-driven `confirmationDialog` forms went caller-less in that sweep and were
  removed the same day.
- `enum KeyboardDismissal` [`lily/Core/UI/Layout/KeyboardDismissal.swift:KeyboardDismissal`], main-actor:
  `static func dismissAndWait(atMost timeout: Duration) async`, ends editing on the key window and, if a hide began,
  waits for `keyboardDidHideNotification` bounded by `Deadline.within` (`lily/Core/Concurrency`); `static func
  dismiss()` (2026-11-13) ends editing at once with no wait, the chat transcript's tap-to-dismiss.
- `struct WindowPresentationProbe: PresentationProbing`
  [`lily/Core/UI/Layout/WindowPresentationProbe.swift:WindowPresentationProbe`] (2026-12-07, slice Y5),
  main-actor, no stored state and the memberwise `init()`: `var isPresenting: Bool`, read off the app's windows.
  Built once by the composition root for the review prompt (`lily/App/AppDependencies+Coaches.swift`).
- `func withoutAnimation(_ change: () -> Void)` [`lily/Core/UI/Layout/WithoutAnimation.swift:withoutAnimation`]
  (2026-11-26): runs the change in a `Transaction` with `disablesAnimations` set, so everything it moves lands in the
  same frame (Activity's fold, the compact type pickers' expand and collapse).
- `struct InPlaceFade<Key: Hashable>: ViewModifier` [`lily/Core/UI/Layout/InPlaceFade.swift:InPlaceFade`]
  (2026-12-10; the private `SegmentFade` modifier of `SegmentFade.swift` until then): `let key: Key`,
  `let animation: Animation`, the memberwise `init(key:animation:)`. It swaps what a view draws in place whenever
  `key` changes: the leaving content fades out while the next fades in, whatever the two are built of. Call sites
  do not apply it themselves; they write `segmentFade(on:)` or `arrivalFade(on:)`, which name the two occasions
  and their pace.
- `func segmentFade(on selection: some Hashable) -> some View`
  [`lily/Core/UI/Layout/SegmentFade.swift:View.segmentFade(on:)`] (2026-11-30): on the pane under a segmented
  picker, the leaving segment's content fades out while the chosen one fades in, both in place; it is
  `InPlaceFade(key: selection, animation: .easeInOut(duration: DesignTokens.Duration.fast))`. Callers: Home's
  segment content (`HomeOverview`), a group's segment (`GroupDetailView`), a tournament's segment
  (`TournamentDetailView`), Explore's switchable list-or-map content (`EventListView`) and the Coaches tab's
  segment (`CoachesView`).
- `func arrivalFade(on phase: some Hashable) -> some View`
  [`lily/Core/UI/Layout/ArrivalFade.swift:View.arrivalFade(on:)`] (2026-12-10): on what a screen draws for a
  load, it is `InPlaceFade(key: phase, animation: .arrival)`: when `phase` moves (waiting, arrived, failed,
  empty), what stood there fades out and what takes its place fades in, both in place. `phase` names the state
  of the load, never the content: a `LoadPhase` or a `ListState` ([Changes](../../Changes/EGM.md)), a screen's
  own state enum, or a `Bool` such as "has loaded". It is how awaited content comes on screen now that nothing
  spins (`LoadingSpace`, [Components](../Components/EGM.md)): Core's `ListSegment` and `LoaderScreen` wear it,
  and so do the feature screens that await a first answer (Explore's list states, Home's panes, the people lists,
  the inbox, the Chats list, the coaches' screens, the profile's pages).
- `static var arrival: Animation` on `Animation`
  [`lily/Core/UI/Layout/ArrivalFade.swift:Animation.arrival`] (2026-12-10):
  `.easeInOut(duration: DesignTokens.Duration.arrival)`, the one name for the curve of content fading into the
  space it was awaited in. `arrivalFade(on:)` in the same file runs on it, and so do the places that fade by
  hand, among them `LoaderScreen`'s waiting screen ([Components](../Components/EGM.md)), a coach's page bar and
  a coach's week head (`CoachPageView.actionBar`, `CoachScheduleView.dayHeader`); no call site under `lily/`
  spells the curve out.
- `nonisolated enum DragAxis: Equatable, Sendable { case horizontal, vertical }`
  [`lily/Core/UI/Layout/DragAxis.swift:DragAxis`] (2026-12-10): the way a drag set off;
  `static func of(_ translation: CGSize) -> DragAxis`
  [`lily/Core/UI/Layout/DragAxis.swift:DragAxis.of(_:)`]. And `final class DragAxisLock`
  [`lily/Core/UI/Layout/DragAxis.swift:DragAxisLock`] (2026-12-10), with the plain `init()`: it remembers which
  way one drag set off, for the gestures that share it. `func axis(of value: DragGesture.Value) -> DragAxis`
  (the value's `translation`), `func axis(for translation: CGSize) -> DragAxis` and `func forget()`
  [`lily/Core/UI/Layout/DragAxis.swift:DragAxisLock.axis(of:)`, `DragAxisLock.axis(for:)`,
  `DragAxisLock.forget`]. One pair of gestures shares a lock: the sideways drag of the map panel's row of pages
  (`MapPanelPagesRow`, [Events Views](../../../Features/Events/Views/EGM.md)), which owns the lock's life through
  `EventMapPanel`, and the up-and-down drag of each page's `PullUpPanel` (`PullUpPanel.axisLock`,
  [Components](../Components/EGM.md)).
- `nonisolated struct ScrollEnd: Equatable, Sendable` [`lily/Core/UI/Layout/RestsOnItsEnd.swift:ScrollEnd`]
  (2026-12-07): where a scroll view's content ends against what is visible of it. Stored: `contentHeight`,
  `visibleHeight` (the height the content is seen through, the bars' insets taken off), `insets` (the bars'
  insets, top and bottom together) and `shortfall` (how far the content's end lies below the visible part's;
  zero or less where the end is in view), all `CGFloat`, with the memberwise `init`. `var isAtEnd: Bool`;
  `func isResized(since previous: ScrollEnd) -> Bool`; `func follows(after previous: ScrollEnd, followed: Bool)
  -> Bool`; and, in an extension, `nonisolated init(_ geometry: ScrollGeometry)`
  [`lily/Core/UI/Layout/RestsOnItsEnd.swift:ScrollEnd.isAtEnd`, `ScrollEnd.isResized(since:)`,
  `ScrollEnd.follows(after:followed:)`, `ScrollEnd.init`].
- `func restsOnItsEnd(marker: some Hashable & Sendable) -> some View`
  [`lily/Core/UI/Layout/RestsOnItsEnd.swift:View.restsOnItsEnd(marker:)`] (2026-12-07), backed by the private
  `RestsOnItsEnd<Marker>` modifier: goes on a `ScrollView` whose content ends in a zero-height view with the id
  `marker`, outside any lazy stack so the scroll view always knows where it is. The one caller is `InboxView`'s
  list, a plain stack of cards over the marker `inbox-end`
  ([Inbox Views](../../../Features/Inbox/Views/EGM.md)); the chat transcript keeps its own policy
  (`TranscriptScrollPolicy`, [Chat](../../../Features/Chat/EGM.md)).
- `nonisolated enum StackPageRule` [`lily/Core/UI/Layout/StackPage.swift:StackPageRule`] (2026-12-08):
  `static func builds(_ page: AnyHashable, on path: Path, hasStood: Bool) -> Bool` (2026-12-11; it was
  `builds(pathHoldsPages:hasStood:)`)
  [`lily/Core/UI/Layout/StackPage.swift:StackPageRule.builds(_:on:hasStood:)`], whether a stack builds
  a page it is asked for; and `nonisolated struct Path { let holdsPages: Bool; let landing: AnyHashable? }`
  (2026-12-11), what a stack's bound path says when the stack is asked for a page: whether it holds any page,
  and the one page a landing left on it, while the path is still as the landing left it
  [`lily/Core/UI/Layout/StackPage.swift:StackPageRule.Path`].
- `struct StackPage<Page: View>: View` [`lily/Core/UI/Layout/StackPage.swift:StackPage`] (2026-12-08):
  `let destination: AnyHashable` (2026-12-11: the destination the stack asked a page for),
  `let path: () -> StackPageRule.Path` (what the stack's bound path says right now; it was
  `pathHoldsPages: () -> Bool` until 2026-12-11) and
  `@ViewBuilder let page: () -> Page`, built as `StackPage(destination:path:page:)`. It goes inside a
  `navigationDestination` closure, around the page that closure builds. One caller: the eight coach destinations
  (seven until 2026-12-12; a session's own page among them since 2026-12-11 and, since 2026-12-12, Phase 3, the
  page where its new time is picked, `NewTimeDestination`; `CoachDestinations.page(_:_:)`,
  [Coaches Views](../../../Features/Coaches/Views/EGM.md)), which hand over the destination as `AnyHashable` and
  answer `path` from `AppNavigation.coachesPagePath` ([Navigation](../../Navigation/EGM.md)).
- `nonisolated struct ListFold: Equatable, Sendable` [`lily/Core/UI/Layout/ListFold.swift:ListFold`] (2026-12-12,
  Phase 3): `init(batch: Int)` (`init(batch: Int, startsClosed: Bool = false)` since 2026-12-13, with `var
  isOpen: Bool` and `mutating func toggle()`; see that date at the end of this section); `let batch: Int` (how
  many rows the section shows at first, and how many each
  "Show more" reveals); `private(set) var visibleCount: Int`; `func visible<Row>(of all: [Row]) -> [Row]`;
  `func hasMore(of total: Int) -> Bool`; `var canShowLess: Bool`; `mutating func showMore()`;
  `mutating func showLess()`. A value a view keeps in `@State`; it holds no rows. One caller:
  `CoachingRecentSection` ([Coaches Views](../../../Features/Coaches/Views/EGM.md)), with
  `AppConfig.Coaches.recentSessionsBatch` as the batch.
- **2026-12-13.** (Since 2026-12-15 the modifier is `cardsSettle(on:over:)`; see that date below.)
  `extension Animation { static var cardsSettle: Animation }` and `func cardsSettle(on cards:
  some Equatable) -> some View` [`lily/Core/UI/Layout/CardsSettle.swift:Animation.cardsSettle`,
  `View.cardsSettle(on:)`]: on a column of cards, the animation of a card leaving or arriving. Callers: My
  sessions and the Coaching pane ([Coaches Views](../../../Features/Coaches/Views/EGM.md)). `ListFold` gains
  `init(batch: Int, startsClosed: Bool = false)`, `var isOpen: Bool` and `mutating func toggle()`
  [`lily/Core/UI/Layout/ListFold.swift:ListFold.init(batch:startsClosed:)`, `ListFold.isOpen`,
  `ListFold.toggle()`]; its callers are now `CoachingRecentSection`, My sessions' two folded sections
  (`MySessionsViewModel`, `startsClosed: true`) and Activity's three sections
  (`lily/Features/Profile/ViewModels/ActivityViewModel.swift:ActivityViewModel`). `HoneycombArrangement.ShortRow`
  and the `shortRow` parameter of `origins` (above).
- **2026-12-14, `FootHold`.** (Superseded 2026-12-15 in three signatures: the first `height` takes `under:`,
  the layout's cache is the value `HeldFoot`, the transition is `withCardsSettle`, and `cardsSettle` takes
  `over:`; see that date below.) `nonisolated enum FootHold` [`lily/Core/UI/Layout/FootHold.swift:FootHold`]: `static func
  height(natural: CGFloat, stood: CGFloat, reach: CGFloat?) -> CGFloat` (the height a column stands at while it
  gives nothing up) and `static func height(natural: CGFloat, held: CGFloat, given: CGFloat) -> CGFloat` (the
  height while it gives a held height up, `given` from 0 to 1). `struct HeldFootLayout: Layout`
  [`lily/Core/UI/Layout/FootHold.swift:HeldFootLayout`]: `let reach: CGFloat?`, `var given: CGFloat = 0` (its
  `animatableData`), a `Cache` of `stood` and `rested`; it lays out its one view. `extension AnyTransition
  { static var afterCardsSettle: AnyTransition }` [`lily/Core/UI/Layout/CardsSettle.swift:AnyTransition.afterCardsSettle` (gone 2026-12-15: `withCardsSettle` replaces it, the entry of that date below)].
  `cardsSettle(on:)` keeps its signature.
- **2026-12-14, `DropdownPanelRoom`.** `nonisolated enum DropdownPanelRoom` with `static func
  height(windowHeight: CGFloat?, footInset: CGFloat, sourceTop: CGFloat) -> CGFloat?`
  [`lily/Core/UI/Layout/DropdownPanelRoom.swift:DropdownPanelRoom.height(windowHeight:footInset:sourceTop:)`]. One caller,
  `FilterDropdownButton` ([Components](../Components/EGM.md)).
- **2026-12-14, `presentedFromToolbar()`.** `func presentedFromToolbar() -> some View`
  [`lily/Core/UI/Layout/PresentedFromToolbar.swift:View.presentedFromToolbar()`]. Callers: Explore's filter sheet
  (`lily/Features/Events/Views/EventFilterButton.swift`), Find's (`lily/Features/Coaches/Views/CoachFilterButton.swift`)
  and every dropdown panel (`FilterDropdownButton`).
- **2026-12-14, the honeycomb.** `struct HoneycombArrangement.Columns: Equatable, Sendable { var fewest: Int;
  var most: Int? }` with `func clamped(_ fitting: Int) -> Int`; `static func metrics(width:targetDiameter:gap:
  columns: Columns) -> Metrics` beside the older `metrics(width:targetDiameter:gap:minimumColumns:)`, which
  calls it; `static func height(count:metrics:gap:shortRow: ShortRow = .centred) -> CGFloat`
  [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.Columns`,
  `HoneycombArrangement.metrics(width:targetDiameter:gap:columns:)`,
  `HoneycombArrangement.height(count:metrics:gap:shortRow:)`].
- **2026-12-15, the settle and the hold.** `func cardsSettle(on cards: some Equatable, over foot: CGFloat =
  DesignTokens.Layout.paneFoot) -> some View` [`lily/Core/UI/Layout/CardsSettle.swift:View.cardsSettle(on:over:)`]: `foot` is what the page
  keeps under the column; both callers (My sessions, the Coaching pane) pass none, and the pane's page pads
  its foot by the same token (`lily/Features/Coaches/Views/CoachesView.swift:CoachesView`). `extension
  AnyTransition { static var withCardsSettle: AnyTransition }` [`lily/Core/UI/Layout/CardsSettle.swift:AnyTransition.withCardsSettle`] replaces
  `afterCardsSettle`; one caller, `FoldedSessionsSection`
  ([Coaches Views](../../../Features/Coaches/Views/EGM.md)). `FootHold.height(natural: CGFloat, stood: CGFloat,
  reach: CGFloat?, under: CGFloat) -> CGFloat` [`lily/Core/UI/Layout/FootHold.swift:FootHold.height(natural:stood:reach:under:)`];
  `FootHold.height(natural:held:given:)` is as it was. `nonisolated struct HeldFoot: Equatable, Sendable`
  [`lily/Core/UI/Layout/FootHold.swift:HeldFoot`]: `private(set) var stood: CGFloat`, `private(set) var rested: CGFloat`, `func
  height(natural: CGFloat, reach: CGFloat?, under: CGFloat, given: CGFloat) -> CGFloat`, `mutating func
  placed(at height: CGFloat, given: CGFloat)`. `nonisolated struct FootReleases: Equatable, Sendable`
  [`lily/Core/UI/Layout/FootHold.swift:FootReleases`]: `private(set) var underWay: Int`, `mutating func begin()`, `mutating func end() ->
  Bool`. `struct HeldFootLayout: Layout` is now `let reach: CGFloat?`, `var under: CGFloat = 0`, `var given:
  CGFloat = 0` (its `animatableData`), with `HeldFoot` as its cache [`lily/Core/UI/Layout/FootHold.swift:HeldFootLayout`].
- **2026-12-15 (improvements), `FrameAfter`.** `@MainActor final class FrameAfter: NSObject`
  [`lily/Core/UI/Layout/FrameAfter.swift:FrameAfter`]: `func run(_ work: @escaping () -> Void)` (runs `work` once, in the next frame; work an
  earlier call left waiting is dropped for it) and `func cancel()` (drops the work that waits, if any).
  `@MainActor func nextFrame() async` [`lily/Core/UI/Layout/FrameAfter.swift:nextFrame()`]: returns in the next frame the screen draws.
  Callers: `MySessionsView` (the page's rise for an opened section) and `SessionsLandingReveal` (the page
  shown where a request's card stands), each holding one in `@State`, and `RequestSheetHost`, whose `frame:`
  parameter defaults to `nextFrame` ([Coaches Views](../../../Features/Coaches/Views/EGM.md),
  [Coaches State](../../../Features/Coaches/State/EGM.md)). `cardsSettle(on:over:)`, `withCardsSettle`,
  `FootHold`, `HeldFootLayout` and `ListFold` keep their signatures.
- Since 2026-12-26: `View.watchesRoom(_:through:)` [`lily/Core/UI/Layout/RoomWatch.swift:RoomWatch`].

## Invariants

- `LayoutMode.resolve`: `guard sizeClass == .regular else { return .compact }`, then
  `width >= DesignTokens.Layout.wideMinWidth ? .wide : .regular`; a compact or `nil` size class is `.compact` whatever
  the width [`lily/Core/UI/Layout/LayoutMode.swift:LayoutMode.resolve`]. `isRegular` is `self != .compact`, so `.wide`
  counts as regular [`lily/Core/UI/Layout/LayoutMode.swift:LayoutMode.isRegular`].
- `layoutModeProvider()`: width is `onGeometryChange(for: CGFloat.self, of: \.size.width)`; height is
  `size.height + safeAreaInsets.top + safeAreaInsets.bottom`; published as `windowWidth = width > 0 ? width : nil`,
  `windowHeight = height > 0 ? height : nil`, `layoutMode = LayoutMode.resolve(sizeClass:width:)`. The bottom
  inset (2026-12-05) is `onGeometryChange(for: CGFloat.self, of: \.safeAreaInsets.bottom)` on a `Color.clear` in
  the content's `background` that wears `ignoresSafeArea(.keyboard)`: read where the keyboard's room does not
  count, at the root, where no bar's does either. It is published as measured, `windowBottomInset = bottomInset`,
  zero before the first measure
  [`lily/Core/UI/Layout/LayoutMode.swift:LayoutModeProvider`].
- `MotionPreference.resolve` is `reduceMotion ? .reduced : .full`, and only `.full` `allowsMovement`; a drag that follows
  the finger is the user's own motion and is not judged by it, a fade in place is allowed either way
  [`lily/Core/UI/Layout/MotionPreference.swift:MotionPreference`]. No view reads `accessibilityReduceMotion` itself;
  `MotionProvider` is the one reader [`lily/Core/UI/Layout/MotionPreference.swift:MotionProvider`].
- `UsableWidth.of`: `max(width - coveredLeading - coveredTrailing, 0)`, where `coveredLeading` is the frame's overlap
  with `[0, leading]`, `coveredTrailing` its overlap with `[windowWidth - trailing, windowWidth]` when the window width is
  known and `min(trailing, width)` otherwise; `overlap = max(min(frame.maxX, end) - max(frame.minX, start), 0)`
  [`lily/Core/UI/Layout/UsableWidth.swift:UsableWidth.of`].
- `FlowArrangement.rows`: a new row starts only when `!row.indices.isEmpty && row.width + spacing + size.width > width`,
  so a row's first item is never wrapped (an item wider than the line gets its own row); spacing is added only between
  items; `row.height = max(row.height, size.height)`; the trailing row is appended only if non-empty; an infinite width
  yields one row, empty input `[]` [`lily/Core/UI/Layout/FlowArrangement.swift:FlowArrangement.rows`]. `proposedWidth`
  returns `nil` unless `lineWidth.isFinite && ideal > lineWidth`
  [`lily/Core/UI/Layout/FlowArrangement.swift:FlowArrangement.proposedWidth`]; `height` is the row heights plus
  `rowSpacing * max(rows.count - 1, 0)` [`lily/Core/UI/Layout/FlowArrangement.swift:FlowArrangement.height`];
  `leadingInset` is `0` unless `centered && width.isFinite`, then `max(0, (width - row.width) / 2)`, never negative
  for a row wider than its line [`lily/Core/UI/Layout/FlowArrangement.swift:FlowArrangement.leadingInset`].
- `HoneycombArrangement.metrics`: `columns = max(max(minimumColumns, 2), fitting)`, where `fitting` is
  `(width + gap) / (targetDiameter + gap)` cut to a whole number between 0 and 1,000 (so a huge width still
  converts), and the diameter is `max(0, (width - gap * (columns - 1)) / columns)`: it fills the width, and is none
  when the width cannot hold the gaps. A width that is not finite, or a target diameter plus gap of zero or less,
  gives the fewest columns at the target diameter
  [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.metrics`]. `rowLengths`: rows hold `columns`
  and `columns - 1` circles in turn, the last one what is left; fewer than two columns are packed as two, so the
  loop always ends and no row is empty
  [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.rowLengths`]. `origins`: a row is
  `(diameter + gap) * sin 60°` under the one above, a narrow row half a step in; a short last row moves in by whole
  steps only (`(capacity - length) / 2` of them; superseded 2026-12-14: a centred row stands in the middle
  exactly and one that would stand straight under the row above drops a full step, see that date at the end of
  this section; this is `ShortRow.centred` since 2026-12-13, when a row that
  stands alone became centred exactly and `ShortRow.leading` moves a short row in by nothing), as near the
  centre as that allows, because half a step more would
  put its circles straight under the row above, closer than a diameter: for a diameter above zero no two circles
  are nearer than `diameter + gap` centre to centre and none leaves the width
  [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.origins`]. `height` is one diameter plus a
  row pitch per further row, `0` for no circles or circles of no size
  [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.height`].
- `PullUpPanelDrag.outcome` (2026-12-04), against `DesignTokens.Layout.mapPanelDragThreshold` (40 pt), both bounds
  inclusive: `travel <= -threshold` is `.expand` for a resting panel and `.stay` for a pulled-up one; `travel >=
  threshold` is `.fold` for a pulled-up panel and `.dismiss` for a resting one; anything between is `.stay`. So up
  pulls a resting panel up, and down folds a pulled-up one and sends a resting one away
  [`lily/Core/UI/Layout/PullUpPanelDrag.swift:PullUpPanelDrag.outcome`]. `settledTravel` answers `predicted` when
  `abs(predicted) > abs(travel)` and `travel` otherwise, so a flick counts for where it was headed and a slow drag
  for where it got; `PullUpPanel` judges the outcome on it
  [`lily/Core/UI/Layout/PullUpPanelDrag.swift:PullUpPanelDrag.settledTravel`]. `offset`: a resting panel dragged down
  (`travel > 0 && !isExpanded`) follows the finger one for one, since that drag takes it away; every other drag
  moves it by `travel * DesignTokens.Layout.mapPanelDragResistance` (0.2), a lean and no more
  [`lily/Core/UI/Layout/PullUpPanelDrag.swift:PullUpPanelDrag.offset`]. What `PullUpPanel` hands `outcome` and
  `offset` as `isExpanded` is its own `isUp`, the binding and `hasDetails` together (2026-12-04, later): a panel
  with nothing to pull up is always judged as resting, so a drag down sends it away and a drag up asks for an
  `.expand` the panel does not follow ([Components](../Components/EGM.md)); the rules here are unchanged.
- `FloatingButtonLift.lift` (2026-12-05): `panelReach <= 0` answers `0`, whatever the room. Otherwise the lift is
  `panelReach + DesignTokens.Layout.floatingButtonPanelGap - DesignTokens.Layout.floatingButtonBottomPadding`:
  the button rests `floatingButtonBottomPadding` (15 pt since 2026-12-11: the 3 pt the scale overhangs and
  `Spacing.md` of air over the tab bar; it was 3) above the edge, so the foot of its layout box comes to
  stand `floatingButtonPanelGap` (12 pt) above the panel's top, about 9 pt of air as drawn, since the scaled
  circle overhangs its box by about 3 pt. The rest being higher than the gap, the sum is clamped at zero: a
  panel that stays under the resting button never moves it down
  (`FloatingButtonLiftTests.aPanelUnderTheRestingButton`). The answer is `nil`
  when the lifted button's top, `floatingButtonBottomPadding + lift + buttonHeight`, is more than
  `containerHeight - DesignTokens.Layout.floatingButtonTopClearance` (64 pt, the room kept under the top of the
  map for its location button), as with a pulled-up panel on a short screen; a top exactly on that line fits
  [`lily/Core/UI/Layout/FloatingButtonLift.swift:FloatingButtonLift.lift`].
- `FloatingButtonLift.move` (2026-12-05) holds the timing rules, in this order. A `nil` target is `.giveWay`,
  whether the button is in sight or already away. With `isAway`, any target that fits is `.comeBack(after:)`.
  A target above the current lift is `.rise`. Anything else is `.fall(after:)`. The wait reads one fact, whether
  the panel has gone (`target == 0`, no reach left): a fall waits `DesignTokens.Duration.mapPanelLeave` (0.1 s)
  after a panel that has gone and nothing beside one that folds; a return waits `mapPanelLeave` after a panel
  that has gone and `DesignTokens.Duration.normal` after one that folds. The reason is one: the button never
  comes down or back into a panel still on its way out. A panel that has gone fades where it stood; one that
  folds takes its own time, which a button coming down beside it keeps pace with and one coming back into sight
  waits out [`lily/Core/UI/Layout/FloatingButtonLift.swift:FloatingButtonLift.move`].
- `RidesAbovePanel` (2026-12-05) keeps the button's measured height, the current `lift`, `isAway` and
  `takesTouches`, draws the content at `offset(y: -lift)`, `opacity(isAway ? 0 : 1)` and
  `allowsHitTesting(takesTouches)`, pads it by `floatingButtonBottomPadding` at the bottom, so the resting
  padding and the arithmetic that reads it stand in one file, and on `onChange(of: target, initial: true)`
  applies `FloatingButtonLift.move(from: lift, to: target, isAway: isAway)`, `target` being
  `FloatingButtonLift.lift` over its inputs. `.rise` sets the lift on `.snappy(duration:
  DesignTokens.Duration.fast)`: the pace the map's panel rises on at a selection and faster than it grows when
  pulled up, so the button keeps ahead of the panel's edge once the panel's height is known. `.fall(after:)`
  sets it on `.snappy(duration: DesignTokens.Duration.normal)` delayed by the wait. Both are `nil`, a cut,
  unless `\.motion.allowsMovement`. `.giveWay` clears `takesTouches` at once and fades the button away on
  `.easeInOut(duration: Duration.fast)`. `.comeBack(after:)` takes the lift at once, unseen, and fades the
  button back on the same curve after the wait; `takesTouches` is set again only in that animation's completion
  (`takesTouches = !isAway`, so not if the button gave way again meanwhile). So nothing unseen takes a touch:
  from the moment the button gives way until its fade back has finished it is not hit-tested. The fades run
  under either motion preference, a fade in place being allowed either way; under Reduce Motion the wait before
  coming back is dropped, since a panel that cuts leaves nothing to wait for. The button is moved or faded and
  never taken out of the tree, so its return is this modifier's to time; while it fits it is never hidden. Why
  it rides and does not leave: a round red button that went and came back in the corner where the panel's own
  round and red buttons stand read as a blink on the phone, however steady its fade (`docs/notes/events.md`,
  2026-12-05)
  [`lily/Core/UI/Layout/FloatingButtonLift.swift:RidesAbovePanel.body(content:)`, `RidesAbovePanel.move(to:)`].
- `AdaptiveCardGrid.columns(for:)`: one `.flexible()` top-aligned column unless `sizeClass == .regular`, then one
  `.adaptive(minimum: cardMinWidth, maximum: cardMaxWidth)`; `singleColumn` forces the compact branch
  (`singleColumn ? .compact : sizeClass`) [`lily/Core/UI/Layout/AdaptiveCardGrid.swift:AdaptiveCardGrid.columns(for:)`].
  `TileGrid.shown(of:)` draws only `data.prefix(DesignTokens.Layout.regularTileCount)`
  [`lily/Core/UI/Layout/TileGrid.swift:TileGrid.shown(of:)`].
- `readableColumn`: `frame(maxWidth: maxWidth).frame(maxWidth: .infinity)`, capped and centred
  [`lily/Core/UI/Layout/ReadableColumn.swift:View.readableColumn`]. `lilyFormSheet()` is exactly
  `presentationSizing(.form)` plus the grabber, no detents (2026-11-15; the grabber was the overload's until then); the
  `errorCenter:lockedWhile:` overload adds the lock and the popup in that order and nothing else
  [`lily/Core/UI/Layout/FormSheet.swift:View.lilyFormSheet`].
- Tab bar: `TabBarHiding.hide` registers once per token (`if depths[token] == nil`), a later call with the same token
  and another depth is ignored; `prune(above:)` keeps entries with `value <= depth`; `release(_:)` forgets the token
  unconditionally — its one caller is an item push's presenter releasing on its cleared item binding, a signal
  SwiftUI sends on the pop alone (never on a tab switch, never under a cover), so after a path pop's prune it is a
  no-op; `hides(at:)` is `depths.values.contains { $0 <= depth }`, hidden if the top screen or any screen under it
  registered [`lily/Core/UI/Layout/TabBarHiding.swift:TabBarHiding.hide`, `TabBarHiding.prune`,
  `TabBarHiding.release`, `TabBarHiding.hides`].
  `AnimatesTabBar` reads `hiding.hides(at: depth) && !layoutMode.isRegular` on `onChange(..., initial: true)`, so
  the bar never hides on a regular or wide layout, and prunes on `onChange(of: depth)`; each stack owns its own
  `@State` `TabBarHiding()`. It keeps two states (2026-12-04): `isFaded`, the bar's opacity, and `isHidden`, the
  system's visibility, which decides the room the screens get. The system's own hide is a cut, so
  `fadeOutThenHide()` sets `isFaded`, waits `DesignTokens.Duration.tabBarFade` (0.15 s) in a task and only then
  sets `isHidden` (inside `withAnimation(.easeInOut(duration: DesignTokens.Duration.normal))`); a change the
  other way in that time cancels the task, so a pop calls the hide off. `showThenFadeIn()` cancels a waiting
  hide, clears `isHidden` and then `isFaded`: the bar is shown transparent and fades in. The cost of that order:
  the tab bar holds its room in the bottom safe area until the hide lands, so a pushed screen is laid out with
  that room for the first moment of its push. A screen with something standing on the bottom safe area wears
  `standsOnTheWindow()`, alone or through `pinnedBottomBar(_:)`, which takes the page out of that room
  (2026-12-05, the `StandsOnTheWindow` rule below; a bar pinned with `safeAreaInset(edge: .bottom)` dropped about
  0.25 s into the push until then); a screen that hides the tab bar and wears neither (the people lists, the two
  loaders) is still laid out with that room until the hide lands
  [`lily/Core/UI/Layout/TabBarHiding.swift:AnimatesTabBar.body`,
  `AnimatesTabBar.fadeOutThenHide`, `AnimatesTabBar.showThenFadeIn`].
  `TabBarFadeAnchor.setFaded` ignores an unchanged value and otherwise animates the bar's `alpha` to 0 or 1 over
  `Duration.tabBarFade` (`.beginFromCurrentState`, ease in-out). The app has one bar and every tab's stack its
  own wish, so the anchor applies only while it is in a window, and `didMoveToWindow` re-applies its state,
  unanimated, when it joins one: a tab that comes on screen puts the bar where its own stack has it, and a stack
  whose tab is not on screen has no say until it is. An anchor with no tab bar controller above it does nothing
  [`lily/Core/UI/Layout/TabBarFade.swift:TabBarFadeAnchor.setFaded`, `TabBarFadeAnchor.didMoveToWindow`,
  `TabBarFadeAnchor.apply`, `TabBarFadeAnchor.tabBar`].
  Nothing of the app's is laid under the tab bar (2026-12-10; the rule is in `AGENTS.md`): the bar is the
  system's glass over whatever scrolls under it, and `AnimatesTabBar` adds no overlay, only the
  `toolbarVisibility`, the `TabBarFade` background and the two environment values. The band it mounted on a
  compact width from 2026-12-04 (`TabBarUnderlay`, black at `Opacity.glassUnderlay` across the bottom safe area)
  could not follow the bar's shape, which is the system's, so it stayed a full-width dark strip when the bar
  minimised to its circle (the owner's report; `docs/notes/design-and-ui.md` and
  `docs/notes/shell-and-navigation.md`, 2026-12-10)
  [`lily/Core/UI/Layout/TabBarHiding.swift:AnimatesTabBar.body`]. `HidesTabBarOnCompact` with a
  `TabBarHiding` present registers (`onAppear { hiding.hide(presenterToken ?? ownToken, at: depth) }`) and never
  releases itself; without one it sets
  `toolbarVisibility(layoutMode.isRegular ? .automatic : .hidden, for: .tabBar)`
  [`lily/Core/UI/Layout/HidesTabBarOnCompact.swift:HidesTabBarOnCompact.body`].
- `WindowFoot.applies` (2026-12-05) is `onAnimatedStack && !layoutMode.isRegular`: a page stands on the window
  only where a tab bar comes and goes under it, a compact stack whose root fades the bar away. Not the profile
  sheet's stack, and not a regular or a wide width, where the tabs are not at the foot
  [`lily/Core/UI/Layout/PinnedBottomBar.swift:WindowFoot.applies(onAnimatedStack:layoutMode:)`].
  `WindowFoot.room` (2026-12-05) is `max(windowInset - inset, 0)`. With nothing at the page's foot (`inset` zero)
  it is all of the window's inset. Under a keyboard, whose inset reaches down to the screen's edge and so holds
  the window's within it, it is nothing. For an inset smaller than the window's it is the difference, so a
  keyboard on its way up meets the window's inset without a hop. A window with no inset of its own adds none
  [`lily/Core/UI/Layout/PinnedBottomBar.swift:WindowFoot.room(windowInset:over:)`].
- `StandsOnTheWindow` (2026-12-05) has one switch, `applies`:
  `WindowFoot.applies(onAnimatedStack: tabBarHiding != nil, layoutMode: layoutMode)`,
  that is a stack whose root animates the tab bar (`animatesTabBar(depth:)` sets `\.tabBarHiding`: Home, Explore,
  Chats and, since 2026-12-06, Coaches) on a compact width. Its body is one tree for both answers: a
  `GeometryReader` whose content is
  framed to the reader's full size (`frame(maxWidth: .infinity, maxHeight: .infinity)`) under a clear bottom
  inset, `safeAreaInset(edge: .bottom, spacing: 0)` holding `Color.clear` at
  `frame(height: applies ? room(over: proxy.safeAreaInsets.bottom) : 0)` with `allowsHitTesting(false)`, the
  reader wearing `ignoresSafeArea(.container, edges: applies ? .bottom : [])`; a branch would rebuild the screen
  when a window changes width. `room(over:)` is `WindowFoot.room(windowInset: windowBottomInset, over:)`. The
  window's room is an inset and not `safeAreaPadding` (2026-12-06; the padding on 2026-12-05): with the padding,
  UI-test typing lost the key typed as a bar inside grew, the composer taking its second line. Measured under
  XCUITest's typing, a 49-character link typed 16 times: a key lost in 9, 9, 9 and 6 of 16 typings with the
  padding, 1, 1 and 2 of 16 on the old mount, 1, 2 and 1 of 16 with the clear inset. This is a finding about
  synthesized typing; that a person typing loses a key was not established
  (`docs/notes/build-test-and-simulator.md`, 2026-12-06). Where it applies, the inset is read and the room added
  in one layout pass, under whatever
  animation moves the inset (the keyboard's). With no keyboard the reader's foot is the screen's edge, the
  container's inset being ignored: the inset it reads is zero and the room added is the window's whole inset,
  whatever room the tab bar still holds. Under a keyboard, which ends that ignoring, the reader's foot is the
  keyboard's top and the inset it reads is the keyboard's whole height, the window's inset within it: nothing is
  added. So the page's bottom safe area is the window's own from the first frame of the push, or the keyboard's
  under a keyboard, and what rides the keyboard (the chat's composer) keeps no gap over it. Where it does not
  apply nothing is ignored and the clear inset has no height, so the safe area is the container's: on a regular
  width, and on a stack with no `TabBarHiding` in the
  environment (the profile sheet's, presented from above the tabs' stacks), where no tab bar comes and goes under
  the page. The switch reads the environment, not the stack: a sheet presented from inside a tab's stack would
  inherit that stack's `TabBarHiding`, and none of the callers is shown in one. What the modifier lays out is
  what it is applied to: an overlay or a background that stands with the content goes before it (`InboxView`'s
  `.overlay { placeholder }` does); one added after is laid out on the container's safe area and moves when the
  tab bar gives up its room. A page that stands on the window has a constant bottom inset through its push, where
  a page on the container's safe area saw it change with the tab bar's room; scroll logic that leaned on that
  change has to be told of the push itself (the chat's transcript: `TranscriptScrollPolicy.isScreenArriving`,
  [Chat Models](../../../Features/Chat/Models/EGM.md)). The modifier holds no state
  [`lily/Core/UI/Layout/PinnedBottomBar.swift:StandsOnTheWindow.body(content:)`, `StandsOnTheWindow.applies`,
  `StandsOnTheWindow.room(over:)`, `View.standsOnTheWindow`].
  `pinnedBottomBar(_:)` is `safeAreaInset(edge: .bottom, content: bar).standsOnTheWindow()`: the bar is a bottom
  safe-area inset of the screen it is on, as under a plain `safeAreaInset(edge: .bottom)`, and the screen with
  its bar stands on the window [`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`].
- `onArrival` is not once-only: `didMoveToWindow` runs each time the view joins or leaves a window. `window == nil`
  calls `departed`; otherwise `arrived` is queued on `hostingController?.transitionCoordinator?.animate(alongsideTransition: nil, completion:)`
  and called at once when there is no hosting controller, no coordinator, or the coordinator declines; the queued
  completion reports the arrival only while the view is still in a window (`guard let self, window != nil`,
  2026-12-05): a transition let go half-way, a back swipe cancelled on the screen above, ends too, with the view
  off the window again, and that is no arrival; the hosting
  controller is the first `UIViewController` up the `UIResponder.next` chain; the reader view has
  `isUserInteractionEnabled = false` [`lily/Core/UI/Layout/ArrivalReader.swift:ArrivalReader.ReaderView.didMoveToWindow`].
- `Binding.isPresent`: `get` is `wrappedValue != nil`; `set` writes `nil` only on `false`, `true` is a no-op
  [`lily/Core/UI/Layout/Binding+IsPresent.swift:Binding.isPresent`]. The `item:` alert passes
  `isPresented: item.isPresent()`, `presenting: item.wrappedValue` and title `item.wrappedValue.map(title) ?? ""`;
  it hosts itself on a zero-size `Color.clear` `background` wearing `.tint(Color.lilyInk)` — the alert takes
  the tint of the node it is attached to, and the accent would paint a plain action (Cancel, Start) as red as a
  destructive one (2026-11-29)
  [`lily/Core/UI/Layout/Binding+IsPresent.swift:View.alert(item:title:actions:message:)`].
- `KeyboardDismissal.dismissAndWait`: the `keyboardWillHideNotification` observer is added before
  `keyWindow?.endEditing(true)` and removed right after; `guard seen.isGoing else { return }`, so it waits only when a
  hide began during `endEditing`; then it awaits the first `keyboardDidHideNotification` under
  `try? await Deadline.within(timeout)` (a timeout is swallowed); the key window is the first `isKeyWindow` across
  `UIApplication.shared.connectedScenes`, and with none `endEditing` is not called
  [`lily/Core/UI/Layout/KeyboardDismissal.swift:KeyboardDismissal.dismissAndWait`].
- `WindowPresentationProbe.isPresenting` (2026-12-07) is true iff some window of some connected `UIWindowScene`
  has a `rootViewController` whose `presentedViewController` is not `nil`. SwiftUI's sheets, covers and alerts
  are view controllers presented from a window's root, wherever in the tree their modifier stands, so one look
  at the roots answers for the whole app: the profile sheet, a form sheet, a confirmation alert, the review
  sheet itself. It is computed on every read and remembers nothing; a presentation that is still on its way down
  counts as presented until UIKit clears it. With no window (a unit-test host without a scene) it is false. It
  does not look below the root's first presentation and names nothing
  [`lily/Core/UI/Layout/WindowPresentationProbe.swift:WindowPresentationProbe.isPresenting`].
- `InPlaceFade` (2026-12-10; `SegmentFade`'s body until then, unchanged) wraps the content in its own
  `VStack(spacing: 0)`, gives the content `.transition(.opacity)` and `.id(key)`, and puts
  `.animation(animation, value: key)` on that `VStack`: the container that holds a view
  carries out its removal and insertion, so the modifier brings its
  own and animates it (an animation on the content alone would leave the swap to the caller's stack, unanimated),
  and the per-key identity makes the change a swap even where both sides draw one view type. It does not
  read `\.motion`: nothing moves, so the fade runs under either preference
  [`lily/Core/UI/Layout/InPlaceFade.swift:InPlaceFade.body(content:)`]. `segmentFade(on:)` runs it on
  `.easeInOut(duration: DesignTokens.Duration.fast)` (0.2 s; `Duration.fast` since 2026-12-01, `Duration.normal`
  before) and `arrivalFade(on:)` on `Animation.arrival`, `.easeInOut(duration: DesignTokens.Duration.arrival)`
  (0.25 s) [`lily/Core/UI/Layout/SegmentFade.swift:View.segmentFade(on:)`,
  `lily/Core/UI/Layout/ArrivalFade.swift:View.arrivalFade(on:)`]. Because the key is the subtree's identity,
  everything under the modifier is rebuilt when the key changes, its `@State` and its `.task` with it. So the
  key of an arrival is the load's phase and never the content: content that changes after it arrived (rows
  that reload, a join that lands) keeps its identity and swaps nothing, and what must outlive the swap (the
  task that loads, a sheet, a `navigationDestination`, a focused field) stands outside the modifier
  (`docs/notes/design-and-ui.md`, 2026-12-10).
- `DragAxis.of` (2026-12-10) is `.horizontal` only where `abs(translation.width) > abs(translation.height)`;
  a tie, and no travel at all, is `.vertical`, the vertical gesture's
  [`lily/Core/UI/Layout/DragAxis.swift:DragAxis.of(_:)`]. `DragAxisLock` holds one optional axis: the first
  `axis(for:)` after `init` or `forget()` judges the translation it is given by `DragAxis.of` and keeps the
  answer; every later call answers the kept axis, whatever translation it is handed, so the gestures that
  share a lock get one answer for the drag's whole life, however the finger wanders, and the drag's end is
  judged by it too (the first to ask decides for both: two gestures on one drag may see different translations
  by the time each asks). `forget()` clears it; calling it is the duty of whoever sees every drag on the
  surface, when the drag is over, so the next drag is judged anew. A lock nobody clears keeps its first
  answer for good [`lily/Core/UI/Layout/DragAxis.swift:DragAxisLock.axis(for:)`, `DragAxisLock.forget`].
  The one who forgets is the row of pages, and it does so twice over (later on 2026-12-10): when it sees a
  drag end, and at the start of every drag before it asks, since the end of a drag that began and ended
  within one frame is never seen, and the axis that drag left would have judged the next one
  [`lily/Features/Events/Views/MapPanelPagesRow.swift:MapPanelPagesRow.pagingDrag`, `MapPanelPagesRow.body`].
  The lock itself knows nothing of a drag's start or end: both are the caller's.
- `ScrollEnd` (2026-12-07): `isAtEnd` is `shortfall <= DesignTokens.Layout.atBottomThreshold` (24 pt, the
  threshold the chat's transcript reads too), so content that fits, whose shortfall is negative, stands on its
  end. `isResized(since:)` is true when `contentHeight`, `visibleHeight` or `insets` differs from the previous
  report (cards arriving, the bars settling after a push, a rotation); a scroll changes none of the three.
  `follows(after:followed:)` answers `followed` unchanged for a report that is a change of size, and `isAtEnd`
  for one that is not: a scroll, the reader's or the system's to the top, decides by where it leaves the list,
  and a change of size decides nothing, since it is what the list is brought back to its end after. So a list
  that followed stays followed through the push's reports even while it is short of its end, and a reader of
  earlier cards is not fetched by a card that lands or by a rotation. `init(_:)` reads a `ScrollGeometry` against
  the visible part: `visibleHeight` is `containerSize.height` (the insets already off), `insets` is
  `contentInsets.top + contentInsets.bottom`, and `shortfall` is `contentSize.height - (contentOffset.y +
  contentInsets.top + containerSize.height)`, the offset counting from under the top inset
  [`lily/Core/UI/Layout/RestsOnItsEnd.swift:ScrollEnd.follows(after:followed:)`, `ScrollEnd.init`].
- `RestsOnItsEnd` (2026-12-07) sets `defaultScrollAnchor(.bottom)` and binds a `ScrollPosition` that starts on
  the bottom edge; it keeps `follows` in `@State`, `true` at first, and updates it from each `ScrollEnd` report
  through `follows(after:followed:)`. Three more `onScrollGeometryChange` observers, one a size (the content's
  height, the container's height, the insets' sum), each call `pin()`, which scrolls to `marker` with the
  `.bottom` anchor while `follows` holds and does nothing otherwise. One observer a size because of two changes
  of one observed value in the same update only the first is reported, and the bars' insets come right behind
  the room's own height. Why not the default anchor alone: it places the end once, against the first layout, and
  the bars' insets, which arrive after it on a push, then leave the list short of its end by the top bar's
  height. `pin()` is not animated and reads no `\.motion`
  [`lily/Core/UI/Layout/RestsOnItsEnd.swift:RestsOnItsEnd.body`, `RestsOnItsEnd.pin`].
- `StackPageRule.builds` (2026-12-08; in this form since 2026-12-11) answers in four steps: a page that has
  stood is built (`hasStood`); else a path that holds no page builds none; else, with no landing recorded
  (`path.landing == nil`), the page is built; else it is built only when it equals the landed page, compared as
  `AnyHashable` (so by value: the same booking under another role is another page). A page is built for an
  entry the path
  holds, and one that has stood stays while it is popped, when the path is empty already and the page still
  slides away. Asked for with the path empty and never having stood, a page is not built: a stack that has just
  taken another's place (a landing that replaces the stack) is asked once for the page that stood on top of the
  old one, and that page never stood on this stack. Since 2026-12-11 the same holds while the path is not empty
  because the landing left one page on it: the old stack's top page is not built and the landed page is, the
  only one. Before, the rule asked only whether the path held any page, so a landing that pushed a page in the
  same update built the old top page too; two callers now land that way (a booking's notice and Home's
  next-session card, through `AppNavigation.showCoaches(_:pushing:)`). Once the path moves on from the landing
  the caller records none, and pages are built as before
  [`lily/Core/UI/Layout/StackPage.swift:StackPageRule.builds(_:on:hasStood:)`].
- `StackPage` (2026-12-08) keeps `hasStood` in `@State`, `false` at first, set by `onAppear` of the page it
  built and never cleared. Its body calls `path()` on every evaluation, so a caller that reads an
  observable path in the closure has the page follow the path; where the rule answers no the body is empty:
  `page()` is not called, so none of the page's state exists and none of its tasks run. Why: built for the new
  stack, the old stack's top page would start with state of its own and load everything again for a screen
  that is gone a moment later. It judges by what the caller says of its whole path and, since 2026-12-11, by
  its own `destination` against the landed page; it never reads the path's entries, which a `NavigationPath`
  does not give back [`lily/Core/UI/Layout/StackPage.swift:StackPage.body`].
- `ListFold` (2026-12-12, Phase 3) starts with `visibleCount == batch` (`0` when it `startsClosed`, since
  2026-12-13). `visible(of:)` is the first
  `visibleCount` rows of the list it is handed, all of them when the list is shorter, so the last batch may be
  a short one. `hasMore(of:)` is `total > visibleCount` (and `isOpen`, since 2026-12-13: a closed section
  offers its heading alone) and `canShowLess` is `visibleCount > batch`: a list no
  longer than a batch offers neither, a section grown past its first batch offers the way back, and both can
  be true at once. `showMore()` adds one batch whatever the list's length (the caller offers it only while
  `hasMore`), and `showLess()` returns to the first batch in one step, not a batch at a time. The fold knows
  nothing of the list between calls: a list that shrinks under a grown fold keeps `canShowLess` true
  [`lily/Core/UI/Layout/ListFold.swift:ListFold.visible(of:)`, `ListFold.swift:ListFold.showMore()`,
  `ListFold.swift:ListFold.showLess()`].
- Isolation: `LayoutMode`, `MotionPreference`, `UsableWidth`, `FlowArrangement`, `HoneycombArrangement`,
  `PullUpPanelDrag`, `FloatingButtonLift`, `WindowFoot`, `ScrollEnd`, `StackPageRule`, `DragAxis`, `ListFold`,
  `AdaptiveCardGrid.columns(for:)`, `TileGrid.columns` and
  `TileGrid.shown(of:)` are `nonisolated` (testable without a view); the views, modifiers, `TabBarHiding`,
  `TabBarFadeAnchor`, `KeyboardDismissal`, `WindowPresentationProbe` and `DragAxisLock` (a plain class with no
  annotation, so the target's default) are main-actor isolated.
- **2026-12-13, `cardsSettle(on:)`.** (Since 2026-12-14 the animated content stands inside `HeldFootLayout`,
  which keeps the page from dropping; see that date at the end of this section, and 2026-12-15 after it for
  how the kept height is given up.)
  `content.animation(motion.allowsMovement ? .cardsSettle : nil, value:
  cards)`: `.easeInOut` over `DesignTokens.Duration.cardsSettle`, and no animation at all under a reduced
  `\.motion`, where the column stands as it will at once. The value names which cards stand where, by their
  identity, so a card whose words change animates nothing; what a leaving card does (fades) is the
  transition its caller's stack gives it [`lily/Core/UI/Layout/CardsSettle.swift:CardsSettle.body`].
- **2026-12-13, `ListFold` closed.** A fold made with `startsClosed: true` shows no row (`visibleCount == 0`,
  `isOpen == false`) and `hasMore(of:)` is false whatever the total. `toggle()` opens a closed fold on its
  first batch and folds an open one to none, whatever it had grown to; `showLess()` still returns to the
  first batch, never to closed. A fold made without the flag is open from the start and behaves as before
  [`lily/Core/UI/Layout/ListFold.swift:ListFold.toggle()`, `ListFold.hasMore(of:)`].
- **2026-12-13, a honeycomb's short row.** (Superseded 2026-12-14 for `.centred`, and `stepsIn` lost its
  `standsAlone` parameter; see that date at the end of this section.) A row with `free` places left moves in from where a full row
  starts by `stepsIn` steps: `.leading` by none, so the next circles would follow where the list unfolds and
  no circle moves when it does; `.centred` by `free / 2` whole steps under a row above (half a step more would
  put its circles straight under that row's) and by exactly `free / 2` steps, halves included, when the row
  stands alone [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.origins`,
  `HoneycombArrangement.stepsIn(free:standsAlone:shortRow:)`].
- **2026-12-14, `FootHold`.** (Superseded 2026-12-15: the height kept is `max(natural, min(stood, reach -
  under))`, nothing is kept where `reach` is `nil`, and under `cardsSettle` a kept height is no longer left
  for the page to give up as it is scrolled back: it is given up along the settle. See that date at the end
  of this section.) A
  page that stands at its end and loses a card, or folds a section, would be
  pulled down by the scroll view in one frame, whatever moves the cards. While it gives nothing up the column
  stands `max(natural, min(stood, reach ?? 0))` high: never lower than what it holds, and otherwise no taller
  than it stood and than its foot needs to reach the foot of the screen as the page is scrolled now. So at
  the page's end it keeps its height, mid-page it keeps its foot at the screen's foot, a column that still
  reaches the foot is as tall as what it holds, and the held height is given up as the page is scrolled back
  and never taken again (`reach` only falls then, and `stood` follows). While a held height is given up along
  a motion the height is `natural + (held - natural) * (1 - given)` with `given` clamped to `0...1`, and where
  the page is scrolled is not asked: the page moves as the column shortens, and a height that followed the
  page would run ahead of the cards. A column that grows, or one not yet placed, holds nothing
  [`lily/Core/UI/Layout/FootHold.swift:FootHold.height(natural:stood:reach:)`, `FootHold.height(natural:held:given:)`].
- **2026-12-14, `HeldFootLayout`.** (Since 2026-12-15 what it remembers is the value `HeldFoot`, which also
  answers the height, and the layout takes `under`; what is said here of measuring and placing holds.) It
  measures its view with the proposal it is given and places it from
  its top at the bounds' width with no height proposed, as a scrolling page places the column itself, so a
  list is measured no more often under the layout than without it. `placeSubviews` remembers how tall the
  column stood (`stood`) and, while `given <= 0`, how tall it rested (`rested`), which is what a height is
  given up from; the cache is kept through a change of what the column holds (`updateCache` does nothing),
  since that change is what the height is held against [`lily/Core/UI/Layout/FootHold.swift:HeldFootLayout.sizeThatFits(proposal:subviews:cache:)`,
  `HeldFootLayout.placeSubviews(in:proposal:subviews:cache:)`].
- **2026-12-14, `cardsSettle(on:)` over it.** (Superseded 2026-12-15: the release starts when the content's
  height falls, not when `cards` changes, so a folded section and a list shown shorter glide too and nothing
  waits for the page to be scrolled back; under a reduced `\.motion` nothing is kept; `afterCardsSettle` is
  `withCardsSettle`, which fades in before the cards stand. See that date at the end of this section.) The
  modifier wraps its animated content in `HeldFootLayout(reach:
  given:)`. `reach` is the scroll view's foot seen from the column's top (`proxy.bounds(of: .scrollView)?.maxY`,
  rounded up to whole points, so the column is laid out again only when the page has moved by one). When
  `cards` changes and motion is allowed, `given` is animated to 1 on `Animation.cardsSettle` and set back to 0
  in the completion: the page follows the settling cards on their curve. Where nothing may move (a reduced
  `\.motion`), or the column shortens while `cards` stays what it was (a section folded), the page stays
  where it is and the height is given up as the page is scrolled back. `afterCardsSettle` is, for an
  insertion, an opacity fade of `DesignTokens.Duration.fast` delayed by `Duration.cardsSettle`, and a plain
  opacity for a removal: a section that arrives where cards are still on their way takes its room at once and
  fades in when they stand [`lily/Core/UI/Layout/CardsSettle.swift:CardsSettle.body`, `AnyTransition.afterCardsSettle`].
- **2026-12-14, `DropdownPanelRoom`.** The system lays a dropdown panel `DesignTokens.Layout.filterPanelDrop`
  under its button's top and would let it reach the window's own inset, under the tab bar's top. The room is
  `windowHeight - footInset - filterPanelFootGap - (sourceTop + filterPanelDrop)`; `nil` before the window is
  measured or where nothing is left, in which case the panel is not capped
  [`lily/Core/UI/Layout/DropdownPanelRoom.swift:DropdownPanelRoom.height(windowHeight:footInset:sourceTop:)`].
- **2026-12-14, `presentedFromToolbar()`.** `environment(\.imageScale, .medium)`: a bar draws its glyphs a
  size up and hands that scale to whatever is presented from inside it, where every glyph would come out
  larger than on the same screen raised from a page. It goes on the presented content, not on the bar
  [`lily/Core/UI/Layout/PresentedFromToolbar.swift:View.presentedFromToolbar()`].
- **2026-12-14, the honeycomb's columns and its short row.** `Columns.clamped` is `max(max(fewest, 2),
  min(fitting, most ?? 1_000))`: the floor wins over the cap. With a cap, a width that would hold another
  circle of the target diameter takes larger circles instead. A short row moves in by `free / 2` steps when
  `.centred`, halves included, so it stands in the middle exactly, and by none when `.leading`. A centred last
  row with an odd number of free places would stand half a step off the honeycomb, straight under the circles
  of the row above: it stands `step * (1 - sin 60°)` lower than a row pitch, a full step under them, which
  keeps the gap a row pitch would not; a row that stands alone has none above and drops by nothing. `height`
  adds that drop [`lily/Core/UI/Layout/HoneycombArrangement.swift:HoneycombArrangement.Columns.clamped(_:)`,
  `HoneycombArrangement.origins`, `HoneycombArrangement.lastRowDrop(lengths:columns:step:shortRow:)`,
  `HoneycombArrangement.stepsIn(free:shortRow:)`].
- Isolation (2026-12-14): `FootHold`, `DropdownPanelRoom` and `HoneycombArrangement.Columns` are
  `nonisolated`; `HeldFootLayout` and the two view modifiers are main-actor isolated. Since 2026-12-15
  `HeldFoot` and `FootReleases` are `nonisolated` and `Sendable` too.
- **2026-12-15, why the rule changed.** The rule of 2026-12-14 gave a kept height up along the settle only
  when `cards` changed; a column that shortened with `cards` as it was (a section folded, "Show less") and a
  page under a reduced `\.motion` kept the height until the page was scrolled back. The final capture of the
  round showed what that cost: the cards gone in one frame and their room left empty under the page's last
  element. The rule now: the hold is released along the settle whatever shortened the column, and at rest the
  column is as tall as what it holds [`lily/Core/UI/Layout/FootHold.swift:FootHold`, `lily/Core/UI/Layout/CardsSettle.swift:CardsSettle`].
- **2026-12-15, `FootHold.height(natural:stood:reach:under:)`.** `reach == nil` answers `natural`: the
  column's place on the page is not known yet, or nothing is to be kept. Otherwise `max(natural, min(stood,
  reach - under))`: never lower than what it holds, no taller than it stood, and no taller than the page
  needs, which is its foot at the foot of the scroll view less the room the page keeps under the column. So
  the room under the column is never kept twice: a column that fits the screen once a section is folded
  leaves the page ending where the screen does. `height(natural:held:given:)` is unchanged: `natural + (held
  - natural) * (1 - given)`, `given` clamped to `0...1`, nothing where `held <= natural`
  [`lily/Core/UI/Layout/FootHold.swift:FootHold.height(natural:stood:reach:under:)`, `FootHold.height(natural:held:given:)`].
- **2026-12-15, `HeldFoot`.** While `given > 0` the height is given up from `rested`, the height the column
  was last laid out at with nothing given up, and where the page is scrolled is not asked; while `given <= 0`
  it is the kept height by `stood`, `reach` and `under`. `placed(at:given:)` records `stood` every time and
  `rested` only while `given <= 0`, so a release runs from the height the column rested at however it was
  laid out on the way. `HeldFootLayout.sizeThatFits` asks it, `placeSubviews` tells it; `updateCache` still
  does nothing, so it is kept through a change of what the column holds
  [`lily/Core/UI/Layout/FootHold.swift:HeldFoot.height(natural:reach:under:given:)`, `HeldFoot.placed(at:given:)`,
  `HeldFootLayout.sizeThatFits(proposal:subviews:cache:)`, `HeldFootLayout.placeSubviews(in:proposal:subviews:cache:)`].
- **2026-12-15, `FootReleases`.** `begin()` counts a release under way; `end()` takes one off (never under
  none) and answers whether none is left. A change that comes while a release runs starts another, whose
  animation ends at once because the height is already on its way: only the end of the last one under way
  hands the column back to what it holds, or the first run would be cut short where it had got to
  [`lily/Core/UI/Layout/FootHold.swift:FootReleases.begin()`, `FootReleases.end()`].
- **2026-12-15, `cardsSettle(on:over:)`.** The content keeps its animation on `cards` (`.cardsSettle`, none
  under a reduced `\.motion`) and stands in `HeldFootLayout(reach: motion.allowsMovement ? reach : nil, under:
  foot, given: given)`. The modifier reads the content's own height (`onGeometryChange` inside the layout):
  when it falls, `release()` begins a release, animates `given` to 1 on `Animation.cardsSettle` and, in the
  completion, sets `given` back to 0 only if `FootReleases.end()` says it was the last. What triggers the
  release is the shortening itself, not `cards`: a card that leaves, a section folded and a list shown
  shorter all glide to the page's new end in the settle's time, and the next change finds nothing kept. Where
  nothing may move, `reach` is passed as `nil` and `release()` does nothing: the column is as tall as what it
  holds in one step and the page cuts to its new end with it. `reach` is still the scroll view's foot seen
  from the column's top, rounded up to whole points [`lily/Core/UI/Layout/CardsSettle.swift:CardsSettle.body`, `CardsSettle.release()`].
- **2026-12-15, `withCardsSettle`.** An insertion is an opacity fade of `DesignTokens.Duration.cardsSettleArrival`
  delayed by `Duration.cardsSettleArrivalDelay` (0.1 s after 0.2 s; together they are `Duration.cardsSettle`),
  a removal a plain opacity: the section takes its room at once, waits while the cards are still close to
  its place and is whole when they stand, so nothing of it shows through a card that passes over where it
  will be and its room is not left empty once they rest. `afterCardsSettle` began its fade only when the
  cards stood. Its one caller passes it only while motion is allowed and a plain opacity otherwise
  [`lily/Core/UI/Layout/CardsSettle.swift:AnyTransition.withCardsSettle`, `lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body`].
- **2026-12-15 (improvements), why `FrameAfter`.** A view that changes on an animation starts moving from the
  frame after the change, and where the change builds cards that frame comes several late; a page asked to
  scroll in the update that makes the change counts its time from the asking and has run that far ahead
  before the cards' first step (filmed: an opening section's page led it by about five frames). Asked from
  `FrameAfter`, the page starts in the frame the cards do [`lily/Core/UI/Layout/FrameAfter.swift:FrameAfter`].
- **2026-12-15 (improvements), `FrameAfter`'s rule.** `run(_:)` first cancels what waited, keeps the work and
  adds a `CADisplayLink` to the main run loop in `.common` mode. When the link fires, the work is taken, the
  link invalidated and the work run: once, in a frame after the call, never in the call itself. A second
  `run` before the frame drops the first work for the second; `cancel()` invalidates the link and drops the
  work, which then never runs. `nextFrame()` makes a `FrameAfter` of its own and resumes its continuation
  from the frame's work [`lily/Core/UI/Layout/FrameAfter.swift:FrameAfter.run(_:)`, `FrameAfter.cancel()`, `FrameAfter.frame()`, `nextFrame()`].
- **2026-12-15 (improvements), what a caller gives `cardsSettle` for a section that folds.** The modifier
  animates a change of its value and releases a kept height when its content grows shorter; neither rule
  changed. For a folding section to move on that clock, its caller names the cards the section draws in the
  value: My sessions passes `[packs.listings.map(\.id)] + agenda.cards + viewModel.foldedCards(in: agenda)`
  (none for a folded section), so the heading's tap, "Show more" and "Show less" are changes of `cards`. The
  section itself takes its new room in one step of layout; what moves is what is drawn (the cards under a
  clip, the page through the kept height given up along the settle). The heading's tap is a plain change and
  asks for no animation of its own: a page asked to scroll while its content changes on an explicit one does
  not move. "Show more" and "Show less" ask for the settle by name, since `ShowMoreControls` runs their
  closures with animations off, which stops the column's animation with it. Under a reduced `\.motion`
  nothing animates and the change is one frame [`lily/Core/UI/Layout/CardsSettle.swift:CardsSettle.body`,
  `lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.sections(of:revealing:)`,
  `lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body`,
  `FoldedSessionsSection.settling(_:)`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.foldedCards(in:)`].
- Isolation (2026-12-15, improvements): `FrameAfter` and `nextFrame()` are `@MainActor`.

## Side Effects

- Environment writes: `layoutModeProvider()` sets `\.layoutMode`, `\.windowWidth`, `\.windowHeight` and
  `\.windowBottomInset` (2026-12-05)
  [`lily/Core/UI/Layout/LayoutMode.swift:LayoutModeProvider.body`]; `motionProvider()` sets `\.motion`
  [`lily/Core/UI/Layout/MotionPreference.swift:MotionProvider.body`]; `animatesTabBar(depth:)` sets `\.tabBarHiding`,
  `\.navigationDepth` and `toolbarVisibility(_, for: .tabBar)`, and mounts `TabBarFade` and nothing else
  (2026-12-10) [`lily/Core/UI/Layout/TabBarHiding.swift:AnimatesTabBar.body`];
  `hidesTabBarOnCompact()` sets `toolbarVisibility` when no `TabBarHiding` is present
  [`lily/Core/UI/Layout/HidesTabBarOnCompact.swift:HidesTabBarOnCompact.body`].
- Safe area (2026-12-05): `standsOnTheWindow()` reads `\.tabBarHiding`, `\.layoutMode` and `\.windowBottomInset`
  and writes nothing to the environment; it changes the safe area of the screen it is on: on a compact width of
  a stack that animates the tab bar, the container's bottom inset ignored and the window's own put back as a
  clear bottom `safeAreaInset` that takes no touch (2026-12-06; `safeAreaPadding` the day before), where no
  keyboard already holds it
  [`lily/Core/UI/Layout/PinnedBottomBar.swift:StandsOnTheWindow.body(content:)`]. `pinnedBottomBar(_:)` adds the
  bar as a bottom `safeAreaInset` under it [`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`].
- Observable and view state: `TabBarHiding.hide` inserts into `depths`, `prune` reassigns it, `release` removes an
  entry, and `hidesTabBarOnCompact()` mutates the shared instance from `onAppear` alone; the item push's presenter
  (`chatDestination`, the Chat Views contract) calls `release`
  [`lily/Core/UI/Layout/TabBarHiding.swift:TabBarHiding`];
  `LayoutModeProvider`'s `@State` `width`, `height` and `bottomInset` (the last 2026-12-05) change from
  `onGeometryChange`; `AnimatesTabBar`'s `isHidden` changes inside `withAnimation`; `isFaded` and the
  `pendingHide` task belong to `AnimatesTabBar`, which sleeps `Duration.tabBarFade` in that task.
  `RidesAbovePanel` (2026-12-05) writes its `@State` `buttonHeight` from `onGeometryChange`, `lift` and
  `isAway` inside `withAnimation` (the lift taken while the button is away is written plain), and
  `takesTouches` plain as the button gives way and in the completion of its fade back, with no task and no
  timer: the waits are animation delays
  [`lily/Core/UI/Layout/FloatingButtonLift.swift:RidesAbovePanel.move(to:)`].
- UIKit: `KeyboardDismissal` enumerates `UIApplication.shared.connectedScenes`, calls `endEditing(true)` (resigns the
  first responder), adds and removes a `NotificationCenter` observer (its block runs `MainActor.assumeIsolated`) and
  awaits `center.notifications(named: keyboardDidHideNotification)`
  [`lily/Core/UI/Layout/KeyboardDismissal.swift:KeyboardDismissal.dismissAndWait`]. `ArrivalReader` creates a `UIView`,
  walks the responder chain, calls `transitionCoordinator?.animate(alongsideTransition:completion:)` with `[weak self]`,
  and reassigns the closures in `updateUIView` [`lily/Core/UI/Layout/ArrivalReader.swift:ArrivalReader`].
  `TabBarFadeAnchor` walks the responder chain to the nearest view controller, reads its `tabBarController?.tabBar`
  and writes that bar's `alpha`, inside `UIView.animate` or at once; the bar is the app's one shared bar, so the
  write outlives the anchor (2026-12-04) [`lily/Core/UI/Layout/TabBarFade.swift:TabBarFadeAnchor.apply`].
- `Binding.isPresent()`'s setter writes `nil` to the source binding when set to `false`
  [`lily/Core/UI/Layout/Binding+IsPresent.swift:Binding.isPresent`].
- `WindowPresentationProbe.isPresenting` (2026-12-07) only reads: `UIApplication.shared.connectedScenes`, each
  window scene's `windows`, and each root's `presentedViewController`. It writes nothing and presents nothing
  [`lily/Core/UI/Layout/WindowPresentationProbe.swift:WindowPresentationProbe.isPresenting`].
- `restsOnItsEnd(marker:)` (2026-12-07) moves the scroll view it is on: `position.scrollTo(id: marker, anchor:
  .bottom)` on a change of the content's height, the container's height or the insets while the list follows
  its end. Its state (`position`, `follows`) is the modifier's own `@State`; it writes nothing a caller reads
  [`lily/Core/UI/Layout/RestsOnItsEnd.swift:RestsOnItsEnd.pin`].
- `StackPage` (2026-12-08) writes its own `@State` `hasStood` from the built page's `onAppear` and reads what
  the caller's `path` reads; it writes nothing a caller reads and nothing to the environment
  [`lily/Core/UI/Layout/StackPage.swift:StackPage.body`].
- `InPlaceFade` (2026-12-10), and so `segmentFade(on:)` and `arrivalFade(on:)`, keeps no state and writes
  nothing; a change of key discards the state of the views under it, which are built anew
  [`lily/Core/UI/Layout/InPlaceFade.swift:InPlaceFade.body(content:)`]. `DragAxisLock` (2026-12-10) is the one
  mutable object here besides `TabBarHiding`: `axis(for:)` (and `axis(of:)` through it) writes its private
  axis on the first call of a drag and `forget()` clears it; it is not observable, so neither write redraws
  anything [`lily/Core/UI/Layout/DragAxis.swift:DragAxisLock`].
- `ListFold` (2026-12-12, Phase 3) is a value: its two mutating methods change the copy they are called on and
  nothing else [`lily/Core/UI/Layout/ListFold.swift:ListFold`].
- No logging, no I/O, no network, no `DispatchQueue` hops; the suspensions are `KeyboardDismissal`'s wait and the
  one `Task` of `AnimatesTabBar.fadeOutThenHide`, which sleeps `Duration.tabBarFade` before the hide and is
  cancelled by the next change (2026-12-04).
- **2026-12-13.** (Since 2026-12-14 `cardsSettle(on:)` also keeps two values of state and reads the scroll
  view's bounds; see that date below.) `cardsSettle(on:)` attaches an animation to its value and nothing else; `ListFold.toggle()`
  changes the copy it is called on.
- **2026-12-14.** (Superseded 2026-12-15 in what starts the animation; see the next item.) `cardsSettle(on:)`
  keeps `reach` and `given` in `@State`, writes `reach` from
  `onGeometryChange` whenever the scroll view's foot moves by a whole point against the column, and starts
  one animation per change of `cards` while motion is allowed. `HeldFootLayout` writes its cache in
  `placeSubviews`. `FootHold`, `DropdownPanelRoom` and `presentedFromToolbar()` hold nothing
  [`lily/Core/UI/Layout/CardsSettle.swift:CardsSettle.body`, `lily/Core/UI/Layout/FootHold.swift:HeldFootLayout.placeSubviews(in:proposal:subviews:cache:)`].
- **2026-12-15.** `cardsSettle(on:over:)` keeps three values of `@State`: `reach`, `given` and `releases`
  (`FootReleases`). It starts one `withAnimation(.cardsSettle)` with a completion each time its content's
  height falls while motion is allowed, and none under a reduced `\.motion`. `HeldFootLayout` writes its
  `HeldFoot` in `placeSubviews`. `FootHold`, `HeldFoot` and `FootReleases` log nothing and read nothing but
  their arguments [`lily/Core/UI/Layout/CardsSettle.swift:CardsSettle.release()`, `lily/Core/UI/Layout/FootHold.swift:HeldFootLayout.placeSubviews(in:proposal:subviews:cache:)`].
- **2026-12-15 (improvements).** `FrameAfter.run(_:)` puts one `CADisplayLink` on the main run loop and
  invalidates it in the frame it fires or in `cancel()`; it holds the one piece of work that waits and
  nothing else, logs nothing and reads no clock of its own. `nextFrame()` suspends its caller for one frame
  [`lily/Core/UI/Layout/FrameAfter.swift:FrameAfter.run(_:)`, `FrameAfter.cancel()`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites are `lilyTests/UI/LayoutModeTests.swift`,
  `MotionPreferenceTests.swift`, `UsableWidthTests.swift`, `FlowArrangementTests.swift`,
  `HoneycombArrangementTests.swift`, `PullUpPanelDragTests.swift` (2026-12-04), `FloatingButtonLiftTests.swift`
  (2026-12-05), `WindowFootTests.swift` (2026-12-05), `TabBarHidingTests.swift`,
  `TabBarFadeTests.swift` (2026-12-04), `ScrollEndTests.swift` (2026-12-07), `StackPageRuleTests.swift`
  (2026-12-08), `DragAxisTests.swift` (2026-12-10),
  `BindingIsPresentTests.swift` and `RegularWidthLayoutTests.swift`). Compact, regular and wide rendering is checked by
  screenshot on iPhone and iPad simulators per `AGENTS.md` (evidence in `docs/notes/ipad.md` and
  `docs/notes/shell-and-navigation.md`); Reduce Motion by a simulator recording (`docs/notes/chat.md`, 2026-11-01);
  the segment cross-fade by film (`docs/notes/design-and-ui.md`, 2026-11-30); the tab bar's fade on a push by film
  (`docs/notes/shell-and-navigation.md`, 2026-12-04; seen on the iOS 26.5 simulator, not on the phone); the tab
  bar with nothing under it, whole and minimised, by screenshot (`shots/10-tabbar-collapsed.png` and
  `11-tabbar-whole.png` under `~/.claude/projects/<project>/reviews/2026-12-10-corrections/`, as
  `docs/notes/design-and-ui.md`, 2026-12-10, names them; no test asserts that nothing is drawn under the bar).
  `DragAxisTests` (2026-12-10, `lilyTests/UI/DragAxisTests.swift`, `@MainActor`) pins the two types in four
  cases: `sidewaysOnlyWhereTheFingerWentFurtherSideways` (either way sideways is `.horizontal`, up or down
  `.vertical`, and a tie is the vertical gesture's), `theLockKeepsTheFirstAnswerHoweverTheFingerWanders` (a
  drag that set off sideways stays sideways through a wander and at its end),
  `whoeverAsksSecondGetsTheFirstAnswer` (a second translation that would read vertical gets the first's
  answer) and `aForgottenLockJudgesTheNextDragAnewEvenFromTheSamePoint`. The gestures that share the lock are
  walked on a simulator by `LilySmokeTests.testAStackedPinPagesThroughItsEvents`
  (`lilyUITests/LilySmokeTests+MapPages.swift`, `./scripts/ci.sh ui`): sideways drags page the panel and never
  send it away, and a drag down does, whichever page shows.
  `InPlaceFade`, `segmentFade(on:)` and `arrivalFade(on:)` have no unit test: they are view code, and no test
  measures a fade. What is pinned is the key a caller hands them, in the caller's own suite (for a loader,
  `lilyTests/Events/EventLoaderViewModelTests.swift`: `thePhaseNamesEachState` and
  `aReloadOfALoadedEventNeverLeavesTheArrivedPhase`, a reload being no new arrival). No film of an arrival
  fade is recorded in the notes of 2026-12-10, and the phone has not been checked.
  `WindowFootTests` (2026-12-05, `@MainActor`, suite "WindowFoot") pins `WindowFoot` in four cases:
  `appliesOnACompactAnimatedStack` (a page stands on the window only on a compact stack whose root fades the tab
  bar away: not on the profile sheet's stack, not on a regular or a wide width), `noKeyboard` (with no inset at
  the page's foot the window's whole inset is added), `keyboard` (under a keyboard nothing is added; nothing at
  the window's inset either, and below it the difference, so the two meet without a hop) and `homeButton` (a
  window with no inset of its own adds none). The suite was proven by breaking `room` once (it returned
  `windowInset`): three expectations failed. The modifier that applies the rules, `StandsOnTheWindow`, and the
  measure of `\.windowBottomInset` have no unit test, and no UI test can see what they cure: XCUITest reads
  frames only once the app is idle, which is after the drop. They rest on films of the iPhone 17 Pro simulator
  (iOS 26.5), contact sheets cut from a simulator recording by frame index
  (`~/.claude/projects/<project>/reviews/2026-12-05-corrections/`; `docs/notes/shell-and-navigation.md`
  and `docs/notes/inbox-people-and-push.md`, 2026-12-05). Before: `sim-before-detail-bar-drops-47pt-frames.png`
  and `sim-before-chat-composer-drops-frames.png`. The tree as it stands, each `sim-final-tree-<name>-frames.png`:
  `detail-push` and `detail-pop`; `chat-push`, `chat-keyboard`, `chat-keyboard-down`, `chat-send`,
  `chat-back-from-group` and `chat-keyboard-after-back`, with `chat-pop` from an earlier film, for the pop only;
  `inbox-push` and `inbox-pop` (the event's bar and the composer stand in place from the first frame, the
  composer and the newest rows riding the keyboard; the pops are clean). The chat's sheets replace earlier ones
  that showed the composer and not the rows: the gate found that a room mounted this way stopped following its
  bottom during the push, which is cured in the chat's scroll policy and recorded in `docs/notes/chat.md`
  (2026-12-05) and the Chat Models and Views contracts. An inbox of two cards, aligned to the list's end:
  `sim-before-short-inbox-drops-frames.png`
  (without `standsOnTheWindow()` the cards stand higher for the first frames and settle down) against
  `sim-after-short-inbox-in-place-frames.png`. A five-card inbox at open and scrolled to its end is identical
  with and without the modifier, its last card clear of the home indicator
  (`sim-final-tree-long-inbox-open-and-end.png`, `sim-before-long-inbox-open-and-end.png`). Of these,
  `detail-push`, `detail-pop`, `inbox-push`, `chat-push`, `chat-keyboard`, `chat-keyboard-down` and
  `sim-after-short-inbox-in-place-frames.png` were filmed again on the clear-inset form (2026-12-06) and
  overwritten under the same names, the app's log of that film holding no "stopped following" line; `chat-send`,
  `chat-back-from-group`, `chat-keyboard-after-back`, `chat-pop`, `inbox-pop` and the long-inbox pair remain
  from the padding form, the same layout at rest. The lost keys are tabled in
  `log-keystrokes-lost-at-the-composers-line-wrap.txt`. The three
  `sim-after-*` sheets of a detail and a chat remain as the form before the round's review, one private modifier
  that mounted the bar itself. The regular-width path, where the modifier leaves the safe area as it is, was
  checked on the iPad Pro 13-inch simulator (2026-12-06): an event's detail with its bar at the foot, the Chats
  split view with a room and its composer, and the inbox in the detail column, each captured with the modifier
  and with `StandsOnTheWindow.body` returning `content` alone (a scratch pass-through, reverted), differ only in
  clock text (the difference averages 0.01 to 0.04 of 255 below the status bar, and the differing boxes are the
  time captions): `sim-final-tree-ipad-detail-bar-and-split-composer.png` (`docs/notes/ipad.md`, 2026-12-06).
  The nine iPhone UI test classes that walk these screens or share their typing helper (named in the note) and
  the iPad class (`./scripts/ci.sh ui-ipad`, `LilyIPadTests`) are run on the final tree before the commit; the
  phone (iOS 27) has not been checked.
  `onArrival`'s rule that a transition let go half-way is no arrival (2026-12-05) has no test: a scratch run on
  the simulator cancelled a back swipe on the group's screen over a room, then went back for real and raised the
  keyboard, and the room's newest row stood at y 399 above the composer at 491
  (`log-final-tree-cancelled-back-swipe-and-wrapped-retype.txt` in the same folder; `docs/notes/chat.md`,
  2026-12-05).
  `TabBarFadeTests` puts a tab bar controller on screen with an anchor in each of two tabs:
  `theAnchorFadesTheBarOfTheControllerItsStackSitsIn`, `aTabComingOnScreenPutsTheBarWhereItsOwnStackHasIt`,
  `aTabThatIsNotOnScreenHasNoSay` and `anAnchorOutsideATabBarControllerDoesNothing`. `FlowArrangementTests`'
  `aCentredRowStartsHalfTheLeftoverInAndALeadingOneAtTheEdge` pins `leadingInset`. `HoneycombArrangementTests`'
  `noTwoCirclesComeCloserThanTheGapAndNoneLeavesTheWidth` pins the packing over widths and circle counts, and its
  other cases the widths that are not finite, huge or negative and the column counts under two.
  `PullUpPanelDragTests` (2026-12-04) pins the three functions: `up` and `down` (the four outcomes at the
  threshold), `short` (a point short of it either way, and no travel, change nothing, at rest or pulled up),
  `flick` (the prediction wins only when it is the further) and `follows` (a resting panel goes down with the
  finger, every other drag moves it by the resistance). The gesture itself, in `PullUpPanel`, is walked by
  `LilySmokeTests.testTheMapPanelFollowsADrag` and, for a panel with nothing to pull up,
  `testAMapPanelWithNothingToPullUpStaysAtRest` (`lilyUITests/LilySmokeTests+Map.swift`); no film of it exists
  (`docs/notes/events.md`, 2026-12-04).
  `FloatingButtonLiftTests` (2026-12-05, `@MainActor`) has six cases. Four pin `lift`: `noPanel` (no panel is
  no lift, even in a container of no height), `overAPanel` (the button's foot stands the gap above the panel's
  reach), `aPanelUnderTheRestingButton` (2026-12-11: a panel lower than the resting button never moves it down)
  and `noRoom` (the tallest panel that just fits is carried, a point more answers `nil`). Two pin `move`:
  `riseAndFall` (a higher target is `.rise`, from rest and for a panel pulled up; a lower one above zero is
  `.fall(after: 0)`, a panel folding taking the button down with it; zero is `.fall(after: mapPanelLeave)`) and
  `givingWayAndComingBack` (`nil` is `.giveWay`, in sight or away; away, a target that fits is
  `.comeBack(after: Duration.normal)` and zero `.comeBack(after: mapPanelLeave)`). The modifier that applies
  the moves has no unit test: `LilySmokeTests.testTheMapPanelPullsUpAndSendsAGuestToSignIn`
  (`lilyUITests/LilySmokeTests+Map.swift`) asserts the "+" above the panel and less than 40 pt over it at rest,
  pulled up, back from the event's page and over the panel of the pin selected again after the first was closed
  pulled up, and in its resting frame once the panel is closed. The moves were looked at frame by frame on the
  simulator (`sim-plus-rise-frames.png`, `sim-plus-fall-frames.png`, `sim-plus-follows-pull-up-frames.png`,
  `sim-plus-stays-on-return-from-tab-frames.png`,
  `~/.claude/projects/<project>/reviews/2026-12-05-corrections/`); nothing tests the animations the
  modifier runs for a move, `takesTouches` or what Reduce Motion changes, and the phone (iOS 27) has not been
  checked (`docs/notes/events.md`, 2026-12-05).
  `WindowPresentationProbe` (2026-12-07) has no unit test: it reads the live windows, which a unit-test host
  does not present on, and the rule that reads it is pinned through a fake `PresentationProbing`
  (`lilyTests/Coaches/ReviewPromptTests.swift`: `ReviewPromptTests.itWaitsForAnotherPresentationToGo`,
  `ReviewPromptTests.itGivesUpAfterAFewLooksAndAsksOnTheNextOccasion`,
  `ReviewPromptTests.aCancelledWaitRaisesNothing`). On a simulator
  `LilyCoachReviewTests.testThePromptAsksOnceAndAPostedReviewShowsOnTheCoachsPage`
  (`lilyUITests/LilyCoachReviewTests.swift`, `./scripts/ci.sh ui`) walks the answer "nothing is presented": the
  prompt's sheet comes up over the shell after the sign-in. No test puts another sheet up on a simulator and
  watches the prompt wait for it.
  `ScrollEndTests` (2026-12-07, `lilyTests/UI/ScrollEndTests.swift`) pins the rule in six cases:
  `theBarsSettlingAfterAPushDoNotEndTheFollowing` (the push as the simulator reports it, the room's height first
  and the bars' insets behind it, which leave the list 116 pt short and still followed),
  `cardsArrivingDoNotEndTheFollowing`, `aScrollAwayFromTheEndEndsTheFollowingAndOneBackToItResumesIt`,
  `aReaderOfEarlierCardsIsLeftWhereTheyAre` (a card that lands and a rotation), `withinTheThresholdTheListCountsAsOnItsEnd`
  and `theGeometryIsReadAgainstTheVisiblePart` (`init(_:)` at the end and at the top). The modifier has no unit
  test; on a simulator `LilyChatTests.testTheInboxOpensOnItsNewestCard` (`lilyUITests/LilyChatTests+Inbox.swift`,
  `./scripts/ci.sh ui`) opens the inbox on its longest mock list (`-mock-deleted-user`) at the default type size
  and on the plain mock list at the largest, and asserts each time that the newest card's last button rests less
  than 100 pt above the window's foot.
  `StackPageRuleTests` (2026-12-08, `lilyTests/UI/StackPageRuleTests.swift`) pins the rule alone in four cases:
  `aPageIsBuiltForAnEntryThePathHolds` (standing or not), `aPageThatStoodOnThePathStaysWhileItIsPopped` (under
  an empty path and under another page's landing), `aPageAskedForWithAnEmptyPathThatNeverStoodThereIsNotBuilt`
  (a landing's own page included, off the path) and, since 2026-12-11,
  `whileThePathIsALandingsOnlyTheLandedPageIsBuilt` (an equal value is built; another destination, another
  booking and the same booking under the other role are not). Since 2026-12-11 the suite also judges the
  Coaches stack through `AppNavigation.coachesPagePath`:
  `afterALandingWithAPageTheOldTopPageIsNotBuiltAndTheLandedOneIs`, `aLandingWithAPageOverTheBareRootBuildsThatPage`,
  `aPushAfterTheLandingBuildsAsBefore`, `aLandingOnTheBareRootBuildsNoPage` and
  `theLandedPageIsForgottenOnceThePathIsEmptied(by:)` (a pop to the root, a landing on the bare root, the
  session's end); the same through a booking's notice is
  `BookingNoticeTests.theStackThatTakesAnothersPlaceBuildsTheSessionAndNotTheOldTopPage`
  (`lilyTests/Coaches/BookingNoticeTests.swift`). The view has no unit test, and no test counts
  the pages a replaced stack is asked for: that ask is SwiftUI's own. On a simulator
  `LilyCoachBookingTests.testARequestedSessionWaitsForApprovalAndCanBeWithdrawn`
  (`lilyUITests/LilyCoachBookingTests.swift`, `./scripts/ci.sh ui`) walks a landing from a pushed schedule page
  through the wrapped destinations: the page is pushed and drawn, and the request lands on the tab's root. A
  landing with a page over a pushed page (2026-12-11) is walked by
  `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest`
  (`lilyUITests/LilyCoachReviewTests.swift`): from a conversation pushed on the Coaches stack its request card
  opens the session's page, the conversation is gone, and Back leads to the Coaching pane with the tab bar whole.
- `lilyTests/UI/ListFoldTests.swift` (suite `ListFoldTests`, 2026-12-12, Phase 3), under the same command:
  `aSectionOpensOnItsFirstBatchAndGrowsABatchAtATime` (eight rows by threes: three, then six with both offers,
  then all eight with "Show less" alone), `showLessFoldsBackToTheFirstBatch` (after two "Show more" the fold
  equals a new one) and `aListNoLongerThanABatchOffersNothing` (three rows and none). On a simulator
  `LilyCoachingTests.testTheCoachOpensAFinishedSessionFromRecentSessions`
  (`lilyUITests/LilyCoachingTests+Recent.swift`) walks the one section that folds, with the mock coach's two
  finished sessions, fewer than its batch of three: no UI test taps "Show more" or "Show less".
- **2026-12-13.** `lilyTests/UI/ListFoldTests.swift`: `aSectionThatStartsClosedShowsNothingUntilItIsOpened`
  and `aSectionThatNeverClosesIsOpenFromTheStart`. `lilyTests/UI/HoneycombArrangementTests.swift`:
  `aRowThatStandsAloneIsCentredExactly`, `aLeadingShortRowStandsWhereAFullOneStarts` and
  `unfoldingALeadingListMovesNoCircle`; `lilyTests/UI/TypeBubbleSizeTests.swift`
  (`aFormKeepsItsShortRowLeadingAndAPageCentresIt`, `aFormsFoldedHeadStandsWhereTheWholeListPutsIt`) pins which
  picker asks for which. `cardsSettle(on:)` has no unit test (since 2026-12-15 the hosted `CardsSettleTests`
  run the modifier; see that date below): the keys it is given are pinned in
  `lilyTests/Coaches` (`SessionsAgendaTests`, `CoachingAgendaTests`, `CoachingToAnswerTests`,
  `MySessionsFoldTests`) and the motion is a film's to show, with its still variant under Reduce Motion. The
  folded sections are walked by `LilyCoachBookingTests.testPastStandsFoldedAndACardsActionsAreOneFamily`.
- **2026-12-14.** (The `FootHoldTests` named here are superseded 2026-12-15, as are the films of
  `shots/films2` for the page's hold; see the next item.) `lilyTests/UI/FootHoldTests.swift` (suite `FootHoldTests`):
  `atThePagesEndTheColumnKeepsItsHeight`, `midPageTheColumnKeepsItsFootAtTheFootOfTheScreen`,
  `aColumnThatStillReachesTheScreensFootIsAsTallAsWhatItHolds`,
  `theHeldHeightIsGivenUpAsThePageIsScrolledBackAndNeverTakenAgain`,
  `whileCardsSettleTheHeldHeightIsGivenUpAlongTheMotion`, `aGrowingColumnAndAnUnplacedOneHoldNothing`.
  `lilyTests/UI/HeldFootLayoutTests.swift` (on a drawn page): `theListIsMeasuredAsThePageAloneWouldMeasureIt`,
  `aPageScrolledBackGivesTheHeldHeightUpAndMeasuresNothingAgain`. `lilyTests/UI/DropdownPanelRoomTests.swift`:
  `thePanelEndsAGapAboveTheTabBar`, `aTallerFootLeavesLessRoom`,
  `nothingIsSaidBeforeTheWindowIsMeasuredOrWhereNoRoomIsLeft`. `lilyTests/UI/HoneycombArrangementTests.swift`:
  `aShortLastRowWithAnEvenNumberOfFreePlacesIsCentredOnTheHoneycomb`,
  `aShortLastRowWithAnOddNumberOfFreePlacesIsCentredAFullStepLower`,
  `aCapOnTheColumnsGivesLargerCirclesOnAWiderRow`, beside `aRowThatStandsAloneIsCentredExactly`,
  `aLeadingShortRowStandsWhereAFullOneStarts` and `unfoldingALeadingListMovesNoCircle`. The page that no
  longer drops is a film's to show: `shots/films2/{card-leaves,fold,fold-scrolled}/README.txt` in
  `~/.claude/projects/<project>/reviews/2026-12-13-corrections/` hold the step sizes, and
  `shots/films2/landing-layout-profile/README.txt` what the layout costs the landing after "Request sent".
  `presentedFromToolbar()` has no test: the size it corrects was seen in captures.
- **2026-12-15.** `lilyTests/UI/FootHoldTests.swift`, eight tests: `atThePagesEndTheColumnKeepsItsHeight`,
  `midPageTheColumnKeepsNoMoreThanThePageNeeds`, `theRoomUnderTheColumnIsNeverKeptTwice`,
  `aColumnThatStillReachesIsAsTallAsWhatItHolds`, `aGrowingColumnAndOneThatKeepsNothingHoldNothing`,
  `whileCardsSettleTheHeldHeightIsGivenUpAlongTheMotion`, `aShorterListIsKeptThenGivenUpFromWhereTheColumnRested`
  (over `HeldFoot`) and `aSecondChangeWithinTheSettleDoesNotEndTheReleaseEarly` (over `FootReleases`).
  `lilyTests/UI/CardsSettleTests.swift` (suite `CardsSettleTests`, hosted: a scrolling page drawn in a window
  with the modifier on its column, recording each height the column stood at and each reach):
  `aShorterListAtThePagesEndLetsThePageGlideToItsNewEnd` (at least two heights and two reaches between the old
  end and the new, never taller again on the way, at rest the column as tall as its list),
  `midPageTheColumnKeepsWhatThePageNeedsAndNoMore`, `aSecondChangeWithinTheSettleStillEndsAtTheList`,
  `whereNothingMayMoveThePageCutsToItsNewEnd` (two heights, two reaches: one step). `HeldFootLayoutTests`
  keeps its two tests. `CardControlTokensTests.anArrivingSectionIsWholeWhenTheCardsStand` pins that the wait
  and the fade of `withCardsSettle` add up to the settle and that the wait is the longer. On a simulator:
  `LilyCoachBookingTests.testAClosedFoldLeavesThePageAtItsNewEnd`
  (`lilyUITests/LilyCoachBookingTests+Cards.swift`): "Past" opened and folded at the page's end, then opened,
  the page dragged on, and folded; both times the closed heading rests where it stood when the page was first
  at its end, to a point. No UI walk taps "Show less": the mock world holds two sessions per list, under a
  batch, so the films of it were made from a copy of the tree with batches of one. The films' step sizes:
  `shots/films3/{fold-close,fold-close-scrolled,show-less-past,show-less-recent,card-leaves,card-leaves-reduce-motion}/README.txt`
  in `~/.claude/projects/<project>/reviews/2026-12-13-corrections/`. Not pinned by a test: the
  `.geometryGroup()` of a fold's heading ([Components](../Components/EGM.md)) and the look of the arrival.
- **2026-12-15 (improvements).** `lilyTests/UI/FrameAfterTests.swift` (suite `FrameAfterTests`, on the screen's
  clock): `theWorkRunsOnceInALaterFrame` (not in the call itself, and not again in the frames after),
  `aLaterCallDropsTheWorkThatWaited`, `cancelledWorkDoesNotRun`. `lilyTests/UI/ListFoldTests.swift` gained
  `twoTapsInARowEndWhereTwoTapsAlwaysEnd` (a folded section folded again, an open one open on its first
  batch). What My sessions gives the settle is pinned by `MySessionsFoldTests.theColumnIsToldWhichFoldedCardsAreDrawn`,
  and the section on a drawn page by the hosted `FoldedSessionsSectionTests`
  (`aFoldedSectionIsItsHeadingAndAnOpenedOneTakesItsRoomInOneStep`,
  `showMoreAndShowLessGiveTheSectionItsRoomInOneStep`, `aSecondTapBeforeTheFirstHasRunOutLeavesTheSectionFolded`),
  both in `lilyTests/Coaches`. `nextFrame()` has no test of its own: `RequestSheetHostTests` and
  `PackSheetHostTests` hand the host a frame they hold. The motion is on film: `films/fold-*` and `show-*`
  in `~/.claude/projects/<project>/reviews/2026-12-15-improvements/`, made from a copy of the
  committed tree with the round's files laid over it. `CardsSettleTests`, `FootHoldTests` and
  `HeldFootLayoutTests` are as they were.

- **2026-12-26, the low bucket (T3).** `selectedRowBackground(_:)` adds the `.isSelected` trait while selected
  [`lily/Core/UI/Layout/SelectedRowBackground.swift:SelectedRowBackground.body(content:)`]. `UIApplication.sceneWindows`
  and `keySceneWindow` are the one walk over the connected scenes' windows, read by `KeyboardDismissal`,
  `WindowPresentationProbe` and `WindowShareStage` [`lily/Core/UI/Layout/UIApplication+Windows.swift:UIApplication.keySceneWindow`].
  `HoneycombArrangement.metrics(width:targetDiameter:gap:columns:)` is the one form (the `minimumColumns:`
  overload had only test callers).
