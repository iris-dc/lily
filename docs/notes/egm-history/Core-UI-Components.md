> History, not a contract: the contract of `lily/Core/UI/Components` as it stood on 2026-12-26, an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Core/UI/Components/EGM.md` (in parts, indexed there).

# Components

Source: `lily/Core/UI/Components/`

## Overview

The reusable SwiftUI pieces every feature screen is built from, 73 files with no subfolders (72 until 2026-12-12,
Phase 3 of the coaches contact plan; 70 until 2026-12-11, Phase 2): the screen scaffold and
its aurora (`ContentScreen`, `AuroraBackground`, `FilmGrainOverlay`), the glass surface modifiers (`lilyGlass`,
`glassUnderlay`; 2026-12-04), the button, chip, picker and field modifiers that give
the app its one look, the cards, titles, rows, avatars, sport marks (`sportFill`)
and tiles, the detail screens' shared pieces (`DetailHeader`, `DetailSection`, `AvatarStack`, `PeopleSummaryRow`,
`DetailActionBar`; 2026-11-27, the event/group/tournament detail redesign; `DetailTitle` and `DetailStatusChip`
extracted from the header 2026-12-06), a rating's stars (`RatingStars`, `RatingLine`, `RatingStarFill`;
2026-12-06, slice Y2 of the coaches plan), the list and empty states, what stands where content is still
awaited now that nothing spins (`LoadingSpace`, `LoadPhaseRoom`, and `LoaderScreen` for a screen reached by a
reference alone;
2026-12-10), the filter dropdowns, what says a filter is on (`FilterButtonLabel`, `FilterLineBar`; 2026-12-10;
`ActiveFilterSection` in `FilterLineBar`'s place since 2026-12-13), the
shared error popup (`errorPopup`), the create-or-edit page and the sheet around it (`DraftScreen`, `DraftSheet`),
a draft's submit as a toolbar text action (`ToolbarSubmitButton`; 2026-12-07),
the password field with its eye and the one-time code field (`PasswordField`, `CodeBoxesField`;
2026-12-03), the panel a map pulls up for a selected pin and its parts (`PullUpPanel`, `MapPanelHeader`,
`MapPanelFactRow`, `MapPanelFact`, `MapPanelChip`, `MapPanelPager`, `MapPanelFillRow`, `MapPanelPageLink`,
`MapPanelStartFact`, `MapPanelDescription`, `MapPanelNotice`, `MapPanelFoot`, `MapPanelSideActions`; 2026-12-04),
a link to hand out, in full on a card with Share and Copy and as a QR code drawn on the device (`LinkShareCard`,
`QRCodeView` over `QRCodeImage`; 2026-12-11, Phase 2), the two buttons under a folded section, "Show more" and
"Show less" (`ShowMoreControls`; 2026-12-12, Phase 3)
and the
UIKit-backed growing text
field (`GrowingTextView`). The arithmetic behind the aurora is in [Effects](../Effects/EGM.md), fonts and colors in
[Theme](../Theme/EGM.md), row packing, the panel's drag and the layout mode in [Layout](../Layout/EGM.md), and
`DraftScreen`'s model contract in [Interfaces](../Interfaces/EGM.md). Every size, radius, opacity, symbol and string is a `DesignTokens`,
`AppBranding` or `AccessibilityIdentifiers` constant from `lily/Config`; the views are main-actor isolated because they
use the generated `Color.lily*` asset symbols.

Since 2026-12-13 (the owner's corrections after the coaches round on a phone) the folder also holds: a card
that is one button and carries controls of its own (`OpenableCard`), the one family of buttons on a card
(`CardButtonStyle` behind `lilyCardButton(_:)` and `lilyCardIconButton()`, `CardButtonsRow`), a status as an
outlined mark (`lilyOutlinedMark()`), the heading a section folds down to (`FoldHeading`), the section that
says a filter is on (`ActiveFilterSection`, in the place of the deleted `FilterLineBar`), the app's one type
picker and its parts (`TypeBubblePicker`, `TypeBubble`, `TypeSelection`, `FoldedTypePicker`; the bubble came
from `Features/Interests`), and the share control that asks the app's presenter instead of presenting by
itself (`ShareButton`, `shareAnchor(_:)`, `barShareAnchor(_:)`; the presenter is in
[Interfaces](../Interfaces/EGM.md) and [Implementations](../Implementations/EGM.md)).

Since 2026-12-14 (the fix waves after three judges looked at the round's captures; `docs/notes/design-and-ui.md`,
same date): a card's controls are a plain fill with a rim, never glass, drawn by `CardButtonStyle` itself
inside `LineCapsule`, the outline the status mark shares; `GlassModifiers.swift` carries `\.standsOnGlass`, by
which a bubble or a chip on a glass panel draws its own surface.

Since 2026-12-15 (the last fix wave of that round; `docs/notes/design-and-ui.md`, same date): Reset's moment on
the active-filter section is the pure rule `ActiveFilterLeave`, which the filter's form coming up calls off
(`\.filterFormIsUp`), and a section may arrive last on a screen that stood without one; a search over the
types follows one rule wherever it is typed (`EventTypeChipSubset.selected(matching:chosen:pinned:)` and
`.whole`); the dropdown panel's title row is its scroll view's bar; a fold's heading is one piece of geometry.

Since 2026-12-15 (the improvements round; `docs/notes/design-and-ui.md`, that round's entry): `FoldHeading`
no longer forces its section's change into one frame. The tap is the caller's to time, and the chevron turns
on the animation the caller names (`turn`) or flips where there is none. `ShowMoreControls` still runs its
closures with animations off for every caller.

Since 2026-12-20 (the owner's rework of the Premium offer): `StatementCard`, one plain statement on a glass
card (a mark, a title and a line), shared by the become-a-coach flow's first page and the Premium offer's page
of what Premium adds; and `CardButtonsRow` takes the alignment its stacked buttons line up by.

## Interface

- Screen and aurora: `ContentScreen<Content: View>(content:)` [`lily/Core/UI/Components/ContentScreen.swift:ContentScreen`]
  draws `AuroraBackground(intensity: DesignTokens.Aurora.contentIntensity)` under `content()`, sized to `\.windowHeight`
  less the top safe-area inset. `AuroraBackground(intensity: Double = 1)`
  [`lily/Core/UI/Components/AuroraBackground.swift:AuroraBackground`]: `Color.lilySurface`, then in a
  `TimelineView(.animation(minimumInterval: DesignTokens.Aurora.frameInterval, paused:))` a `MeshGradient` from
  `AuroraGeometry.points(at:)` and `LilyTheme.auroraColors(intensities: AuroraGeometry.cellIntensities(at:))` plus
  `FilmGrainOverlay(time:)`, `.ignoresSafeArea()`; `@Entry var auroraFrozen: Bool = false`
  [`lily/Core/UI/Components/AuroraBackground.swift:EnvironmentValues.auroraFrozen`], set by the root from
  `-freeze-aurora`. `FilmGrainOverlay(time: TimeInterval)` [`lily/Core/UI/Components/FilmGrainOverlay.swift:FilmGrainOverlay`]
  tiles one of `DesignTokens.Aurora.grainFrameCount` static `CGImage`s from `FilmGrain.makeImage`, chosen by
  `FilmGrain.frameIndex`; `.interpolation(.none)`, `.blendMode(.plusLighter)`, `.allowsHitTesting(false)`.
  Since 2026-12-22 the aurora has a layout: `AuroraBackground(intensity: Double = 1, layout: AuroraLayout = .landing)`
  passes it to `AuroraGeometry.cellIntensities(at:layout:)` and `LilyTheme.auroraColors(intensities:layout:)`, and
  `ContentScreen` draws `AuroraBackground(intensity: DesignTokens.Aurora.contentIntensity, layout: .content)`
  (`AuroraLayout` is in [Effects](../Effects/EGM.md)).
- Buttons [`lily/Core/UI/Components/ButtonModifiers.swift:View.lilyProminentButton`, `View.lilyGlassButton`,
  `View.lilyIconButton`, `View.lilyGlassIconButton`, `View.lilyFloatingActionButton`, `View.lilyTextButton`,
  `View.lilyToolbarTextButton`, `LilyTextButtonStyle`]:
  `lilyProminentButton(sizing: ButtonSizing = .flexible, controlSize: ControlSize? = .large)` (`.glassProminent`,
  `Color.lilyAccent`); `lilyGlassButton(sizing: ButtonSizing = .flexible, controlSize: ControlSize? = .large, labelColor: Color? = nil)`
  (the stock `.buttonStyle(.glass)` with `.glassUnderlay(in: .capsule)` behind the capsule the system draws,
  2026-12-04; `.glass(LilyTheme.glass.interactive())`, the black-tinted glass, for the day of 2026-12-03, the
  plain `.glass` before);
  `lilyIconButton(controlSize: ControlSize = .large)` and `lilyGlassIconButton(controlSize: ControlSize = .large)` (2026-12-07: `.regular` for a circle inside a line of text or a card's row: the arrows beside a week's title on the coaches' grids, `CoachWeekGridView`, and the chat circle on a Coaching pane's booking card, `lily/Features/Coaches/Views/CoachingCards.swift`)
  (glass circles, the second `.buttonStyle(.glass)` with `.glassUnderlay(in: .circle)`);
  `lilyFloatingActionButton()` = `lilyIconButton(controlSize: .extraLarge)` scaled by
  `DesignTokens.Layout.floatingButtonScale` (the drawn circle and its hit area grow together — the owner's fourth
  round, 2026-11-11);
  `lilyTextButton(font: Font = LilyTheme.Fonts.button, color: Color = .lilyInk, minHeight: CGFloat = DesignTokens.Layout.controlHeight)`
  applies `LilyTextButtonStyle(font:color:minHeight:)`, a `ButtonStyle` for text-only actions ("See all", Reset, the
  sign-in form's text actions, the terms' links and Sign out, Settings' Sign out, a poll's footer), whose body is
  the private `LilyTextButtonLabel` (2026-12-04: a view that keeps `isTouched`, whether a finger is on it, in
  `@State`);
  `lilyToolbarTextButton()` is
  `.tint(Color.lilyInk)` for a plain text item in an iOS 26 toolbar (Cancel, Done, Send, Reset; the event detail's
  Edit was one until 2026-11-29, when it moved into its "…" menu).
- Pickers [`lily/Core/UI/Components/PickerModifiers.swift:View.lilyMenuPicker`]: `lilyMenuPicker()` is
  `.pickerStyle(.menu).tint(.secondary)`, the one recipe for a menu picker in a form (the Group and Level rows of the
  event form, the tournament form's Group row, the filter sheet's Level row; a default-styled `Picker` in a `Form` is a
  menu picker too): the control colours its value and chevron from the tint, which is the accent in every form sheet
  and reads at about 3:1 as small text, so the recipe puts them in `.secondary` while the row's title stays primary and
  the menu's items keep the system look.
  `AsyncButton<Label>(action: (() async -> Void)?, label:)` with a `Text` convenience
  `init(_ title:, action: (() async -> Void)? = nil)` and
  `AsyncButton.init(_ title:, write: () async -> Bool, onSuccess: () -> Void)`
  [`lily/Core/UI/Components/AsyncButton.swift:AsyncButton`] (2026-11-29: no button draws a spinner, the owner's
  call. The file was `BusyButton.swift` before: `BusyButton(isBusy:, showsSpinner:, action:, label:)` and
  `BusyLabel(isBusy:, spinnerSize:, showsSpinner:, content:)` drew a spinner beside the label and disabled the button
  in flight, the one-tap joins and the profile's Message opting out with `showsSpinner: false` since 2026-11-28; both
  types and the `isBusy` parameter are gone).
  `DraftSubmitButton(title:, isEnabled:, sizing: ButtonSizing = .fitted, controlSize: ControlSize? = nil,
  action: () async -> Void)` [`lily/Core/UI/Components/DraftSubmitButton.swift:DraftSubmitButton`] (the sizing pair
  added 2026-11-10 for the creation wizard's bottom bar; the defaults keep the draft sheets' toolbar look; the
  `isSubmitting` parameter and the spinner it drew in place of the title left 2026-11-29).
  `ToolbarSubmitButton(title:, isEnabled:, action: () async -> Void)`
  [`lily/Core/UI/Components/ToolbarSubmitButton.swift:ToolbarSubmitButton`] (2026-12-07): a draft's submit in a
  navigation bar (Add, Save) as the app's toolbar text action; its callers are the coaches' three editor pages (`CoachingProfileView`, pushed from the Coaching pane, and
  `CoachRuleEditorPage` and `CoachOfferEditorPage`, pushed from the pane and from the coach flow, in
  `lily/Features/Coaches/Views`), each in a `.confirmationAction` item with its own identifier.
  `ProviderButton(provider: AuthProvider.Kind, isLoading: = false, isDisabled: = false, action:)` and `ProviderGlyph(provider:)`
  [`lily/Core/UI/Components/ProviderButton.swift:ProviderButton`, `ProviderGlyph`] (`AppBranding.signInButtonTitle(for:)`;
  the glyph stays while `isLoading`, which only disables and sets the accessibility value — the spinner that stood in
  the glyph's frame left 2026-11-29).
- Glass surfaces (2026-12-04): `func lilyGlass(_ surface: LilyTheme.GlassSurface = LilyTheme.glass, in shape: some
  InsettableShape) -> some View`, the view on a glass surface in `shape` (`glassEffect(surface.material, in: shape)`
  and then the underlay), the app's plain glass unless another is named; and `func glassUnderlay(_ surface:
  LilyTheme.GlassSurface = LilyTheme.glass, in shape: some InsettableShape) -> some View`, the dark layer alone
  (`background(Color.black.opacity(surface.underlay), in: shape)`), under a glass the system draws itself, a glass
  button's capsule [`lily/Core/UI/Components/GlassModifiers.swift:View.lilyGlass(_:in:)`,
  `View.glassUnderlay(_:in:)`]. `GlassSurface` is in [Theme](../Theme/EGM.md).
- Chips: `lilyChip(_ surface: LilyTheme.GlassSurface = LilyTheme.glass)` (caption font, `lilyGlass(surface, in:
  .capsule)`; the default is the app's plain glass since 2026-12-03, so a plain chip writes `lilyChip()` and only
  a tinted or a selection chip passes a surface; the parameter was a `Glass` until 2026-12-04),
  `lilyLargeChip(_ surface: LilyTheme.GlassSurface)` (2026-12-01, the chip a size up for a screen that is all
  chips: medium
  `.subheadline`, `DesignTokens.Layout.largeChipHorizontalPadding` 14 and `largeChipVerticalPadding` 10, the same
  capsule glass) and
  `tappableLabel(minHeight: CGFloat = DesignTokens.Layout.controlHeight)`
  [`lily/Core/UI/Components/ChipModifiers.swift:View.lilyChip`, `View.lilyLargeChip`, `View.tappableLabel`];
  `ChoiceChip(title:, systemImage: String? = nil, isSelected:, size: Size = .regular, action:)` [`lily/Core/UI/Components/ChoiceChip.swift:ChoiceChip`]
  (`LilyTheme.selectionGlass(isSelected:).interactive()`, `selectionLabelColor`; nested `Size`, 2026-12-01:
  `regular`, caption-sized for forms and panels, on `lilyChip`, and `large` on `lilyLargeChip`, which the interests
  picker uses at the accessibility text sizes); `EventTypeChip(type: EventType)`
  [`lily/Core/UI/Components/EventTypeChip.swift:EventTypeChip`] (a `@ScaledMetric` `DesignTokens.Layout.chipMarkSize`
  (16) mark, the white glyph in `LilyTheme.Fonts.sportGlyph(size:)` over `sportFill(in: .circle)`, the name in
  `Color.lilyInk`, on `lilyChip(LilyTheme.tintedGlass(...))`, `Color.lilyAccentDeep` at
  `DesignTokens.Opacity.sportGlassTint`; amber
  before 2026-11-06); `VisibilityChip(visibility: GroupVisibility)`
  [`lily/Core/UI/Components/VisibilityChip.swift:VisibilityChip`];
  `EventTypeChips(anyTitle: String? = nil, anyIdentifier: String? = nil, types: [EventType] = EventType.known, isSelected: (EventType?) -> Bool, onSelect: (EventType?) -> Void, identifier: ((EventType) -> String)? = nil, expandTitle: String? = nil, expandIdentifier: String? = nil, onExpand: (() -> Void)? = nil)`
  over `types` in a `FlowLayout`, ended by a trailing expander chip while `expandTitle` is set (2026-11-15;
  superseded 2026-12-13: the three `expand…` parameters are one `fold: TypeFold?`, `types`, `chipSize` and
  `spacing` are required, and the view is how `TypeBubblePicker` draws its choices at the accessibility sizes;
  the signature is under "2026-12-13" at the end of this section)
  [`lily/Core/UI/Components/EventTypeChips.swift:EventTypeChips`];
  `TypeSearchField(query: Binding<String>, identifier:, prompt: String = AppBranding.Create.typeSearch)`
  [`lily/Core/UI/Components/TypeSearchField.swift:TypeSearchField`],
  the small search field that narrows what a screen already holds — the magnifier, the placeholder, `lilyField()`
  glass (2026-11-15, extracted from `WizardTypePicker` as the type pickers' one search field; since 2026-12-06 the
  placeholder is the `prompt` parameter, the type pickers' `AppBranding.Create.typeSearch` unless another is
  given, and Find's coaches pass `AppBranding.Coaches.Find.searchPrompt`, `lily/Features/Coaches/Views`);
  `EventTypeCompactPicker(caption: String, selected: EventType, onSelect:
  (EventType) -> Void)` (the caption drawn in its first row since 2026-11-26)
  [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeCompactPicker`], the edit form's compact type choice
  (2026-11-15): `TypeSearchField` (`draft-type-search`) over `EventTypeChips` narrowed by the pure
  `EventTypeChipSubset.visible(matching:expanded:selected:)` — the first `collapsedTypeChipCount` (3) of
  `EventType.known` plus every selected known type not among them in the known order (a `Set` since 2026-11-26, with
  a delegating single-select overload), the "See all" expander chip
  (`AppBranding.Groups.seeAll`, `draft-type-expand`, an accent down-chevron) while collapsed and the "Show less"
  collapser (`AppBranding.Groups.showLess`, the same identifier, an up-chevron) once expanded — both drawn by
  `TypeFoldToggle` (secondary text beside an accent chevron, `tappableLabel()` hit area, deliberately not a chip;
  owner call 2026-11-27) — every match while the
  query is non-empty, and `AppBranding.Create.typeSearchNoMatch` when nothing matches. Each picker is ONE `Form` row
  in one flow (`Visible.types + rest`, the head's composition pinned to the selection at the unfold so a pick in the
  rest moves no chip), and the fold changes the row's identity (`typeFold`, `.id(expanded)` inside
  `withoutAnimation`): the `Form` replaces the cell at its new height in one non-animated update instead of
  self-size-animating it, which slid the chips on the device whatever the transaction said (2026-11-27, after a
  two-cell split drew as two components with a blinking See all on the owner's iPhone 15 Pro Max; one cell cannot
  seam or update late). And
  `EventTypeMultiCompactPicker(anyTitle:anyIdentifier:selected: Set<EventType>, onSelectAny:, onToggle:)`
  [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeMultiCompactPicker`] (2026-11-26), the filter's
  multi-select over the same rule and search (`filter-type-search`, expander `filter-type-expand`), led by the
  "Any type" chip that clears the selection. (Superseded 2026-12-13: both compact pickers are thin callers of
  `FoldedTypePicker`, which draws bubbles; `EventTypeChipSubset.visible` takes `among:` and has no
  single-select overload; see "2026-12-13" at the end of this section.)
- Layout pieces: `FlowLayout: Layout` (`spacing`, `rowSpacing`, both `DesignTokens.Spacing.sm`; `centersRows =
  false`, each row centred on the line instead of starting at its leading edge — the Your team card's actions,
  2026-11-30) [`lily/Core/UI/Components/FlowLayout.swift:FlowLayout`]; `PressFeedbackButtonStyle(motion:
  MotionPreference)`, a `ButtonStyle` for a surface that draws itself (the interests picker's bubble and, since
  2026-12-04, the map panel's link to the event's page; it began as `MapCardButtonStyle` on the map's selected
  card, which was deleted that day; 2026-12-02)
  [`lily/Core/UI/Components/PressFeedbackButtonStyle.swift:PressFeedbackButtonStyle`]; `HoneycombLayout: Layout`
  (`targetDiameter`, `gap = DesignTokens.Spacing.sm`, `minimumColumns = 2`; equal circles packed like a honeycomb
  across the width, the interests picker's bubbles, 2026-12-02)
  [`lily/Core/UI/Components/HoneycombLayout.swift:HoneycombLayout`]; `GlassCard<Content>(content:)`
  [`lily/Core/UI/Components/GlassCard.swift:GlassCard`] (`DesignTokens.Spacing.lg` padding, named
  `DesignTokens.Layout.cardInset` since 2026-12-13, `lilyGlass(in:)` a rect of
  `DesignTokens.Radius.card`, `.contentShape(.rect)`); `glassTile(fixedWidth: CGFloat, height: CGFloat, fillsWidth: Bool)`
  [`lily/Core/UI/Components/TileCarousel.swift:View.glassTile(fixedWidth:height:fillsWidth:)`];
  `IconColumnLabelStyle` / `.iconColumn` and `TitleThenIconLabelStyle` / `.titleThenIcon`
  [`lily/Core/UI/Components/LabelStyles.swift:IconColumnLabelStyle`, `TitleThenIconLabelStyle`], and since
  2026-12-22 `StackedLabelStyle` / `.stacked`, the glyph over its title, centred: a tile's one action
  [`lily/Core/UI/Components/LabelStyles.swift:StackedLabelStyle`].
- Titles and text: `ScreenTitle(text:, subtitle: String? = nil)` and `ScreenSubtitle(text:)`
  [`lily/Core/UI/Components/ScreenTitle.swift:ScreenTitle`, `ScreenSubtitle`]; `SectionTitle<Trailing>(text:, trailing:)`
  with `init(text:)` for `EmptyView` [`lily/Core/UI/Components/SectionTitle.swift:SectionTitle`];
  `RowsSection<Item: Identifiable, Row: View>(title:, emptyNote:, items:, row:)`, a `SectionTitle` over a
  `LazyVStack` of rows each followed by `AvatarRowDivider()`, or over the empty `SectionNote`, and
  `SectionNote(text:)`, the quiet secondary line at the section margin (both 2026-11-25, extracted from
  `UserProfileView` for Profile's Activity screen)
  [`lily/Core/UI/Components/RowsSection.swift:RowsSection`, `SectionNote`]
  (`OwnerTitleBlock` was deleted 2026-11-27 with the detail redesign: the centered `DetailHeader` and the People
  card replaced the owner title and its tombstone mark);
  `ChevronLink<Value: Hashable, Label>(value:, label:)` [`lily/Core/UI/Components/ChevronLink.swift:ChevronLink`], a
  `.plain` `NavigationLink(value:)` whose label and `.caption2` `DesignTokens.Symbols.chevron` read `.secondary`;
  `ValidationHint(_ message: String)` [`lily/Core/UI/Components/ValidationHint.swift:ValidationHint`], a `Label` of the
  words in `Color.secondary` (the fixed label colour, not the hierarchical `.secondary`, which inside a form footer
  steps down to tertiary) and `DesignTokens.Symbols.error` in `Color.lilyAccent`, hidden from accessibility, in the
  caller's font;
  `CardHeader<Chips>(startsAt: Date, chips: (_ badgeCapped: Bool) -> Chips)` [`lily/Core/UI/Components/CardHeader.swift:CardHeader`]
  (`ViewThatFits`: one row with `chips(true)`, else a `FlowLayout` with `chips(false)` over
  `Text(startsAt, format: .relative(presentation: .named))`); `CaptionedControl<Content>(_ title:, content:)`
  [`lily/Core/UI/Components/CaptionedControl.swift:CaptionedControl`];
  `OptionalMarker()` [`lily/Core/UI/Components/OptionalMarker.swift:OptionalMarker`], the one-word
  `AppBranding.Forms.optional` tag in `LilyTheme.Fonts.caption` and `.secondary` (never accent) that marks an
  optional field in the creation wizard's pages and the edit forms (2026-11-11), always below the control it marks
  (2026-11-13, the seventh round: the inside-the-card and beside-the-field placements standardized away);
  `PlaceLine(name:, distance: String? = nil, font: Font = .subheadline)` [`lily/Core/UI/Components/PlaceLine.swift:PlaceLine`].
- Marks and rows: `AvatarCircle(initials:, systemImage: String? = nil, size: CGFloat = DesignTokens.Layout.avatarSize, tint: Tint = .accent)`,
  a glyph-only `init(systemImage:, size:, tint:)`, `enum Tint { case accent, secondary,
  sport }` [`lily/Core/UI/Components/AvatarCircle.swift:AvatarCircle`] (accent for a person, secondary for a group's
  mark, the inbox's cards and another sender in a room, sport for a game's or a tournament's type); since
  2026-12-22 `var photo: RemotePhoto?`, a person's photo drawn over the initials (the memberwise `init` ends
  `..., tint:, photo:`; `RemotePhoto` is in `lily/Core/Media/Models`); `GlassGlyph` was
  removed 2026-11-06 (the map card drew `AvatarCircle` with `.sport` in its place, as `MapPanelHeader` does now);
  `SportFill<S: InsettableShape>(shape: S)`, `View.sportFill<S: InsettableShape>(in: S)` and
  `LilyTheme.sportGradient`
  [`lily/Core/UI/Components/SportFill.swift:SportFill`, `View.sportFill(in:)`, `LilyTheme.sportGradient`]: the view
  (2026-12-02, for a surface that fades the fill in: the interests picker's bubble) and the modifier that draws it
  as a `background`; the shape filled with the gradient (`.lilyAccentDeep` bottom-leading to `.lilyAccent` top-trailing), a white
  `strokeBorder` at `DesignTokens.Opacity.sportMarkRim` and `Layout.sportMarkRimWidth`, and a `.lilyAccent` shadow at
  `Opacity.sportMarkGlow`, radius `Layout.sportMarkGlowRadius`; a plain fill, not glass;
  `UnreadDot()` [`lily/Core/UI/Components/UnreadDot.swift:UnreadDot`];
  `nonisolated extension String { var initials: String }` [`lily/Core/UI/Components/String+Initials.swift:String.initials`];
  `ConversationRow<Title, Trailing>(caption:, avatar: AvatarCircle, title:, trailing:)` with
  `init(caption:, hasUnread: Bool, avatar:, title:)` where `Trailing == UnreadDot?`, and `AvatarRowDivider()`
  [`lily/Core/UI/Components/ConversationRow.swift:ConversationRow`, `AvatarRowDivider`]; `CaptionedTitle<Title>(lines: [String], title:)`
  (the title in `LilyTheme.Fonts.itemTitle` over one caption line per entry, the text column `ConversationRow` and `TileContent` share)
  [`lily/Core/UI/Components/CaptionedTitle.swift:CaptionedTitle`];
  `GlassNavigationRow<Value: Hashable, Label: View>` [`lily/Core/UI/Components/GlassNavigationRow.swift:GlassNavigationRow`],
  the glass chevron row: the caller's label in a whole-card `GlassCard` with a trailing `.subheadline` `.secondary`
  `DesignTokens.Symbols.chevron`, rendered as a `Button` (`init(identifier:, action:, label:)`, `Value == Never`) or a
  `NavigationLink(value:)` (`init(value:, identifier:, label:)`), both `.buttonStyle(.plain)`, `.lilyHoverable()` and
  carrying `identifier`; `GlassNavigationRowLabel(title:, subtitle: String? = nil, systemImage:)`
  [`lily/Core/UI/Components/GlassNavigationRow.swift:GlassNavigationRowLabel`], the icon-title-subtitle content
  (subtitle `.subheadline` `.secondary`, cut to `DesignTokens.Layout.settingsSubtitleLines` (2)), which the
  `GlassNavigationRow(title:, subtitle: String? = nil, systemImage:, identifier:, action:)` and
  `GlassNavigationRow(title:, subtitle: String? = nil, systemImage:, value:, identifier:)` conveniences fix `Label` to;
  `SettingsLinkRow(title:, subtitle:, systemImage:, identifier:, action:)`, since 2026-11-10 a thin wrapper over the
  action-based `GlassNavigationRow` convenience, rendering as before (Profile's display name, "About you",
  Settings-link and contact rows and Settings' legal rows) [`lily/Core/UI/Components/SettingsLinkRow.swift:SettingsLinkRow`];
  `EntriesBar(fillRatio: Double, text: String, isFull: = false, isNearlyFull: = false, showsTrack: = true)` with
  `init(event: SportEvent)` (the track only while `event.playerLimit.hasCapacity`) and `init(tournament: Tournament)`
  [`lily/Core/UI/Components/EntriesBar.swift:EntriesBar`], whose track is a `CapacityMeter`;
  `CapacityMeter(fillRatio: Double, isFull: = false, isNearlyFull: = false)` with `init(event: SportEvent)`
  [`lily/Core/UI/Components/CapacityMeter.swift:CapacityMeter`], the how-full capsule alone (full width in
  `EntriesBar`, `DesignTokens.Layout.mapPanelMeterWidth` wide on the map's panel page since 2026-12-04; on the
  map's `EventPreviewCard`, deleted that day, before); its height is
  `DesignTokens.Layout.capacityBarHeight`.
  `CapacityPanel(fillRatio: Double, text: String, isFull: = false, isNearlyFull: = false)` with `init(event:
  SportEvent)` [`lily/Core/UI/Components/CapacityPanel.swift:CapacityPanel`] (2026-11-28), the event detail's tall
  how-full capsule (`Layout.capacityPanelHeight` minimum, growing with the caption inside): the count rides the
  track, the accent fill slides to `fillRatio` on appear and on every change (`.spring(Duration.normal)`, only while
  `motion.allowsMovement`; at least the capsule's round end once anyone is in), the `CapacityMeter` colours by
  `isFull`/`isNearlyFull`; callers gate on `playerLimit.hasCapacity` — a game without a limit shows a plain caption.
- The map's panel (2026-12-04): `PullUpPanel<Summary: View, Details: View, Actions: View>(isExpanded:
  Binding<Bool>, hasDetails: Bool, onDismiss: () -> Void, axisLock: DragAxisLock? = nil, summary:, details:,
  actions:)`, the last three `@ViewBuilder` closures
  [`lily/Core/UI/Components/PullUpPanel.swift:PullUpPanel`]: a glass panel standing on a map's bottom edge with two
  heights, the grabber, the summary and the actions at rest and the details between them once pulled up;
  `hasDetails` (added later on 2026-12-04) says whether `details` draws anything, and a panel without any has the
  one height; `axisLock` (2026-12-10, [Layout](../Layout/EGM.md)'s `DragAxisLock`) is set where panels stand side
  by side and a sideways drag pages them, and the panel then reads only a drag that set off up or down; without
  one every drag is the panel's; with it
  `func pullUpPanelTap(isExpanded: Binding<Bool>, isEnabled: Bool = true) -> some View`
  [`lily/Core/UI/Components/PullUpPanel.swift:View.pullUpPanelTap(isExpanded:isEnabled:)`], which makes a tap on
  that part of the panel's words pull the panel up or fold it, while `isEnabled`. Its parts
  [`lily/Core/UI/Components/MapPanelParts.swift:MapPanelHeader`, `MapPanelFactRow`, `MapPanelFact`, `MapPanelChip`,
  `MapPanelPager`]: `MapPanelHeader(symbolName:, title:, subtitle:, onClose:)` (the sport mark, an `AvatarCircle`
  `.sport` at `Layout.mapPanelMarkSize`; the title in `Fonts.itemTitle` and ink up to `Layout.mapPanelTitleLines`
  (2) over one `.secondary` caption line, the two combined for accessibility; the close button, a
  `Layout.mapPanelCloseSize` (30) circle washed at `Opacity.mapPanelWash` inside a `Layout.controlHeight` target,
  labelled `AppBranding.Forms.close`, identifier `mapPanelClose`); `MapPanelFactRow<Content: View>(symbolName:,
  content:)` (a glyph in the accent, hidden from accessibility, in a column at least `Layout.labelIconColumn`
  wide, heading whatever stands beside it, all in `Fonts.caption`); `MapPanelFact(symbolName:, text:, detail:
  String? = nil)` (the fact in ink and a `.secondary` detail at the trailing edge, one accessibility element);
  `MapPanelChip(text:)` (caption ink on a capsule washed at `Opacity.mapPanelWash`, one line, `fixedSize()`);
  `MapPanelPager(place:, position:, count:, onStep: (Int) -> Void)` (`position` counted from one: the accent
  `Symbols.pickedLocation` glyph, the place in ink semibold, and `AppBranding.Events.position(_:of:)` in
  `.secondary` with monospaced digits between two `lilyTextButton` steps, `Symbols.previous` and, for the step on,
  the app's one `Symbols.chevron`, labelled `Events.previousHere` and `Events.nextHere`, which report `-1` and
  `1`). What the game's and the tournament's pages of the panel draw alike (2026-12-04, taken out of
  `EventMapPanelPage` when tournaments joined the map), in the same file:
  `MapPanelFillRow<Chips: View>(meter: CapacityMeter?, text:, hasChips: Bool, chipsSymbolName:, chips:)`, how
  full: the meter (`nil` where there is no limit to fill), the words, and chips beside them or under them
  [`lily/Core/UI/Components/MapPanelParts.swift:MapPanelFillRow`]; and `MapPanelPageLink<Value:
  Hashable>(value:, title:)`, the way from a panel to the page of what it shows, at rest and pulled up alike
  (until later on 2026-12-04 it took `person:` and `caption:` too and was a row of the pulled-up details, led by
  the host's avatar)
  [`lily/Core/UI/Components/MapPanelParts.swift:MapPanelPageLink`]. And in `MapPanelActions.swift`:
  `MapPanelStartFact(startsAt: Date)`, the start as a fact with how soon beside it; `MapPanelDescription(text:
  String?)`, what opens a pulled-up panel's details; `MapPanelNotice(text:)`, a line in place of the main
  control where there is nothing to press ("You host this event", "You're in");
  `MapPanelFoot<Page: Hashable, Action: Hashable, Primary: View>(page:, pageTitle: String, action:, location:
  EventLocation, onInvite: (() -> Void)?, primary:)` (2026-12-04, later), the foot of a panel, which a page hands
  to `PullUpPanel` as its actions: the way to `page` over the row of the main control and the side actions,
  `action` being what the main control draws, the identity it is replaced by;
  `nonisolated struct MapPanelMorphKey<Subject: Equatable, Action: Equatable>: Equatable` with `subject`, `action`
  and `canInvite` (2026-12-04, later), what a join or a leave moves in a panel, the value both pages key
  `detailMorph(on:)` on (its `action` the same drawn action the foot takes); and
  `MapPanelSideActions(location: EventLocation, onInvite: (() -> Void)?)`, the way to the place in Maps and the
  invite, `onInvite` being `nil` for a caller who may not invite
  [`lily/Core/UI/Components/MapPanelActions.swift:MapPanelStartFact`, `MapPanelDescription`, `MapPanelNotice`,
  `MapPanelFoot`, `MapPanelMorphKey`, `MapPanelSideActions`].
- Detail screens (2026-11-27, the event/group/tournament detail redesign): `DetailHeader(symbolName:, tint:
  AvatarCircle.Tint = .sport, title:, caption: String? = nil, status: String? = nil)`
  [`lily/Core/UI/Components/DetailHeader.swift:DetailHeader`], the centered top of a detail screen — the subject's
  mark as an `AvatarCircle(systemImage:, size: Layout.avatarSize, tint:)` over the title in
  `LilyTheme.Fonts.screenTitle` with `Typography.titleTracking` and an optional `.subheadline` `.secondary` caption,
  centered in a `.frame(maxWidth: .infinity)`; the optional `status` (2026-12-01) is what the caller is here, or why
  there is nothing to join ("You host this event", "You're in", "Registration closed", "Invite only"), a quiet
  chip under the title and caption (the bar's `notice` until then; with the line in the header the pinned bar
  holds buttons alone); since 2026-12-06 the header's two lower parts are views of their own in the same file,
  which the header composes unchanged and a header with a mark of its own (a coach's initials, `CoachHero` in
  `lily/Features/Coaches/Views`) draws too: `DetailTitle(title:, caption: String? = nil)`
  [`lily/Core/UI/Components/DetailHeader.swift:DetailTitle`], the centred title with the caption line under it,
  and `DetailStatusChip(text:)` [`lily/Core/UI/Components/DetailHeader.swift:DetailStatusChip`], the quiet chip;
  `DetailSection<Content>(title:, content:)`
  [`lily/Core/UI/Components/DetailSection.swift:DetailSection`], the quiet caption-font `.secondary` title over the
  card or text it names; `AvatarStack(names: [String], size: CGFloat = Layout.avatarSmall)`
  [`lily/Core/UI/Components/AvatarStack.swift:AvatarStack`], the first few people of a list as overlapping initials
  circles (since 2026-12-22 `AvatarStack(names:, photos: [RemotePhoto?] = [], size:)`, the photos of the same
  people by place); `PeopleSummaryRow<Destination: Hashable>(title:, caption: String? = nil, names: [String] = [],
  titleMark: String? = nil, destination: Destination? = nil, identifier:)` (since 2026-12-22 with
  `photos: [RemotePhoto?] = []` after `names`, handed to its `AvatarStack`)
  [`lily/Core/UI/Components/PeopleSummaryRow.swift:PeopleSummaryRow`],
  the one line of a detail's People card (2026-11-28; two per card before) — the title in `Fonts.itemTitle`
  ("Hosted by Marta"), led by the optional `titleMark` SF Symbol in `.subheadline` `.secondary` (the deleted
  account's tombstone), over the optional `caption` count line in `Fonts.caption` `.secondary` ("5 going"), with
  the `AvatarStack` trailing and the chevron when the row opens the full list (the trailing `detail`/`detailMark`
  text pair left with the one-row card) — generic over the destination so Core/UI
  stays free of the feature models; `DetailActionBar<Icons, Primary>(icons:, primary:)`
  [`lily/Core/UI/Components/DetailActionBar.swift:DetailActionBar`], the pinned bottom bar a detail mounts with
  `pinnedBottomBar(_:)` ([Layout](../Layout/EGM.md); since 2026-12-05, so the bar stands in its place from the
  first frame of the detail's push; a plain `safeAreaInset(edge: .bottom)` before, under which it dropped once
  the fading tab bar gave up its room; the bar itself is unchanged and knows nothing of how it is mounted) — the
  quiet icon actions leading, the primary control trailing in a
  `.frame(maxWidth: .infinity)` slot, `Layout.detailMargin`/`Spacing.md` padding under `readableColumn()`,
  transparent over the content; it holds buttons alone since 2026-12-01 (removed that day: the `notice: String? =
  nil` parameter of 2026-11-30, a state line centred above the buttons row, and `DetailBarNotice(text:)`, the
  caption-on-glass view that drew it and that stood in the primary slot, where a button would be, before
  2026-11-30; the line — "You're in", "Invite only", "You host this event" — reads in `DetailHeader`'s `status`,
  and the callers mount no bar where there is nothing to do: the event and tournament details on
  `DetailBarPrimary.none`, the group detail for `.inviteOnly`) — and
  `DetailBarPrimaryLabel(title:, systemImage:)` (same file, 2026-11-29), the primary's label where icon circles may crowd it (a group's bar holds three): the title with
  its glyph, else the title alone, else the glyph alone
  [`lily/Core/UI/Components/DetailActionBar.swift:DetailBarPrimaryLabel`]. `DetailBarPrimary(offersAction:canOpenChat:canInvite:)`
  [`lily/Core/UI/Components/DetailBarPrimary.swift:DetailBarPrimary`] (2026-11-30) names what takes the primary
  slot: `.action` when the caller has a join/leave control, else `.chat`, else `.invite`, else `.none`; the event
  and tournament details draw the slot from it, leave out the circle of the action that took it and, since
  2026-12-01, mount the bar only while it is not `.none`
  (`lilyTests/UI/DetailBarPrimaryTests.swift`). Same file (2026-11-29), the write-morph pair:
  `View.detailMorph(on value: some Equatable)`, the private `DetailMorph` modifier (renamed from `detailBarMorph` /
  `DetailBarMorph` the same day, when the three details' scroll content joined the bars in wearing it) — one
  implicit animation keyed on what the subtree draws, so a landed write cross-fades changed views in place and the
  layout slides — and `View.detailBarIconTransition()`, worn by a bar's icon circles so they arrive and leave
  scaling through transparency. Since 2026-12-04 the two pages of the map's panel wear `detailMorph(on:)` too, and
  the panel's Invite circle (`MapPanelSideActions`) the transition
  [`lily/Core/UI/Components/DetailActionBar.swift:View.detailMorph(on:)`, `View.detailBarIconTransition`].
- Carousel: `TileCarousel<Item: Identifiable, SeeAll: Hashable, Tile>(items:, title:, seeAll:, seeAllIdentifier:, identifier:, rows: Int = 1, tileHeight: CGFloat, tile: (Item, _ fillsWidth: Bool) -> Tile)`,
  `TileLink<Value: Hashable, Tile>(value:, identifier:, tile:)`, `TileContent(avatar: AvatarCircle, title:, lines: [String])` (an `HStack` of the avatar, a `CaptionedTitle` and a spacer)
  [`lily/Core/UI/Components/TileCarousel.swift:TileCarousel`, `TileLink`, `TileContent`].
- Lists and states: `EmptyStateView(symbolName:, title:, message:, actionTitle: String? = nil, action: (() -> Void)? = nil)`
  and `static loadFailed(title:, message:, actionTitle: String? = nil, action: (() -> Void)? = nil) -> EmptyStateView`
  (the one place that fixes `DesignTokens.Symbols.error` for a failed load; ten sites use it)
  [`lily/Core/UI/Components/EmptyStateView.swift:EmptyStateView`]; `ListSegment<Content>(state: ListState, empty: EmptyStateView, failed: EmptyStateView, content:)`
  [`lily/Core/UI/Components/ListSegment.swift:ListSegment`]; `FadingPresence<Content>(isShown: Bool, animation: Animation, content:)`,
  `content` while `isShown`, fading in and out on the caller's `animation` inside a `ZStack` that keeps its place (the
  chat's empty state passes `.firstPageFade`, `LoaderScreen`'s waiting screen `.arrival` and the Explore map's
  filter line `.easeInOut(duration: DesignTokens.Duration.fast)`; the chat's first-page spinner, its other caller
  until 2026-12-10, is gone) [`lily/Core/UI/Components/FadingPresence.swift:FadingPresence`];
  `LoadingSpace()` [`lily/Core/UI/Components/LoadingSpace.swift:LoadingSpace`] (2026-12-10), what stands where
  content has not arrived yet: nothing to see, a small footprint of its own, "Loading" to VoiceOver;
  `LoadPhaseRoom(phase: LoadPhase, gone: EmptyStateView, failed: EmptyStateView)`
  [`lily/Core/UI/Components/LoadPhaseRoom.swift:LoadPhaseRoom`] (2026-12-10), what stands where a thing reached
  by a reference is not drawn, the one switch from a `LoadPhase` ([Changes](../../Changes/EGM.md)) to that
  room: callers are `LoaderScreen` here and the tournament screens' `TournamentEmptyState`
  ([Tournaments Views](../../../Features/Tournaments/Views/EGM.md));
  `LoaderScreen<Detail>(title: String, phase: LoadPhase, gone: EmptyStateView, failed: EmptyStateView, detail:)`
  (2026-12-10), the screen reached by a reference alone, an id and a name, which `GroupLoaderView` and
  `EventLoaderView` both were [`lily/Core/UI/Components/LoaderScreen.swift:LoaderScreen`].
- Fields: `lilyField()` (capsule glass) and `lilyMultilineField()` (rounded rect), both `lilyGlass(in:)` and `frame(minHeight: DesignTokens.Layout.fieldHeight)`
  [`lily/Core/UI/Components/FieldModifiers.swift:View.lilyField`, `View.lilyMultilineField`].
  `PasswordField<Focus: Hashable>(placeholder:, text: Binding<String>, isRevealed: Binding<Bool>, contentType:
  UITextContentType, focus: FocusState<Focus?>.Binding, focusValue: Focus, identifiers: PasswordFieldIdentifiers,
  interceptsTaps: Bool, takeFocus: () -> Void, onSubmit: () -> Void)`
  [`lily/Core/UI/Components/PasswordField.swift:PasswordField`] (2026-12-03, the owner's "no option to show the
  password"; generic over the caller's focus value since 2026-12-04): one SwiftUI `SecureField` (at least
  `DesignTokens.Layout.fieldHeight` tall, a Go return key, `onSubmit`, `.focused(focus, equals: focusValue)`) under
  `lilyField()`, with an eye button at the trailing edge (`DesignTokens.Symbols.passwordShow` / `passwordHide`,
  `lilyTextButton(font: .body, color: .secondary)`, labelled `AppBranding.showPasswordAction` / `hidePasswordAction`)
  that toggles `isRevealed`. While the password shows, the private `shownText` draws it over the field
  (`Text(verbatim:)`, one line, truncated at its head, not hit-testable). `nonisolated struct
  PasswordFieldIdentifiers: Sendable` (`field`, `shownText`, `reveal`)
  [`lily/Core/UI/Components/PasswordField.swift:PasswordFieldIdentifiers`] names the secure field, the shown text and
  the eye (the nested `PasswordField.Identifiers` until 2026-12-04, moved out when the field became generic).
  `interceptsTaps` hands every tap on the text to `takeFocus`, for a caller that has something to do before the field
  focuses (the sign-in form grows its sheet).
  `CodeBoxesField<Focus: Hashable>(code: Binding<String>, length: Int, label: String, identifier: String, focus:
  FocusState<Focus?>.Binding, focusValue: Focus)` [`lily/Core/UI/Components/CodeBoxesField.swift:CodeBoxesField`]
  (2026-12-03, the owner's "six boxes instead of a plain field"; generic over the caller's focus value since
  2026-12-04, with no `@FocusState` of its own): a one-time code as `length` boxes (`lilyGlass(in:)` rects of
  `DesignTokens.Radius.md`, at least `DesignTokens.Layout.codeBoxHeight` tall, digits in `LilyTheme.Fonts.codeDigit`)
  over one transparent `TextField(text:selection:)` (`.numberPad`, `.oneTimeCode`, `.accessibilityLabel(label)`,
  `identifier`, `.focused(focus, equals: focusValue)`); and `nonisolated enum CodeDigits` with `static func
  sanitized(_ text: String, length: Int) -> String`
  [`lily/Core/UI/Components/CodeBoxesField.swift:CodeDigits.sanitized(_:length:)`], the digits 0 to 9 of `text` as
  ASCII, whatever script they were typed in, no more than `length` (`CodeBoxesField.sanitized` until 2026-12-04: apart
  from the generic field, so it is asked without naming a focus type).
  `GrowingTextView: UIViewRepresentable` (`text: Binding<String>`, `isFocused: Binding<Bool>`, `placeholder: String`,
  `maxLines: Int`, `accessibilityIdentifier: String`, `onReturn: (EventModifiers) -> KeyPress.Result`) with
  `nonisolated enum Metrics { static func height(fitting contentHeight: CGFloat, lineHeight: CGFloat, maxLines: Int) -> CGFloat }`
  and a `Coordinator: NSObject, UITextViewDelegate`; `final class PlaceholderTextView: UITextView` (`placeholder`,
  `onReturn`, `static let returnKeyFlags`, `refreshPlaceholder()`, `takeFocus()`);
  `nonisolated extension EventModifiers { init(_ flags: UIKeyModifierFlags) }`
  [`lily/Core/UI/Components/GrowingTextView.swift:GrowingTextView`, `GrowingTextView.Metrics`, `PlaceholderTextView`, `EventModifiers.init(_:)`].
- Dropdowns: `FilterDropdownButton<Panel>(title:, isActive:, identifier:, onPresentedChange: ((Bool) -> Void)? = nil, panel: (_ dismiss: @escaping () -> Void) -> Panel)`
  (a popover) and `DropdownPanel<Accessory, Content>(title:, scrolls: Bool = false, accessory:, onDone:, content:)`
  with an accessory-less `init` (until 2026-12-13; since then `DropdownPanel<Content>(title:, onDone:, content:)`,
  whose criteria always scroll under a title row that stays) [`lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`, `DropdownPanel`];
  `TypeFilterButton(typeFilter: Binding<EventType?>, identifier:)` and `TypeFilterPanel(typeFilter:, onDone:)`
  [`lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterButton`, `TypeFilterPanel`].
- A filter that narrows says so (2026-12-10, the owner's "show it somehow that the filter is on"; the rule is
  in `AGENTS.md`): `FilterButtonLabel(title: String, activeCount: Int, showsCount: Bool = true)`
  [`lily/Core/UI/Components/FilterButtonLabel.swift:FilterButtonLabel`], what a filter's toolbar button shows:
  the outline glyph while nothing is narrowed, the filled glyph in the accent with the number of criteria that
  are on beside it while something is. Callers: `EventFilterButton` (Explore) and `CoachFilterButton` (Find)
  with their filter's `activeCount`, and `FilterDropdownButton` here with `showsCount: false`. And
  `FilterLineBar(text: String, onReset: () -> Void, floats: Bool = false)`
  [`lily/Core/UI/Components/FilterLineBar.swift:FilterLineBar`] (deleted 2026-12-13; `ActiveFilterSection` took
  its place, see "2026-12-13" at the end of this section), the line that says a filter is on: the
  filter's glyph in the accent, the criteria in words on one line, and Reset, the way back to the defaults, a
  glass capsule button of its own since 2026-12-11. Plain at a page's margin (Explore's list, above its header;
  Find's list); with `floats` the words stand on a glass capsule beside the button and take only the width they
  need, over a map (`EventsMapView`). The words are the caller's:
  `EventFilterLine` ([Events Models](../../../Features/Events/Models/EGM.md)) and the coaches' `CoachFilterLine`.
- Errors and sheets: `ErrorPopupView(presented: PresentedError, onDismiss:)` and `func errorPopup(_ errorCenter: ErrorCenter) -> some View`
  [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView`, `View.errorPopup`];
  `DraftScreen<Model: DraftSubmitting, Form>(viewModel:, title:, submitTitle:, cancelIdentifier: String? = nil, submitIdentifier:, prepares: Bool = true, form: (Model) -> Form)`
  [`lily/Core/UI/Components/DraftScreen.swift:DraftScreen`] (2026-12-03, one layer of sheets): the page every
  create or edit flow shares — `ContentScreen { form(viewModel) }` under an inline title, the model kept in
  `@State`, a `.confirmationAction` `DraftSubmitButton` and, only with a `cancelIdentifier`, a `.cancellationAction`
  Cancel (`AppBranding.Forms.cancel`). At the root of a sheet it carries Cancel; pushed on a stack (the profile's
  editors) it has none and the bar's back button is the way out. `prepares` says whether the page prepares the
  draft itself: a pushed page does, `DraftSheet` passes `false` and does it for its whole stack.
  `DraftSheet<Model: DraftSubmitting, Form>(viewModel:, title:, submitTitle:, cancelIdentifier:, submitIdentifier:, errorCenter: ErrorCenter, form: (Model) -> Form)`
  [`lily/Core/UI/Components/DraftSheet.swift:DraftSheet`]: `NavigationStack { DraftScreen(..., prepares: false) }`
  with the Cancel identifier passed on, under `lilyFormSheet()` (sizing, grabber), `.errorPopup(errorCenter)` and
  its own `.task { await viewModel.prepare() }`; it keeps the model in `@State` as the page does (one object,
  held twice). The same initializer and behaviour as before 2026-12-03, when it held the toolbar and
  `lilyFormSheet(errorCenter:lockedWhile:)` itself.
