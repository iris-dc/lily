# Config: `DesignTokens`

Source: `lily/Config/DesignTokens.swift` and `lily/Config/DesignTokens+*.swift` (35 files). Part of the directory's
contract; the index and the rules all parts share are in [EGM.md](EGM.md).

The visual constants: spacing, radii, durations, layout measures, opacities, the aurora's numbers, typography and SF
Symbol names. Views, modifiers and the pure layout rules read these instead of literal numbers and symbol names, so a
measure decided by eye is changed in one place.

`DesignTokens` must never hold a colour from the asset catalog (those are main-actor isolated: `Color.lilyAccent`
is read in views and `LilyTheme`), a string the user reads, or a number copied from another token instead of derived
from it. A token decided with the owner by eye (`docs/notes/design-and-ui.md`) is not changed without new evidence.

## Interface

### The root file (`lily/Config/DesignTokens.swift:DesignTokens`)

| Enum | Holds |
|---|---|
| `Spacing` | The one spacing scale: `xs` 4, `sm` 8, `md` 12, `lg` 16, `xl` 24, `xxl` 32. |
| `Radius` | `md` and `card`. |
| `Duration` | `fast`, `normal`, `slow`, and the named ones built on them (`landingFade`, `tabBarFade`, `mapPanelLeave`, `arrival`). |
| `Layout` | The measures every screen shares: the screen and detail margins, control and field heights, avatar sizes, chip paddings, the floating button, the loading space. |
| `Opacity` | The glass tint and underlay, the capacity track, the secondary glass tint. |
| `Aurora` | The ember mesh's intensities, frame interval, drift and ripple, and the film grain's tile, frame rate and opacity. |
| `Typography` | The headline's size, tracking and line spacing; the title's tracking. |
| `Symbols` | SF Symbol names shared across screens (location, filter, the tabs, create, error). |

### The `+Area` files

Each extends the nested scales (`Layout`, `Opacity`, `Duration`, `Radius`, `Symbols`, `Spacing`, `Typography`) with
one feature's tokens, or adds an enum of its own.

