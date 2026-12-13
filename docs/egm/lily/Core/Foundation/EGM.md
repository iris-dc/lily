# Foundation

Source: `lily/Core/Foundation/`

## Overview

How every typed field is read: two `nonisolated` extensions, on `String` and on `String?`, that trim surrounding
whitespace and newlines and collapse blank input to `nil`; and (2026-12-02) how a long token is shown so it wraps
wherever the line ends. Two files, Foundation only (three since 2026-12-12, see below).

Since 2026-12-12 (Phase 4 of the coaches round, session packs) a third file holds the opposite of
`breakingAnywhere`: `String.unbroken`, how a fact that must keep to one line (a number with its unit, a price with
its currency) is shown, so that a wrapped line breaks before or after the fact and never inside it. The lines of
the Coaching pane's cards and of a pack's rows are built with it
([`../../Features/Coaches/Models/EGM.md`](../../Features/Coaches/Models/EGM.md)).

## Interface

- `String.trimmed: String` (`lily/Core/Foundation/String+Trimming.swift:String.trimmed`): the receiver with leading and
  trailing `.whitespacesAndNewlines` removed.
- `String.nonBlankTrimmed: String?` (`lily/Core/Foundation/String+Trimming.swift:String.nonBlankTrimmed`): `trimmed`, or
  `nil` when that is empty.
- `String?.trimmed: String` (`lily/Core/Foundation/String+Trimming.swift:String?.trimmed`): `self?.trimmed ?? ""`.
- `String?.nonBlankTrimmed: String?` (`lily/Core/Foundation/String+Trimming.swift:String?.nonBlankTrimmed`): `self?.nonBlankTrimmed`.
- `String.breakingAnywhere: String` (`lily/Core/Foundation/String+Breaks.swift:String.breakingAnywhere`, 2026-12-02):
  the text with a zero-width space (U+200B) between its characters; for display only.
- `String.unbroken: String` (`lily/Core/Foundation/String+Unbroken.swift:String.unbroken`, 2026-12-12, Phase 4):
  the text with every space a no-break space (U+00A0); for display only.

## Invariants

- Only `CharacterSet.whitespacesAndNewlines` is trimmed, through `trimmingCharacters(in:)`; interior whitespace is kept
  (`String+Trimming.swift:String.trimmed`).
- A string is blank when `trimmed.isEmpty`; `nonBlankTrimmed` is `nil` exactly for blank or `nil` input and otherwise
  never empty (`String+Trimming.swift:String.nonBlankTrimmed`, `String?.nonBlankTrimmed`).
- `trimmed` on an optional is never `nil`: `nil` reads as the empty string (`String+Trimming.swift:String?.trimmed`).
- Both extensions are `nonisolated extension`s, so none of the four members is main-actor isolated under the target's
  default isolation (`String+Trimming.swift`).
- `breakingAnywhere` adds one U+200B between every two characters and changes nothing else, so removing them gives
  the text back; an empty or one-character string is itself. A group chat's invite link is drawn through it,
  because left whole the system hyphenates it at the large text sizes and a hyphen is a character a token may hold;
  what is copied or shared is the text itself (`String+Breaks.swift:String.breakingAnywhere`,
  `lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:loaded`). Since 2026-12-11 (Phase 2 of the
  coaches round) the caller is the shared card both link sheets mount, so a coach's share link is drawn
  through it too (`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard`).
- `unbroken` (2026-12-12, Phase 4) replaces every U+0020 with U+00A0 and changes nothing else, so replacing them
  back gives the text; an empty string and a text without a space are themselves. It is a `nonisolated extension`
  like the others (`String+Unbroken.swift:String.unbroken`). Only the space is replaced: a tab, a newline or a
  narrow space in the text stays a place to break at. Its callers hand it one fact of a caption each, never the
  caption: the length and the price of what was asked for on a coach's card
  (`lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.offerLine`), the length on the offer's line
  of a session taken from a pack (`lily/Features/Coaches/Models/PackFacts.swift:Booking.offerFact`; until
  2026-12-13 that line was `Booking.offerLine(for:)` and ended on the pack's words), and the
  length, the count and the price on a pack's row of the Coaching pane
  (`lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPackRow.offerLine`, `CoachingPackRow.terms`); the
  parts are joined by the caption's dot with ordinary spaces around it, which is where such a line wraps.
  Since 2026-12-13 the callers in a pack's words are these: the price inside a pack's terms, whose other
  words wrap as words do (`lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine`, which
  `CoachingPackRow.terms` now is; the count is no longer kept to one line), the price alone where a row or a
  notice names no size (`OfferPack.termsLine(sessions:price:)`), and the whole of "From your pack of 5", which
  is the one caller that hands it a sentence's worth of words and not a number with its unit
  (`lily/Features/Coaches/Models/PackFacts.swift:Booking.packLine(for:)`; the words are a line of their own
  under the offer's, no longer a part of it). A time range is not kept whole by
  it: a session's hours carry U+2009 round their dash, or a bare dash, and `unbroken` swaps only U+0020, so a
  proposed time on a coach's card can still break there (`docs/notes/coaches.md`, 2026-12-13, Left). A
  text built this way is not equal to the same words typed with spaces: a UI test that matches such a label
  writes `\u{00A0}` where the fact's spaces stand (`docs/notes/build-test-and-simulator.md`, 2026-12-12).

## Side Effects

- None.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Foundation`).
- `lilyTests/Foundation/StringBreaksTests.aBreakMayFallBetweenAnyTwoCharacters`.
- `lilyTests/Foundation/StringUnbrokenTests.aFactKeepsToOneLine` (2026-12-12, Phase 4): "5 sessions for 180 €"
  keeps no space, has four U+00A0 and gives the text back when they are replaced; the empty string and "€45" are
  themselves. Not pinned here: which lines are built with it (the lines' own suites are named in
  [`../../Features/Coaches/Models/EGM.md`](../../Features/Coaches/Models/EGM.md)). After the review fixes of the
  evening of 2026-12-12 nothing could be run on a simulator (`docs/notes/build-test-and-simulator.md`, same
  date): the tree compiles for all three targets and lints, and the unit and UI numbers of Phase 4 are owed.
