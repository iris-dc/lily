# Validation

Source: `lily/Core/Validation/`

## Overview

Client-side checks that mirror what the backend refuses, so a draft that passes here is never a 400 there: the email and
password rules used before credentials leave the device, the UTF-16 length the backend's `@Size` counts, the code-point
length Laurel's display-name rule counts, a small collection helper that names the first wrong field of a form
section, and, since 2026-12-11 (Phase 2), the whole-text match a link's token or id is judged by
(`String.matchesWhole(_:)`). Everything is `nonisolated` and pure.

## Interface

- `nonisolated enum CredentialsValidator`: `static func isValidEmail(_ email: String) -> Bool`,
  `static func isValidPassword(_ password: String) -> Bool`; since 2026-12-24 the nested
  `enum PasswordFault: Equatable, Sendable` (`.tooShort`, `.edgeWhitespace`, `.tooLong`) and
  `static func passwordFault(in password: String) -> PasswordFault?`
  [`lily/Core/Validation/CredentialsValidator.swift:CredentialsValidator`].
- `nonisolated extension String`: `var wireLength: Int`, `func prefix(wireLength maxLength: Int) -> String`
  [`lily/Core/Validation/String+WireLength.swift:String.wireLength`, `String+WireLength.swift:String.prefix(wireLength:)`].
- `nonisolated extension String?`: `var wireLength: Int` [`lily/Core/Validation/String+WireLength.swift:Optional<String>.wireLength`].
- `nonisolated extension String`: `var codePointCount: Int`, `func prefix(codePoints maxLength: Int) -> String`
  [`lily/Core/Validation/String+CodePoints.swift:String.codePointCount`, `String+CodePoints.swift:String.prefix(codePoints:)`].
- `nonisolated extension Collection where Element: Equatable`: `func first(of candidates: [Element]) -> Element?`,
  `func first(of candidates: Element...) -> Element?` [`lily/Core/Validation/Collection+FirstOf.swift:Collection.first(of:)`].
- `nonisolated extension String` (2026-12-11, Phase 2): `func matchesWhole(_ pattern: String) -> Bool`
  [`lily/Core/Validation/String+WholeMatch.swift:String.matchesWhole(_:)`].
- **2026-12-23.** `nonisolated struct InstantWindow: Equatable, Sendable` (`past`, `future`): `static let forms`
  (`AppConfig.TimeWindow.past`, `.future`), `static let backend` (`.backendPast`, `.backendFuture`),
  `func earliest(now:) -> Date`, `func latest(now:) -> Date`, `func admits(_ instant: Date, now: Date) -> Bool`,
  `func admits(_ instant: Date?, keeping stored: Date?, now: Date) -> Bool`,
  `static func isSameSecond(_:_:) -> Bool` [`lily/Core/Validation/InstantWindow.swift:InstantWindow`].

- **2026-12-24.** `InstantWindow.isKept(_ instant: Date, stored: Date?) -> Bool` and
  `func pickerEarliest(now: Date) -> Date` [`lily/Core/Validation/InstantWindow.swift:InstantWindow`].

- **2026-12-26.** `String.showsNothing: Bool`, `String.breaksItsLine: Bool`, `String.asName: String`,
  `String.nonBlankName: String?`; `Unicode.Scalar.breaksALine`, `Unicode.Scalar.showsNothing`
  [`lily/Core/Validation/String+Name.swift:String.asName`].

## Invariants

- `isValidEmail` trims the input (`String.trimmed`, `lily/Core/Foundation`) and then requires: no whitespace or
  newline anywhere; exactly one `@`, not at the start; a local part whose `wireLength` is at most
  `AppConfig.Auth.emailLocalPartMaxLength`; a domain containing a `.` that is neither its first nor its last
  character. This mirrors Laurel's `@Email`; Cognito stays the authority for sign-in
  [`CredentialsValidator.swift:CredentialsValidator.isValidEmail(_:)`].