- A rating's stars (2026-12-06, slice Y2 of the coaches plan), one file: `nonisolated enum RatingStarFill:
  Equatable, Sendable` with cases `full`, `half`, `empty`, `static let scale = 5`, `static func fills(for rating:
  Double) -> [RatingStarFill]` and `symbolName` [`lily/Core/UI/Components/RatingStars.swift:RatingStarFill`];
  `RatingStars(rating: Double, font: Font = .caption)` [`lily/Core/UI/Components/RatingStars.swift:RatingStars`],
  five star glyphs in a row, with `nonisolated static func text(_ rating: Double) -> String`, the rating to one
  decimal in `AppLocale.locale`, and since 2026-12-10 `nonisolated static func text(_ rating: Double, locale:
  Locale) -> String`, the same in a locale the caller names (the first calls it with `AppLocale.locale`; it
  hands the number to `RatingNumber.text(_:locale:)` in [Localization](../../Localization/EGM.md), which is
  what a model asks: the coaches' filter line, `CoachFilterLine`, calls `RatingNumber` itself and no view)
  [`lily/Core/UI/Components/RatingStars.swift:RatingStars.text(_:locale:)`]; and `RatingLine(average: Double, count: Int)`
  [`lily/Core/UI/Components/RatingStars.swift:RatingLine`], the stars, the average in `Color.lilyInk` and the
  count in parentheses in `.secondary`, in the caption font: a `ViewThatFits(in: .horizontal)` with the numbers
  beside the stars on one line, or under the stars where the line is too narrow for all three (the largest type
  sizes); the numbers are `fixedSize()`, so they never wrap. Since 2026-12-08 the line is read aloud as one
  element, labelled by `nonisolated static func spokenText(average: Double, count: Int) -> String`
  [`lily/Core/UI/Components/RatingStars.swift:RatingLine.spokenText(average:count:)`]. The callers are the
  coaches screens
  (`lily/Features/Coaches/Views`: a card's `CoachRatingLine`, the page's stats row, `CoachRatingSummary`,
  `CoachReviewCard`, the Coaching pane's own rating in `CoachingDashboardView`, and the filter sheet's rating row
  through `RatingStars.text`).
- A link to hand out (2026-12-11, Phase 2), two files. `LinkShareCard(link: URL, note: String? = nil, labels:
  LinkShareLabels, identifiers: LinkShareIdentifiers, isCopied: Bool, onCopy: () async -> Void)`
  [`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard`]: the link in full on a card, a line about it
  where the sheet has one, and under them Share as the call to action with Copy as its quiet sibling; with it
  `nonisolated struct LinkShareLabels: Sendable` (`share`, `copy`, `copied`: what Share reads, and Copy before
  and for a moment after a copy) and `nonisolated struct LinkShareIdentifiers: Sendable` (`link`, `share`, `copy`:
  the identifiers of the link's text and of the two buttons)
  [`lily/Core/UI/Components/LinkShareCard.swift:LinkShareLabels`, `LinkShareIdentifiers`]. Its callers are the
  two sheets that hand a link out: the group chat invite link sheet, with its note
  (`lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:GroupChatInviteLinkSheet`, which drew the same
  itself until then), and the coach share sheet, without one
  (`lily/Features/Coaches/Views/CoachShareSheet.swift:CoachShareSheet`). `enum QRCodeImage` with `static func
  make(encoding text: String) -> CGImage?`, a QR code of a text made by CoreImage's generator
  [`lily/Core/UI/Components/QRCodeView.swift:QRCodeImage.make(encoding:)`], called by the coach share sheet's
  model for its link (`lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel`, unless
  it is given another way to draw); and `QRCodeView(image: CGImage, label: String)`
  [`lily/Core/UI/Components/QRCodeView.swift:QRCodeView`], a code on a light tile of its own, `label` what the
  code is of for VoiceOver, mounted by `CoachShareSheet` alone (the invite link sheet shows no code).
- The buttons under a folded section (2026-12-12, Phase 3). `ShowMoreControls(hasMore: Bool, canShowLess: Bool,
  moreIdentifier: String, lessIdentifier: String, onMore: () -> Void, onLess: () -> Void)`
  [`lily/Core/UI/Components/ShowMoreControls.swift:ShowMoreControls`]: "Show more" and "Show less" at the rows'
  margin, each drawn only while its flag is set. It keeps no count of its own: the caller says what is offered
  and does the folding, for which `ListFold` ([Layout](../Layout/EGM.md)) is the value to keep. One caller, the
  Coaching pane's "Recent sessions"
  (`lily/Features/Coaches/Views/CoachingRecentSection.swift:CoachingRecentSection`). The Activity screen draws
  the same pair with a private view of its own, which has the same body and was left where it is
  (`lily/Features/Profile/Views/ActivityScreen.swift:FoldControls` (gone by 2026-12-13)). (No longer so as of 2026-12-13: the private
  view is gone, and `ShowMoreControls` is drawn by Activity's three sections
  (`lily/Features/Profile/Views/ActivityScreen.swift`, `ActivitySessionsSection.swift`) and by My sessions'
  two folded sections (`lily/Features/Coaches/Views/FoldedSessionsSection.swift`) as well.)
- **2026-12-13, cards.** (Since 2026-12-14 `CardButtonStyle.Look` is `{ primary, quiet, icon }` and the style
  draws its own face; see that date at the end of this section.) `OpenableCard<Card: View, Controls: View>(identifier: String, inset: CGFloat, onOpen:
  () -> Void, card: (_ room: CardControlsRoom<Controls>) -> Card, controls: () -> Controls)`
  [`lily/Core/UI/Components/OpenableCard.swift:OpenableCard`] and `CardControlsRoom<Controls: View>(controls:)`
  [`lily/Core/UI/Components/OpenableCard.swift:CardControlsRoom`]: a card that opens something wherever it is tapped and carries
  controls of its own. `enum CardButtonEmphasis { primary, quiet }`
  [`lily/Core/UI/Components/CardButtonStyle.swift:CardButtonEmphasis`]; `func lilyCardButton(_ emphasis: CardButtonEmphasis = .quiet)
  -> some View` and `func lilyCardIconButton() -> some View`
  [`lily/Core/UI/Components/CardButtonStyle.swift:View.lilyCardButton(_:)`, `View.lilyCardIconButton()`], both
  `CardButtonStyle(look:)`, a `PrimitiveButtonStyle` with `Look { prominent, glass, icon }`
  [`lily/Core/UI/Components/CardButtonStyle.swift:CardButtonStyle`]. `CardButtonsRow<Buttons: View>(buttons:)`
  [`lily/Core/UI/Components/CardButtonsRow.swift:CardButtonsRow`]. `func lilyOutlinedMark() -> some View`
  [`lily/Core/UI/Components/OutlinedMark.swift:View.lilyOutlinedMark()`]. `FoldHeading(title: String, count: Int, isOpen: Bool,
  identifier: String, onToggle: () -> Void)` [`lily/Core/UI/Components/FoldHeading.swift:FoldHeading`] (since
  2026-12-15, the improvements round, with `turn: Animation? = nil` before `onToggle`; see that date below). `func
  pressFeedback(isPressed: Bool, motion: MotionPreference) -> some View`, the look of `PressFeedbackButtonStyle`
  on whatever is held [`lily/Core/UI/Components/PressFeedbackButtonStyle.swift:View.pressFeedback(isPressed:motion:)`].
- **2026-12-13, the filter's section.** `ActiveFilterSection(text: String, onOpen: () -> Void, onReset: () ->
  Void, floats: Bool = false)` [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection`]. Callers: Explore's list
  and map (`lily/Features/Events/Views`) and Find (`lily/Features/Coaches/Views/CoachFindView.swift`).
