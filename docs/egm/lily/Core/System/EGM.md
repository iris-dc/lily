# System

Source: `lily/Core/System/`

## Overview

Thin wrappers over Foundation and UIKit system services: a seam over the clipboard (`Interfaces/`, `Implementations/`)
and three `nonisolated` extensions used across features: the next full hour of a calendar, a file removal that treats
a missing file as nothing to do, and the minute, the hour and the day a fixture, a session's length or a config
value is built from. Since 2026-12-11 also a seam over the system's calendar editor (`Interfaces/`,
`Implementations/`) with the value the editor is filled in from (`Models/`): a session's page offers "Add to
calendar" through it, and the app asks for no calendar access.

## Interface

- Children: [Interfaces](./Interfaces/EGM.md) (`Pasteboard`; `CalendarEditing`, 2026-12-11),
  [Implementations](./Implementations/EGM.md) (`SystemPasteboard`; `SystemCalendarEditor`, 2026-12-11),
  [Models](./Models/EGM.md) (`CalendarDraft`, 2026-12-11).
- `nonisolated extension Calendar { func nextFullHour(after date: Date) -> Date }`
  [`lily/Core/System/Calendar+NextFullHour.swift:Calendar.nextFullHour(after:)`].
- `nonisolated extension FileManager { func removeItemIfPresent(at url: URL) throws }`
  [`lily/Core/System/FileManager+RemoveIfPresent.swift:FileManager.removeItemIfPresent(at:)`].
- `nonisolated extension TimeInterval { static let minute: TimeInterval = 60; static let hour: TimeInterval = 3600;
  static let day: TimeInterval = 86_400 }` (`minute` since 2026-12-06, for a coaching session's length)
  [`lily/Core/System/TimeInterval+Units.swift:TimeInterval.hour`].

## Invariants

- `nextFullHour(after:)` takes `dateInterval(of: .hour, for: date)` in the calendar's own zone: a date exactly on the
  hour is returned unchanged (`hour.start == date`), anything past it rounds up to `hour.end`; when no interval can be
  computed the input is returned [`Calendar+NextFullHour.swift:Calendar.nextFullHour(after:)`].
- `removeItemIfPresent(at:)` returns without error when `fileExists(atPath: url.path())` is false; a removal the file
  system refuses still throws [`FileManager+RemoveIfPresent.swift:FileManager.removeItemIfPresent(at:)`].

## Side Effects

- `removeItemIfPresent` deletes the item at `url` from disk [`FileManager+RemoveIfPresent.swift:FileManager.removeItemIfPresent(at:)`].
- `nextFullHour` is pure; `minute`, `hour` and `day` are constants.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/System`:
  `CalendarNextFullHourTests`, `FileManagerRemoveIfPresentTests`, `TimeIntervalUnitsTests`)
- The calendar editor had no suite there until 2026-12-13; since then `CalendarEventEditorTests` pins the event
  the editor opens on, with a place and without one (`CalendarDraft`'s place is optional since that date). What
  else is pinned, and what is not, is in the children's contracts.