- `isValidPassword` is `passwordFault(in:) == nil` (2026-12-24, review B 3; it was the length alone). The rule
  is the pool's own, so a password that passes is not one it refuses unseen. `passwordFault(in:)` answers the
  first thing wrong, in this order: `.edgeWhitespace` when the first or the last Unicode scalar is white space
  as the pool reads it, the ASCII kind (`AppConfig.Auth.passwordEdgeWhitespace`: space, tab, line feed, vertical
  tab, form feed, carriage return; any other character may begin or end a password, a no-break space included,
  since the rule gates the sign-in step too and must not lock out a password the pool took; the
  pool takes spaces inside a password only); `.tooLong` when `wireLength` is over
  `AppConfig.Auth.maximumPasswordLength` (256, counted in UTF-16 units as the backend's lengths are: the pool
  does not say which unit it counts, and a password it still refuses reads "Choose another password");
  `.tooShort` when `count` is under `AppConfig.Auth.minimumPasswordLength` (8, rose's policy, which asks
  for no character classes); `nil` otherwise. Nothing typed is `.tooShort`
  [`CredentialsValidator.swift:CredentialsValidator.passwordFault(in:)`,
  `CredentialsValidator.swift:CredentialsValidator.isValidPassword(_:)`]. Pinned by
  `CredentialsValidatorTests.aPasswordThePoolWouldRefuseUnseenIsRefusedHere`.
- `wireLength` is `utf16.count`, the unit Java's `String.length()` and Bean Validation's `@Size` count, so an emoji
  counts two here as it does there; `nil` counts 0
  [`String+WireLength.swift:String.wireLength`, `String+WireLength.swift:Optional<String>.wireLength`].
- `prefix(wireLength:)` keeps the longest prefix of whole `Character`s whose UTF-16 total stays within the cap, so a
  cut never splits an emoji and never exceeds the backend's limit [`String+WireLength.swift:String.prefix(wireLength:)`].
- `codePointCount` is `unicodeScalars.count`, the unit Laurel's `codePointCount` uses for a display name, so an emoji
  is one here where `wireLength` counts two; `prefix(codePoints:)` keeps the first `maxLength` scalars, never cutting
  inside one [`String+CodePoints.swift:String.codePointCount`, `String+CodePoints.swift:String.prefix(codePoints:)`].
- `first(of:)` is ordered by the candidates, not by the collection: it answers the first candidate the collection
  contains [`Collection+FirstOf.swift:Collection.first(of:)`].
- `matchesWhole(_:)` (2026-12-11, Phase 2) reads `pattern` as a regular expression and is true only when the range
  it first matches is the whole text (`range(of: pattern, options: .regularExpression) == startIndex..<endIndex`).
  The pattern's anchors are not relied on: `$` alone matches before a line break that ends the text, so `"abc\n"`
  does not pass `^[a-z]{3}$` here, and a pattern without anchors still has to cover the whole text. Its callers
  are the two kinds of link on the app's associated domain, each with a pattern from
  `lily/Config`: `GroupChatInviteLink.isToken(_:)` with `AppConfig.InviteLinks.tokenPattern`
  (`lily/Features/GroupChats/Models/GroupChatInviteLink.swift:GroupChatInviteLink`, which held the same comparison
  itself until then) and `CoachShareLink.isCoachID(_:)` with `AppConfig.CoachLinks.coachIDPattern`
  (`lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink`)
  [`String+WholeMatch.swift:String.matchesWhole(_:)`].
- **2026-12-23.** `InstantWindow.admits(_:now:)` is `earliest(now:) <= instant <= latest(now:)`, both ends in,
  as Laurel's `TimeWindowProperties.admits`. `admits(_:keeping:now:)` passes an absent instant and one that is
  the stored one at the second (`isSameSecond`: both floored to whole seconds, as the backend stores them),
  whatever its distance (narrowed 2026-12-24, the entry below: only while the stored one lies from 2020 to
  2100); any other is judged by `admits(_:now:)`
  [`lily/Core/Validation/InstantWindow.swift:InstantWindow.admits`]. Callers: the forms' drafts with `.forms`
  (`EventDraft`, `TournamentDraft`, `MatchScheduleDraft`, `MatchSchedule.proposal`), the mocks with `.backend`
  (`MockEventRepository`, `MockTournamentRepository`).