| File | Holds |
|---|---|
| `DesignTokens+Layout.swift` | More of `Layout` and `Opacity`: the readable column and the wide width, the card and tile grids of a regular width, the selected row, the pressed states. |
| `DesignTokens+Shell.swift` | `TabBar` (the glyphs' weight, the badge's sizes and colours, the unselected glyph's colour) and the shell's layout (the profile corner). |
| `DesignTokens+Landing.swift` | The landing and its intro pager: the miniature's frame, the pulse, the page bars. |
| `DesignTokens+ActiveFilter.swift`, `DesignTokens+MapPanel.swift`, `DesignTokens+TypeBubbles.swift`, `DesignTokens+SportMarks.swift` | The section that says a filter is on; the map's pull-up panel; the type bubbles; the sport marks. |
| `DesignTokens+Create.swift` | The creation wizard's chrome: the progress mark, the step's entrance, the choice cards' symbols. |
| `DesignTokens+Groups.swift` | Groups and chat: symbols, bubbles, the transcript, and `MessageArrival` (how an arriving row moves) and `KeyboardSpring` (UIKit's keyboard spring). |
| `DesignTokens+Attachments.swift`, `DesignTokens+Polls.swift` | Attachments (the strip, the bubble's gallery, the viewer) and polls and pins. |
| `DesignTokens+Inbox.swift`, `DesignTokens+Interests.swift`, `DesignTokens+Feedback.swift`, `DesignTokens+Localization.swift`, `DesignTokens+Profile.swift`, `DesignTokens+Settings.swift` | The inbox's symbols and the chevron; the interests page; the contact form; the language's symbol; the tombstone and the deletion summary's marks; the settings cards and their dropdown. |
| `DesignTokens+Tournaments.swift` | Tournaments: symbols, the bracket and standings, the tiles. |
| `DesignTokens+Coaches.swift`, `DesignTokens+CoachContact.swift`, `DesignTokens+CoachDoors.swift`, `DesignTokens+CoachingToday.swift` | Coaches: the cards, a coach's page, the week grid, the star; the venue and share marks and the QR code's side; the ways into coaching; the Coaching pane's line of hours. |
| `DesignTokens+Session.swift`, `DesignTokens+SessionCards.swift`, `DesignTokens+SessionNotes.swift`, `DesignTokens+SessionProposals.swift`, `DesignTokens+NewTime.swift`, `DesignTokens+RequestSent.swift`, `DesignTokens+ApproveInvite.swift`, `DesignTokens+BookingUpdates.swift`, `DesignTokens+PlayerPacks.swift` | Sessions: a session's page, the cards (the card's inset, a card control's gaps, fill and rim, the settle's durations), notes, a new time, the request-sent page, the invitation, the update cards, packs. |
| `DesignTokens+Photos.swift` | Photos: the pages a photo is set on, the library and framing pages, a coach's photos, the progress line. |
| `DesignTokens+Premium.swift` | Premium: the subscriber's mark and the offer's pages. |
| `DesignTokens+Sharing.swift` | `Sharing`: where the system's share sheet points when it is asked for in the top bar. |

## Invariants

- Every file's extensions are `nonisolated` (`lily/Config/DesignTokens.swift:DesignTokens`).
- Spacing comes from the one scale; a view never writes a point value of its own
  (`lily/Config/DesignTokens.swift:Spacing`).
- A token that follows another is written as that: `Duration.landingFade` is `slow`,
  `Layout.tournamentTileWidth` is `groupTileWidth`, `Symbols.currency` is `Symbols.price`, `Symbols.addPeople` is
  `invite` (`lily/Config/DesignTokens.swift:landingFade`,
  `lily/Config/DesignTokens+Tournaments.swift:tournamentTileWidth`,
  `lily/Config/DesignTokens+Settings.swift:currency`, `lily/Config/DesignTokens+Groups.swift:addPeople`).
- `AppNavigation.leaveShell()` waits out `Duration.landingFade`, and the tab bar's hide waits out
  `Duration.tabBarFade`: a change of either changes both the view and the wait
  (`lily/Config/DesignTokens.swift:tabBarFade`).
- One underlay opacity for every plain glass surface, which keeps the cards the same darkness
  (`lily/Config/DesignTokens.swift:glassUnderlay`).
- The capacity track is faint on purpose, so an empty bar reads as empty
  (`lily/Config/DesignTokens.swift:capacityTrack`).
- A quiet card control is told from a status mark by its tokens: a fill and a rim for the control, a hairline
  alone for the mark (`lily/Config/DesignTokens+SessionCards.swift:cardControlGap`).
- The tab bar's colours are `UIColor` constants, because the bar is UIKit's and honours only an image
  (`lily/Config/DesignTokens+Shell.swift:TabBar`).
- Symbol names are SF Symbols that exist on iOS 26; a symbol shown for a domain value (a sport, a status) is named
  by the model through these tokens.

## Side Effects

None.

## Verification

- `./scripts/ci.sh unit`: `lilyTests/UI/CardControlTokensTests.swift` and `lilyTests/UI/CardControlLayoutTests.swift`
  (a card's control and its gaps), `lilyTests/UI/TypeBubbleSizeTests.swift` and
  `lilyTests/UI/TypeBubbleNameFitTests.swift` (the bubbles' sizes, every name fits),
  `lilyTests/UI/AuroraGeometryTests.swift`, `lilyTests/UI/AuroraRevealTests.swift` and
  `lilyTests/UI/FilmGrainTests.swift` (the aurora's numbers), `lilyTests/Landing/TapPulseCurveTests.swift` (the
  intro's pulse), `lilyTests/Chat/MessageArrivalCurveTests.swift` (the arrival's curve),
  `lilyTests/Shell/TabBadgeRendererTests.swift` (the badge), `lilyTests/Profile/SettingsConfigTests.swift` (every
  settings and deletion symbol exists).
- A token's value is otherwise checked as rendered: by screenshot on a simulator, and on a recording for a
  duration.