- **2026-12-13, the type picker.** (Since 2026-12-14 `TypeSearch` has `matchesNothing`, `HoneycombLayout` has
  `maximumColumns`, and `TypeFilterButton` and `FilterDropdownButton` take `footInset`; see that date at the end
  of this section.) `TypeBubble(title: String, systemImage: String, isSelected: Bool, action: ()
  -> Void)` and `init(type: EventType, isSelected:, action:)` [`lily/Core/UI/Components/TypeBubble.swift:TypeBubble`].
  `TypeBubblePicker(anyTitle: String? = nil, anyIdentifier: String? = nil, types: [EventType] = EventType.known,
  isSelected: (EventType?) -> Bool, onSelect: (EventType?) -> Void, identifier: ((EventType) -> String)? = nil,
  size: TypePickerSize = .page, search: TypeSearch? = nil)` [`lily/Core/UI/Components/TypeBubblePicker.swift:TypeBubblePicker`];
  `nonisolated enum TypePickerSize { page, form }` with `var shortRow: HoneycombArrangement.ShortRow`
  (`.centred` for a page, `.leading` for a form) [`lily/Core/UI/Components/TypeBubblePicker.swift:TypePickerSize`,
  `TypePickerSize.shortRow`]; `TypeSearch(query: Binding<String>, identifier: String, fold: TypeFold? = nil)` and
  `TypeFold(title:, symbol:, identifier:, isEnabled: Bool = true, action:)`
  [`lily/Core/UI/Components/TypeBubblePicker.swift:TypeSearch`, `TypeFold`]. `nonisolated enum TypeSelection: Equatable, Sendable
  { one(EventType), oneOrAny(EventType?), many(Set<EventType>) }` with `var types: Set<EventType>` and `func
  isSelected(_ entry: EventType?) -> Bool` [`lily/Core/UI/Components/TypeSelection.swift:TypeSelection`]. `FoldedTypePicker(caption:
  String? = nil, anyTitle: String? = nil, offered: [EventType] = EventType.known, selection: TypeSelection,
  onSelect: (EventType?) -> Void, identifiers: FoldedTypePicker.Identifiers)` with `Identifiers(any: String? =
  nil, type: (EventType) -> String, search: String, fold: String)` [`lily/Core/UI/Components/FoldedTypePicker.swift:FoldedTypePicker`,
  `FoldedTypePicker.Identifiers`]. Changed with them: `EventTypeChips(anyTitle: String? = nil, anyIdentifier:
  String? = nil, types: [EventType], isSelected:, onSelect:, identifier: ((EventType) -> String)? = nil, chipSize:
  ChoiceChip.Size, spacing: CGFloat, fold: TypeFold? = nil)` [`lily/Core/UI/Components/EventTypeChips.swift:EventTypeChips`];
  `EventTypeChipSubset.visible(matching:expanded:selected: Set<EventType>, among offered: [EventType] =
  EventType.known)`, the one overload left [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeChipSubset.visible(matching:expanded:selected:among:)`];
  `EventTypeCompactPicker` and `EventTypeMultiCompactPicker` keep their signatures and are `FoldedTypePicker`
  with `.one(selected)` and `.many(selected)` [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeCompactPicker`,
  `EventTypeMultiCompactPicker`]; `DropdownPanel<Content: View>(title: String, onDone: () -> Void, content: () ->
  Content)` [`lily/Core/UI/Components/FilterDropdown.swift:DropdownPanel`]; `HoneycombLayout` gains `shortRow:
  HoneycombArrangement.ShortRow = .centred` [`lily/Core/UI/Components/HoneycombLayout.swift:HoneycombLayout`]; `func
  sportSelection<S: InsettableShape>(isSelected: Bool, in shape: S) -> some View`
  [`lily/Core/UI/Components/SportFill.swift:View.sportSelection(isSelected:in:)`]; `EventTypeChip` draws its mark through
  `AvatarCircle(systemImage:size:tint: .sport)` [`lily/Core/UI/Components/EventTypeChip.swift:EventTypeChip`]. Gone:
  `TypeSearchNoMatch` (the picker draws the line), `DropdownPanel`'s `accessory` and `scrolls`.
- **2026-12-13, sharing.** `extension EnvironmentValues { @Entry var sharePresenter: (any SharePresenting)? }`
  [`lily/Core/UI/Components/ShareButton.swift:EnvironmentValues.sharePresenter`]; `ShareButton<Label: View>(request: ShareRequest,
  label: () -> Label)` [`lily/Core/UI/Components/ShareButton.swift:ShareButton`]; `func shareAnchor(_ anchor: ShareAnchor) -> some
  View` and `func barShareAnchor(_ anchor: ShareAnchor) -> some View`
  [`lily/Core/UI/Components/ShareAnchorMark.swift:View.shareAnchor(_:)`, `View.barShareAnchor(_:)`]; `LinkShareCard(request:
  ShareRequest, note: String? = nil, labels:, identifiers:, isCopied:, onCopy:)`
  [`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard`].
- **2026-12-14, cards.** `CardButtonStyle.Look { primary, quiet, icon }` [`lily/Core/UI/Components/CardButtonStyle.swift:CardButtonStyle.Look`].
  `nonisolated struct LineCapsule: InsettableShape` [`lily/Core/UI/Components/LineCapsule.swift:LineCapsule`]: `init(lineRadius:
  CGFloat, inset: CGFloat = 0)`; `static func holdsOneLine(height: CGFloat, lineRadius: CGFloat) -> Bool`;
  `static func cornerRadius(height: CGFloat, lineRadius: CGFloat) -> CGFloat`; `path(in:)`; `inset(by:)`.
  `struct LineHighLabelStyle: LabelStyle` and `static var lineHigh` on `LabelStyle`
  [`lily/Core/UI/Components/CardButtonStyle.swift:LineHighLabelStyle`]: a label as high as its words, the glyph taking its width
  beside them and no height. `nonisolated extension DynamicTypeSize { var cardControlLine: CGFloat }`, the
  height of a line of a card control's words at that type size
  [`lily/Core/UI/Components/CardButtonStyle.swift:DynamicTypeSize.cardControlLine`]. `lilyCardButton(_:)`, `lilyCardIconButton()`,
  `CardButtonEmphasis`, `CardButtonsRow` and `OpenableCard` keep their signatures.
- **2026-12-14, glass on glass.** `extension EnvironmentValues { @Entry var standsOnGlass = false }`
  [`lily/Core/UI/Components/GlassModifiers.swift:EnvironmentValues.standsOnGlass`]: whether what is drawn stands on a glass
  surface already (a dropdown panel). `func lilyChipMetrics() -> some View` and `func lilyLargeChipMetrics() ->
  some View` [`lily/Core/UI/Components/ChipModifiers.swift:View.lilyChipMetrics()`, `View.lilyLargeChipMetrics()`]: a chip's font
  and padding without a surface, which `lilyChip(_:)` and `lilyLargeChip(_:)` now build on.
