# Core: UI Components

Source: `lily/Core/UI/Components/`

The shared components and the button, chip, field and sheet-page modifiers every screen draws with: one place for
each look, so two screens cannot drift apart. A component takes plain values and closures (a title, a symbol name, an
`EventType`, a wire model's own text); the feature decides what to show, the component decides how it looks. The
directory's contract is in parts, one per family of files; this file holds the rules they share and the index.

This directory must never read a repository, a store or a view model of a feature, send a request, read or write
disk, or log. It must never draw a spinner, put `glassEffect` at a call site, colour small text in the accent, or
put a `frame` on a capsule button's label.

## The parts

| Part | Files | What it holds |
|---|---|---|
| [EGM-Controls.md](EGM-Controls.md) | 29 | The button looks (`lilyProminentButton`, `lilyGlassButton`, the text and toolbar buttons, a card's controls), chips, fields, label styles, marks and hints. |
| [EGM-Pickers.md](EGM-Pickers.md) | 13 | The type picker (bubbles, chips, the folded form of it, its search), the filter's button, dropdown panel and "filter is on" section, and the two `Layout` adapters. |
| [EGM-Surfaces.md](EGM-Surfaces.md) | 23 | `ContentScreen` and the aurora, glass and its cards, the error popup, loading and empty states, the draft page and sheet, the link card and QR code, the map's pull-up panel and its parts. |
| [EGM-Content.md](EGM-Content.md) | 24 | Avatars, rows, titles and sections, the detail screen's header and pinned bar, tiles and carousels, the how-full bars, rating stars, a folding section's heading and controls. |

Each part is whole by itself: Interface, Invariants, Side Effects, Verification.

## Interface

The interface is each part's. What every screen uses first:

- A content screen starts with `ContentScreen { ... }` (`lily/Core/UI/Components/ContentScreen.swift:ContentScreen`).
- A surface is glass through `lilyGlass(_:in:)` (`lily/Core/UI/Components/GlassModifiers.swift:lilyGlass(_:in:)`) or
  a `GlassCard` (`lily/Core/UI/Components/GlassCard.swift:GlassCard`).
- A button takes its look from one modifier of `lily/Core/UI/Components/ButtonModifiers.swift` or
  `lily/Core/UI/Components/CardButtonStyle.swift`; a chip from `lily/Core/UI/Components/ChipModifiers.swift`.
- An error is shown by mounting `errorPopup(_:)` (`lily/Core/UI/Components/ErrorPopup.swift:errorPopup(_:)`).
- Awaited content stands as `LoadingSpace` (`lily/Core/UI/Components/LoadingSpace.swift:LoadingSpace`).

## Invariants

The rules every part keeps; they are the design rules of `AGENTS.md` as the code holds them.

- **Glass is written once.** `glassEffect` stands in `lilyGlass(_:in:)` alone, which lays the system's glass over a
  dark underlay (`glassUnderlay(_:in:)`); a surface is dark by what is under it, never by a tint
  (`lily/Core/UI/Components/GlassModifiers.swift:glassUnderlay(_:in:)`).
- **No glass on glass.** A view on a glass surface reads `\.standsOnGlass` and draws a fill and a rim of its own
  (`lily/Core/UI/Components/GlassModifiers.swift:standsOnGlass`); a card's controls are never glass
  (`lily/Core/UI/Components/CardButtonStyle.swift:CardButtonStyle`).
- **Nothing spins.** No `ProgressView` anywhere (`.swiftlint.yml` refuses one): awaited content is `LoadingSpace`,
  progress is `ProgressLine`, a running request leaves its button as it is
  (`lily/Core/UI/Components/AsyncButton.swift:AsyncButton`).
- **The accent never colours text below the headline size.** It goes on a mark (a glyph, a chevron, a fill) beside
  ink or `.secondary` words (`lily/Core/UI/Components/ValidationHint.swift:ValidationHint`,
  `lily/Core/UI/Components/ChevronLink.swift:ChevronLink`).
- **A capsule's height comes from its control size.** No button modifier and no caller puts a `frame` on a capsule
  label (`lily/Core/UI/Components/ButtonModifiers.swift:lilyButtonMetrics(sizing:controlSize:)`).
- **A control lower than a finger has a tap room** that takes no room in the layout
  (`lily/Core/UI/Components/ControlTapRoom.swift:ControlTapRoom`).
- **Motion reads `\.motion`.** A component that moves, grows or springs by itself asks
  `MotionPreference.allowsMovement`; a fade in place runs either way
  (`lily/Core/UI/Components/PressFeedbackButtonStyle.swift:pressFeedback(isPressed:motion:)`).
- **A link is shared through `ShareButton`**, never a `ShareLink` at a call site
  (`lily/Core/UI/Components/ShareButton.swift:ShareButton`).
- **Copy and numbers come from `Config/`.** Every string is an `AppBranding` member or a parameter, every size,
  opacity and duration a `DesignTokens` member, every identifier a parameter or an `AccessibilityIdentifiers`
  member.
- **A container that carries an identifier is `.accessibilityElement(children: .contain)` first**, or the identifier
  is stamped on its children.
- **A pure rule is a `nonisolated` type with a unit test**; the view beside it only draws it (`ActiveFilterLeave`,
  `CodeDigits`, `DetailBarPrimary`, `EventTypeChipSubset`, `LineCapsule`, `RatingStarFill`, `TypeSelection`,
  `GrowingTextView.Metrics`, `CapacityFill.share`).

## Side Effects

- None of its own beyond drawing. The exceptions are each named in its part: the error popup calls `ErrorCenter`
  (dismiss, presenters), `ShareButton` calls the app's `SharePresenting`, `DraftScreen` and `DraftSheet` call their
  model's `prepare()` and `submit()`, `GrowingTextView` and `PasswordField` take and give up the keyboard.
- No network, disk, notification or log anywhere in the directory.

## Verification

- `./scripts/ci.sh unit`: the suites under `lilyTests/UI/` named in each part.
- `./scripts/ci.sh lint`: SwiftLint's custom rule against `ProgressView`, and the l10n check over every string a
  component reads.
- Every component is checked as rendered, by screenshot on a simulator (and by recording, for motion); the UI test
  classes under `lilyUITests/` walk them on the mock world.
