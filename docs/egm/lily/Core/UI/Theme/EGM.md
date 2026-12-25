# Theme

Source: `lily/Core/UI/Theme/`

## Overview

`LilyTheme`: semantic styling that is not a plain color asset. Colors live in `Assets.xcassets` as the generated
`Color.lily*` symbols (main-actor isolated; since 2026-12-06, slice Y2 of the coaches plan, `Color.lilyStar`
among them: `LilyStar.colorset`, `#F2B33D` in both appearances, the rating stars' amber, read by `RatingStars`,
the coach page's stats row and the review sheet's five stars to tap, `CoachReviewSheet`, and by nothing outside
ratings); here are the SF Pro font set (`Fonts`), the one date-and-time style
(`DateStyles`), what a glass surface is made of (`GlassSurface`: the system's material and the dark layer under
it), the app's one plain glass (`glass`, the system's own over a dark underlay; 2026-12-04), glass that carries a
colour (`tintedGlass`), the selected look of toggling controls (`selectionGlass`, `selectionLabelColor`) and the
mapping from
the aurora's cell roles and per-cell intensities (see [Effects](../Effects/EGM.md)) to the mesh colors
(`auroraColors`). Sizes, fractions and opacities come from `DesignTokens` in `lily/Config`, never from literals here.

## Interface

- `enum LilyTheme` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme`]: main-actor isolated namespace (the app target's
  default isolation); its members read the generated asset colors, which are main-actor only.
- `enum LilyTheme.Fonts` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.Fonts`], every member a `static var` or
  `static func` returning `Font`:
  - `headline` = `headline(scale: 1)`; `headline(scale: CGFloat)` =
    `.system(size: DesignTokens.Typography.headlineSize * scale, weight: .bold)` (the landing headline, shrunk so a
    line fits in one).
  - `screenTitle` (`.largeTitle`, bold), `cardTitle` (`.title3`, semibold), `sectionTitle` (`.title2`, bold),
    `button` (`.body`, medium; semibold until 2026-12-03, the owner's "button fonts too bold": a label inside a
    capsule already has the capsule's weight around it), `floatingAction` (`.title2`, bold; the floating create
    button's glyph), `itemTitle`
    (`.body`, semibold; the name line of a row, tile or card over a caption), `caption`
    (`.footnote`, medium), `codeDigit` (`.title2`, semibold; a digit in a one-time code's box, `CodeBoxesField`,
    2026-12-03). (`glyph`, the `.title3` symbol in a `GlassGlyph`, removed 2026-11-06 with that view.)
  - `caption(ofSize: CGFloat)` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.Fonts.caption(ofSize:)`] =
    `.system(size: size, weight: .medium, design: .default)`, the caption at a fixed point size whatever the type
    size, for a line that steps down to fit, and `captionPointSize(at: DynamicTypeSize) -> CGFloat`
    [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.Fonts.captionPointSize(at:)`], the point size `caption` is set
    at for a reader's type size (`UIFont.preferredFont(forTextStyle: .footnote, compatibleWith:)` with that
    size's content size category: 13 at the default, 19 at the largest size short of the accessibility ones).
    Both 2026-12-24, for `PasswordRuleRow` (`docs/egm/lily/Features/SignIn/Views/EGM.md`), which starts from the
    one and stops at a floor of its own.
  - `sportGlyph(size: CGFloat)` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.Fonts.sportGlyph(size:)`] =
    `.system(size: size * DesignTokens.Layout.sportGlyphFraction, weight: .semibold)`, a sport's glyph inside its
    filled mark of `size` points (`AvatarCircle` with the `.sport` tint, `EventTypeChip`).
  - `avatarInitials(size: CGFloat)` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.Fonts.avatarInitials(size:)`] =
    `.system(size: size * DesignTokens.Layout.avatarInitialsFraction, weight: .bold)`, the initials inside an avatar
    circle of `size` points.