- **2026-12-14, the type picker and the dropdown.** `TypeSearch(query:identifier:fold: TypeFold? = nil,
  matchesNothing: Bool = false)` [`lily/Core/UI/Components/TypeBubblePicker.swift:TypeSearch`]. `TypePickerSize.maximumColumns(in
  layoutMode: LayoutMode) -> Int?` [`lily/Core/UI/Components/TypeBubblePicker.swift:TypePickerSize.maximumColumns(in:)`].
  `HoneycombLayout(targetDiameter:gap:minimumColumns:maximumColumns: Int? = nil, shortRow:)`
  [`lily/Core/UI/Components/HoneycombLayout.swift:HoneycombLayout`]. `EventTypeChipSubset.Visible` gains `var matchesNothing =
  false` [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeChipSubset.Visible`]. `FilterDropdownButton(title:isActive:
  identifier:footInset: CGFloat = 0, onPresentedChange:panel:)` [`lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`]
  and `TypeFilterButton(typeFilter: Binding<EventType?>, identifier: String, footInset: CGFloat)`
  [`lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterButton`]: `footInset` is the screen's bottom safe area, which the
  panel ends above; the callers are Discover's groups and tournaments. `ActiveFilterSection`, `TypeBubble`,
  `TypeBubblePicker`, `FoldedTypePicker`, `DropdownPanel` and `sportSelection(isSelected:in:)` keep their
  signatures (since 2026-12-15 `ActiveFilterSection` takes `arrivesLast:` and `EventTypeChipSubset.visible`
  takes `anyTitle:`; see that date below).
- **2026-12-15, the filter's section.** `ActiveFilterSection(text: String, onOpen: @escaping () -> Void,
  onReset: @escaping () -> Void, floats: Bool = false, arrivesLast: Bool = false)`
  [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection.init(text:onOpen:onReset:floats:arrivesLast:)`].
  `nonisolated struct ActiveFilterLeave: Equatable` [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterLeave`]:
  `private(set) var isLeaving: Bool`, `var lifts: Bool`, `mutating func ask() -> Bool`, `mutating func
  callOff()`. `extension EnvironmentValues { @Entry var filterFormIsUp = false }`
  [`lily/Core/UI/Components/ActiveFilterSection.swift:EnvironmentValues.filterFormIsUp`]: whether the form of the filter a section
  speaks for is up over the screen; the screen that presents the form writes it (Explore's list and map,
  [Events Views](../../../Features/Events/Views/EGM.md); Find a coach,
  [Coaches Views](../../../Features/Coaches/Views/EGM.md)).
- **2026-12-15, the types under a search.** `EventTypeChipSubset.visible(matching: String, expanded: Bool,
  selected: Set<EventType>, among offered: [EventType] = EventType.known, anyTitle: String? = nil) -> Visible`;
  `Visible.offersAny: Bool`; `static func selected(matching query: String, chosen: Set<EventType>, pinned:
  Set<EventType>?) -> Set<EventType>`; `static func whole(matching query: String, selected: Set<EventType>,
  among offered: [EventType] = EventType.known, anyTitle: String? = nil) -> Visible`
  [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeChipSubset.visible(matching:expanded:selected:among:anyTitle:)`,
  `EventTypeChipSubset.Visible.offersAny`, `EventTypeChipSubset.selected(matching:chosen:pinned:)`,
  `EventTypeChipSubset.whole(matching:selected:among:anyTitle:)`]. Readers: `FoldedTypePicker` (`visible` and
  `selected`) and the wizard's `WizardTypePicker` (`whole`;
  [Create Views](../../../Features/Create/Views/EGM.md)). `FoldHeading`, `DropdownPanel`, `LineCapsule`,
  `lilyCardButton(_:)` and `lilyCardIconButton()` keep their signatures.
- **2026-12-15 (improvements), `FoldHeading`.** `FoldHeading(title: String, count: Int, isOpen: Bool,
  identifier: String, turn: Animation? = nil, onToggle: () -> Void)` [`lily/Core/UI/Components/FoldHeading.swift:FoldHeading`, `FoldHeading.turn`]:
  `turn` is what the chevron turns on, the animation the caller changes the section on, or none to flip it.
  One caller, `FoldedSessionsSection` ([Coaches Views](../../../Features/Coaches/Views/EGM.md)), which passes
  `.cardsSettle` where motion is allowed and `nil` otherwise. The chevron is the private `FoldChevron`
  [`lily/Core/UI/Components/FoldHeading.swift:FoldChevron`]. `ShowMoreControls` keeps its signature and its rule.
- **2026-12-20, `StatementCard` and the row's alignment.** A new file, `StatementCard(symbol: String, title:
  String, message: String)` [`lily/Core/UI/Components/StatementCard.swift:StatementCard`]: one plain statement
  on a `GlassCard`, a `Label` in the `.iconColumn` style whose icon is the symbol in `Color.lilyAccent` and whose
  title is the `title` (`LilyTheme.Fonts.itemTitle`) over the `message` (`.subheadline`, `.secondary`), the card
  one accessibility element. Two callers: the become-a-coach flow's first page (`CoachIntroPage`, whose private
  card of the same make it replaces; [Coaches Views](../../../Features/Coaches/Views/EGM.md)) and the Premium
  offer's page of what Premium adds (`PaywallAdvantagesView`;
  [Premium Views](../../../Features/Premium/Views/EGM.md)). `CardButtonsRow<Buttons: View>(alignment:
  HorizontalAlignment = .leading, buttons:)` [`lily/Core/UI/Components/CardButtonsRow.swift:CardButtonsRow`]
  gained `alignment`; one caller passes it, `CoachDoorCard` with `.center`.

- `ProgressLine(progress: Double, label: String)` (2026-12-22)
  [`lily/Core/UI/Components/ProgressLine.swift:ProgressLine`]: how far something has come, as a capsule line that
  fills in the accent over a faint track; an upload's share on the profile's photo page and on a coach's photo
  tile.
- **2026-12-23, a text action in a line of words, the tap room shared, and the popup's words.**
  `func lilyLineTextButton(font: Font, color: Color = .lilyInk, roomOffset: CGFloat = 0) -> some View`
  [`lily/Core/UI/Components/ButtonModifiers.swift:View.lilyLineTextButton(font:color:roomOffset:)`] applies
  `LineTextButtonStyle(font:color:roomOffset:)`, a `PrimitiveButtonStyle`
  [`lily/Core/UI/Components/ButtonModifiers.swift:LineTextButtonStyle`]: `Button(configuration)` under
  `LilyTextButtonStyle(font:color:minHeight: 0)`, with `ControlTapRoom` as its background, offset down by
  `roomOffset`. `ControlTapRoom(isEnabled: Bool, trigger: () -> Void)`
  [`lily/Core/UI/Components/ControlTapRoom.swift:ControlTapRoom`], a new file: `Color.clear` at least
  `DesignTokens.Layout.controlHeight` wide and high, `contentShape(.rect)`, a tap that runs `trigger` while
  `isEnabled`, hidden from accessibility. `CardButtonStyle`'s body lays the same view behind a card's control
  where it had those lines inline [`lily/Core/UI/Components/CardButtonStyle.swift:CardButtonBody`]. One caller
  of the line button: the email form's "Forgot password?" ([SignIn Views](../../../Features/SignIn/Views/EGM.md)).
  `ErrorPopupView` is as at `0e042bd`: a `minimumScaleFactor` on its words was tried and taken back the same
  day (Invariants) [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView.body`].
- Since 2026-12-25: `ConversationRow` also takes `captions: [String]`, a caption line per fact, for a row whose
  facts do not fit one line beside its trailing control; `init(caption:...)` stays and passes one line
  [`lily/Core/UI/Components/ConversationRow.swift:ConversationRow`].

## Invariants

- Aurora: frozen when `!motion.allowsMovement || auroraFrozen` (`\.motion`, see [Layout](../Layout/EGM.md); never
  `accessibilityReduceMotion` directly); then the `TimelineView` is paused, the time is 0 (the t = 0
  frame) and the opacity 1, otherwise the opacity is `AuroraReveal.opacity(at: context.date)`; mesh and grain sit in
  one inner `ZStack` so they layer [`lily/Core/UI/Components/AuroraBackground.swift:AuroraBackground`].
  `ContentScreen` gives it `windowHeight.map { $0 - proxy.safeAreaInsets.top }`, unconstrained while `\.windowHeight`
  is `nil` [`lily/Core/UI/Components/ContentScreen.swift:ContentScreen`]. `FilmGrainOverlay.tiles` is a
  `private static let` built once; the body renders only `if !Self.tiles.isEmpty`
  [`lily/Core/UI/Components/FilmGrainOverlay.swift:FilmGrainOverlay`].
- Buttons: `lilyProminentButton` and `lilyGlassButton` apply `buttonBorderShape(.capsule)`, `buttonSizing(sizing)` and
  `LilyTheme.Fonts.button`, and write `\.controlSize` only when `controlSize != nil`, so `controlSize: nil` keeps a
  toolbar's inherited size; no `frame` is put on a label [`lily/Core/UI/Components/ButtonModifiers.swift:View.lilyButtonMetrics`].
  `lilyGlassButton` tints `labelColor ?? .accentColor` because `tint(nil)` would not restore the accent
  [`lily/Core/UI/Components/ButtonModifiers.swift:View.lilyGlassButton`]. The accent never colours text below the
  headline size: `LilyTextButtonStyle` draws the label in `color` (ink by default) while enabled and `.secondary` while
  not (`@Environment(\.isEnabled)`), at `DesignTokens.Opacity.pressedTextButton` while held, and applies
  `tappableLabel(minHeight:)` itself, so the hit area is the style's and no site adds one. Held (2026-12-04) is
  `isEnabled && (configuration.isPressed || isTouched)`: `isTouched` is written by a `TouchDownGesture`
  ([Effects](../Effects/EGM.md)) on the label, after `tappableLabel`, so over the whole hit area, and turns true as
  the finger lands, where `isPressed` inside a scroll view comes about 150 ms late and, for a quick tap, on and
  off in the same instant, so nothing was drawn (measured on the sign-in sheet's "Resend code";
  `docs/notes/design-and-ui.md`, 2026-12-04 round 4). The dim is applied with no animation and lifted over
  `.easeOut(Duration.fast)`, so a tap that is over in a few frames is still seen. The animation is scoped to the
  dimming alone (`.animation(isHeld ? nil : ...) { $0.opacity(...) }`), never to what the tap itself changes in
  the label: keyed on the whole label, the password eye's glyph swap rode the 0.2 s ease. `.onChange(of:
  configuration.isPressed)` clears `isTouched` when the button gives a press up: a context menu rising under the
  finger (a poll's footer action inside a chat row) would otherwise leave the lifted preview dimmed. Known and
  accepted: a scroll that starts on a text button dims
  it for the first `DesignTokens.Layout.tapSlop` (10 pt) of travel and fades back. Every `lilyTextButton` gets
  all of this; a disabled one never dims
  [`lily/Core/UI/Components/ButtonModifiers.swift:LilyTextButtonStyle.makeBody`, `LilyTextButtonLabel`];
  `lilyToolbarTextButton` is a tint
  and not a style because a `.borderless` or custom style collapses an iOS 26 toolbar item to an icon-sized circle and
  the bar dims a disabled tinted label itself [`lily/Core/UI/Components/ButtonModifiers.swift:View.lilyToolbarTextButton`].
  `ValidationHint` puts the accent on the glyph only, `ChevronLink` and `GlassNavigationRow` on nothing: the chevron is
  the cue, and the row is `.plain` in both its shapes because a default-styled `NavigationLink` tints its label with the
  accent (a bare one also has no glass surface or full-row tap target)
  [`lily/Core/UI/Components/ValidationHint.swift:ValidationHint`, `lily/Core/UI/Components/ChevronLink.swift:ChevronLink`,
  `lily/Core/UI/Components/GlassNavigationRow.swift:GlassNavigationRow`].
  No button here draws a spinner (2026-11-29), and neither `AsyncButton` nor `DraftSubmitButton` holds an
  in-flight state of its own: the caller's view model ignores the second tap and the screen changes when the answer
  lands. `AsyncButton` is `.disabled(action == nil)` and nothing else, unstyled, with no busy flag to pass, so it
  keeps its look while the request runs (the disabled dimming read as a blink, 2026-11-28)
  [`lily/Core/UI/Components/AsyncButton.swift:AsyncButton`];
  `DraftSubmitButton` is `.disabled(!isEnabled)`, a `Button(title)` whose title stays through the request (before
  2026-11-29 a small `ProgressView` labelled `title` replaced it while submitting); it has no in-flight input, so a
  caller whose "can submit" goes false in flight passes `canSubmit || isSubmitting` and the button keeps its look
  through its own request (`DraftScreen`, the report sheet, the contact form and the wizard's scaffold do; 2026-11-29) —
  what else is unavailable meanwhile still dims (a sheet's Cancel, the other sign-in providers) — and is
  `lilyProminentButton(sizing:controlSize:)` with the toolbar defaults `.fitted`/`nil` (the creation wizard's bottom
  bar passes `.flexible`/`.large`, 2026-11-10) [`lily/Core/UI/Components/DraftSubmitButton.swift:DraftSubmitButton`];
  `ToolbarSubmitButton` (2026-12-07) is the same `Button(title)` with `.disabled(!isEnabled)` and no in-flight
  input, so the same `canSave || isSaving` rule is the caller's, but styled `lilyToolbarTextButton()` instead of
  prominent: the bar draws the capsule and the label takes the ink. A prominent button in a navigation bar is
  redrawn by the bar in the accent with a dark label, unlike every other prominent button of the app, which is
  why these editors' Save and Add are text actions
  [`lily/Core/UI/Components/ToolbarSubmitButton.swift:ToolbarSubmitButton`];
  `ProviderButton` is `.disabled(isDisabled || isLoading)`, always draws `ProviderGlyph`, carries the title as its
  accessibility label and `AppBranding.signingInStatus` as its accessibility value while `isLoading` (empty
  otherwise), the one thing that says a sign-in is running [`lily/Core/UI/Components/ProviderButton.swift:ProviderButton`].
- Chips: `lilyChip` and `lilyLargeChip` are always a glass capsule and `tappableLabel` a minimum, not fixed, height
  [`lily/Core/UI/Components/ChipModifiers.swift:View.lilyChip`, `View.lilyLargeChip`, `View.tappableLabel`]; `ChoiceChip` is
  `.buttonStyle(.plain)` with the `.isSelected` trait when selected, in the same selection look, hit area and trait
  at either size (`size` changes the capsule's font and padding alone) [`lily/Core/UI/Components/ChoiceChip.swift:ChoiceChip`];
  `EventTypeChips` shows the "any" chip only `if let anyTitle`, iterates exactly `types` (`EventType.known` unless a
  caller narrows it; only the compact picker does) and shows the fold toggle only `if let expandTitle`
  (`if let fold` since 2026-12-13)
  [`lily/Core/UI/Components/EventTypeChips.swift:EventTypeChips`, `TypeFoldToggle`]; `EventTypeChipSubset.visible`
  never offers an unknown type and appends a known selection so the choice is never hidden; expanded, `types` equals
  the collapsed head and `rest` is every other known type in the known order, `Visible.showsCollapser` offering the
  way back
  (2026-11-26: "Show less" folds the wall, a search needs neither control; pinned by
  `lilyTests/Events/EventTypeChipSubsetTests.swift`)
  [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeChipSubset`].
- `FlowLayout`: line width `proposal.width ?? .infinity`; a subview is measured at `.unspecified` and re-measured at the
  line width only when `FlowArrangement.proposedWidth` returns one (an over-wide label truncates within the line);
  placement advances by `measured.width + spacing` and `row.height + rowSpacing` from `bounds.minY` and, per row,
  `bounds.minX + FlowArrangement.leadingInset(of: row, in: bounds.width, centered: centersRows)` — zero unless
  `centersRows`, then half of what the row leaves of the line; no cache
  [`lily/Core/UI/Components/FlowLayout.swift:FlowLayout.sizeThatFits`, `FlowLayout.placeSubviews`, `FlowLayout.sizes(of:fitting:)`].