- **2026-12-24, the kept range (narrows the entry of 2026-12-23).** A stored instant sent back is kept only
  when the stored one lies in `AppConfig.TimeWindow.keptFrom ... keptUntil`, both ends in, and the instant is on
  its second: `isKept(_:stored:)`, which `admits(_:keeping:now:)` asks before the window, as Laurel's
  `TimeWindowProperties.keeps` is asked. One stored outside the range is judged as a new instant
  [`lily/Core/Validation/InstantWindow.swift:InstantWindow.isKept`]. `pickerEarliest(now:)` is
  `earliest(now:) + AppConfig.TimeWindow.pickerMargin`: where a picker for an instant that may lie in the past
  begins, so its first time passes a check made minutes later.

- **2026-12-25** (XA-03). `CredentialsValidator.isValidEmail` reads the trimmed address scalar by scalar: no white
  space; exactly one `@`; a local part of at most `AppConfig.Auth.emailLocalPartMaxLength` UTF-16 units made of
  atoms between single dots, none empty, each scalar an ASCII letter or digit, one of `emailAtomMarks`, a
  hyphen, or within `emailWideScalars`; a domain of at most `emailDomainMaxLength` units with at least two
  labels between single dots, none empty or over `emailLabelMaxLength`, the same scalars with a hyphen never
  first or last. That is Hibernate Validator's rule for `@Email` less three things it takes and the app refuses
  on purpose (white space inside quotes, a quoted local part, a domain without a dot or in brackets). This
  supersedes "an address that passes here is never a 400 at the contact form" as it stood: what only the
  backend's IDNA tables decide of a label outside ASCII is not judged here
  (`lily/Core/Validation/CredentialsValidator.swift:CredentialsValidator.isValidEmail`).

- **2026-12-26.** `asName` drops every scalar in `AppConfig.Texts.lineBreakers`, trims the ends (`trimmed`) and answers
  `""` for a name that shows nothing; a scalar shows nothing when its general category is Zs, Zl, Zp, Cc, Cf,
  Mn or Me, or it is in `AppConfig.Texts.blanks`. A joiner inside an emoji, a variation selector after a
  letter and a zero-width space inside a name stay [`lily/Core/Validation/String+Name.swift:String.asName`,
  `lily/Core/Validation/String+Name.swift:Unicode.Scalar.showsNothing`].

## Side Effects

- None (pure functions).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Validation`)
- `lilyTests/Validation/WholeMatchTests.swift` (suite `WholeMatchTests`, 2026-12-11, Phase 2):
  `theWholeTextMustMatch` (a longer, a shorter, an empty and a padded text are refused),
  `aTrailingLineBreakIsNoPartOfAMatch` and `aPatternWithoutAnchorsStillHasToCoverTheWholeText`. Through its callers:
  `GroupChatInviteLinkTests.aTokenIsTwentyTwoBase64URLCharactersAndNothingMore`
  (`lilyTests/GroupChats/GroupChatInviteLinkTests.swift`) and `CoachShareLinkTests.aTrailingLineBreakIsNoPartOfAnId`
  (`lilyTests/Coaches/CoachShareLinkTests.swift`).
- **2026-12-23.** `lilyTests/Validation/InstantWindowTests` (five cases: Laurel's two values, the forms inside
  them, the ends in and a second past out, the kept instant, the comparison at the second).

- **2026-12-24.** `InstantWindowTests.aStoredInstantOutsideTheKeptRangeIsNotKept`,
  `aPickerBeginsALittleInsideTheFormsWindow`.

- **2026-12-25.** `CredentialsValidatorTests` (`refusesWhatTheBackendsValidatorRefuses`, 32 addresses each put to
  Hibernate Validator 9.1.3's `AbstractEmailValidator`; `acceptsWhatTheBackendsValidatorTakes`, 21;
  `refusesWhatOnlyAMailServerWouldWrite`, 5; `aDomainIsCappedAsTheBackendCapsIt`,
  `aLocalPartIsCappedAtSixtyFourUnitsAsTheBackendCountsThem`).

- **2026-12-26**, under `./scripts/ci.sh unit`: `lilyTests/Validation/TextRulesOracleTests.swift` (4; every scalar
  against Laurel's three tables, U+1171E excepted by name: a nonspacing mark in Unicode 15.0, a spacing one on
  the device), `lilyTests/Validation/NameRuleTests.swift` (12). Not proven here: Laurel's answer on the wire.