- `nonisolated enum LilyTheme.DateStyles` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.DateStyles`]:
  `static var dateTime: Date.FormatStyle` = `dateTime(locale: AppLocale.locale)`;
  `static func dateTime(locale: Locale) -> Date.FormatStyle` =
  `Date.FormatStyle(date: .abbreviated, time: .shortened, locale: locale)` ("15 Jan 2027 at 18:30"), the one style of
  the facts cards and match rows; `static var date: Date.FormatStyle` = `Date.FormatStyle(date: .abbreviated, time:
  .omitted, locale: AppLocale.locale)` ("15 Jan 2027"), the day alone for what is past or far (a profile's shared
  history captions); `static var time: Date.FormatStyle` = `Date.FormatStyle(date: .omitted, time: .shortened,
  locale: AppLocale.locale)` ("18:30"), the time alone for a finish on the start's own day (the facts card's
  "Until …" line, 2026-11-11); and, since 2026-12-06, two styles for a coach's next free start
  (`Coach.nextFreeLine(now:calendar:)`, `lily/Features/Coaches/Models/CoachFacts.swift`, which sets the zone on
  the style it picks): `static var weekdayTime: Date.FormatStyle` =
  `Date.FormatStyle(locale: AppLocale.locale).weekday(.abbreviated).hour().minute()` ("Tue 18:00"), a start inside
  the coming week, which its weekday names, and `static var dayTime: Date.FormatStyle` =
  `Date.FormatStyle(locale: AppLocale.locale).day().month(.abbreviated).hour().minute()` ("9 Dec, 18:00"), a start
  further out
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.DateStyles.weekdayTime`, `LilyTheme.DateStyles.dayTime`].
- `static var sportGradient: LinearGradient` [`lily/Core/UI/Components/SportFill.swift:LilyTheme.sportGradient`]:
  `.lilyAccentDeep` at the bottom-leading corner to `.lilyAccent` at the top-trailing one, the fill of every sport mark
  (`View.sportFill(in:)`, see [Components](../Components/EGM.md)); declared beside its one consumer, in `Components`.
- `nonisolated struct LilyTheme.GlassSurface: Sendable` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.GlassSurface`]
  (2026-12-04): `let material: Glass`, the system's material, and `let underlay: Double`, how dark the layer under it
  is; `func interactive() -> GlassSurface`, the same surface with `material.interactive()`. Drawn by
  `lilyGlass(_:in:)` and `glassUnderlay(_:in:)` (see [Components](../Components/EGM.md)).
- `static var glass: GlassSurface` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.glass`] (2026-12-04, the owner's "a
  bit less dark and more transparent" and "if it is a workaround, revert it"): `GlassSurface(material: .regular,
  underlay: DesignTokens.Opacity.glassUnderlay)` (0.35), the app's plain glass — the one surface of every card, field,
  chip and glass button (`GlassCard`, `glassTile`, `lilyField`, `lilyMultilineField`, `lilyChip()`'s default,
  `CodeBoxesField`; under `lilyGlassButton` and `lilyGlassIconButton` as the underlay alone; see
  [Components](../Components/EGM.md)). A `Glass`, `.regular` tinted black at `darkGlassTint` 0.45, from 2026-12-03
  until then.
- `static func tintedGlass(_ color: Color) -> GlassSurface`
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.tintedGlass(_:)`] (2026-12-04): `GlassSurface(material:
  .regular.tint(color), underlay: 0)`, glass that carries a colour (`ErrorPopup`, `AvatarCircle`, `EventTypeChip`, a
  selected control): tinted, with no underlay to dull it.
- `static func selectionGlass(isSelected: Bool) -> GlassSurface`
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.selectionGlass(isSelected:)`]: `tintedGlass(.lilyAccent)` when
  selected, `glass` otherwise (a `Glass` until 2026-12-04; map pins, `ChoiceChip`; a toggle that is a sport's mark,
  the interests picker's bubble, takes the sport fill instead and this file's label colour only).
- `static func selectionLabelColor(isSelected: Bool) -> Color` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.selectionLabelColor(isSelected:)`]:
  `.white` when selected, `.lilyInk` otherwise.