- `HoneycombLayout`: the metrics come from `HoneycombArrangement.metrics` at the proposed width, a missing or
  non-finite one read as unbounded (the size reported is then the fewest columns' width at the target diameter);
  every subview is proposed the square `diameter` x `diameter`, whatever its ideal size, and placed by its centre
  on the centre of its `HoneycombArrangement.origins` square from `bounds.origin`, so one that does not fill the
  square still sits in the middle of it; the height is `HoneycombArrangement.height`; no cache
  [`lily/Core/UI/Components/HoneycombLayout.swift:HoneycombLayout.sizeThatFits`, `HoneycombLayout.placeSubviews`].
- `PressFeedbackButtonStyle`: the label at `DesignTokens.Opacity.pressedCard` and, when `motion.allowsMovement`,
  `Layout.pressedCardScale`, exactly while `configuration.isPressed`, animated `.easeOut(Duration.fast)` both ways
  so the release visibly lets go; under Reduce Motion the dim stays and the shrink goes
  [`lily/Core/UI/Components/PressFeedbackButtonStyle.swift:PressFeedbackButtonStyle.makeBody`].
- `PullUpPanel` (2026-12-04): `ViewThatFits(in: .vertical)` over two columns of the grabber, the words (the
  summary and, only while pulled up, the details under `.transition(.opacity)`) and the actions: the column as
  it is, or the same with the words in a `ScrollView` (`scrollBounceBehavior(.basedOnSize)`) between the grabber
  and the actions, for a map too short for the panel (the largest type sizes), so the actions stay in reach. The
  surface is `lilyGlass(in: .rect(cornerRadius: Layout.mapPanelRadius))`, and the column's `contentShape` is the
  same rounded rectangle. Pulled up is `isUp`, `isExpanded && hasDetails` (2026-12-04, later), not the binding
  alone: the binding is the caller's and may stay set over a panel that has no details (a neighbour on the same
  spot was pulled up), so the details, the offset, the height's animation and the drag's judgement all read
  `isUp`. While `hasDetails`, the grabber (a plain `Button` under `mapPanelGrabber`, labelled `Events.showDetails`
  at rest and `Events.hideDetails` pulled up, for those who cannot drag) toggles `isExpanded`. Without details the
  panel has one height: the grabber is its mark alone (`grabberMark`, no button, no identifier,
  `.accessibilityHidden(true)`), kept as the cue for the drag that sends the panel away; a drag up asks for
  `.expand`, which writes `isExpanded = true` only `if hasDetails`, so such a panel stays as it is and writes
  nothing through a binding a neighbour on the spot shares; and since `isUp`
  is false every drag down is judged as from rest, so one sends the panel away even with the binding left set.
  The panel itself takes
  no tap: what a tap on the words does is the content's to say, by `pullUpPanelTap(isExpanded:isEnabled:)`
  (`contentShape(.rect)` and a `TapGesture` that toggles the binding, attached by `.gesture(_:isEnabled:)`, so a
  part marked with `isEnabled: false` takes no tap) on the parts it chooses, so a control
  that is disabled never passes its tap on to the panel. One `DragGesture(minimumDistance:
  Layout.mapPanelDragSlop, coordinateSpace: .global)` (measured on the screen: the panel moves with the finger, so
  in its own space a finger that carries it has not travelled, and a drag down from rest never reached the
  threshold; `LilySmokeTests.testTheMapPanelFollowsADrag`): on the whole column while the panel fits, as its
  high-priority gesture (`.highPriorityGesture(drag, isEnabled: !scrolls)`, 2026-12-10: the drag comes before
  the panel's own controls, so one that sets off on a button moves the panel, or pages it, and presses nothing;
  a tap never travels `mapPanelDragSlop` and is the control's as before;
  `LilySmokeTests.testAStackedPinPagesThroughItsEvents`), and while its words scroll on the grabber and on the
  actions row, each as its high-priority gesture too (`.highPriorityGesture(drag, isEnabled: scrolls)` on
  both, later on 2026-12-10), so a drag that sets off on the grabber or on an action moves the panel and
  presses nothing, and a drag over the words is the scrolling's: a control inside the scrolled words (the
  close button, the heading's steps) is under no drag of the panel's.
  While it runs the panel is offset by `PullUpPanelDrag.offset(travel:isExpanded: isUp)`; its end is judged by
  `PullUpPanelDrag.outcome(travel:isExpanded: isUp)` over `PullUpPanelDrag.settledTravel(travel:predicted:)`, the
  drag's translation or, for a flick, its predicted end ([Layout](../Layout/EGM.md)): `.expand` sets
  `isExpanded` (only with details to show), `.fold` clears it, `.stay` changes nothing, and `.dismiss` keeps the
  offset the finger left (`restingOffset`, from the
  translation, not the prediction) and calls `onDismiss()`, so the panel fades where it was let go instead of
  jumping back first. The panel never removes itself: that is the caller's, in `onDismiss`. The change of height
  and the return from a drag animate on `.snappy(Duration.normal)` (`.animation(_, value: isUp)` and `value:
  travel == 0`), `nil` unless `motion.allowsMovement`
  [`lily/Core/UI/Components/PullUpPanel.swift:PullUpPanel.body`, `PullUpPanel.column(scrolls:_:)`,
  `PullUpPanel.drag`, `PullUpPanel.grabber`, `PullUpPanel.isUp`, `View.pullUpPanelTap(isExpanded:isEnabled:)`].
  With an `axisLock` (2026-12-10) the drag is the panel's only while `axisLock.axis(of: value) == .vertical`
  (`reads(_:)`): a drag that set off sideways moves the panel by nothing (`travel` stays 0 while it runs) and
  its end is dropped before any outcome is judged, so it neither pulls the panel up, folds it nor sends it
  away; that drag is the paging row's, which asks the same lock. The panel asks the lock and never clears it
  (`forget()` is the row's, which sees every drag on the surface). With `axisLock == nil`, the default and the
  case of a spot with one thing on it, `reads` is always true and the panel is as before
  [`lily/Core/UI/Components/PullUpPanel.swift:PullUpPanel.reads(_:)`, `PullUpPanel.drag`].
- The map panel's parts (2026-12-04): at an accessibility type size (`dynamicTypeSize.isAccessibilitySize`)
  `MapPanelFact` puts the detail under the words and lets the words wrap, so neither is cut; otherwise the words
  keep one line and the detail is `fixedSize()` at the trailing edge. `MapPanelHeader`'s title is
  `fixedSize(horizontal: false, vertical: true)`, without which it truncates on one line instead of taking its
  second. `MapPanelPager` disables the previous step at `position <= 1` and the next at `position >= count`;
  keeping the position inside the count is the caller's. The chips and the close button are plain ink washes,
  never glass: glass on the panel's glass reads muddy
  [`lily/Core/UI/Components/MapPanelParts.swift:MapPanelFact`, `MapPanelHeader`, `MapPanelPager`, `MapPanelChip`].
- The parts the panel's pages share (2026-12-04). `MapPanelFillRow` is a `ViewThatFits(in: .horizontal)`: one
  `MapPanelFactRow(symbolName: Symbols.lookingFor)` holding the fill, a spacer and the chips, else a column of
  the fill's row and, only while `hasChips`, a row headed by `chipsSymbolName` with the chips; the fill is the
  meter at `Layout.mapPanelMeterWidth` (48) when one is given, then the words in ink on one line, `fixedSize()`,
  under `.contentTransition(.numericText())` (2026-12-04, later), so a count a join moves rolls its digits under
  the animation of the page around it instead of cutting.
  `MapPanelPageLink` is a `NavigationLink(value:)` in `PressFeedbackButtonStyle(motion:)` under the identifier
  `mapPanelPage`: the title in ink on one line, a spacer and an accent `Symbols.chevron`, in `Fonts.caption` at
  `.semibold`, padded `Spacing.lg` at the sides, at least `Layout.controlHeight` tall, on a capsule washed at
  `Opacity.mapPanelWash` (the chips' plain ink wash, so it reads as something to press), with
  `contentShape(.capsule)` (2026-12-04, later; before, a bare row: the host's `Layout.avatarSmall` initials circle,
  a caption naming them in ink, the title in `.secondary` and the chevron). `MapPanelFoot` is a
  `VStack(spacing: Spacing.md)` of `MapPanelPageLink(value: page, title: pageTitle)` over an
  `HStack(spacing: Spacing.sm)` of `primary()` and `MapPanelSideActions(location:onInvite:)`. The main control
  carries `mapPanelPrimary`, then `.id(action)` and `.transition(.blurReplace)`: when what it draws changes (Join
  turning into Leave) it is replaced as a whole, the one leaving blurring out as the next blurs in, so two labels
  never read side by side (a plain cross-fade read "LeaveJoin" for two frames, the new capsule being narrower).
  `action` is the action as drawn: the pages hand `panelAction.drawn`, in which a guest's `.signIn` is `.join`,
  and draw the guest's and the member's Join as one control, so a guest signing in does not blur one Join into
  another.
  The foot holds no animation: the transition runs under the caller's, which both pages give by `detailMorph(on:)`
  on the panel, so it is a cut under Reduce Motion or with no animation around it. The key of that morph is
  `MapPanelMorphKey(subject:action:canInvite:)`, what a join or a leave moves: the count (the thing shown), the
  main control (the page's panel action as drawn, `panelAction.drawn`, like the foot's identity) and the invite,
  so a sign-in by itself moves the key no more than the control.
  `MapPanelPageLink` is the one recorded exception to "buttons go through `lilyProminentButton` /
  `lilyGlassButton`": it is a row on a wash, sized by `frame(minHeight:)` like `tappableLabel`, capsule-shaped
  only to sit with the buttons under it (`docs/notes/design-and-ui.md`, 2026-12-04 round 4).
  `MapPanelStartFact` is a `MapPanelFact` under
  `Symbols.time`: the start in `LilyTheme.DateStyles.dateTime`, the detail its named, abbreviated relative form
  in `AppLocale.locale`. `MapPanelDescription` always draws a `Divider` washed at `Opacity.mapPanelRule`, and
  under it the text only when its `nonBlankTrimmed` form is set (`.subheadline`, ink, up to
  `Layout.mapPanelDescriptionLines`, `fixedSize(horizontal: false, vertical: true)`). `MapPanelNotice` is one
  `.secondary` caption line filling the width from the leading edge. `MapPanelSideActions` always draws
  Directions (`lilyGlassIconButton()`, `Symbols.directions`, labelled `AppBranding.Events.openInMaps`,
  `mapPanelDirections`) and draws Invite (`Symbols.invite`, labelled `AppBranding.Groups.invite`,
  `mapPanelInvite`) only when `onInvite` is not `nil`; the Invite circle wears `detailBarIconTransition()`
  (2026-12-04, later), so it scales in and out through transparency under the same animation. The description
  and the side actions return their views as siblings, so the caller's stack spaces them
  [`lily/Core/UI/Components/MapPanelParts.swift:MapPanelFillRow`, `MapPanelPageLink`,
  `lily/Core/UI/Components/MapPanelActions.swift:MapPanelStartFact`, `MapPanelDescription`, `MapPanelNotice`,
  `MapPanelFoot`, `MapPanelSideActions`].
- `GrowingTextView`: `Metrics.height` = `min(max(contentHeight, lineHeight), lineHeight * CGFloat(max(maxLines, 1)))`
  [`lily/Core/UI/Components/GrowingTextView.swift:GrowingTextView.Metrics.height`]; `updateUIView` replaces the UIKit
  text only when `view.text != text` (dropping marked text) [`lily/Core/UI/Components/GrowingTextView.swift:GrowingTextView.updateUIView`];
  focus is taken in a deferred `Task` and resigned at once [`lily/Core/UI/Components/GrowingTextView.swift:GrowingTextView.syncFocus`].
  `PlaceholderTextView`: the placeholder is hidden iff the text is non-empty
  [`lily/Core/UI/Components/GrowingTextView.swift:PlaceholderTextView.refreshPlaceholder`]; `scrollsToTop` is false from
  `init`, so a chat's transcript is the one scroll view answering a tap on the status bar
  [`lily/Core/UI/Components/GrowingTextView.swift:PlaceholderTextView.init(frame:textContainer:)`]; `canBecomeFirstResponder`
  is `acceptsFocus && super.canBecomeFirstResponder`, cleared by `willMove(toWindow: nil)` and set again by a hit,
  `accessibilityActivate()` or `takeFocus()`, so a field that left the window does not re-take the keyboard by itself
  [`lily/Core/UI/Components/GrowingTextView.swift:PlaceholderTextView.canBecomeFirstResponder`]; hardware Return for
  `returnKeyFlags = [[], .shift, .numericPad, [.shift, .numericPad]]` calls `onReturn(EventModifiers(flags))` and
  inserts `"\n"` only on `.ignored`, during an IME composition it only calls `unmarkText()`, and `.command` is not
  intercepted [`lily/Core/UI/Components/GrowingTextView.swift:PlaceholderTextView.keyCommands`, `PlaceholderTextView.returnPressed`];
  `init?(coder:)` is unavailable [`lily/Core/UI/Components/GrowingTextView.swift:PlaceholderTextView.init(coder:)`].
- Error popup: drawn only when `errorCenter.isTopPresenter(presenter)` and `errorCenter.current` is set (`presenter` is
  a per-mount `@State UUID`), so the topmost mount draws; the auto-dismiss `.task(id: presented.id)` sleeps
  `errorCenter.autoDismissDelay(for: presented)` (2026-12-25: the centre's answer for that message, longer for a
  message of more words than four seconds hold, `docs/egm/lily/Core/Errors/EGM.md`; none means no timer),
  checks cancellation, then calls `errorCenter.dismiss(presented.id)`;
  the swipe dismiss fires only for `translation.height < 0` past `DesignTokens.Layout.swipeDismissDistance`
  [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupModifier`]. `ErrorPopupView` is one accessibility element
  (`.combine`) [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView`].
- `DraftScreen`: while the write is out there is no way out at all, so its outcome is never unknown — Cancel is
  `lilyToolbarTextButton()` and `.disabled(viewModel.isSubmitting)`, the back button is hidden
  (`navigationBarBackButtonHidden(viewModel.isSubmitting)`) and the swipe on the sheet around the page is refused
  (`interactiveDismissDisabled(viewModel.isSubmitting)`, which reaches the enclosing presentation whether the page
  is a sheet's root or pushed inside one); submit is
  enabled by `viewModel.canSubmit || viewModel.isSubmitting` — the draft rule, and never dimmed by its own request
  (`canSubmit` alone before 2026-11-29, which dimmed it in flight) — and the page leaves by `dismiss()` in
  `.onChange(of: viewModel.isDone)`: a sheet's root closes the sheet, a pushed page pops
  [`lily/Core/UI/Components/DraftScreen.swift:DraftScreen`]. `DraftSheet` adds the stack, the form sheet's
  sizing and grabber, the popup mount on the sheet root, since a sheet is drawn above the root's, and the one
  `prepare()`; a pushed `DraftScreen` mounts no popup and relies on the sheet it is pushed in
  [`lily/Core/UI/Components/DraftSheet.swift:DraftSheet`].
- The draft is prepared once per flow: a pushed `DraftScreen` runs `prepare()` in its own `.task` (`prepares`,
  true by default); inside `DraftSheet` the page's `.task` does nothing (`prepares: false`) and the sheet's runs
  it on the stack, because a page pushed over the form and popped again (the map) re-runs the form's `.task`,
  and the draft must never be prepared twice
  [`lily/Core/UI/Components/DraftScreen.swift:DraftScreen`, `lily/Core/UI/Components/DraftSheet.swift:DraftSheet`].
- One layer of sheets (2026-12-03; the rule is in `AGENTS.md`): a sheet never presents another sheet; what a
  screen inside a sheet opens is a page pushed on that sheet's stack, and a page that writes locks itself as
  `DraftScreen` does.
- Glass (2026-12-04; the black tint of 2026-12-03 is gone): `glassEffect` is written in one place, `lilyGlass`, which
  puts the underlay behind the glass in the same shape, so the material draws exactly as the system's does over a
  darker ground. No component writes `.glassEffect(.regular`: `GlassCard`, `glassTile`, `lilyField`,
  `lilyMultilineField`, `CodeBoxesField` and `PullUpPanel` write `.lilyGlass(in:)`, `DetailHeader`'s chip
  (`DetailStatusChip` since 2026-12-06) and
  `VisibilityChip` take
  the plain surface as `lilyChip()`'s default, and `lilyGlassButton` / `lilyGlassIconButton` keep the system's
  `.buttonStyle(.glass)` and lay `glassUnderlay(in:)` behind its capsule or circle. Glass that carries a colour is a
  `LilyTheme.tintedGlass` with no underlay: `ErrorPopupView` (the accent at `Opacity.glassTint`), `AvatarCircle`
  (accent or amber), `EventTypeChip` (`Color.lilyAccentDeep` at `Opacity.sportGlassTint`) and a selected `ChoiceChip`
  (`LilyTheme.selectionGlass(isSelected:).interactive()`)
  [`lily/Core/UI/Components/GlassModifiers.swift:View.lilyGlass(_:in:)`,
  `lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.glass`,
  `lily/Core/UI/Components/ButtonModifiers.swift:View.lilyGlassButton`].
- `PasswordField`: one secure field does all the editing, shown or hidden, and the eye never moves the focus, so the
  keyboard and the focus stay and a sheet that follows the focus never sees it drop. The caller's focus is bound
  on the secure field itself (2026-12-04): a binding on the capsule around it also takes in the eye.
  `showsText` is `isRevealed &&
  !text.isEmpty` (an empty field keeps its placeholder either way); while it holds, the field's dots and caret are
  cleared (`foregroundStyle(.clear)`, `tint(.clear)`) and `shownText` draws the password where the dots were, its tail
  in view since that is where the typing goes on. A tap on the text reaches the field only while the password is
  hidden and `interceptsTaps` is false; otherwise a clear catcher over the text, hidden from accessibility, runs
  `takeFocus`. The eye is outside the catcher and always free. Known cost, stated in the type's comment: the dots'
  places are not the letters', so while the password shows the caret cannot be placed by a tap; typing goes on at the
  caret, which is at the end unless it was moved while hidden. Two other designs failed UI tests first: two SwiftUI
  fields, masked and plain, handing the focus over (a `SecureField` that regains the focus wipes its text at the next
  keystroke, and the plain field typed differently: smart punctuation, another layout), and one UIKit `UITextField`
  with `isSecureTextEntry` switched and a `Bool` focus binding (the SwiftUI focus of a field beside it fought it:
  crashes in `-[_UIFieldEditorHost addFieldEditor:]` under `becomeFirstResponder` from `updateUIView`, and a lost
  focus after a tap from the other field) [`lily/Core/UI/Components/PasswordField.swift:PasswordField`].
- `CodeBoxesField`: the text field draws nothing (clear ink and tint, set in the digits' font so its touch area is
  the digits' height) and the boxes draw what it holds, hidden from accessibility; a tap anywhere on the row
  focuses the field (`focus.wrappedValue = focusValue`); the caller's focus is bound on the text field itself,
  the one focus the field has, since a second binding, or one on the row around it, is a second opinion on who
  is focused (2026-12-04; an inner `@FocusState` until then); while focused (`focus.wrappedValue ==
  focusValue`) the box at `min(code.count, length - 1)` wears an accent rim of
  `Layout.codeBoxCursorWidth`, none otherwise; a digit shrinks no further than `Layout.codeDigitMinimumScale`.
  The caret is held at the end, where the rim says the next digit goes: `onChange(of: selection)` writes an
  insertion point at `code.endIndex` back whenever a selection is anything else (`holdCaretAtEnd`), since a tap
  on the unseen text would put the caret among the digits.
  The code is corrected after the fact (`onChange(of: code)` writes `CodeDigits.sanitized(typed, length:)` back
  when it
  differs), not in the binding: a binding that refuses a keystroke leaves the field holding it, and the next
  delete then removes a character nobody sees. `sanitized` keeps a character only when its `wholeNumberValue` is
  0 to 9 and writes it as the ASCII digit: the pool's codes are ASCII, so a digit of another script is the same
  digit and a number that is no digit (a fraction, a circled twelve) is dropped. No `GlassEffectContainer`
  goes around the boxes: it draws its glass over the rim, which then reads as a dim line
  [`lily/Core/UI/Components/CodeBoxesField.swift:CodeBoxesField.field`, `CodeBoxesField.holdCaretAtEnd`,
  `CodeBoxesField.cursorIndex`, `CodeBoxesField.boxes`, `CodeDigits.sanitized(_:length:)`].
- `TileCarousel` renders nothing unless `!items.isEmpty`; its "See all" is a `NavigationLink(value: seeAll)` under
  `lilyTextButton()`; it is a `TileGrid` when `sizeClass == .regular`, else a
  view-aligned horizontal `LazyHGrid`; the grid applies `.accessibilityElement(children: .contain)` before
  `.accessibilityIdentifier(identifier)` [`lily/Core/UI/Components/TileCarousel.swift:TileCarousel.body`, `TileCarousel.grid`, `TileCarousel.scroll`].
- `EntriesBar` draws the track only `if showsTrack` [`lily/Core/UI/Components/EntriesBar.swift:EntriesBar`];
  `CapacityMeter` fills `proxy.size.width * fillRatio` with no clamp here, picks `isFull` → `.secondary`,
  `isNearlyFull` → `Color.lilySecondary`, else `Color.lilyAccent`, and is `.accessibilityHidden(true)` (the words
  beside it carry the count) [`lily/Core/UI/Components/CapacityMeter.swift:CapacityMeter`]. `AvatarCircle` is always
  `size` by `size`, `.accessibilityHidden(true)`, and `systemImage` wins over `initials`; its surface is tinted glass
  for `.accent` (`Opacity.glassTint`) and `.secondary` (`Opacity.secondaryGlassTint`) and `sportFill(in: .circle)` for
  `.sport`; a glyph is `.white` in `LilyTheme.Fonts.sportGlyph(size:)` on `.sport`, `.primary` in
  `LilyTheme.Fonts.avatarInitials(size:)` otherwise
  [`lily/Core/UI/Components/AvatarCircle.swift:AvatarCircle`, `AvatarSurface`].
  `String.initials` takes the first character of the first two space-separated words, uppercased
  [`lily/Core/UI/Components/String+Initials.swift:String.initials`].
- A person's photo (2026-12-22). `AvatarCircle` with a `photo` draws it over the surface and the initials through
  `RemotePhotoView` (`lily/Core/Media/Views`), clipped to the circle: the initials stay until the photo arrives and
  when it cannot be had, so a circle is never empty and never spins. The photo covers the glass and its edge, so a
  light hairline rim (`Opacity.photoRim`, `Layout.hairline`) parts it from a neighbour in a stack: the circle asks
  `RemotePhotoView` for it (`rimmed: true`), which draws it only once the photo is there, so initials never wear
  it. The small copy is asked for unless the circle's pixels (`size` times the display scale) exceed
  `AppConfig.Media.avatarThumbnailDimension`, when the photo itself is. A circle with a photo is still
  `.accessibilityHidden(true)`; the tint and the glyph rules are unchanged, and a photo covers a glyph as it
  covers the initials (the caller's own circle passes the profile glyph while the name is unknown, and the photo
  with it) [`lily/Core/UI/Components/AvatarCircle.swift:AvatarCircle.body`, `AvatarCircle.photoVariant`].
  `AvatarStack` gives each circle it draws the photo at the same place as the name, and the initials where
  `photos` has no entry there or holds `nil` [`lily/Core/UI/Components/AvatarStack.swift:AvatarStack`].
- `ProgressLine` (2026-12-22) holds its share within zero to one whatever it is given, is
  `DesignTokens.Layout.progressLineHeight` tall and as wide as its caller makes it, and animates a change of the
  share. It is one accessibility element with `label` and the share as a whole percentage for its value, worded
  in the app's language (`AppLocale.locale`). Nothing
  in the app spins, and this does not either [`lily/Core/UI/Components/ProgressLine.swift:ProgressLine`].
- Detail pieces: `AvatarStack` draws at most `DesignTokens.Layout.peopleStackCount` (3) circles, each pulled over
  the one before it by `size * Layout.avatarStackOverlap` with the glass surfaces alone parting them (the dark rim of
  2026-11-27 read as a black outline and left with its tokens, 2026-11-28), and is `.accessibilityHidden(true)` (the
  text beside it carries the facts) [`lily/Core/UI/Components/AvatarStack.swift:AvatarStack`]. `PeopleSummaryRow` is a
  `.plain` `NavigationLink(value: destination)` under `lilyHoverable()` when `destination` is non-nil and the same
  content as a plain row otherwise (a caller who may not open the list gets the facts alone); only the linked shape
  draws the chevron, and the caption line and the title's mark draw only when set; either shape is one combined
  accessibility element carrying `identifier`, at least
  `Layout.controlHeight` tall [`lily/Core/UI/Components/PeopleSummaryRow.swift:PeopleSummaryRow`]. `DetailHeader`
  draws the caption line only `if let caption` and the status chip only `if let status` (2026-12-01): a `Text` in
  `.secondary` on `lilyChip()` glass (the app's plain glass, the chip's caption font), under the title-and-caption stack in the
  header's `VStack` at `Spacing.md`, arriving and leaving by `.transition(.opacity)`
  [`lily/Core/UI/Components/DetailHeader.swift:DetailHeader`]; since 2026-12-06 the title-and-caption stack is
  `DetailTitle` and the chip `DetailStatusChip`, which carry those modifiers themselves (the caption's `if let`
  and the chip's `.transition(.opacity)` included), so `DetailHeader` draws what it drew and its callers are
  unchanged [`lily/Core/UI/Components/DetailHeader.swift:DetailTitle`, `DetailStatusChip`];
  `DetailActionBar` fixes no slot's content — the detail decides what stands in each, and an empty icons builder
  leaves the primary alone; its body is the icons-and-primary `HStack` at `Spacing.md` alone (2026-12-01; the
  notice row of 2026-11-30, a `DetailBarNotice` centred over that `HStack` in a `VStack` at `Spacing.sm`, left
  with the `notice` parameter and the view)
  [`lily/Core/UI/Components/DetailActionBar.swift:DetailActionBar`].
  `DetailBarPrimaryLabel` is a `ViewThatFits(in: .horizontal)` over three forms in order — `Label(title,
  systemImage:)`, `Text(title)`, `Image(systemName:)`, the first two `.lineLimit(1)` — so the capsule never wraps to
  two lines; it sets no accessibility label itself, the button that wears it carries the title whichever form is
  drawn [`lily/Core/UI/Components/DetailActionBar.swift:DetailBarPrimaryLabel`].
  `DetailMorph` animates with `.spring(duration: DesignTokens.Duration.normal)` only while
  `motion.allowsMovement` (`\.motion`) and passes `nil` otherwise, so the subtree snaps under Reduce Motion;
  `detailBarIconTransition` is `.transition(.scale.combined(with: .opacity))`, run by the bar's one animation
  (2026-11-29) [`lily/Core/UI/Components/DetailActionBar.swift:DetailMorph`].
- `FilterDropdownButton` stays a popover on compact widths (`presentationCompactAdaptation(.popover)`); since
  2026-11-05 only the Discover type filters use it (Explore's events filter is a form sheet, `EventFilterSheet`);
  its label is `FilterButtonLabel(title:, activeCount: isActive ? 1 : 0, showsCount: false)` since 2026-12-10 (a
  `Label` with the filled or the outline glyph before), so an active one-criterion filter takes the accent and
  no count, and its state reaches VoiceOver as the button's accessibility value
  (`AppBranding.Events.Filter.activeValue` / `inactiveValue`), the accent being for the eye alone;
  `DropdownPanel`
  is fixed at `DesignTokens.Layout.filterPanelWidth` and scrolls only `if scrolls` (always, under its title
  row, since 2026-12-13)
  [`lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`, `DropdownPanel`]. `EmptyStateView` shows its
  button only when both `actionTitle` and `action` are set [`lily/Core/UI/Components/EmptyStateView.swift:EmptyStateView`];
  `ListSegment` evaluates `content()` only for `.content`, keeps a full-width `LoadingSpace` for `.loading` (a
  `ProgressView` until 2026-12-10) and wears `arrivalFade(on: state)`, so the cards, the empty state or the failed
  state fade into the room the first load was awaited in, and a list that empties fades to its hint
  [`lily/Core/UI/Components/ListSegment.swift:ListSegment`, `ListSegment.states`].
- `LoaderScreen` (2026-12-10) is a `ZStack` of the detail and, over it, the waiting screen, wearing the inline
  title mode and `.hidesTabBarOnCompact()`. `detail()` is evaluated only while `phase == .arrived` and mounts whole
  and unanimated; the caller builds it inside its own `if let`, and keeps its own `.task`. The waiting screen is
  one `ContentScreen` titled `title` (the name is on the bar from the first frame) inside `FadingPresence(isShown:
  phase != .arrived, animation: .arrival)`: it leaves by fading out over the detail, so the detail's cards and
  bar fade in while the aurora both screens draw on the wall clock never dims between two half-transparent
  copies, and it is one `.compositingGroup()`, so the fade dims it as a whole and not its aurora and grain each
  by itself. Inside it the room is `LoadPhaseRoom(phase:gone:failed:)`: a `LoadingSpace` for `.waiting` (and for
  `.arrived`, while the screen fades away), `gone` for `.gone` and `failed` for `.failed`, one fading into the
  next through the `arrivalFade(on: phase)` the screen puts on it. `LoadPhaseRoom` is that switch and nothing
  else: it takes the phase as a value, so the state a fade is taking away stays what it was, holds no state and
  fades nothing itself (the fade is the caller's, `LoaderScreen.waiting` here and `TournamentDetailView.body`
  around `TournamentEmptyState`)
  [`lily/Core/UI/Components/LoaderScreen.swift:LoaderScreen.body`, `LoaderScreen.waiting`,
  `lily/Core/UI/Components/LoadPhaseRoom.swift:LoadPhaseRoom.body`].
- Nothing spins (2026-12-10, the owner's "I want to get rid of the loading icon entirely"; the rule is in
  `AGENTS.md`): no file under `lily/` names `ProgressView`, and `.swiftlint.yml`'s custom rule `no_spinner`
  (an error on `ProgressView` as an identifier in `lily/App`, `Config`, `Core` and `Features`, so
  `./scripts/ci.sh lint` fails on one) keeps it so. A screen draws at once what it already knows; where content
  is still awaited stands `LoadingSpace`: a `Color.clear` of `DesignTokens.Layout.loadingSpaceSize` (20 pt) on
  each side, a small footprint of its own, so the frame and the padding a caller puts on it give it room; one
  accessibility element labelled `AppBranding.loading` ("Loading")
  under the identifier `AccessibilityIdentifiers.loadingSpace` ("loading-space"), so VoiceOver still hears that
  something is on its way though nothing is drawn. It holds no state and animates nothing; what arrives in its
  place fades in through the caller's `arrivalFade(on:)` ([Layout](../Layout/EGM.md))
  [`lily/Core/UI/Components/LoadingSpace.swift:LoadingSpace.body`]. What still moves while something is
  awaited is not a `ProgressView`: the system's pull-to-refresh mark under the finger's own pull, and the
  progress rings on attachments, which draw a share ([Chat Views](../../../Features/Chat/Views/EGM.md)).
- The filter's label and line (2026-12-10). `FilterButtonLabel` is active while `activeCount > 0`: then the
  glyph is `DesignTokens.Symbols.filterActive` in `Color.lilyAccent`, with the count beside it only while
  `showsCount` (`Text(activeCount, format: .number)`, `LilyTheme.Fonts.caption` at `.bold`, monospaced digits,
  in `Color.lilyInk`: the accent goes on the glyph, never on the number); otherwise the glyph is
  `Symbols.filter` in ink and no count is drawn. The label is one accessibility element that ignores its
  children and is labelled `title`, so the count is not read; whether the filter is on is the button's
  accessibility value, which each caller sets
  [`lily/Core/UI/Components/FilterButtonLabel.swift:FilterButtonLabel.body`]. (What follows describes
  `FilterLineBar`, deleted 2026-12-13; `ActiveFilterSection`'s rules are under that date at the end of this
  section.) `FilterLineBar` draws one row in
  `LilyTheme.Fonts.caption`: the `Symbols.filterActive` glyph in the accent, hidden from accessibility; `text`
  in ink on one line, truncated where it does not fit, labelled for VoiceOver
  `AppBranding.Groups.caption([AppBranding.Events.Filter.lineLabel, text])` ("Filtered by", then the criteria)
  under `AccessibilityIdentifiers.filterLineText`; and beside them a `Button(AppBranding.Events.Filter.reset)`
  calling `onReset`, a `lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)` under
  `filterLineReset` (2026-12-11, the owner's "make Reset stand out a bit, it blends with the filter text,
  especially on the map"; it was a `lilyTextButton` in the caption font), with `layoutPriority(1)` so the words
  are cut before the button's label is. Plain, the text fills the row
  (`frame(maxWidth: .infinity, alignment: .leading)`) and the row is padded by `Layout.screenMargin` at the
  sides; with `floats` the text takes its own width and the glyph and the text alone stand on
  `lilyGlass(in: .capsule)`, padded `Spacing.md` at the sides and as tall as the button beside them
  (`frame(maxHeight: .infinity)` in a row of `fixedSize(horizontal: false, vertical: true)`), so the map shows
  two capsules, the words and the button. Either form is a container
  (`accessibilityElement(children: .contain)`) under `AccessibilityIdentifiers.filterLine`, so the text and
  Reset keep their own identifiers. The bar decides nothing: whether it shows, and what Reset does, are the
  caller's. The criteria are words on one line, never chips: "filter criteria are never a chip row on a
  screen" stands (`docs/notes/design-and-ui.md`, 2026-12-10)
  [`lily/Core/UI/Components/FilterLineBar.swift:FilterLineBar.body` (gone 2026-12-13 with its file: the line is `ActiveFilterSection.swift:ActiveFilterSection`), `FilterLineBar.criteria`].
- Rating stars (2026-12-06): `RatingStarFill.fills(for:)` clamps the rating into `0...scale`, rounds it to the
  nearest half and answers five fills, the first star first: a star at or under the rounded rating is `full`, the
  one less than a whole star above it `half`, the rest `empty` (4.7 is four full and a half, 4.2 four full and an
  empty one, a rating outside the scale its nearest end). `RatingStars` draws `fill.symbolName`
  (`DesignTokens.Symbols.star`, `starHalf`, `starEmpty`) with the lit and half-lit stars in `Color.lilyStar`
  (the `LilyStar` colour asset, an amber kept for rating stars and used for nothing else) and the unlit ones in
  `.secondary`, `Layout.ratingStarSpacing` apart; the row is one accessibility element that ignores its children
  and is labelled `AppBranding.Rating.label(_:)` with the number, so VoiceOver reads the rating and not five
  glyphs [`lily/Core/UI/Components/RatingStars.swift:RatingStarFill.fills(for:)`, `RatingStars`].
  `RatingLine` (2026-12-08) is one accessibility element that ignores its children, the stars' own label
  among them, and is labelled `RatingLine.spokenText(average:count:)`, which is
  `AppBranding.Rating.spoken(RatingStars.text(average), reviews: count)`: the rating once, then how many reviews
  stand behind it ("Rating 4.9 · 38 reviews"). The stars and the average beside them draw the same number, which
  was read twice, and the count as a bare number, while the line's three children were read one by one
  [`lily/Core/UI/Components/RatingStars.swift:RatingLine.body`, `RatingLine.spokenText(average:count:)`].
- The link card (2026-12-11, Phase 2). `LinkShareCard` is a leading-aligned column, `DesignTokens.Spacing.lg`
  apart: a `GlassCard` holding the link's `absoluteString` through `String.breakingAnywhere`
  (`lily/Core/Foundation/String+Breaks.swift`) with `fixedSize(horizontal: false, vertical: true)` and no line
  limit, so the link wraps wherever the line ends and is never truncated or hyphenated (a link cut in the
  middle, or shown with a hyphen it does not hold, is no link); the text is not selectable, since Copy and
  Share carry the link itself, its accessibility label is the plain URL and its identifier `identifiers.link`.
  Under it `note`, only where one is given, in `LilyTheme.Fonts.caption` and `.secondary`, padded
  `Spacing.xs` at the sides. Then, `Spacing.sm` lower, the two actions in a
  `GlassEffectContainer(spacing: Spacing.md)`: a `ShareLink(item: link)` (a `ShareButton(request:)` since
  2026-12-13, when the card's `link` became `request: ShareRequest`) labelled `labels.share` with
  `DesignTokens.Symbols.share`, a `lilyProminentButton()` under `identifiers.share`, and an `AsyncButton` on
  `onCopy`, a `lilyGlassButton(labelColor: .lilyInk)` under `identifiers.copy`, whose label reads `labels.copied`
  with `Symbols.copied` while `isCopied` and `labels.copy` with `Symbols.copy` otherwise: Copy says so in place,
  so a copy needs no popup. The card holds no state and decides nothing: the copy itself and how long
  `isCopied` stands are the sheet's model's (a `MomentaryFlag` raised for
  `AppConfig.AssociatedLinks.copiedDuration`, [Concurrency](../../Concurrency/EGM.md)), and the texts and the
  identifiers are the sheet's, so each sheet's tests keep their own identifiers
  [`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard.body`, `LinkShareCard.actions`,
  `LinkShareCard.copyLabel`].
- The QR code (2026-12-11, Phase 2). `QRCodeImage.make(encoding:)` asks CoreImage's
  `CIFilter.qrCodeGenerator()` for the code of `text`'s UTF-8 bytes at the correction level
  `AppConfig.QRCodes.correctionLevel` ("Q": a quarter of the code may be lost) and answers `nil` when the
  generator gives no image. The modules are scaled by `AppConfig.QRCodes.pixelsPerModule` (8) after
  `samplingNearest()`, so each module is that many pixels wide with hard edges, and drawn into a `CGImage` of
  the scaled extent, the generator's own margin included. The code is made on the device: nothing is asked of
  the network, and what it holds leaves the device only when someone scans it
  [`lily/Core/UI/Components/QRCodeView.swift:QRCodeImage.make(encoding:)`,
  `lily/Config/AppConfig+CoachContact.swift:AppConfig.QRCodes`]. `QRCodeView` draws the image with
  `.interpolation(.none)`, resizable and `scaledToFit()`, at most `DesignTokens.Layout.qrCodeSide` (220) wide
  and narrower where there is less room, keeping its shape, with `Layout.qrCodeMargin` (16) of padding on a
  `Color.white` rounded rect of `DesignTokens.Radius.card`: a scanner reads dark modules on a light ground with
  quiet room around them, so the code never stands on the aurora or on glass. The image's label is the
  caller's `label`; the view sets no identifier, the caller does
  [`lily/Core/UI/Components/QRCodeView.swift:QRCodeView.body`,
  `lily/Config/DesignTokens+CoachContact.swift:DesignTokens.Layout.qrCodeSide`].
- The buttons under a folded section (2026-12-12, Phase 3). `ShowMoreControls` draws nothing at all, not even
  an empty row, while neither `hasMore` nor `canShowLess` is set. Otherwise it is one `HStack` with
  `DesignTokens.Spacing.xl` between its buttons, padded horizontally by `DesignTokens.Layout.screenMargin`:
  "Show more" first (`AppBranding.Activity.showMore`, the caller's `moreIdentifier`), then "Show less"
  (`AppBranding.Groups.showLess`, the caller's `lessIdentifier`), each a `lilyTextButton()` with its defaults,
  so each has the text button's 44 pt hit area. Both run the caller's closure inside `withoutAnimation`
  ([Layout](../Layout/EGM.md)): the rows and the buttons change in one frame, where an animated change lands
  the revealed rows at once and lets the buttons drift after them. The two strings are the Activity screen's
  and the groups list's; the component adds none
  [`lily/Core/UI/Components/ShowMoreControls.swift:ShowMoreControls.body`].
- Isolation: `String.initials`, `GrowingTextView.Metrics`, `EventModifiers.init(_:)`, `CodeDigits`,
  `RatingStarFill`, `RatingStars.text(_:)` and `text(_:locale:)`, `RatingLine.spokenText(average:count:)`,
  `PasswordFieldIdentifiers` (also `Sendable`) and, since 2026-12-11 (Phase 2), `LinkShareLabels` and
  `LinkShareIdentifiers` (both `Sendable`) are `nonisolated`; every other
  type is main-actor isolated, `QRCodeImage` among them.
- **2026-12-13, `OpenableCard`.** The card is one `Button(action: onOpen)` whose label is `card(room)`, under
  `identifier`; the controls are not in that label. `CardControlsRoom` draws the controls `hidden()` and
  `accessibilityHidden(true)`, so it takes their room, no tap and no reader; the real `controls()` are an
  overlay at `.bottomLeading`, padded by `inset`, outside the button. So a tap on a control is never the
  card's, every other point of the card opens (its padding and the room between two controls included), and
  assistive technology finds the card and each control apart. The button's style draws nothing of a press and
  reports it (`PressReportingButtonStyle`); `pressFeedback(isPressed:motion:)` is applied after the overlay, so
  the card and its controls dim (`DesignTokens.Opacity.pressedCard`) and, where `motion.allowsMovement`, shrink
  (`DesignTokens.Layout.pressedCardScale`) as one surface. The caller's `card` must put `room` last in its
  content, at the leading edge and `inset` from the card's own edges, or the controls do not stand over it
  [`lily/Core/UI/Components/OpenableCard.swift:OpenableCard.body`, `CardControlsRoom.body`, `PressReportingButtonStyle`].
- **2026-12-13, card buttons.** (Superseded 2026-12-14 in what a control is drawn with: no control of a card
  is glass or one of the screen's capsule styles any more; the tap room, the gaps and `CardButtonsRow` stand.
  See that date at the end of this section.) `.primary` is `lilyProminentButton(sizing: .fitted, controlSize: .regular)`,
  `.quiet` `lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)`, the icon
  `lilyGlassIconButton(controlSize: .regular)` round a label that stands on a hidden line of text, so the
  circle is as tall as the capsules; all three set `LilyTheme.Fonts.cardButton` nearest the label. Behind the
  capsule lies a clear rectangle of at least `DesignTokens.Layout.controlHeight` (44 pt) each way, centred on
  it, with a tap gesture that calls `configuration.trigger()` only while the button is enabled and is hidden
  from accessibility. It is a `background`, so it takes no room in the layout: a capsule is laid out as it is
  drawn. `CardButtonsRow` is `ViewThatFits(in: .horizontal)` over an `HStack` spaced
  `DesignTokens.Layout.cardControlGap` and a leading `VStack` spaced `cardControlStackGap`
  [`lily/Core/UI/Components/CardButtonStyle.swift:CardButtonBody.body`, `CardButtonBody.capsule`, `lily/Core/UI/Components/CardButtonsRow.swift:CardButtonsRow.body`].
- **2026-12-13, the outlined mark.** (Since 2026-12-14 the outline is the shared `LineCapsule`, the private
  `MarkOutline` is gone, and both paddings are scaled with the footnote from `markPadding` and
  `markVerticalPadding`.) The content in `LilyTheme.Fonts.caption`, padded `Spacing.sm` at the sides
  and `DesignTokens.Layout.markVerticalPadding` over and under, with a stroke of `Color.lilyInk` at
  `DesignTokens.Opacity.markRim`, `DesignTokens.Layout.markRim` wide, and no fill or glass;
  `fixedSize(horizontal: false, vertical: true)`, so the words wrap inside the width given and nothing runs
  past it. The outline is a capsule while the mark is no taller than twice `markLineRadius` (scaled with the
  footnote) and a continuous rounded rectangle of that radius otherwise
  [`lily/Core/UI/Components/OutlinedMark.swift:OutlinedMark.body`, `MarkOutline.path(in:)`].
- **2026-12-13, `FoldHeading`.** (Since 2026-12-15 the heading is one geometry group; see that date at the
  end of this section. Superseded 2026-12-15, the improvements round, in two points: the button calls
  `onToggle` as it is given, no longer inside `withoutAnimation`, and the chevron is two glyphs that turn
  into each other, not one image swapped; see that round's item at the end of this section.) The line (title, " · count" in `.secondary` formatted in `AppLocale.locale`,
  a `.secondary` chevron down while closed and up while open) is drawn twice: hidden, as the room the heading
  takes (its words alone, as `SectionTitle`), and as the label of a `lilyTextButton(font:
  LilyTheme.Fonts.sectionTitle)` laid over that room, which keeps the 44 pt height. The button calls
  `onToggle` inside `withoutAnimation`, carries `identifier` and says `AppBranding.Fold.expanded` or
  `collapsed` as its accessibility value. It holds no state: whether the section is open is the caller's
  [`lily/Core/UI/Components/FoldHeading.swift:FoldHeading.body`, `FoldHeading.line`].
- **2026-12-13, `ActiveFilterSection`.** (Superseded 2026-12-14 for Reset: it is `lilyCardButton(.quiet)`, its
  room is a hidden layer behind it, and it fades the section before it calls `onReset`; see that date at the
  end of this section.) One glass card (`lilyGlass(in: .rect(cornerRadius:
  DesignTokens.Radius.card))`), a container under `AccessibilityIdentifiers.activeFilter`, as tall as its
  words (`fixedSize(horizontal: false, vertical: true)`). The words are a plain `Button(action: onOpen)` under
  `activeFilterOpen`, labelled for VoiceOver `AppBranding.Groups.caption([sectionHeading, text])` with the hint
  `opensFilters`: the `Symbols.filterActive` glyph in the accent beside the heading in `.secondary` on one
  line, and under them `AppBranding.Events.Filter.wrapping(text)` in ink on at most
  `DesignTokens.Layout.activeFilterLines` lines, all in `LilyTheme.Fonts.caption`; the card's padding is
  inside the button, so its rim opens the filter too. Reset is `Button(AppBranding.Events.Filter.reset)` as
  `lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)` under `activeFilterReset`
  with `layoutPriority(1)`, so the words give way first; the room round the capsule (the gap before it, the
  card's trailing padding, the card's whole height, at least `controlHeight`) has a tap gesture that calls
  `onReset` too. At `dynamicTypeSize.isAccessibilitySize` the layout is a leading `VStack`: the words over
  Reset, neither line limited. Plain, the words fill the width; with `floats` they take only what they need.
  The section decides nothing: whether it shows, its margins and its greatest width are the caller's
  [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection.body`, `ActiveFilterSection.words`, `ActiveFilterSection.reset`].
- **2026-12-13, the type picker.** (Superseded 2026-12-14 in three points: a form's bubbles are held to four
  across on a phone, the no-match line is drawn over whatever the caller keeps in sight, and a bubble on a
  glass panel draws its own surface; see that date at the end of this section.) `TypeBubblePicker` draws, under an optional search line, a `HoneycombLayout`
  of `TypeBubble`s aimed at `DesignTokens.Layout.typeBubbleDiameter` (`.page`) or `typeBubbleFormDiameter`
  (`.form`), both scaled with `.caption2`, with at least `typeBubbleMinimumColumns` columns and the size's
  `shortRow`; the "any" bubble leads while `anyTitle` is set and is `nil` in both closures. At
  `isAccessibilitySize` the same choices are `EventTypeChips` (large chips on a page, regular in a form, a
  gap of `Spacing.sm` between lines) under the same identifiers. With neither an "any" entry nor a type and a
  search, it draws `AppBranding.Create.typeSearchNoMatch`. A fold toggle (`TypeSearch.fold`) stands beside the
  search field and is disabled, not removed, while `isEnabled` is false, so the field never changes width;
  among chips an enabled toggle ends the flow and a disabled one is not drawn. The picker holds no choice:
  `isSelected` and `onSelect` are the caller's. `TypeBubble` fills the square it is proposed: the glyph at
  `typeBubbleGlyphSize` over the name in `.caption2` medium (one line for a one-word name, two otherwise,
  shrinking to `typeBubbleLabelMinimumScale`), on `sportSelection(isSelected:in: .circle)`, scaled by
  `typeBubbleSelectedScale` while chosen and motion is allowed, in `PressFeedbackButtonStyle`, with the
  `.isSelected` trait. `sportSelection` is the plain `lilyGlass(in:)` with `SportFill` faded in over it while
  chosen, never the interactive glass [`lily/Core/UI/Components/TypeBubblePicker.swift:TypeBubblePicker.body`,
  `TypeBubblePicker.searchLine(_:)`, `TypeBubblePicker.choices`, `lily/Core/UI/Components/TypeBubble.swift:TypeBubble.body`,
  `lily/Core/UI/Components/SportFill.swift:View.sportSelection(isSelected:in:)`].
- **2026-12-13, `TypeSelection` and `FoldedTypePicker`.** (Superseded 2026-12-14 for a search: what is chosen
  stays in sight after the matches, and the "any" entry is offered unless the search matches nothing; see that
  date at the end of this section.) `TypeSelection.isSelected(nil)` is true only while no
  type is held; `.one` never draws the "any" entry chosen. `FoldedTypePicker` offers, through
  `EventTypeChipSubset.visible(matching:expanded:selected:among:)`, the head of `offered`
  (`DesignTokens.Layout.collapsedTypeChipCount`) plus every chosen type of it, then the rest once unfolded;
  while the list is unfolded the head is built from the choice as it stood at the unfold (`pinned`), so a pick
  in the rest moves no bubble until a fold. The "any" entry is offered only while a type is visible. The
  toggle reads "See all" or "Show less" and is enabled only while the subset shows an expander or a
  collapser (a non-empty search shows every match and neither). The whole picker, its caption included, is one
  view whose identity is `expanded` (`typeFold`), toggled inside `withoutAnimation`, so a `Form` replaces the
  cell at its new height in one update and nothing slides
  [`lily/Core/UI/Components/TypeSelection.swift:TypeSelection.isSelected(_:)`, `lily/Core/UI/Components/FoldedTypePicker.swift:FoldedTypePicker.body`,
  `FoldedTypePicker.fold(over:)`, `FoldedTypePicker.toggleFold()`].
- **2026-12-13, Discover's panel.** (Since 2026-12-14 the panel ends above the tab bar, tells its content it
  stands on glass and is a container under `filter-panel`; since 2026-12-15 the title row is the scroll
  view's bar, not a row over it; see those dates at the end of this section.) `TypeFilterPanel` is `TypeBubblePicker` at `.form` size with every known
  type and "Any type" (`filter-type-any`, `filter-type-<wire name>`) inside a `DropdownPanel`, in a
  `ScrollViewReader` that scrolls to the chosen type, centred, when the panel appears: a choice is never out
  of sight. `DropdownPanel` is a title row with Done that stays, over a `ScrollView` of the criteria
  (`scrollBounceBehavior(.basedOnSize)`) whose margins are inside the scrolling, so a chosen bubble's glow is
  not cut [`lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterPanel.body`, `lily/Core/UI/Components/FilterDropdown.swift:DropdownPanel.body`].
- **2026-12-13, sharing.** `ShareButton` is a plain `Button` whose action is `presenter.share(request, from:
  anchor)` on the presenter read from `\.sharePresenter`; it keeps one `ShareAnchor` in `@State` and marks its
  own place with it (`shareAnchor(_:)`). It holds no presentation state, so a screen that redraws under the
  finger loses nothing. Where the environment holds no presenter it is `ShareLink(item: request.link, label:)`,
  silently. The style and the identifier are the caller's. `shareAnchor(_:)` lays a `UIViewRepresentable`
  behind the view (an empty `UIView` with user interaction off, hit testing off, hidden from accessibility)
  whose `updateUIView` writes itself into `anchor.view`; `barShareAnchor(_:)` lays such a mark, sized
  `DesignTokens.Sharing.barAnchorSize` and inset `barAnchorInset` from the trailing edge, at the screen's top
  trailing corner, for a share asked in the top bar, whose item is no view of the screen's. `LinkShareCard`'s
  Share is `ShareButton(request:)` in `lilyProminentButton()` under `identifiers.share`; everything else of
  the card is as it was [`lily/Core/UI/Components/ShareButton.swift:ShareButton.body`, `lily/Core/UI/Components/ShareAnchorMark.swift:ShareAnchorMark`,
  `View.barShareAnchor(_:)`, `lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard.actions`].
- **2026-12-14, a card's control is drawn, not dressed.** (Since 2026-12-15 the circle's tap room reaches a
  gap further at each side; see that date at the end of this section.) `CardButtonBody` is the button in a private
  `ButtonStyle` (`CardControlFace`) over the same clear 44 pt tap room behind it. The face: the label in
  `LilyTheme.Fonts.cardButton`; for `.primary` white on `Color.lilyAccent`, with no rim; for `.quiet` and
  `.icon` ink on black at `DesignTokens.Opacity.cardControlFill` inside a `strokeBorder` of ink at
  `Opacity.cardControlRim`, `DesignTokens.Layout.cardControlRim` wide. No look is glass: glass inside a glass
  card loses its rim, and a control must read as one on every card it stands on. The outline, the fill's
  shape and the content shape are one `LineCapsule` whose line radius is half of `typeSize.cardControlLine`
  plus `cardControlVerticalPadding`: a capsule round one line, corners of one line's rounding round a label
  that wraps (centred). A capsule is padded `cardControlPadding` at the sides and `cardControlVerticalPadding`
  over and under a hidden line of text the label lies over, and its label wears `LineHighLabelStyle`, so every
  capsule of one line is one height with a glyph or without (32 pt at the default size). The circle is that
  hidden line with the same vertical padding inside the private layout `AsWideAsTall`, which makes it as wide
  as it is tall, with the glyph laid over it: it is laid out as the circle it draws, exactly a capsule's
  height. A disabled control stands at `Opacity.cardControlDisabled`; a pressed one answers through
  `pressFeedback(isPressed:motion:)` [`lily/Core/UI/Components/CardButtonStyle.swift:CardButtonBody.body`, `CardControlLabel.body`,
  `CardControlLabel.content`, `AsWideAsTall`, `LineHighLabelStyle.makeBody(configuration:)`].
- **2026-12-14, `LineCapsule`.** (Since 2026-12-15 the one point is the token
  `DesignTokens.Layout.lineCapsuleSlack`.) `holdsOneLine` is `height <= 2 * lineRadius + 1` (a text's measured line may
  run a point past the size it was grown from); the corner radius is half the height for one line and
  `lineRadius` for more; the path is a rounded rectangle inset by `inset`, circular for one line and
  continuous for more, and never leaves its bounds. `lilyOutlinedMark()` strokes it with `strokeBorder`
  [`lily/Core/UI/Components/LineCapsule.swift:LineCapsule.path(in:)`, `lily/Core/UI/Components/OutlinedMark.swift:OutlinedMark.body`].
- **2026-12-14, `ActiveFilterSection`'s Reset.** (Superseded 2026-12-15 in how the leave is kept and ended:
  the state is `ActiveFilterLeave`, the faded section keeps its place's taps, the reset is called only if
  the leave was not called off, and the filter's form coming up calls it off as a change of `text` does; see
  that date at the end of this section.) The button is `lilyCardButton(.quiet)` and its action is
  `leaveThenReset()`: unless the section is already leaving, `isLeaving` is set inside
  `withAnimation(.easeOut(duration: DesignTokens.Duration.activeFilterFade))`, the section's opacity goes to
  zero where it stands (under either motion preference), and `onReset()` is called in the animation's
  completion. So whatever the reset then moves on the screen moves over an empty place, and a second tap
  meanwhile asks for nothing. A change of `text` while the section is leaving brings it back (`isLeaving =
  false`). The room round the capsule (the gap before it, the card's trailing padding and whole height) is a
  clear layer behind the padded button with the same action, hidden from accessibility, not the button's own
  container, so assistive technology finds Reset where the capsule is drawn
  [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection.leaveThenReset()`, `ActiveFilterSection.reset`].
- **2026-12-14, one glyph size.** `TypeBubble` sets `.imageScale(.medium)` on its glyph beside the scaled font
  size, and `TypeSearchField` on its magnifier: a sheet or a panel raised from a toolbar button hands its
  content the bar's larger image scale, and a bubble must be one size wherever it stands. A `ChoiceChip`'s
  glyph does the same and takes a line's room in the chip's height (`chipGlyphLine` or `largeChipGlyphLine`,
  scaled), so the chips of one flow are one height, a tall glyph or a low one
  [`lily/Core/UI/Components/TypeBubble.swift:TypeBubble.label`, `lily/Core/UI/Components/TypeSearchField.swift:TypeSearchField.body`,
  `lily/Core/UI/Components/ChoiceChip.swift:ChoiceChip.label`].
- **2026-12-14, on glass.** `DropdownPanel` writes `\.standsOnGlass = true` for its content. There
  `sportSelection(isSelected:in:)` draws no glass: behind the sport fill it lays a well, black at
  `DesignTokens.Opacity.typeBubbleWell` inside a white rim at `Opacity.typeBubbleRim`,
  `DesignTokens.Layout.typeBubbleRimWidth` wide, the look a form's bubble has, from the first frame; elsewhere
  it is the plain `lilyGlass(in:)` as before. A `ChoiceChip` on glass draws `lilyChipMetrics()` (or the large
  ones) on `sportSelection(isSelected:in: .capsule)` in place of its interactive selection glass
  [`lily/Core/UI/Components/SportFill.swift:SportSelection.body`, `lily/Core/UI/Components/ChoiceChip.swift:ChoiceChip.chip`,
  `lily/Core/UI/Components/FilterDropdown.swift:DropdownPanel.body`].
- **2026-12-14, the picker's columns and its no-match line.** A `.form` picker passes `maximumColumns:
  DesignTokens.Layout.typeBubbleFormColumns` (4) to the honeycomb on a layout that is not regular, wherever the
  form stands (a card's row, a page of fields, a panel), and `nil` on a regular width, which holds what fits;
  a `.page` picker passes `nil`. The line `AppBranding.Create.typeSearchNoMatch` is drawn under the search
  when `search.matchesNothing`, or when the picker is left with nothing to offer, and the choices are still
  drawn under it when there are any (what the caller keeps in sight). `EventTypeChips` gives the "any" chip
  the `Symbols.anyType` glyph [`lily/Core/UI/Components/TypeBubblePicker.swift:TypeBubblePicker.bubbles`,
  `TypeBubblePicker.saysNothingMatches`, `TypePickerSize.maximumColumns(in:)`, `lily/Core/UI/Components/EventTypeChips.swift:EventTypeChips.body`].
- **2026-12-14, a choice is never hidden by a search.** (Superseded 2026-12-15 in three points:
  `matchesNothing` also asks whether the query finds the "any" entry by its title, the "any" entry is offered
  through `Visible.offersAny`, and an unfolded list's search reads the choice as it stands, not the one the
  list unfolded on; see that date at the end of this section.) `EventTypeChipSubset.visible`: with a query, `types`
  is every match followed by every chosen type of the offer that is no match, in the offer's order, and
  `matchesNothing` is true when no offered type matches (`types` is then the choice alone); without one, the
  head and then every chosen type beyond it, as before. `FoldedTypePicker` offers the "any" entry unless
  `matchesNothing` and hands the flag to the picker's search
  [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeChipSubset.visible(matching:expanded:selected:among:)`,
  `lily/Core/UI/Components/FoldedTypePicker.swift:FoldedTypePicker.body`].
- **2026-12-14, the dropdown panel's room.** `FilterDropdownButton` measures its own top in the window and
  caps the panel's height at `DropdownPanelRoom.height(windowHeight:footInset:sourceTop:)`
  ([Layout](../Layout/EGM.md)), so the panel ends a gap above the tab bar; what it presents wears
  `presentedFromToolbar()`. `DropdownPanel` is a container under `AccessibilityIdentifiers.filterPanel`; at
  the accessibility text sizes its heading is a trailing `VStack`, Done under the title
  [`lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton.body`, `DropdownPanel.heading`, `DropdownPanel.headingLayout`].
- **2026-12-15, `ActiveFilterLeave`.** Reset's moment as a value: `ask()` answers `true` and sets `isLeaving`
  unless the section is already on its way (a second tap asks for nothing more); `callOff()` does nothing
  while the section stands and otherwise brings it back and marks the leave called off; `lifts` is true
  unless it was called off, also for a section that left the screen meanwhile (the reset belongs to the
  tap) [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterLeave.ask()`, `ActiveFilterLeave.callOff()`, `ActiveFilterLeave.lifts`].
- **2026-12-15, the section's leave and its arrival.** `leaveThenReset()` asks a copy of `leave`, writes it
  inside `withAnimation(.easeOut(duration: DesignTokens.Duration.activeFilterFade))`, and in the completion
  calls `onReset()` only if `leave.lifts`. While `leave.isLeaving` the section draws at opacity 0 under a
  clear overlay that takes the taps of its place and is hidden from accessibility: a tap there is the
  section's and asks for nothing, never one for the map or the list under it. The leave is called off, with
  the same fade back, when `text` changes or when `\.filterFormIsUp` turns true: nothing is lifted under the
  form. A section made with `arrivesLast: true` starts at opacity 0 (`awaitsItsPlace`, taken once, when the
  section is made) and fades in on appear after `DesignTokens.Duration.arrival`, so it shows once what stood
  in its place has gone or moved away; one made without it is drawn at once
  [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection.leaveThenReset()`, `ActiveFilterSection.callOff()`,
  `ActiveFilterSection.placeKeeper`, `ActiveFilterSection.arrive()`, `ActiveFilterSection.body`].
- **2026-12-15, one rule for a choice under a search.** `visible`: with a query, `matchesNothing` is true only
  when no offered type matches and the query does not find `anyTitle` either (`String.matchesSearch`), and
  `offersAny` is its opposite, so the "any" entry leads the list while anything answers the query, its own
  title included, and the picker's line stands in its place where nothing does. `selected(matching:chosen:
  pinned:)`: with no query the head stays the one the list unfolded on (`pinned`, or the choice where none
  is pinned), so a pick in the rest moves no bubble until a fold; a query is answered with the choice as it
  stands, so what was picked since the unfold stays in sight after the matches and what was dropped for it
  does not. `whole`: with no query the offer whole in its own order, with no fold control; with one, what
  `visible` shows, so a page of choices and a folded list are searched alike. `FoldedTypePicker` reads
  `selected` then `visible` and passes `visible.offersAny ? anyTitle : nil` to the picker
  [`lily/Core/UI/Components/EventTypeCompactPicker.swift:EventTypeChipSubset.visible(matching:expanded:selected:among:anyTitle:)`,
  `EventTypeChipSubset.selected(matching:chosen:pinned:)`, `EventTypeChipSubset.whole(matching:selected:among:anyTitle:)`,
  `lily/Core/UI/Components/FoldedTypePicker.swift:FoldedTypePicker.body`].
- **2026-12-15, the dropdown panel's bar.** `DropdownPanel.body` is the `ScrollView` of the criteria with the
  heading as its `safeAreaBar(edge: .top, spacing: 0)`: the title row stays where Done can be reached and the
  criteria scrolling under it dissolve there as rows do under a screen's bar, never cut in a line. The
  width, `\.standsOnGlass`, the container identifier, the clear presentation background and the heading's
  two layouts are as they were [`lily/Core/UI/Components/FilterDropdown.swift:DropdownPanel.body`, `DropdownPanel.heading`].
- **2026-12-15, smaller facts of a card's controls and a fold's heading.** `LineCapsule.holdsOneLine` is
  `height <= 2 * lineRadius + DesignTokens.Layout.lineCapsuleSlack` (1 pt). The clear tap room behind a card's
  control is padded by `-DesignTokens.Layout.cardControlGap` at each side for the `.icon` look: the circle's
  room reaches the control beside it, a gap away, so no strip of the card that would open it is left
  between the two; a capsule's room is as it was. `FoldHeading.body` ends in `.geometryGroup()`: moved by a
  list that settles, its words and its chevron travel as one piece, not each on the clock of its own place
  in the button [`lily/Core/UI/Components/LineCapsule.swift:LineCapsule.holdsOneLine(height:lineRadius:)`,
  `lily/Core/UI/Components/CardButtonStyle.swift:CardButtonBody.body`, `lily/Core/UI/Components/FoldHeading.swift:FoldHeading.body`].
- **2026-12-15 (improvements), `FoldHeading`: the tap is the caller's to time.** The button's action is
  `onToggle` itself, where it was `withoutAnimation(onToggle)`: whether the section's change is animated, and
  on what, is the caller's. The owner asked for the session folds to "expand/shrink with animation too", and
  a heading that forced one frame could not be part of that. Nothing else of the heading changed: the room
  of its words, the 44 pt button over it, the accessibility value, the geometry group
  [`lily/Core/UI/Components/FoldHeading.swift:FoldHeading.body`].
- **2026-12-15 (improvements), the chevron's turn.** `FoldChevron` lays the state's own glyph out hidden, for
  its room, and draws two glyphs over it: the down chevron, turned by half a turn and at opacity 0 while the
  section is open, and the up chevron, turned back by half a turn and at opacity 0 while it is folded. The
  two are each other turned half round, so while they turn they pass for one, and at rest the one that shows
  is the state's own glyph where its ink stands. `transaction(value: isOpen)` sets the change's animation to
  `turn`. The reason: the tap that changes the section also ends a press, and a button animates its own
  label as the finger lifts, on a system curve of about 0.47 s, which turned the chevron late against the
  section and turned it at all under Reduce Motion. With `turn` the chevron moves on the caller's animation,
  and with `nil` it flips in the frame the section changes in [`lily/Core/UI/Components/FoldHeading.swift:FoldChevron.body`,
  `FoldChevron.glyph(_:turnedBy:isShown:)`].
- **2026-12-15 (improvements), `ShowMoreControls` is as it was.** Both buttons still run the caller's closure
  inside `withoutAnimation`, for every caller (Activity's three sections, the Coaching pane's "Recent
  sessions", My sessions' folds). A caller that wants its rows to move asks for its animation by name inside
  the closure, as `FoldedSessionsSection` does for the session folds; the others change in one frame
  [`lily/Core/UI/Components/ShowMoreControls.swift:ShowMoreControls.body`,
  `lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.settling(_:)`].
- **2026-12-20, `StatementCard`.** In a list of them the marks share one column (`.iconColumn`), so the titles
  start on one line whatever a mark's width. The accent is on the mark; the title is ink and the line
  `.secondary`, which wraps and never truncates (`fixedSize(horizontal: false, vertical: true)`). The card is
  read aloud as one and carries no identifier: a caller names the list
  [`lily/Core/UI/Components/StatementCard.swift:StatementCard.body`].
- **2026-12-20, `CardButtonsRow.alignment`.** It is how the stacked buttons line up, where they do not fit side
  by side: leading like a card's words by default, or centred on a card that centres them. Side by side nothing
  changes: the `HStack` and its gap are as they were
  [`lily/Core/UI/Components/CardButtonsRow.swift:CardButtonsRow.body`].
- **2026-12-23, `lilyLineTextButton`.** The label is laid out as high as its words (`minHeight: 0`), so a line
  of text is no taller for it. Its tap room is a full control's (44 pt high, as wide as the words or 44 pt),
  centred on the words and moved down by `roomOffset`; it takes no room in the layout, as a card control's
  does, so whoever places the button answers for what the room reaches over. A tap in the room outside the
  words runs the action without the pressed dimming, which is the label's. Disabled, neither the words nor the
  room act. Assistive technology and XCUITest find one element, the button, in the whole of its room; the words
  are its child [`lily/Core/UI/Components/ButtonModifiers.swift:LineTextButtonBody.body`].
  **2026-12-24 (review C 5):** the styled button takes `fixedSize(horizontal: false, vertical: true)` before its
  room, so it is as high as its words under any proposal. The label's `frame(minHeight: 0)` reports the smaller
  of the words' height and the proposed one, so a column short of room that does not scroll could have squeezed
  the line to nothing and drawn its words over the neighbours. Pinned by
  `PasswordRuleRowTests.theActionKeepsItsHeightUnderAShortProposal` (a 5 pt proposal).
- **2026-12-23, `ControlTapRoom`.** One view for every control drawn smaller than a finger: a card's capsule
  and circle and the line text button. It reads no state and draws nothing; a caller moves or widens it with
  modifiers of its own (the card's circle widens it by a gap a side, the line button offsets it)
  [`lily/Core/UI/Components/ControlTapRoom.swift:ControlTapRoom.body`].
- **2026-12-23, `ErrorPopupView`: its words are cut where the popup has less room than they need (older,
  open).** The popup is an overlay laid out in the room its presenter's content has, which over a keyboard is
  what the keyboard leaves, and its words stand in a column between a glyph that grows with the type size and
  the 44 pt close button: at the largest type sizes over a keyboard the title and the body end in an ellipsis
  and the advice is lost. With room enough (no keyboard) they wrap whole at every size. A `minimumScaleFactor`
  on the words (0.6) showed them whole and was taken back the same day: it drew the two texts at two sizes in a
  column half the popup wide, in a component every screen shows. Nothing in the view limits lines or scrolls;
  a cure is a layout for those sizes or words that scroll, the owner's to choose
  [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView.body`].

- **2026-12-25** (the popup's cut text; LG1-06, LH-03). `ErrorPopupView` is a `ViewThatFits(in: .vertical)` of two
  cards: the first as high as its words (`fixedSize` vertically; what a message its room holds has always
  drawn), the second with the words in a `ScrollView` (`AccessibilityIdentifiers.errorPopupScroll`) in the room
  the presenter has; no text is scaled and none is truncated. At an accessibility type size the mark and the
  close button stand in a row above the words, which take the card's width. The swipe up that dismisses is on
  the whole card where nothing scrolls and on that row where the words do; the card's accessibility children
  are combined where nothing scrolls and contained where the words do. The modifier no longer adds the swipe
  (`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView`).

## Side Effects

- Wall-clock redraw: `AuroraBackground`'s `TimelineView` reads `context.date` each frame
  [`lily/Core/UI/Components/AuroraBackground.swift:AuroraBackground`]; `FilmGrainOverlay` builds its tiles once, on
  first access of `Self.tiles` [`lily/Core/UI/Components/FilmGrainOverlay.swift:FilmGrainOverlay`].
- Photos (2026-12-22): an `AvatarCircle` with a photo reads `\.photoLoader` and `\.displayScale` through the
  `RemotePhotoView` it holds, which may start one load per address (a download on a cache miss); a circle without
  a photo does neither [`lily/Core/UI/Components/AvatarCircle.swift:AvatarCircle.body`].
- Tasks: `AsyncButton`, `DraftSubmitButton` and `ToolbarSubmitButton` spawn `Task { await action() }` per tap (`AsyncButton`'s `write:` init
  runs `onSuccess` after a write that answered `true`)
  [`lily/Core/UI/Components/AsyncButton.swift:AsyncButton`,
  `lily/Core/UI/Components/DraftSubmitButton.swift:DraftSubmitButton`,
  `lily/Core/UI/Components/ToolbarSubmitButton.swift:ToolbarSubmitButton`];
  `GrowingTextView.syncFocus` spawns `Task { @MainActor in view.takeFocus() }`; `ErrorPopupModifier` sleeps in
  `.task(id:)`; `DraftScreen` runs `viewModel.prepare()` in its `.task` when `prepares`, and `DraftSheet` runs it in
  its own `.task` for the page it wraps [`lily/Core/UI/Components/DraftScreen.swift:DraftScreen`,
  `lily/Core/UI/Components/DraftSheet.swift:DraftSheet`].
- Shared state: `errorPopup` calls `ErrorCenter.beginPresenting(presenter)` on `onAppear`, `endPresenting(presenter)`
  on `onDisappear` and `dismiss(id)` on tap, swipe or timeout [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupModifier`];
  `DraftScreen` calls the `\.dismiss` action on cancel and when `isDone` turns true; `PasswordField` writes its
  `text` and `isRevealed` bindings and calls `takeFocus` and `onSubmit`, `CodeBoxesField` writes its `code`
  binding, the caller's focus (a tap on its row) and its own selection state; both bind the caller's focus on
  their text field.
- Environment writes: `\.controlSize` from the button modifiers when non-nil
  [`lily/Core/UI/Components/ButtonModifiers.swift:View.lilyButtonMetrics`]; `.tint(Color.lilyInk)` from
  `lilyToolbarTextButton()` on the item it styles; `.tint(Color.lilyAccent)` from
  `DropdownPanel` and `DraftScreen`, `.presentationBackground(.clear)` from `DropdownPanel`
  [`lily/Core/UI/Components/FilterDropdown.swift:DropdownPanel`].
- UIKit: the `Coordinator` writes the `text` and `isFocused` bindings from the `UITextViewDelegate` callbacks;
  `PlaceholderTextView.init` adds the placeholder label and a `NotificationCenter` observer for
  `UITextView.textDidChangeNotification` (object `self`, no explicit `removeObserver`); `takeFocus()` calls
  `becomeFirstResponder()` [`lily/Core/UI/Components/GrowingTextView.swift:GrowingTextView.Coordinator`, `PlaceholderTextView`].
- Navigation and bindings: `TileCarousel`, `TileLink`, `ChevronLink`, `PeopleSummaryRow` (only with a non-nil
  destination) and
  `GlassNavigationRow(value:identifier:label:)` push through `NavigationLink(value:)`; `GlassNavigationRow`'s action
  init, and `SettingsLinkRow` through it, call the caller's closure;
  `FilterDropdownButton` reports `onPresentedChange?(isPresented)` on every change (the events filter button reports
  its sheet sessions itself); `TypeFilterPanel` writes the
  `EventType?` binding [`lily/Core/UI/Components/TileCarousel.swift:TileLink`,
  `lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`, `lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterPanel`];
  `FilterLineBar`'s Reset calls the caller's `onReset` and nothing else (2026-12-10; `ActiveFilterSection`'s
  since 2026-12-13, whose words call `onOpen`); `FilterButtonLabel` and
  `LoadingSpace` call nothing and write nothing; `LoaderScreen` wears `hidesTabBarOnCompact()`, so it registers
  its hide with the stack's `TabBarHiding` as a detail does ([Layout](../Layout/EGM.md)), and starts no task
  of its own: the load is the caller's
  [`lily/Core/UI/Components/FilterLineBar.swift:FilterLineBar.body` (gone 2026-12-13 with its file: the line is `ActiveFilterSection.swift:ActiveFilterSection`),
  `lily/Core/UI/Components/LoaderScreen.swift:LoaderScreen.body`];
  `PullUpPanel` writes its `isExpanded` binding, as `pullUpPanelTap` does the one it is given while enabled, and
  calls `onDismiss`, `MapPanelHeader` calls `onClose` and
  `MapPanelPager` `onStep` (2026-12-04) [`lily/Core/UI/Components/PullUpPanel.swift:PullUpPanel`,
  `lily/Core/UI/Components/MapPanelParts.swift:MapPanelPager`]; `MapPanelPageLink`, drawn by `MapPanelFoot`,
  pushes its value through `NavigationLink(value:)`, and `MapPanelSideActions` hands the place to Apple Maps
  (`EventLocation.openInMaps()`, leaving the app) and calls `onInvite`
  [`lily/Core/UI/Components/MapPanelParts.swift:MapPanelPageLink`,
  `lily/Core/UI/Components/MapPanelActions.swift:MapPanelFoot`, `MapPanelSideActions`].
- UIKit, text buttons (2026-12-04): every `lilyTextButton` label carries a `TouchDownGesture`, so a
  `TouchDownRecognizer` ([Effects](../Effects/EGM.md)) sits on its view; it only listens, cancels no touch and
  recognises beside every other recognizer, and what it reports is written to the label's own `isTouched`
  [`lily/Core/UI/Components/ButtonModifiers.swift:LilyTextButtonLabel`].
- The link card and the QR code (2026-12-11, Phase 2): `LinkShareCard`'s Copy is an `AsyncButton`, so a tap
  spawns a `Task` that runs the caller's `onCopy` (the pasteboard write and its log line are the caller's
  model's), and its `ShareLink` (its `ShareButton` since 2026-12-13, which asks the app's presenter) hands the
  link to the system's share sheet, which leaves the app's own screens;
  the card writes nothing else. `QRCodeImage.make(encoding:)` makes a `CIContext` and draws the image on the
  caller's actor at each call, keeps nothing, and asks nothing of the network; `QRCodeView` only draws
  [`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard.actions`,
  `lily/Core/UI/Components/QRCodeView.swift:QRCodeImage.make(encoding:)`].
- `ShowMoreControls` (2026-12-12, Phase 3) runs the caller's `onMore` or `onLess` at a tap, with implicit
  animations off for that change, and writes nothing of its own
  [`lily/Core/UI/Components/ShowMoreControls.swift:ShowMoreControls.body`].
- Randomness: the per-mount `UUID()` presenter token of `ErrorPopupModifier`. No logging, no I/O, no network, no haptics.
- **2026-12-13.** `ShareButton`'s tap calls `SharePresenting.share(_:from:)`, which logs and puts the system's
  share sheet up ([Implementations](../Implementations/EGM.md)); the button itself logs nothing and presents
  nothing. `ShareAnchorMark.updateUIView` writes the mark's `UIView` into the caller's `ShareAnchor` (held
  weakly there) [`lily/Core/UI/Components/ShareButton.swift:ShareButton.body`, `lily/Core/UI/Components/ShareAnchorMark.swift:ShareAnchorMark.updateUIView(_:context:)`].
  `OpenableCard`, the card buttons, `FoldHeading` and `ActiveFilterSection` call the closures they were given
  and nothing else; `FoldHeading` runs `onToggle` with animations off (superseded 2026-12-15, the improvements
  round: it runs `onToggle` as it is, and writes the chevron's transaction). `TypeFilterPanel` scrolls its panel to
  the chosen type once, on appear. No new component logs, reads the network or keeps state beyond a press, a
  search query, a fold and a share anchor.
- **2026-12-14.** (Since 2026-12-15 the completion calls `onReset` only if the leave was not called off; see
  the next item.) `ActiveFilterSection`'s Reset calls `onReset` once, in the completion of its own fade, not
  at the tap [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection.leaveThenReset()`]. `FilterDropdownButton`
  reads its frame in the window on every layout change of the button (`onGeometryChange`) and
  `\.windowHeight`. `DynamicTypeSize.cardControlLine` asks UIKit for the subheadline's line height at that
  size. Nothing new logs or reads the network.
- **2026-12-15.** `ActiveFilterSection` keeps `leave` (`ActiveFilterLeave`) and `awaitsItsPlace` in `@State`
  and reads `\.filterFormIsUp`; it calls `onReset` at most once per leave, in the fade's completion, and not
  at all for a leave called off. It starts one delayed fade on appear when made with `arrivesLast: true`.
  `ActiveFilterLeave` and the three `EventTypeChipSubset` functions are pure. Nothing new logs or reads the
  network [`lily/Core/UI/Components/ActiveFilterSection.swift:ActiveFilterSection.leaveThenReset()`, `ActiveFilterSection.arrive()`].
- **2026-12-15 (improvements).** `FoldHeading` calls `onToggle` once per tap, with whatever transaction the
  tap carries, and overrides the animation of its chevron's change alone (`transaction(value:)`). It still
  holds no state [`lily/Core/UI/Components/FoldHeading.swift:FoldHeading.body`, `FoldChevron.body`].
- **2026-12-20.** `StatementCard` holds no state and calls nothing; `CardButtonsRow` is as it was.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; `lilyTests/UI/GrowingTextViewTests.swift`,
  `PlaceholderTextViewTests.swift`, `InitialsTests.swift`, since 2026-12-06 `RatingStarFillTests.swift` (the
  rounding to the nearest half, a rating outside the scale, each fill's glyph and, since 2026-12-08,
  `aRatingLineIsReadAloudWithItsNumberOnce`: the number stands once in `RatingLine.spokenText`, which begins
  with the stars' label and ends with the review count, for one review and for several) and, 2026-12-03,
  `CodeBoxesFieldTests.swift` — the suite
  `CodeDigitsTests` since 2026-12-04: what `CodeDigits.sanitized(_:length:)` keeps of a paste or a digit too
  many, and `digitsOfAnyScriptBecomeAscii` — pin the
  testable logic; the eye and the boxes are walked by `LilySignInTests`:
  `testTheEyeShowsThePasswordAndKeepsTheKeyboard` (the shown text reads as typed, the secure field keeps the
  focus through the eye both ways, and typing on after showing and after hiding keeps what was typed before),
  `testAChangeOfStepHidesTheShownPassword`,
  `testEmailSignUpConfirmsWithTheCodeAndLandsInApp` and, 2026-12-04,
  `testTheSheetKeepsItsSizeFromGoToTheCodeStep` (the code field takes the caller's focus); the pushed draft
  pages by
  `LilyProfileTests.testProfileCardsPushTheirPagesOnTheSheet`; the map's panel, 2026-12-04, by
  `LilySmokeTests.testTheMapPanelPullsUpAndSendsAGuestToSignIn`, which finds the page link at rest, pulls the
  panel up by the grabber, opens the page by the link and sends the panel away by the close button,
  `testTheMapPanelFollowsADrag`, which drags it up, down and away and taps its
  words, `testAMapPanelWithNothingToPullUpStaysAtRest` (later on 2026-12-04; a page with `hasDetails` false: the
  link, no grabber button, a drag up and a tap on its words change nothing, one drag down sends it away) and, for
  the parts the pages share, `testTheMapPanelJoinsLeavesAndInvites` (a game's page: the fill
  row's words, Directions, Invite, and the main control changing hands both ways) and
  `testTheMapPanelEntersATournament` (a tournament's page: the fill row,
  the notice "You're in", Invite); its drag rule is `lilyTests/UI/PullUpPanelDragTests.swift`, see
  [Layout](../Layout/EGM.md)). The morph of the panel's foot was looked at on film
  (`join-morph-frames.png`, `leave-morph-frames.png`), and the text buttons' press measured with timestamps logged
  from the app (`resend-press-before.log`, `resend-press-after.log`: the dim 1 ms after touch-down at every press
  length; before, 151 to 152 ms after it, and never for a quick tap), all under
  `reviews/2026-12-04-corrections/round4/` (`docs/notes/events.md` and `docs/notes/design-and-ui.md`, 2026-12-04
  round 4); no test pins either. Every
  component is checked as
  rendered, by screenshot on a simulator per `AGENTS.md`; `lilyUITests` drive them through `AccessibilityIdentifiers`.
- The components of 2026-12-10 have no unit suite of their own: they are views. Run `./scripts/ci.sh lint`
  for the spinner rule (`no_spinner`; probed once on a scratch file, where it fired on `ProgressView()` and not
  on the word in a comment: `docs/notes/build-test-and-simulator.md`, 2026-12-10). `LoadingSpace` is read by no
  test, and its identifier `loading-space` is mirrored by none. `LoaderScreen` is drawn from a `LoadPhase` that
  each caller's suite pins (`lilyTests/Events/EventLoaderViewModelTests.swift`: `thePhaseNamesEachState`,
  `aReloadOfALoadedEventNeverLeavesTheArrivedPhase`; `lilyTests/Groups/GroupLoaderViewModelTests.swift`:
  `thePhaseAndTheGroupFollowTheState`, `aReloadKeepsThePhaseAndTheGroupWhileItsRequestIsOut`). The filter's
  label and line are walked on a simulator by `lilyUITests/LilySmokeTests+Filter.swift` (`./scripts/ci.sh ui`):
  `testTheFilterLineSaysWhatIsOnAndResets` (the identifiers are `active-filter-open` and `active-filter-reset`
  since 2026-12-13; no `filter-line-text` at the defaults and the button's value "Off";
  with football chosen the line is there above the list and over the map, naming "Football", the value "On";
  `filter-line-reset` lifts the filter and takes the line away) and `testTheFilterSurvivesARelaunch` (the line
  and the value "On" after a relaunch that keeps the stores); the count beside the glyph is asserted by no
  test (the label is one element named by its title). The words the line shows are pinned where they are made
  (`lilyTests/Events/EventFilterLineTests.swift`, `lilyTests/Coaches/CoachFilterLineTests.swift`); the second
  of them reads `RatingNumber.text(_:locale:)`, which `RatingStars.text(_:locale:)` hands its number to, and no
  test calls the stars' own with a locale it names. `LoadPhaseRoom` is read by no test: the phase it switches on
  is pinned where it is made (the loaders' suites above, and for the tournament screens
  `lilyTests/Tournaments/TournamentDetailPreviewTests.swift`). `PullUpPanel`'s reading of a shared `DragAxisLock`
  has no unit test: the lock's rule is `lilyTests/UI/DragAxisTests.swift` ([Layout](../Layout/EGM.md)), and
  `LilySmokeTests.testAStackedPinPagesThroughItsEvents` (`lilyUITests/LilySmokeTests+MapPages.swift`) drags a
  panel of three pages sideways, which pages it and leaves it up, and then down, which sends it away. Rendering
  was looked at by screenshot on the simulator (`01-explore-default.png`, `02-explore-filtered.png`,
  `03-map-filtered.png`, `05-map-pages-first.png` to `07-map-pages-last.png` under
  `~/.claude/projects/<project>/reviews/2026-12-10-corrections/shots/`); not on the phone.
- The link card and the QR code (2026-12-11, Phase 2) have no unit suite of their own: they are views. Run
  `./scripts/ci.sh unit` for `QRCodeImage.make(encoding:)` through its caller,
  `lilyTests/Coaches/CoachShareViewModelTests.swift`: `theCodeIsDrawnOnTheDeviceFromTheLink` (the image the
  device draws for a coach's link is square, its side a multiple of `AppConfig.QRCodes.pixelsPerModule` and at
  least 21 modules, and a longer text never takes fewer); its `nil`, for a text the generator cannot hold, is
  forced by no test (`withoutACodeTheSheetStillSharesTheLink` hands the model a drawing that answers `nil`
  instead). Run `./scripts/ci.sh ui` for the
  card as each sheet mounts it: `LilyGroupChatTests.testTheOwnerResetsTheInviteLinkAndAMemberOnlySharesIt`
  (`lilyUITests/LilyGroupChatTests+Invites.swift`: the link in full under the sheet's identifier, Share, the
  note, Copy reading "Copied" in place) and
  `LilyCoachingTests.testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode`
  (`lilyUITests/LilyCoachingTests+Share.swift`: an image under `coach-share-code`, the link in full, the
  system's share, Copy reading "Copied", Done). What Copy says and for how long is each model's suite
  (`lilyTests/GroupChats/GroupChatInviteLinkViewModelTests.swift`,
  `lilyTests/Coaches/CoachShareViewModelTests.swift`: `copyPutsTheLinkOnThePasteboardAndConfirmsInPlace` in
  both). Not pinned by a test: that a scanner reads the drawn code, the tile's size and margin, and the
  system's share sheet itself (the UI tests find the `ShareLink` and do not tap it; since 2026-12-13 the
  control is a `ShareButton` and walks tap it, see that date below).
- `ShowMoreControls` (2026-12-12, Phase 3) has no unit test: the fold's arithmetic is `ListFoldTests`
  (`lilyTests/UI/ListFoldTests.swift`, [Layout](../Layout/EGM.md)). No UI test taps either button on the
  Coaching pane: `LilyCoachingTests.testTheCoachOpensAFinishedSessionFromRecentSessions`
  (`lilyUITests/LilyCoachingTests+Recent.swift`) walks "Recent sessions" with two rows, fewer than a batch, so
  the controls draw nothing there.
- **2026-12-13.** Unit: `lilyTests/UI/CardControlTokensTests.swift` (`twoControlsOfACardAreKeptApartBothWays`,
  `aGapIsNarrowerThanATapRoom`, `theControlsStandWhereTheCardsContentDoes`,
  `oneLineOfAMarkIsACapsuleAndTwoAreNot`); `lilyTests/UI/TypeSelectionTests.swift` (seven);
  `lilyTests/UI/TypeBubbleSizeTests.swift` (seven, among them `aPageOfBubblesIsFourAcrossAPhone`,
  `aFormsRowHoldsTheFoldedHeadInOneLine`, `aFormKeepsItsShortRowLeadingAndAPageCentresIt`);
  `lilyTests/Events/EventTypeChipSubsetTests.swift` (`aNarrowerOfferFoldsItsOwnList`);
  `lilyTests/Events/EventFilterLineTests.swift` (`theDotBetweenTwoCriteriaStaysWithTheOneBeforeIt`). The share
  control is pinned through its presenter (`lilyTests/UI/SharePresenterTests.swift`,
  `WindowShareStageTests.swift`). UI: `LilySmokeTests.testTheFilterSectionOpensTheFilterAndItsResetTakesANearMiss`
  and `testTheFilterSectionStandsItsWordsOverResetAtTheLargestTextSize`,
  `LilyCoachesTests.testTheFilterSectionOpensFindsFilter`,
  `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport`,
  `LilyEventEditTests.testEditTypePickerSearchesTheFullListAndExpands`,
  `LilyCoachingTests.testTheCoachProfileFoldsTheSportsAndKeepsTheChoiceInSight`,
  `testACardIsOneTapToItsSessionAndThePageLeadsOnToThePerson`,
  `testTheGapBetweenTwoAnswersIsTheCardsAndATapBesideOneIsItsOwn`,
  `LilyCoachBookingTests.testPastStandsFoldedAndACardsActionsAreOneFamily`,
  `testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules`,
  `LilyCoachesTests.testTheShareOfACoachsPageRaisesTheSystemsSheetOnTheFirstTap` and
  `LilyIPadTests.testTheBarsShareAndTheQRSheetsShareRaiseTheSystemsShare`. Not covered by a test: the look of
  the outlined mark and of a pressed card (screenshots and a film), `FoldHeading` outside My sessions, the
  silent `ShareLink` fallback of `ShareButton`, and no walk opens the folded picker on the group form.
- **2026-12-14.** Unit, under `lilyTests/UI`: `CardControlLayoutTests.swift` (real controls measured through
  `UIHostingController`: `aCapsulesTapRoomTakesNoRoomInTheLayout`, `everyCapsuleIsOneHeightWithAGlyphOrWithout`,
  `theCircleIsLaidOutAsTheCircleItDraws`, `theToolChipsAreOneHeight`, `atTheLargestSizeAMarkHasARowOfItsOwn`,
  `atTheLargestSizeTheCircleJoinsTheStack`, `atTheDefaultSizeTheMarkAndTheActionShareALine`);
  `LineCapsuleTests.swift` (`oneLineIsACapsule`, `moreLinesKeepOneLinesRounding`,
  `theOutlineStaysInsideItsBounds`); `CardControlTokensTests.swift` gained
  `oneLineOfAControlIsACapsuleAndTwoAreNot(size:)` and `aQuietControlIsNoMark`; `TypeBubbleNameFitTests.swift`
  (`theSmallestBubbleIsFourAcrossTheNarrowestRow`, `everySportsNameFitsTheSmallestBubble(language:)`,
  `theLongestNamesAreAmongThoseMeasured`); `TypeBubbleSizeTests.swift` gained
  `aFormOnAPageOfFieldsIsFourAcrossAPhone` and `onlyAFormOnAPhoneIsHeldToFour`.
  `lilyTests/Events/EventTypeChipSubsetTests.swift` gained `aSearchKeepsWhatIsChosenInSightAfterTheMatches` and
  `aSearchNoNameContainsShowsTheChoiceAloneAndSaysSo`. On a simulator:
  `LilySmokeTests.testTheSportChipsAreOneHeightAtTheLargestTextSize` (`lilyUITests/LilySmokeTests+TypeChips.swift`),
  `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport` (the panel ends above the tab bar),
  `LilySmokeTests.testTheFilterLineSaysWhatIsOnAndResets` (the section over the map, and its words there), and
  the card walks, which read a control's drawn frame through `lilyUITests/LilyUITestCase+CardControls.swift`
  (a control's accessibility frame is its tap room). Not covered by a test: the section's fade before its
  reset (a film, `shots/films2/filter-section` in the round's folder), the image scale a toolbar hands down
  (seen in captures only), the well's look on a panel.
- **2026-12-15.** Unit: `lilyTests/UI/ActiveFilterLeaveTests.swift` (suite `ActiveFilterLeaveTests`):
  `aTapStartsTheLeaveAndItsEndLiftsTheFilter`, `aSecondTapMeanwhileAsksForNothingMore`,
  `aResetCalledOffBringsTheSectionBackAndLiftsNothing`, `thereIsNothingToCallOffWhileTheSectionStands`.
  `lilyTests/Events/EventTypeChipSubsetTests.swift` gained `aSearchInAnUnfoldedListReadsTheChoiceAsItStands`,
  `aListDrawnWholeIsSearchedByTheSameRule` and `theAnyEntryStandsWhileAnythingAnswersTheQuery`.
  `LineCapsuleTests` gained `aCapsuleRunsPastOneLineByItsSlackAndNoMore`; `CardControlLayoutTests` gained
  `atTheLargestSizeAStackedMarkHugsItsWords` (the row it measures, `SessionActionRow`, belongs to
  [Coaches Views](../../../Features/Coaches/Views/EGM.md)). On a simulator:
  `LilyEventEditTests.testTheWizardsTypeSearchKeepsTheChosenTypeInSight` and the helper
  `assertTheUnfoldedListsSearchKeepsTheChoiceAsItStands` the edit form's walk calls
  (`lilyUITests/LilyEventEditTests+TypeSearch.swift`). Films, in the round's folder
  (`~/.claude/projects/<project>/reviews/2026-12-13-corrections/shots/films3/`): `filter-section`
  (the section fades where it stands, then the list closes over its place), `filter-section-arrives` (the
  section comes in last), `discover-panel` (the rows under the panel's bar). Not pinned by a test: that the
  faded section takes its place's taps, that a form coming up calls the reset off on a drawn screen (the
  rule is pinned, the wiring is not), the arrival's delay, the panel's bar, the circle's wider tap room and
  the heading's geometry group. The late 4 pt step seen in earlier films of the panel was the opening
  spring's settle on a display that had stopped updating (in three films before a simulator reboot, in none
  after): no app change answers it (`shots/films3/discover-panel/README.txt`).
- **2026-12-15 (improvements).** No unit test reads `FoldHeading` or its chevron by name. The heading inside
  its section is drawn by the hosted `FoldedSessionsSectionTests` (`lilyTests/Coaches`), which pin the
  section's heights and what two quick taps leave, not the chevron. The chevron's turn is on film
  (`films/fold-open`, `fold-close`, `fold-open-long`, `fold-close-long` in
  `~/.claude/projects/<project>/reviews/2026-12-15-improvements/`: its shares of the turn stand in
  step with the page's travel) and its flip in `films/fold-open-reduce-motion` and
  `fold-close-reduce-motion` (one frame holds it all). The walks that tap a heading
  (`LilyCoachBookingTests.testPastStandsFoldedAndACardsActionsAreOneFamily`,
  `testAClosedFoldLeavesThePageAtItsNewEnd`) read its accessibility value and its frame at rest.
- **2026-12-20.** `StatementCard` and `CardButtonsRow.alignment` have no unit test: they are view code. The
  card's two lists are reached by the UI walks that open the become-a-coach flow (the helper in
  `lilyUITests/LilyUITestCase+CoachDoors.swift` waits for `coach-wizard-intro`) and by `LilyPremiumTests`
  (`premium-advantages`), and the centred row stands on Find's door card, which `LilyCoachesTests` reads
  (`./scripts/ci.sh ui`). Written from the sources; both were built, walked and captured after a reboot the same day
  (`docs/notes/premium.md` and `coaches.md`, last sections).
- **2026-12-22.** The photo on `AvatarCircle`, `AvatarStack` and `PeopleSummaryRow`, `ProgressLine` and
  `StackedLabelStyle` have no unit test of their own: they are view code. The circles with photos are reached by
  every UI walk through the mock world, where two people in three wear a drawn portrait, and looked at as rendered
  in `lilyUITests/LilyProfileTests+Photo.swift` (the profile's circle, the photo page and its line),
  `lilyUITests/LilyCoachesTests+Photos.swift` and `lilyUITests/LilyCoachSetupTests+Photos.swift` (the tiles, whose
  failed state wears `.stacked`); what a roster hands them is pinned by `lilyTests/Media/PhotoWireTests`. The
  content layout `ContentScreen` asks for is pinned by `lilyTests/UI/AuroraGeometryTests`
  (`theContentLayoutGlowsFromTheTopOnly`). Written from the sources; the decisions are in
  `docs/notes/photos.md`.
- **2026-12-23.** `lilyTests/SignIn/PasswordRuleRowTests.theActionIsAsHighAsItsWords` (the line button measures
  a caption's line, under a control's height); `lilyTests/UI/CardControlLayoutTests` pass over the shared room;
  `LilySignInTests.testForgotPasswordStandsOnTheRulesLineAndATapUnderItsWordsIsItsOwn` (the room is at least
  44 pt high and a tap 10 pt under the words asks for the reset);
  `LilyCoachingTests.testTheGapBetweenTwoAnswersIsTheCardsAndATapBesideOneIsItsOwn` and
  `LilyCoachSessionsTests.testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules` (a card's
  room as before). All run 2026-12-23. The popup is as at `0e042bd` and has no test of its layout: it was
  looked at as rendered at the default size and at AX XXXL on the sign-in sheet over a keyboard (cut at AX
  XXXL, on a screen and an error older than the reset too) and on Explore with no keyboard (whole), under
  `~/.claude/projects/<project>/reviews/2026-12-22-deep-review/fix/y3-shots-3/popup/`.

- **2026-12-25.** `ErrorPopupLayoutTests` (new, hosted: `aMessageItsRoomHoldsDoesNotScroll`,
  `aMessageTooLongForItsRoomScrollsWholeInsteadOfBeingCut`, `atTheAccessibilitySizesTheWordsTakeThePopupsWidth`,
  `aCrampedRoomAtAnOrdinarySizeScrollsBetweenTheMarkAndTheButton`); pictures at the default size and at AX XXXL
  in English and Russian (`docs/notes/design-and-ui.md`, this date).

- **2026-12-26, the low bucket (T3).** `PasswordField` hides a revealed password when the scene's phase leaves `.active`
  [`lily/Core/UI/Components/PasswordField.swift:PasswordField.body`]. `GrowingTextView`: the deferred turn takes
  the keyboard only while `PlaceholderTextView.wantsFocus` (written at every update) still holds;
  `takeFocusIfWanted()` replaces `takeFocus()` [`lily/Core/UI/Components/GrowingTextView.swift:PlaceholderTextView.takeFocusIfWanted()`].
  `FilterDropdownButton` has no `onPresentedChange` (nobody passed one). New `CapacityFill`: `style(isFull:isNearlyFull:)`
  and `share(_:)`, a ratio held to 0...1, read by `CapacityMeter`, `CapacityPanel` and `ProgressLine`
  [`lily/Core/UI/Components/CapacityFill.swift:CapacityFill`]. `ScreenSubtitle` is private to `ScreenTitle.swift`.
  Tests (unrun): `GrowingTextViewTests.aFocusWithdrawnBeforeTheDeferredTurnIsNotTaken`, `CapacityFillTests`.
