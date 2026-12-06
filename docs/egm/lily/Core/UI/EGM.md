# UI

Source: `lily/Core/UI/`

## Overview

The app's shared SwiftUI layer, with no files of its own: five folders that give every feature screen its look and its
adaptive behaviour. `Components` holds the views and view modifiers (the `ContentScreen` scaffold and its aurora, the
button, chip and field modifiers, cards, rows, tiles, the error popup, the draft page and its sheet, the password
and one-time code fields, the growing text field);
`Layout` decides and measures (`LayoutMode`, `UsableWidth`, `FlowArrangement`, `HoneycombArrangement`,
`PullUpPanelDrag`, `FloatingButtonLift`, `WindowFoot`, the grids, the tab bar's hiding, the footing of a screen
that hides it);
`Effects` is the pure arithmetic behind the aurora and the launch (`AuroraGeometry`, `AuroraPalette`, `AuroraReveal`,
`FilmGrain`, `LaunchAnimations`) and, since 2026-12-04, `TouchDownGesture`, a finger heard as it lands; `Theme`
maps semantics to fonts, glass and the aurora's colors (`LilyTheme`); and
`Interfaces` holds the one protocol a shared view needs from a feature model (`DraftSubmitting`). Visual constants
live in `DesignTokens` (`lily/Config`), copy in `AppBranding`; the generated `Color.lily*` asset symbols are
main-actor isolated, so the arithmetic that must run anywhere (`Effects`, `Layout`'s enums, `LilyTheme.DateStyles`) is
`nonisolated` and asset-free, and the views are main-actor.

## Subdirectories & Boundaries

- Components: [./Components/EGM.md](./Components/EGM.md) - The reusable views and modifiers: `ContentScreen`,
  `AuroraBackground` (a wall-clock `TimelineView` over a `MeshGradient`, frozen under `\.motion == .reduced` or
  `-freeze-aurora`), `FilmGrainOverlay`, `lilyProminentButton` / `lilyGlassButton` / `lilyIconButton` /
  `lilyTextButton` / `lilyToolbarTextButton` (text actions in ink, never the accent; a `lilyTextButton` dims as
  the finger lands, through Effects' `TouchDownGesture`, since 2026-12-04), `AsyncButton` and
  `DraftSubmitButton` (no button draws a spinner since 2026-11-29), `lilyChip`,
  `ChoiceChip`, `lilyField`, `GlassCard`, `FlowLayout`, `HoneycombLayout`, titles, `ChevronLink`, `ValidationHint`, `AvatarCircle`
  (accent, secondary or sport tint; the sport mark a maroon-to-accent `sportFill` with a white glyph),
  `ConversationRow`, `TileCarousel`,
  the detail screens' shared pieces (`DetailHeader` with the caller's `status` chip, `DetailSection`,
  `AvatarStack`, `PeopleSummaryRow`, `DetailActionBar` with `DetailBarPrimaryLabel`; 2026-11-27; the bar's
  `DetailBarNotice` was removed 2026-12-01, when the state line moved to the header),
  `EntriesBar` over `CapacityMeter`, `PullUpPanel` with the `MapPanel…` parts (the glass panel a map pulls up for
  a selected pin, at two heights, or at one when it has no details; its foot, `MapPanelFoot`, holds the way to
  the page over the main control, which is replaced as a whole when what it draws changes; 2026-12-04),
  `EmptyStateView`, `ListSegment`, `FilterDropdownButton`, `ErrorPopupView` and `errorPopup(_:)`
  (the topmost mount draws, auto- and swipe-dismiss), `DraftScreen` (the draft page, locked while its write is
  out) and `DraftSheet` around it, `PasswordField` (one secure field and an eye that draws what was typed over
  its dots) and `CodeBoxesField` (2026-12-03; both bind the caller's focus on their own field since 2026-12-04),
  `GrowingTextView` with `PlaceholderTextView`. Every plain glass here is `lilyGlass(in:)`: the system's glass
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
  `segmentFade(on:)` for the pane under a segmented picker; `AdaptiveCardGrid`,
  `TileGrid`, `readableColumn`, `lilyFormSheet`; `TabBarHiding` with
  `animatesTabBar(depth:)` and `hidesTabBarOnCompact()` (the bar never hides on a regular layout; since
  2026-12-04 it fades out by its opacity before the system hides it, `TabBarFade`, and floats over the dark
  band `TabBarUnderlay`); `standsOnTheWindow()`, for a screen that hides the tab bar and has something standing
  on the bottom safe area: on a compact width of a stack that animates the tab bar the page stands on the
  window's own bottom inset, or on the keyboard under one, from the first frame of its push, so nothing drops
  when the fading tab bar gives up its room (`WindowFoot` holds the two rules, where a page stands on the window
  and what the window's inset adds there, unit-tested), and
  `pinnedBottomBar(_:)`, which pins a bottom bar on such a screen in place of `safeAreaInset(edge: .bottom)`
  (2026-12-05; `pinnedBottomBar` for the `DetailActionBar` of the event, tournament and group details, of a
  group chat's info screen and of a person's profile, and for the chat's composer; `standsOnTheWindow()` alone
  for the inbox's list, anchored at its end);
  `onArrival`,
  `Binding.isPresent` and the item-driven presenters (the centered `alert(item:)` is every confirmation since
  2026-11-29); `KeyboardDismissal.dismissAndWait(atMost:)`.
- Effects: [./Effects/EGM.md](./Effects/EGM.md) - `nonisolated` arithmetic: `AuroraGeometry` (16 mesh points and cell
  intensities, phases reduced modulo their period in `Double` before `Float`), `AuroraRole` / `AuroraPalette` (the 4x4
  role layout), `AuroraReveal` (one process-wide smoothstep fade from a lazy `start`), `FilmGrain` (seeded xorshift64
  gray tiles); plus the main-actor `LaunchAnimations`, which calls `UIView.setAnimationsEnabled(false)` at launch and
  re-enables one run-loop turn after the root's first frame, with a timed fallback, and `TouchDownGesture`
  (2026-12-04), a `UIGestureRecognizerRepresentable` over `TouchDownRecognizer` that never recognises and cancels
  no touch: it reports a finger landing on a view and leaving it (lifted, cancelled, or moved past
  `DesignTokens.Layout.tapSlop`), at once, where a button inside a scroll view learns of its press about 150 ms
  late.
- Theme: [./Theme/EGM.md](./Theme/EGM.md) - `LilyTheme`: the SF Pro `Fonts`, the `nonisolated` `DateStyles.dateTime`
  (a `static var` re-reading `AppLocale.locale`), `GlassSurface` (a material and the darkness under it), `glass`
  (the app's one plain glass: the system's `.regular`, untinted, over a dark underlay; 2026-12-04),
  `tintedGlass(_:)` for glass that carries a colour, `selectionGlass(isSelected:)` /
  `selectionLabelColor(isSelected:)`,
  and `auroraColors(intensities:)` mapping `AuroraPalette.roles` to `Color.lily*` with the opacity clamped to one.
- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `DraftSubmitting` (`AnyObject`, `Observable`; `issues`,
  `isSubmitting`, `canSubmit`, `isDone`, `prepare()`, `submit()`, `issue(for:)`), the contract `DraftScreen` drives;
  `prepare()` is both a requirement and an empty default so a conformer's own runs.
