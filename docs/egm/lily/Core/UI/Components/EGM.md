# Components

Source: `lily/Core/UI/Components/`

## Overview

The reusable SwiftUI pieces every feature screen is built from, 53 files with no subfolders: the screen scaffold and
its aurora (`ContentScreen`, `AuroraBackground`, `FilmGrainOverlay`), the button, chip, picker and field modifiers that give
the app its one look, the cards, titles, rows, avatars, sport marks (`sportFill`)
and tiles, the detail screens' shared pieces (`DetailHeader`, `DetailSection`, `AvatarStack`, `PeopleSummaryRow`,
`DetailActionBar`; 2026-11-27, the event/group/tournament detail redesign), the list and empty states, the filter dropdowns, the
shared error popup (`errorPopup`), the create-or-edit sheet (`DraftSheet`) and the UIKit-backed growing text field
(`GrowingTextView`). The arithmetic behind the aurora is in [Effects](../Effects/EGM.md), fonts and colors in
[Theme](../Theme/EGM.md), row packing and the layout mode in [Layout](../Layout/EGM.md), and `DraftSheet`'s model
contract in [Interfaces](../Interfaces/EGM.md). Every size, radius, opacity, symbol and string is a `DesignTokens`,
`AppBranding` or `AccessibilityIdentifiers` constant from `lily/Config`; the views are main-actor isolated because they
use the generated `Color.lily*` asset symbols.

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
- Buttons [`lily/Core/UI/Components/ButtonModifiers.swift:View.lilyProminentButton`, `View.lilyGlassButton`,
  `View.lilyIconButton`, `View.lilyGlassIconButton`, `View.lilyFloatingActionButton`, `View.lilyTextButton`,
  `View.lilyToolbarTextButton`, `LilyTextButtonStyle`]:
  `lilyProminentButton(sizing: ButtonSizing = .flexible, controlSize: ControlSize? = .large)` (`.glassProminent`,
  `Color.lilyAccent`); `lilyGlassButton(sizing: ButtonSizing = .flexible, controlSize: ControlSize? = .large, labelColor: Color? = nil)`
  (`.glass`); `lilyIconButton(controlSize: ControlSize = .large)` and `lilyGlassIconButton()` (always `.large`)
  (glass circles); `lilyFloatingActionButton()` = `lilyIconButton(controlSize: .extraLarge)` scaled by
  `DesignTokens.Layout.floatingButtonScale` (the drawn circle and its hit area grow together — the owner's fourth
  round, 2026-11-11);
  `lilyTextButton(font: Font = LilyTheme.Fonts.button, color: Color = .lilyInk, minHeight: CGFloat = DesignTokens.Layout.controlHeight)`
  applies `LilyTextButtonStyle(font:color:minHeight:)`, a `ButtonStyle` for text-only actions ("See all", Reset, the
  sign-in form's text actions, the terms' links and Sign out, Settings' Sign out, a poll's footer); `lilyToolbarTextButton()` is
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
  `ProviderButton(provider: AuthProvider.Kind, isLoading: = false, isDisabled: = false, action:)` and `ProviderGlyph(provider:)`
  [`lily/Core/UI/Components/ProviderButton.swift:ProviderButton`, `ProviderGlyph`] (`AppBranding.signInButtonTitle(for:)`;
  the glyph stays while `isLoading`, which only disables and sets the accessibility value — the spinner that stood in
  the glyph's frame left 2026-11-29).
- Chips: `lilyChip(_ glass: Glass)` (caption font, `glassEffect(glass, in: .capsule)`),
  `lilyLargeChip(_ glass: Glass)` (2026-12-01, the chip a size up for a screen that is all chips: medium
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
  `Color.lilyInk`, on `lilyChip` glass tinted `Color.lilyAccentDeep` at `DesignTokens.Opacity.sportGlassTint`; amber
  before 2026-11-06); `VisibilityChip(visibility: GroupVisibility)`
  [`lily/Core/UI/Components/VisibilityChip.swift:VisibilityChip`];
  `EventTypeChips(anyTitle: String? = nil, anyIdentifier: String? = nil, types: [EventType] = EventType.known, isSelected: (EventType?) -> Bool, onSelect: (EventType?) -> Void, identifier: ((EventType) -> String)? = nil, expandTitle: String? = nil, expandIdentifier: String? = nil, onExpand: (() -> Void)? = nil)`
  over `types` in a `FlowLayout`, ended by a trailing expander chip while `expandTitle` is set (2026-11-15)
  [`lily/Core/UI/Components/EventTypeChips.swift:EventTypeChips`];
  `TypeSearchField(query: Binding<String>, identifier:)` [`lily/Core/UI/Components/TypeSearchField.swift:TypeSearchField`],
  the type pickers' one search field — the magnifier, `AppBranding.Create.typeSearch`, `lilyField()` glass (2026-11-15,
  extracted from `WizardTypePicker`); `EventTypeCompactPicker(caption: String, selected: EventType, onSelect:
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
  "Any type" chip that clears the selection.
- Layout pieces: `FlowLayout: Layout` (`spacing`, `rowSpacing`, both `DesignTokens.Spacing.sm`; `centersRows =
  false`, each row centred on the line instead of starting at its leading edge — the Your team card's actions,
  2026-11-30) [`lily/Core/UI/Components/FlowLayout.swift:FlowLayout`]; `PressFeedbackButtonStyle(motion:
  MotionPreference)`, a `ButtonStyle` for a surface that draws itself (the map's selected card, where it began as
  `MapCardButtonStyle`, and the interests picker's bubble; 2026-12-02)
  [`lily/Core/UI/Components/PressFeedbackButtonStyle.swift:PressFeedbackButtonStyle`]; `HoneycombLayout: Layout`
  (`targetDiameter`, `gap = DesignTokens.Spacing.sm`, `minimumColumns = 2`; equal circles packed like a honeycomb
  across the width, the interests picker's bubbles, 2026-12-02)
  [`lily/Core/UI/Components/HoneycombLayout.swift:HoneycombLayout`]; `GlassCard<Content>(content:)`
  [`lily/Core/UI/Components/GlassCard.swift:GlassCard`] (`DesignTokens.Spacing.lg` padding, glass rect of
  `DesignTokens.Radius.card`, `.contentShape(.rect)`); `glassTile(fixedWidth: CGFloat, height: CGFloat, fillsWidth: Bool)`
  [`lily/Core/UI/Components/TileCarousel.swift:View.glassTile(fixedWidth:height:fillsWidth:)`];
  `IconColumnLabelStyle` / `.iconColumn` and `TitleThenIconLabelStyle` / `.titleThenIcon`
  [`lily/Core/UI/Components/LabelStyles.swift:IconColumnLabelStyle`, `TitleThenIconLabelStyle`].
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
  mark, the inbox's cards and another sender in a room, sport for a game's or a tournament's type); `GlassGlyph` was
  removed 2026-11-06 (the map card draws `AvatarCircle` with `.sport`);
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
  `EntriesBar`, `DesignTokens.Layout.mapCardMeterWidth` on the map's `EventPreviewCard`); its height is
  `DesignTokens.Layout.capacityBarHeight`.
  `CapacityPanel(fillRatio: Double, text: String, isFull: = false, isNearlyFull: = false)` with `init(event:
  SportEvent)` [`lily/Core/UI/Components/CapacityPanel.swift:CapacityPanel`] (2026-11-28), the event detail's tall
  how-full capsule (`Layout.capacityPanelHeight` minimum, growing with the caption inside): the count rides the
  track, the accent fill slides to `fillRatio` on appear and on every change (`.spring(Duration.normal)`, only while
  `motion.allowsMovement`; at least the capsule's round end once anyone is in), the `CapacityMeter` colours by
  `isFull`/`isNearlyFull`; callers gate on `playerLimit.hasCapacity` — a game without a limit shows a plain caption.
- Detail screens (2026-11-27, the event/group/tournament detail redesign): `DetailHeader(symbolName:, tint:
  AvatarCircle.Tint = .sport, title:, caption: String? = nil, status: String? = nil)`
  [`lily/Core/UI/Components/DetailHeader.swift:DetailHeader`], the centered top of a detail screen — the subject's
  mark as an `AvatarCircle(systemImage:, size: Layout.avatarSize, tint:)` over the title in
  `LilyTheme.Fonts.screenTitle` with `Typography.titleTracking` and an optional `.subheadline` `.secondary` caption,
  centered in a `.frame(maxWidth: .infinity)`; the optional `status` (2026-12-01) is what the caller is here, or why
  there is nothing to join ("You host this event", "You're in", "Registration closed", "Invite only"), a quiet
  chip under the title and caption (the bar's `notice` until then; with the line in the header the pinned bar
  holds buttons alone); `DetailSection<Content>(title:, content:)`
  [`lily/Core/UI/Components/DetailSection.swift:DetailSection`], the quiet caption-font `.secondary` title over the
  card or text it names; `AvatarStack(names: [String], size: CGFloat = Layout.avatarSmall)`
  [`lily/Core/UI/Components/AvatarStack.swift:AvatarStack`], the first few people of a list as overlapping initials
  circles; `PeopleSummaryRow<Destination: Hashable>(title:, caption: String? = nil, names: [String] = [],
  titleMark: String? = nil, destination: Destination? = nil, identifier:)`
  [`lily/Core/UI/Components/PeopleSummaryRow.swift:PeopleSummaryRow`],
  the one line of a detail's People card (2026-11-28; two per card before) — the title in `Fonts.itemTitle`
  ("Hosted by Marta"), led by the optional `titleMark` SF Symbol in `.subheadline` `.secondary` (the deleted
  account's tombstone), over the optional `caption` count line in `Fonts.caption` `.secondary` ("5 going"), with
  the `AvatarStack` trailing and the chevron when the row opens the full list (the trailing `detail`/`detailMark`
  text pair left with the one-row card) — generic over the destination so Core/UI
  stays free of the feature models; `DetailActionBar<Icons, Primary>(icons:, primary:)`
  [`lily/Core/UI/Components/DetailActionBar.swift:DetailActionBar`], the pinned bottom bar a detail mounts via
  `safeAreaInset(edge: .bottom)` — the quiet icon actions leading, the primary control trailing in a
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
  scaling through transparency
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
  chat's first-page spinner and empty state pass `.firstPageFade`) [`lily/Core/UI/Components/FadingPresence.swift:FadingPresence`].
- Fields: `lilyField()` (capsule glass) and `lilyMultilineField()` (rounded rect), both `frame(minHeight: DesignTokens.Layout.fieldHeight)`
  [`lily/Core/UI/Components/FieldModifiers.swift:View.lilyField`, `View.lilyMultilineField`].
  `GrowingTextView: UIViewRepresentable` (`text: Binding<String>`, `isFocused: Binding<Bool>`, `placeholder: String`,
  `maxLines: Int`, `accessibilityIdentifier: String`, `onReturn: (EventModifiers) -> KeyPress.Result`) with
  `nonisolated enum Metrics { static func height(fitting contentHeight: CGFloat, lineHeight: CGFloat, maxLines: Int) -> CGFloat }`
  and a `Coordinator: NSObject, UITextViewDelegate`; `final class PlaceholderTextView: UITextView` (`placeholder`,
  `onReturn`, `static let returnKeyFlags`, `refreshPlaceholder()`, `takeFocus()`);
  `nonisolated extension EventModifiers { init(_ flags: UIKeyModifierFlags) }`
  [`lily/Core/UI/Components/GrowingTextView.swift:GrowingTextView`, `GrowingTextView.Metrics`, `PlaceholderTextView`, `EventModifiers.init(_:)`].
- Dropdowns: `FilterDropdownButton<Panel>(title:, isActive:, identifier:, onPresentedChange: ((Bool) -> Void)? = nil, panel: (_ dismiss: @escaping () -> Void) -> Panel)`
  (a popover) and `DropdownPanel<Accessory, Content>(title:, scrolls: Bool = false, accessory:, onDone:, content:)`
  with an accessory-less `init` [`lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`, `DropdownPanel`];
  `TypeFilterButton(typeFilter: Binding<EventType?>, identifier:)` and `TypeFilterPanel(typeFilter:, onDone:)`
  [`lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterButton`, `TypeFilterPanel`].
- Errors and sheets: `ErrorPopupView(presented: PresentedError, onDismiss:)` and `func errorPopup(_ errorCenter: ErrorCenter) -> some View`
  [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView`, `View.errorPopup`];
  `DraftSheet<Model: DraftSubmitting, Form>(viewModel:, title:, submitTitle:, cancelIdentifier:, submitIdentifier:, errorCenter: ErrorCenter, form: (Model) -> Form)`
  [`lily/Core/UI/Components/DraftSheet.swift:DraftSheet`]: `NavigationStack { ContentScreen { form(viewModel) } }`
  with `.cancellationAction` (`AppBranding.Forms.cancel`) and `.confirmationAction` (`DraftSubmitButton`) toolbar
  items, `lilyFormSheet(errorCenter:lockedWhile: viewModel.isSubmitting)` (sizing, grabber, dismissal lock, popup).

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
  not (`@Environment(\.isEnabled)`), at `DesignTokens.Opacity.pressedTextButton` while pressed, and applies
  `tappableLabel(minHeight:)` itself, so the hit area is the style's and no site adds one
  [`lily/Core/UI/Components/ButtonModifiers.swift:LilyTextButtonStyle.makeBody`]; `lilyToolbarTextButton` is a tint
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
  through its own request (`DraftSheet`, the report and feedback sheets and the wizard's scaffold do; 2026-11-29) —
  what else is unavailable meanwhile still dims (a sheet's Cancel, the other sign-in providers) — and is
  `lilyProminentButton(sizing:controlSize:)` with the toolbar defaults `.fitted`/`nil` (the creation wizard's bottom
  bar passes `.flexible`/`.large`, 2026-11-10) [`lily/Core/UI/Components/DraftSubmitButton.swift:DraftSubmitButton`];
  `ProviderButton` is `.disabled(isDisabled || isLoading)`, always draws `ProviderGlyph`, carries the title as its
  accessibility label and `AppBranding.signingInStatus` as its accessibility value while `isLoading` (empty
  otherwise), the one thing that says a sign-in is running [`lily/Core/UI/Components/ProviderButton.swift:ProviderButton`].
- Chips: `lilyChip` and `lilyLargeChip` are always a glass capsule and `tappableLabel` a minimum, not fixed, height
  [`lily/Core/UI/Components/ChipModifiers.swift:View.lilyChip`, `View.lilyLargeChip`, `View.tappableLabel`]; `ChoiceChip` is
  `.buttonStyle(.plain)` with the `.isSelected` trait when selected, in the same selection look, hit area and trait
  at either size (`size` changes the capsule's font and padding alone) [`lily/Core/UI/Components/ChoiceChip.swift:ChoiceChip`];
  `EventTypeChips` shows the "any" chip only `if let anyTitle`, iterates exactly `types` (`EventType.known` unless a
  caller narrows it; only the compact picker does) and shows the fold toggle only `if let expandTitle`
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
  `errorCenter.autoDismissDelay` (none means no timer), checks cancellation, then calls `errorCenter.dismiss(presented.id)`;
  the swipe dismiss fires only for `translation.height < 0` past `DesignTokens.Layout.swipeDismissDistance`
  [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupModifier`]. `ErrorPopupView` is one accessibility element
  (`.combine`) [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView`].
- `DraftSheet`: cancel is `lilyToolbarTextButton()` and `.disabled(viewModel.isSubmitting)`, interactive dismiss is
  disabled while submitting and the popup is mounted on the sheet root, both through
  `lilyFormSheet(errorCenter:lockedWhile:)` [`lily/Core/UI/Layout/FormSheet.swift:View.lilyFormSheet`]; submit is
  enabled by `viewModel.canSubmit || viewModel.isSubmitting` — the draft rule, and never dimmed by its own request
  (`canSubmit` alone before 2026-11-29, which dimmed it in flight) — the sheet dismisses itself in
  `.onChange(of: viewModel.isDone)`
  [`lily/Core/UI/Components/DraftSheet.swift:DraftSheet`].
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
  `.secondary` on `lilyChip(.regular)` glass (the chip's caption font), under the title-and-caption stack in the
  header's `VStack` at `Spacing.md`, arriving and leaving by `.transition(.opacity)`
  [`lily/Core/UI/Components/DetailHeader.swift:DetailHeader`];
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
  `DropdownPanel`
  is fixed at `DesignTokens.Layout.filterPanelWidth` and scrolls only `if scrolls`
  [`lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`, `DropdownPanel`]. `EmptyStateView` shows its
  button only when both `actionTitle` and `action` are set [`lily/Core/UI/Components/EmptyStateView.swift:EmptyStateView`];
  `ListSegment` evaluates `content()` only for `.content` [`lily/Core/UI/Components/ListSegment.swift:ListSegment`].
- Isolation: `String.initials`, `GrowingTextView.Metrics` and `EventModifiers.init(_:)` are `nonisolated`; every other
  type is main-actor isolated.

## Side Effects

- Wall-clock redraw: `AuroraBackground`'s `TimelineView` reads `context.date` each frame
  [`lily/Core/UI/Components/AuroraBackground.swift:AuroraBackground`]; `FilmGrainOverlay` builds its tiles once, on
  first access of `Self.tiles` [`lily/Core/UI/Components/FilmGrainOverlay.swift:FilmGrainOverlay`].
- Tasks: `AsyncButton` and `DraftSubmitButton` spawn `Task { await action() }` per tap (`AsyncButton`'s `write:` init
  runs `onSuccess` after a write that answered `true`)
  [`lily/Core/UI/Components/AsyncButton.swift:AsyncButton`,
  `lily/Core/UI/Components/DraftSubmitButton.swift:DraftSubmitButton`];
  `GrowingTextView.syncFocus` spawns `Task { @MainActor in view.takeFocus() }`; `ErrorPopupModifier` sleeps in
  `.task(id:)`; `DraftSheet` runs `.task { await viewModel.prepare() }` [`lily/Core/UI/Components/DraftSheet.swift:DraftSheet`].
- Shared state: `errorPopup` calls `ErrorCenter.beginPresenting(presenter)` on `onAppear`, `endPresenting(presenter)`
  on `onDisappear` and `dismiss(id)` on tap, swipe or timeout [`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupModifier`];
  `DraftSheet` calls the `\.dismiss` action on cancel and when `isDone` turns true.
- Environment writes: `\.controlSize` from the button modifiers when non-nil
  [`lily/Core/UI/Components/ButtonModifiers.swift:View.lilyButtonMetrics`]; `.tint(Color.lilyInk)` from
  `lilyToolbarTextButton()` on the item it styles; `.tint(Color.lilyAccent)` from
  `DropdownPanel` and `DraftSheet`, `.presentationBackground(.clear)` from `DropdownPanel`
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
  `lily/Core/UI/Components/FilterDropdown.swift:FilterDropdownButton`, `lily/Core/UI/Components/TypeFilterButton.swift:TypeFilterPanel`].
- Randomness: the per-mount `UUID()` presenter token of `ErrorPopupModifier`. No logging, no I/O, no network, no haptics.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; `lilyTests/UI/GrowingTextViewTests.swift`,
  `PlaceholderTextViewTests.swift` and `InitialsTests.swift` pin the testable logic). Every component is checked as
  rendered, by screenshot on a simulator per `AGENTS.md`; `lilyUITests` drive them through `AccessibilityIdentifiers`.
