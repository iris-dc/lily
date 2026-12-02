# Foundation

Source: `lily/Core/Foundation/`

## Overview

How every typed field is read: two `nonisolated` extensions, on `String` and on `String?`, that trim surrounding
whitespace and newlines and collapse blank input to `nil`; and (2026-12-02) how a long token is shown so it wraps
wherever the line ends. Two files, Foundation only.

## Interface

- `String.trimmed: String` (`lily/Core/Foundation/String+Trimming.swift:String.trimmed`): the receiver with leading and
  trailing `.whitespacesAndNewlines` removed.
- `String.nonBlankTrimmed: String?` (`lily/Core/Foundation/String+Trimming.swift:String.nonBlankTrimmed`): `trimmed`, or
  `nil` when that is empty.
- `String?.trimmed: String` (`lily/Core/Foundation/String+Trimming.swift:String?.trimmed`): `self?.trimmed ?? ""`.
- `String?.nonBlankTrimmed: String?` (`lily/Core/Foundation/String+Trimming.swift:String?.nonBlankTrimmed`): `self?.nonBlankTrimmed`.
- `String.breakingAnywhere: String` (`lily/Core/Foundation/String+Breaks.swift:String.breakingAnywhere`, 2026-12-02):
  the text with a zero-width space (U+200B) between its characters; for display only.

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
  `lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:loaded`).

## Side Effects

- None.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Foundation`).
- `lilyTests/Foundation/StringBreaksTests.aBreakMayFallBetweenAnyTwoCharacters`.