- `static func auroraColors(intensities: [Double]) -> [Color]` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.auroraColors(intensities:)`]
  (since 2026-12-22 `auroraColors(intensities: [Double], layout: AuroraLayout = .landing)`, zipping
  `AuroraPalette.roles(for: layout)`; the mapping by role is the same for both layouts, and a `.mass(.full)` cell
  takes `AuroraPalette.massOpacity(.full)` as every mass takes its own):
  `zip(AuroraPalette.roles, intensities)` mapped by role: `.surface` to `.lilySurface`; `.mass(density)` to
  `.lilyAccentDeep` at `AuroraPalette.massOpacity(density)`; `.core` to `.lilyAuroraCore` at
  `DesignTokens.Aurora.coreOpacity`; each opacity
  scaled by the cell's intensity. The core has its own colorset so retuning the interactive accent leaves the background
  alone. (The `.ember` role, mapped to `.lilySecondary` at `DesignTokens.Aurora.emberOpacity`, was removed
  2026-12-03 with its token: the aurora is the maroon mass and the raspberry core on near-black, no amber.)
- **2026-12-13.** `LilyTheme.Fonts.cardButton` (`.subheadline`, medium): the label of a button on a card
  (`lilyCardButton(_:)`, [Components](../Components/EGM.md)), a size under a screen's own buttons, which would
  crowd a card's lines [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.Fonts.cardButton`]. `selectionGlass(isSelected:)`
  is `ChoiceChip`'s alone now: a sport's mark that can be chosen (a type bubble, a map pin) takes
  `sportSelection(isSelected:in:)` instead, the plain glass with the sport fill over it
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.selectionGlass(isSelected:)`].

## Invariants

- Opacity clamp: a role's opacity times its cell intensity is `min(1, opacity * intensity)`, so a ripple crest over a
  dense cell cannot exceed one [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.scaled`]. `.surface` cells ignore the
  intensity and return plain `.lilySurface` [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.auroraColor`].
- `auroraColors` returns `min(AuroraPalette.roles.count, intensities.count)` colors (`zip`); there is no guard on
  `intensities.count`, the caller passes the 16 values of `AuroraGeometry.cellIntensities(at:)`
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.auroraColors(intensities:)`]. Since 2026-12-22 the caller passes
  the same `layout` to both, so the cell that breathes is the cell that is drawn as the core
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.auroraColors(intensities:layout:)`].
- `DateStyles.dateTime`, `date`, `time`, `weekdayTime` and `dayTime` are computed `static var`s, never `static
  let`s: a `let` would freeze
  the first language, the `var` re-reads `AppLocale.locale` on every access
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.DateStyles.dateTime`].
- Glass is dark by what is under it, never by a tint (2026-12-04; the rule is in `AGENTS.md`): the plain glass is the
  system's `.regular`, untouched, over a black underlay of `Opacity.glassUnderlay`. The underlay is the app's own
  surfaces' alone: the tab bar is the system's, with nothing laid under it (2026-12-10; from 2026-12-04 until
  then a band of the same black, `TabBarUnderlay`, lay under the bar to keep it as dark as the cards, see
  [Layout](../Layout/EGM.md)). A tint
  is the material's own and is drawn when the system draws the material, so a black tint (the smoked glass of
  2026-12-03) could show untinted for a moment as the app came back to the front; that flash was not reproduced on the
  iOS 26.5 simulator and is unverified on the phone. A call site never writes `.glassEffect(.regular, in:)`: it writes
  `.lilyGlass(in:)` or `lilyChip()`, or goes through `lilyGlassButton` / `lilyGlassIconButton`. Glass that carries a
  colour is a `tintedGlass` with an underlay of zero (`ErrorPopup`'s and `AvatarCircle`'s accent, `AvatarCircle`'s
  amber, `EventTypeChip`'s maroon, the selected `selectionGlass`)
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.glass`, `LilyTheme.tintedGlass(_:)`].
- `DateStyles` and `GlassSurface` are `nonisolated` (the second also `Sendable`), usable from non-main-actor code;
  `LilyTheme`, `Fonts`, `glass`, `tintedGlass`, the selection helpers and `auroraColors` are main-actor isolated,
  as the namespace is, because its members touch the generated asset colors
  [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.DateStyles`, `LilyTheme.GlassSurface`].
- Every font is `.system` (SF Pro, the design language's one family); sizes are text styles or `DesignTokens` values,
  no literals [`lily/Core/UI/Theme/LilyTheme.swift:LilyTheme.Fonts`].

## Side Effects

- None: every member is a pure function of its arguments, `DesignTokens` and `AppLocale.locale`.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; `lilyTests/UI/DateStylesTests.swift` pins `DateStyles`;
  `weekdayTime` and `dayTime` are exercised through `lilyTests/Coaches/CoachFactsTests.swift`, which words a start
  inside the week and one beyond it).
  Fonts, the plain and the selection glass and the aurora colors are checked as rendered, by screenshot on a
  simulator per `AGENTS.md` (the medium button face: `docs/notes/design-and-ui.md`, 2026-12-03; the glass over
  its underlay: the same note, 2026-12-04).
- The layout parameter of `auroraColors` (2026-12-22) has no unit test here: the roles it zips are pinned by
  `lilyTests/UI/AuroraGeometryTests` (`theContentLayoutGlowsFromTheTopOnly`), and the colours behind content are
  checked as rendered, by screenshot on a simulator per `AGENTS.md`.
