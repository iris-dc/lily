# System Interfaces

Source: `lily/Core/System/Interfaces/`

## Overview

The seam over the system clipboard, so a view model that offers "Copy" is testable without `UIPasteboard`.
`SystemPasteboard` (`../Implementations/EGM.md`) is the conformer. Since 2026-12-11 also the seam over the system's
calendar editor, so a screen that offers "Add to calendar" names no EventKit type; `SystemCalendarEditor`
(`../Implementations/EGM.md`) is the conformer.

## Interface

- `protocol Pasteboard` (main-actor under the app target's default): `func copy(_ text: String)`
  [`lily/Core/System/Interfaces/Pasteboard.swift:Pasteboard`].
- `protocol CalendarEditing` (2026-12-11; main-actor under the app target's default; imports SwiftUI):
  `associatedtype Editor: View`; `func editor(for draft: CalendarDraft) -> Editor`
  [`lily/Core/System/Interfaces/CalendarEditing.swift:CalendarEditing`,
  `CalendarEditing.swift:CalendarEditing.editor(for:)`]. `CalendarDraft` is `../Models/EGM.md`.

## Invariants

- None beyond the signature for `Pasteboard`.
- `CalendarEditing.editor(for:)` (2026-12-11) answers a view for a new event filled in from `draft`, to be
  presented as a sheet; the editor lowers that sheet itself once the user saves or cancels, so the presenter
  keeps only the flag that raised it. The protocol has an associated type, so a holder names it as
  `some CalendarEditing`, as the composition root does (`lily/App/AppDependencies+Sessions.swift:AppDependencies.calendarEditor`).
  Its one user is a session's page, which presents the editor as its one sheet
  (`lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView`)
  [`CalendarEditing.swift:CalendarEditing.editor(for:)`].

## Side Effects

- None (protocol declarations only).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/System`)
- `CalendarEditing` has no double under `lilyTests/Support` and no suite (2026-12-11): the view model that
  offers the calendar hands out the draft alone (`SessionPageViewModel.calendarDraft`), and the view asks the
  composition root for the editor.

### The follow-up after the merge, 2026-12-26 (part 11)

- `Pasteboard.copy(secret:for:)`: text that lets whoever holds it in; it stays on this device and leaves the
  clipboard after the lifetime [`lily/Core/System/Interfaces/Pasteboard.swift:Pasteboard.copy(secret:for:)`].
