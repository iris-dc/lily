# Foundation

Source: `lily/Core/Foundation/`

## Overview

How every typed field is read: two `nonisolated` extensions, on `String` and on `String?`, that trim surrounding
whitespace and newlines and collapse blank input to `nil`; and (2026-12-02) how a long token is shown so it wraps
wherever the line ends. Two files, Foundation only (three since 2026-12-12, four since 2026-12-18, the fixes before
the merge, see below).

Since 2026-12-12 (Phase 4 of the coaches round, session packs) a third file holds the opposite of
`breakingAnywhere`: `String.unbroken`, how a fact that must keep to one line (a number with its unit, a price with
its currency) is shown, so that a wrapped line breaks before or after the fact and never inside it. The lines of
the Coaching pane's cards and of a pack's rows are built with it
([`../../Features/Coaches/Models/EGM.md`](../../Features/Coaches/Models/EGM.md)).

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/coaches.md`, the entry of that date) a fourth
file, `String+Word.swift`, says what a text's words are: its runs of letters and digits. It is how a first name is
looked for in a line written by hand as a word of its own, where a search for the name's letters found "Tim" in "on
time" (`WrittenName`, [`../../Features/Coaches/Models/EGM.md`](../../Features/Coaches/Models/EGM.md)).
Amended the same day, after the last review: an apostrophe between two letters stays in its word
(`Character.isApostrophe`); the entries so dated.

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
- `StringProtocol.words: [SubSequence]` (`lily/Core/Foundation/String+Word.swift:StringProtocol.words`, 2026-12-18,
  the fixes before the merge): the text's words in order, on `String` and `Substring` alike. Since the same day, after
  the last review, the file also holds `Character.isApostrophe: Bool`
  (`lily/Core/Foundation/String+Word.swift:Character.isApostrophe`), in a `nonisolated extension Character`: true for
  the three marks an apostrophe is typed as, the keyboard's straight one (U+0027), the typographic one (U+2019) and
  the modifier letter (U+02BC).
- `nonisolated extension String`: `var sha256Hex: String` (2026-12-25): the SHA-256 of the text's UTF-8 bytes
  in lower-case hex, a name for a text that must not itself be written (a mark kept on the device, a file's
  name); a pseudonym, not a secret. Used by `OwedDeviceRemoval`, the owed sign-out's key
  (`CognitoAuthService.debtKey(for:)`) and `DiskPhotoCache`'s file names, which each spelt it out before
  [`lily/Core/Foundation/String+Digest.swift:String.sha256Hex`].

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
- `words` (2026-12-18, the fixes before the merge) splits the text wherever a character is neither a letter nor a
  digit (`Character.isLetter`, `isNumber`) and drops the empty runs, so whatever else stands between two ends a word,
  an apostrophe and a hyphen too: "Anna-Maria's" is three words (superseded the same day, after the last review: an
  apostrophe between two letters stays in its word, so "Anna-Maria's" is two; the next entry). Letters of any script
  and letters with diacritics are letters; an empty text, and one of punctuation alone, has no words. The words are
  slices of the text, in its own letter case; folding case and diacritics is the caller's. It is a `nonisolated
  extension` like the others (`String+Word.swift:StringProtocol.words`). Its one caller is
  `lily/Features/Coaches/Models/WrittenName.swift:WrittenName`.
- `words` (2026-12-18, after the last review of the fixes before the merge) keeps an apostrophe that stands between
  two letters in the word around it, whichever of the three marks it was typed as (`Character.isApostrophe`):
  "O'Brien", "В'ячеслав" and "don't" are one word each. An apostrophe at a word's edge, or beside a digit, ends the
  word as any other mark does ("'tis", "players'", "5'10"), and so does a hyphen. What was wrong: a name with an
  apostrophe was cut at it, so the name's first letter stood as a word of its own and was searched for as the name.
  The three marks are not folded here; a caller that compares words folds them
  (`lily/Features/Coaches/Models/WrittenName.swift:WrittenName.folded`)
  [`lily/Core/Foundation/String+Word.swift:StringProtocol.isInAWord(at:)`].

- **2026-12-26.** `String.trimmed` drops from both ends every scalar in `AppConfig.Texts.padding` (what Laurel's
  `Texts.stripped` drops) and nothing inside; a text that needs no trimming is returned as it is; a text of
  padding alone is `""` [`lily/Core/Foundation/String+Trimming.swift:String.trimmed`,
  `lily/Core/Foundation/String+Trimming.swift:Unicode.Scalar.isPadding`].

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
- `words` (2026-12-18, the fixes before the merge) has no suite under `lilyTests/Foundation`: it is pinned beside its
  caller, `lilyTests/Coaches/WrittenNameTests.swift`, `aTextsWordsAreItsRunsOfLettersAndDigits` ("Anna-Maria's 2
  rackets: être là, Іване!" is eight words (seven since the same day, after the last review, "Maria's" being one); the
  empty text and one of punctuation alone have none). The gate: the merge gate of 2026-12-18. Since the same day the
  case's second text holds an apostrophe at a word's edge, beside a digit and inside a name, and the case pins the
  three marks of `Character.isApostrophe`; through the name, `aNameWithAnApostropheIsOneName` and
  `theLettersAroundAnApostropheNameNobody`.
- `String.sha256Hex` (2026-12-25) has no suite of its own: `PushSessionEndTests.theMarkNamesNoAccount` reads it
  back, and the owed sign-out's and the photo cache's suites (`CognitoAuthServiceOwedSignOutTests`,
  `PhotoCacheAndLoaderTests`) pass unchanged over it.

- **2026-12-26**, under `./scripts/ci.sh unit`: `lilyTests/Validation/TextRulesOracleTests.swift`
  (`everyScalarIsTrimmedExactlyWhereTheBackendStripsIt`: every code point against the table Laurel's compiled
  classes printed), `lilyTests/Validation/NameRuleTests.swift` (`trimmedDropsWhatShowsNothingAtBothEndsAndNothingInside`,
  `trimmedKeepsEmojiWhole`, `aTextThatNeedsNoTrimmingIsAnsweredAsItIs`).

- **2026-12-26, the low bucket (T3).** `Sequence<UInt8>.hexString`: the bytes in lower-case hex, read by `String.sha256Hex`,
  the device token and the mock's user id [`lily/Core/Foundation/Sequence+Hex.swift:Sequence.hexString`]. Test
  (unrun): `SequenceHexTests`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `String.asFileName`: the text itself when it is 1 to `AppConfig.PlainName.maxLength` scalars of
  `AppConfig.PlainName.characters`, else its `sha256Hex`; a name read off the wire can never leave the
  directory it is appended to [`lily/Core/Foundation/String+FileName.swift:String.asFileName`]. Tests (unrun):
  `lilyTests/Foundation/StringFileNameTests.swift` (3).
