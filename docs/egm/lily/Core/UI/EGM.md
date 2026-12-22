# UI

Source: `lily/Core/UI/`

## Overview

The app's shared SwiftUI layer, with no files of its own: five folders (six since 2026-12-13, with
`Implementations`) that give every feature screen its look and its
adaptive behaviour. `Components` holds the views and view modifiers (the `ContentScreen` scaffold and its aurora, the
button, chip and field modifiers, cards, rows, tiles, the error popup, the draft page and its sheet, the password
and one-time code fields, the growing text field, since 2026-12-11 (Phase 2) a link to hand out as a card
and as a QR code, and, since 2026-12-12 (Phase 3 of the coaches contact plan), the "Show more" and "Show less"
under a folded section);
`Layout` decides and measures (`LayoutMode`, `UsableWidth`, `FlowArrangement`, `HoneycombArrangement`,
`PullUpPanelDrag`, `FloatingButtonLift`, `WindowFoot`, the grids, the tab bar's hiding, the footing of a screen
that hides it, and, since 2026-12-07, `WindowPresentationProbe`, whether anything is presented over the root,
and `ScrollEnd` with `restsOnItsEnd(marker:)`, a list that opens on its end and stays there, and, since
2026-12-08, `StackPage`, a stack's page built only for an entry its path holds, and, since 2026-12-12
(Phase 3), `ListFold`, how much of a long list a folded section shows);
`Effects` is the pure arithmetic behind the aurora and the launch (`AuroraGeometry`, `AuroraPalette`, `AuroraReveal`,
`FilmGrain`, `LaunchAnimations`) and, since 2026-12-04, `TouchDownGesture`, a finger heard as it lands, and, since
2026-12-07, `BottomEdgeFade`, the mask a list fades into its pinned bar with, and, since 2026-12-08,
`SheetTopFade`, the mask a sheet's form fades out under the grabber with; `Theme`
maps semantics to fonts, glass and the aurora's colors (`LilyTheme`); and
`Interfaces` holds the one protocol a shared view needs from a feature model (`DraftSubmitting`) and, since
2026-12-07 (slice Y5 of the coaches plan), the one a feature needs from the windows (`PresentationProbing`),
and, since 2026-12-13, the two behind the system's share sheet put up by the app itself (`SharePresenting`,
`ShareStage`), whose conformers are the first files of `Implementations` (`SharePresenter`, `WindowShareStage`).
Since the same day `Components` also holds a card that is one button with controls of its own
(`OpenableCard`), the one family of buttons on a card (`lilyCardButton(_:)`, `lilyCardIconButton()`), a status
as an outlined mark (`lilyOutlinedMark()`), the heading a section folds down to (`FoldHeading`), the section
that says a filter is on (`ActiveFilterSection`, in the place of `FilterLineBar`), the app's one type picker
(`TypeBubblePicker` with `TypeBubble`, `TypeSelection` and `FoldedTypePicker`) and the share control
(`ShareButton`); `Layout` holds `cardsSettle(on:)`, and `ListFold` can start closed.
Visual constants
live in `DesignTokens` (`lily/Config`), copy in `AppBranding`; the generated `Color.lily*` asset symbols are
main-actor isolated, so the arithmetic that must run anywhere (`Effects`, `Layout`'s enums, `LilyTheme.DateStyles`) is
`nonisolated` and asset-free, and the views are main-actor.

## Subdirectories & Boundaries

- Components: [./Components/EGM.md](./Components/EGM.md) - The reusable views and modifiers: `ContentScreen`,
  `AuroraBackground` (a wall-clock `TimelineView` over a `MeshGradient`, frozen under `\.motion == .reduced` or
  `-freeze-aurora`; since 2026-12-22 in one of two layouts, `ContentScreen` asking for the content one),
  `FilmGrainOverlay`, `lilyProminentButton` / `lilyGlassButton` / `lilyIconButton` /
  `lilyTextButton` / `lilyToolbarTextButton` (text actions in ink, never the accent; a `lilyTextButton` dims as
  the finger lands, through Effects' `TouchDownGesture`, since 2026-12-04), `AsyncButton` and
  `DraftSubmitButton` (no button draws a spinner since 2026-11-29), `ToolbarSubmitButton` (2026-12-07: a draft's
  Save or Add in a navigation bar as a toolbar text action, which the bar does not redraw as a prominent button
  is redrawn there), `lilyChip`,
  `ChoiceChip`, `lilyField`, `GlassCard`, `FlowLayout`, `HoneycombLayout`, titles, `ChevronLink`, `ValidationHint`, `AvatarCircle`
  (accent, secondary or sport tint; the sport mark a maroon-to-accent `sportFill` with a white glyph; since
  2026-12-22 a person's photo over the initials, `photo:`, through `RemotePhotoView` of
  [`../Media/EGM.md`](../Media/EGM.md), and by place in `AvatarStack` and `PeopleSummaryRow`), `ProgressLine`
  (2026-12-22: an upload's share as a line that fills, since nothing spins), `StackedLabelStyle` (2026-12-22),
  `ConversationRow`, `TileCarousel`,
  the detail screens' shared pieces (`DetailHeader` with the caller's `status` chip, `DetailSection`,
  `AvatarStack`, `PeopleSummaryRow`, `DetailActionBar` with `DetailBarPrimaryLabel`; 2026-11-27; the bar's
  `DetailBarNotice` was removed 2026-12-01, when the state line moved to the header; the header's title and chip
  are also views of their own, `DetailTitle` and `DetailStatusChip`, since 2026-12-06, for a header with another
  mark), `RatingStars` with `RatingLine` (a rating's five stars, lit to the nearest half by the pure
  `RatingStarFill`, in the star colour nothing else wears; 2026-12-06, for the coaches screens; the line is
  read aloud as one element, the rating once and the number of reviews, since 2026-12-08),
  `EntriesBar` over `CapacityMeter`, `PullUpPanel` with the `MapPanel…` parts (the glass panel a map pulls up for
  a selected pin, at two heights, or at one when it has no details; its foot, `MapPanelFoot`, holds the way to
  the page over the main control, which is replaced as a whole when what it draws changes; 2026-12-04),
  `EmptyStateView`, `ListSegment`, `LoadingSpace`, `LoadPhaseRoom` and `LoaderScreen` (2026-12-10: nothing spins, no
  `ProgressView` anywhere and a SwiftLint rule against one; where content is awaited stands an invisible space
  VoiceOver reads as "Loading", and a screen reached by an id and a name shows the name at once and fades its
  detail in; `LoadPhaseRoom` is the one switch from a `LoadPhase` to what stands in its room, the loader's and
  the tournament screens'), `FilterDropdownButton`, `FilterButtonLabel` and `FilterLineBar` (2026-12-10: a filter that
  narrows turns its button accent with a count and is named on one line with Reset; since 2026-12-13 it is
  named in a small glass section, `ActiveFilterSection`, whose words open the filter and whose Reset is a
  button of its own, and `FilterLineBar` is deleted), `ErrorPopupView` and `errorPopup(_:)`
  (the topmost mount draws, auto- and swipe-dismiss), `DraftScreen` (the draft page, locked while its write is
  out) and `DraftSheet` around it, `PasswordField` (one secure field and an eye that draws what was typed over
  its dots) and `CodeBoxesField` (2026-12-03; both bind the caller's focus on their own field since 2026-12-04),
  `GrowingTextView` with `PlaceholderTextView`, and, since 2026-12-11 (Phase 2), `LinkShareCard` (a link in full
  on a card over Share and Copy, which says "Copied" in place for a moment; the group chat invite link sheet and
  the coach share sheet mount it and own the copy, the texts and the identifiers) and `QRCodeView` over
  `QRCodeImage` (a QR code made on the device by CoreImage, drawn without smoothing on a light tile of its own;
  the coach share sheet), and, since 2026-12-12 (Phase 3), `ShowMoreControls` ("Show more" and "Show less"
  under a folded section, each drawn only while its caller offers it, both changing the rows and themselves in
  one frame; the Coaching pane's "Recent sessions" mounts it), and, since 2026-12-13: `OpenableCard` (a card
  that opens something wherever it is tapped, as one real button, with its controls laid over the room it
  keeps for them, so a tap on a control is never the card's and the two are held as one surface),
  `lilyCardButton(_:)` / `lilyCardIconButton()` over `CardButtonStyle` (the accent or the glass capsule and the
  glass circle at a card's size, each with a 44 pt tap room that takes no room in the layout) and
  `CardButtonsRow`, `lilyOutlinedMark()` (a status in a hairline outline, lower than any button, wrapping to
  two lines), `FoldHeading` (a section's name, its count and a chevron, the whole line the button),
  `ActiveFilterSection`, the type picker (`TypeBubblePicker`: a honeycomb of `TypeBubble`s at a page's or a
  form's size, an optional "any" bubble and search, chips at the accessibility sizes; `TypeSelection`, what
  each kind of choice draws chosen; `FoldedTypePicker`, the picker among a form's fields, folded to the head
  of the list and the choice; the interests page, the creation flows' type steps, the filter forms, the edit
  forms and Discover's panel all draw it) and `ShareButton` with `shareAnchor(_:)` / `barShareAnchor(_:)` (a
  share control that asks the app's presenter and keeps no presentation of its own; `LinkShareCard`'s Share is
  one), and, since 2026-12-20, `StatementCard` (a mark, a title and a line on a glass card: the become-a-coach
  flow's first page and the Premium offer's page of what Premium adds). Every plain glass here is `lilyGlass(in:)`: the
  system's glass
  over the dark underlay of `LilyTheme.glass`, which is also `lilyChip()`'s default; `glassUnderlay(in:)` lays
  the same black under the glass buttons (2026-12-04; a black tint on 2026-12-03).
- Layout: [./Layout/EGM.md](./Layout/EGM.md) - `LayoutMode` (compact, regular, wide) resolved from the size class and
  width and published with `windowWidth` / `windowHeight` / `windowBottomInset` (the window's own bottom inset,
  the keyboard's and any bar's left out; 2026-12-05) by `layoutModeProvider()`; `MotionPreference` (full, reduced)
  resolved once from Reduce Motion and published as `\.motion` by `motionProvider()`; `UsableWidth.of`; the pure
  `FlowArrangement` row packing and `HoneycombArrangement` circle packing, and `PullUpPanelDrag`, how `PullUpPanel`
  reads a drag (2026-12-04); `FloatingButtonLift` (where the button stands, `lift`, and how it gets there,
  `move`) with `ridesAbovePanel(reach:in:)`, a floating button rested over its container's bottom edge and
  carried up to stand above a panel that came up under it, down beside a panel that folds and after one that
  has gone, faded away only where there is no room above the panel and taking no touch while unseen
  (2026-12-05, the "+" on the Explore map);
  `segmentFade(on:)` for the pane under a segmented picker and, since 2026-12-10, `arrivalFade(on:)` for what
  a load brings into the space it was awaited in, keyed by the load's phase and run on `Animation.arrival`,
  both over the one modifier `InPlaceFade`; `DragAxis` with `DragAxisLock` (2026-12-10), which way a drag set
  off, one answer for the gestures that share a surface (the sideways paging of the map panel's pages and each
  page's own up-and-down drag), unit-tested; `AdaptiveCardGrid`,
  `TileGrid`, `readableColumn`, `lilyFormSheet`; `TabBarHiding` with
  `animatesTabBar(depth:)` and `hidesTabBarOnCompact()` (the bar never hides on a regular layout; since
  2026-12-04 it fades out by its opacity before the system hides it, `TabBarFade`; the bar is the system's own
  with nothing laid under it, the dark band `TabBarUnderlay` of 2026-12-04 removed 2026-12-10);
  `standsOnTheWindow()`, for a screen that hides the tab bar and has something standing
  on the bottom safe area: on a compact width of a stack that animates the tab bar the page stands on the
  window's own bottom inset, or on the keyboard under one, from the first frame of its push, so nothing drops
  when the fading tab bar gives up its room (`WindowFoot` holds the two rules, where a page stands on the window
  and what the window's inset adds there, unit-tested), and
  `pinnedBottomBar(_:)`, which pins a bottom bar on such a screen in place of `safeAreaInset(edge: .bottom)`
  (2026-12-05; `pinnedBottomBar` for the `DetailActionBar` of the event, tournament and group details, of a
  group chat's info screen, of a person's profile and, since 2026-12-06, of a coach's page, for the bar under a
  coach's schedule and for the chat's composer; `standsOnTheWindow()` alone for the inbox's list);
  `restsOnItsEnd(marker:)` (2026-12-07), which opens a scroll view on its end and brings it back there whenever
  the content, the room or the bars' insets change size, until a scroll takes it away, by the pure, unit-tested
  rule `ScrollEnd` (the inbox's list, which the default anchor alone left a bar's height short after a push);
  `StackPage` (2026-12-08), which goes around the page a `navigationDestination` builds and builds it only for
  an entry the stack's path holds, by the pure, unit-tested rule `StackPageRule`: a stack that has just taken
  another's place is asked once for the old stack's top page, with the path already empty, and that page is
  not built (the six coach destinations, where a landing replaces the Coaches stack; eight since 2026-12-12,
  a session's own page and the page where its new time is picked among them);
  `ListFold` (2026-12-12, Phase 3), the pure, unit-tested value behind a folded section: the first batch of
  rows, a batch more for every "Show more", the first batch again on "Show less"; `ShowMoreControls` in
  Components draws the two buttons, and the Coaching pane's "Recent sessions" is the one caller of both
  (until 2026-12-13: a fold can start closed and be toggled by its heading since then, My sessions' "Called
  off" and "Past" do, and Activity's three sections fold with it too); `cardsSettle(on:)` (2026-12-13), the
  animation of a card leaving a column while the ones under it close the gap, none under a reduced `\.motion`;
  `HoneycombArrangement`'s short row centred or at the leading edge (`ShortRow`, 2026-12-13);
  `onArrival`,
  `Binding.isPresent` and the item-driven presenters (the centered `alert(item:)` is every confirmation since
  2026-11-29); `KeyboardDismissal.dismissAndWait(atMost:)`; `WindowPresentationProbe` (2026-12-07), the
  `PresentationProbing` of the app: true while some window's root view controller presents anything (a sheet, a
  cover, an alert), read by the review prompt before it raises its sheet over the shell.
- Effects: [./Effects/EGM.md](./Effects/EGM.md) - `nonisolated` arithmetic: `AuroraGeometry` (16 mesh points and cell
  intensities, phases reduced modulo their period in `Double` before `Float`), `AuroraRole` / `AuroraPalette` (the 4x4
  role layout), `AuroraReveal` (one process-wide smoothstep fade from a lazy `start`), `FilmGrain` (seeded xorshift64
  gray tiles); plus the main-actor `LaunchAnimations`, which calls `UIView.setAnimationsEnabled(false)` at launch and
  re-enables one run-loop turn after the root's first frame, with a timed fallback, and `TouchDownGesture`
  (2026-12-04), a `UIGestureRecognizerRepresentable` over `TouchDownRecognizer` that never recognises and cancels
  no touch: it reports a finger landing on a view and leaving it (lifted, cancelled, or moved past
  `DesignTokens.Layout.tapSlop`), at once, where a button inside a scroll view learns of its press about 150 ms
  late; and `BottomEdgeFade` (2026-12-07; the interests page's private mask before), a SwiftUI view for `.mask`
  that fades a scrolling list out at its bottom edge over `DesignTokens.Layout.pinnedBarFadeHeight`, into the bar
  pinned under it (the interests page, a wizard step that fades into its bar and the review sheet over its
  pinned Post button); and, in the same file, `SheetTopFade` (2026-12-08), the top of a mask for a form that
  scrolls in a sheet: clear over the band the grabber stands in (`DesignTokens.Layout.sheetGrabberRoom`), then
  a fade over `sheetTopFadeHeight`, so scrolled rows fade out under the grabber (the review sheet). Since
  2026-12-22 the role layout is one of two (`AuroraLayout`): the landing's, and `AuroraPalette.contentRoles`, one
  glow from the top with a plain lower half, which content screens stand under.
- Theme: [./Theme/EGM.md](./Theme/EGM.md) - `LilyTheme`: the SF Pro `Fonts`, the `nonisolated` `DateStyles.dateTime`
  (a `static var` re-reading `AppLocale.locale`; `weekdayTime` and `dayTime` beside it since 2026-12-06, for a
  coach's next free start), `GlassSurface` (a material and the darkness under it), `glass`
  (the app's one plain glass: the system's `.regular`, untinted, over a dark underlay; 2026-12-04),
  `tintedGlass(_:)` for glass that carries a colour, `selectionGlass(isSelected:)` /
  `selectionLabelColor(isSelected:)`,
  and `auroraColors(intensities:)` mapping `AuroraPalette.roles` to `Color.lily*` with the opacity clamped to one
  (`auroraColors(intensities:layout:)` since 2026-12-22, over the roles of the layout asked for).
- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `DraftSubmitting` (`AnyObject`, `Observable`; `issues`,
  `isSubmitting`, `canSubmit`, `isDone`, `prepare()`, `submit()`, `issue(for:)`), the contract `DraftScreen` drives;
  `prepare()` is both a requirement and an empty default so a conformer's own runs. `PresentationProbing`
  (2026-12-07; `isPresenting`), whether something is presented over the app's root right now, for whoever must
  not present on top of it; the conformer is Layout's `WindowPresentationProbe`. `SharePresenting`
  (2026-12-13; `share(_:from:)`, with `ShareRequest`, a link and the name a log gives it, and `ShareAnchor`,
  where the sheet points on a regular width) and `ShareStage` (`present(_:from:done:)`), the seams of the
  system's share sheet.
- Implementations: [./Implementations/EGM.md](./Implementations/EGM.md) - (2026-12-13) `SharePresenter`, the
  app's `SharePresenting`: one info line per ask, the link handed to its stage, one error line when the system
  did not take the sheet, never the link in a line. `WindowShareStage`, the app's `ShareStage`:
  `UIActivityViewController` presented from the top of what the window presents, one at a time, an ask that
  meets a presentation on its way in or out shown once that has ended and answered once, the popover on a
  regular width pointed at the control's anchor. One instance, made by the composition root and handed down
  as `\.sharePresenter`.

Since 2026-12-14 (the fix waves after the judges looked at the round's captures): in Components a card's
controls are a plain fill with a rim, never glass, inside `LineCapsule`, the outline the status mark shares;
`\.standsOnGlass` tells a bubble or a chip on a dropdown panel to draw its own surface; the filter section's
Reset is the cards' quiet capsule and fades the section before it resets; a form's bubbles are four across
on a phone and a chosen sport stays in sight while a search is typed. In Layout: `FootHold` with
`HeldFootLayout` (a column that grows shorter keeps the height that keeps its page where it is, under
`cardsSettle(on:)`; how long it keeps it is superseded 2026-12-15, see the next paragraph), `DropdownPanelRoom` (a dropdown panel ends above the tab bar), `presentedFromToolbar()`
(the image scale a toolbar hands to what it presents, reset), and a honeycomb's centred short row in the
middle exactly.

Since 2026-12-15 (the last fix wave of that round): in Layout a kept height is never kept at rest. Whatever
shortens a column at its page's end (a card that leaves, a section folded, a list shown shorter),
`cardsSettle(on:over:)` gives the kept height up along the settle, so the page glides to its new end and
never rests on empty room, and where nothing may move it keeps nothing and the page cuts there (`HeldFoot`,
`FootReleases`); a section that arrives among settling cards wears `withCardsSettle`. In Components: Reset's
moment on the filter's section is the rule `ActiveFilterLeave`, called off when the filter's form comes up
(`\.filterFormIsUp`), and a section may arrive last (`arrivesLast:`); a search over the types follows one
rule in a folded list and on a page of choices (`EventTypeChipSubset.selected(matching:chosen:pinned:)`,
`.whole`); a dropdown panel's title row is its scroll view's bar; a fold's heading moves as one piece.

Since 2026-12-15 (the improvements round, after the owner tried the committed build on the phone): the
session folds of My sessions grow open and are drawn in, and the one-frame fold is superseded for them. In
Components `FoldHeading` no longer forces one frame: the tap is the caller's to time and the chevron turns
on the caller's animation (`turn`) or flips where there is none; `ShowMoreControls` still runs its closures
with animations off, for every caller. In Layout `FrameAfter` runs a piece of work in the next frame the
screen draws, so a page asked to scroll starts in the frame its cards do, and `nextFrame()` awaits that
frame; `cardsSettle(on:over:)` is unchanged and is given the folded cards a section draws.
