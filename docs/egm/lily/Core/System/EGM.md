# System

Source: `lily/Core/System/`

## Overview

Thin wrappers over Foundation and UIKit system services: a seam over the clipboard (`Interfaces/`, `Implementations/`)
and three `nonisolated` extensions used across features: the next full hour of a calendar, a file removal that treats
a missing file as nothing to do, and the minute, the hour and the day a fixture, a session's length or a config
value is built from. Since 2026-12-11 also a seam over the system's calendar editor (`Interfaces/`,
`Implementations/`) with the value the editor is filled in from (`Models/`): a session's page offers "Add to
calendar" through it, and the app asks for no calendar access. Since 2026-12-22 also `LRUFiles`, the file work of a
cache directory whose least recently used files go first: it was the generic half of the chat's
`AttachmentCacheFiles` (`lily/Features/Chat/Implementations/DiskAttachmentCache.swift`) and is shared with the photo
cache (`lily/Core/Media/Implementations/DiskPhotoCache.swift`).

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
- `nonisolated enum LRUFiles` (2026-12-22): `struct Eviction: Sendable { let removed: Int; let removedBytes: Int;
  let failed: Int }`; `struct Entry { let url: URL; let size: Int; let usedAt: Date }`;
  `static func write(_ data: Data, to url: URL, usedAt: Date) throws`;
  `static func copy(_ source: URL, to url: URL, usedAt: Date) throws`; `static func touch(_ url: URL, usedAt: Date)`;
  `static func evict(in directory: URL, limitBytes: Int) -> Eviction`;
  `static func evict(_ listing: [Entry], limitBytes: Int) -> Eviction`;
  `static func cachedFiles(in directory: URL) -> [Entry]` [`lily/Core/System/LRUFiles.swift:LRUFiles`].

- **2026-12-24.** `nonisolated enum RoundedWait: Equatable, Sendable` (`.moment`, `.minute`, `.minutes(Int)`,
  `.hour`, `.hours(Int)`, `.tomorrow`), `init(seconds: TimeInterval)` [`lily/Core/System/RoundedWait.swift:RoundedWait`].

- **2026-12-24, the last polish.** `ClosedRange.holding(_ value: Bound) -> ClosedRange<Bound>` (`nonisolated`): the range widened to the
  value [`lily/Core/System/ClosedRange+Holding.swift:ClosedRange.holding`].

## Invariants

- `nextFullHour(after:)` takes `dateInterval(of: .hour, for: date)` in the calendar's own zone: a date exactly on the
  hour is returned unchanged (`hour.start == date`), anything past it rounds up to `hour.end`; when no interval can be
  computed the input is returned [`Calendar+NextFullHour.swift:Calendar.nextFullHour(after:)`].
- `removeItemIfPresent(at:)` returns without error when `fileExists(atPath: url.path())` is false; a removal the file
  system refuses still throws [`FileManager+RemoveIfPresent.swift:FileManager.removeItemIfPresent(at:)`].
- `LRUFiles`: a file's "last used" is its modification date, set on every store and bumped by `touch` on every
  hit (the file system's access date is not kept reliably); a date the file system will not take fails neither a
  hit nor a store. `write` and `copy` make the directory on the way and put the file in place of whatever was
  there. `cachedFiles(in:)` lists the directory least recently used first, a file without a size counting as zero
  bytes and one without a date as the oldest. `evict` removes from the oldest on until the total is within
  `limitBytes`: a file that will not go counts as `failed` and keeps its bytes in the total, so one stuck file
  neither stops the sweep nor passes for gone; a file already gone (a concurrent sweep, the system purging
  `Caches/`) comes off the total and counts as neither. It is free of any actor, so a cache runs it on a detached
  task [`LRUFiles.swift:LRUFiles.write(_:to:usedAt:)`, `LRUFiles.copy(_:to:usedAt:)`, `LRUFiles.touch(_:usedAt:)`,
  `LRUFiles.cachedFiles(in:)`, `LRUFiles.evict(_:limitBytes:)`].

- **2026-12-24.** `RoundedWait(seconds:)` never names less than the wait above a minute: up to
  `AppConfig.Waits.moment` a moment, up to `aMinute` a minute, then whole minutes rounded up (each one up to
  `countedMinutes`, the next multiple of `minuteStep` up to `mostMinutes`), an hour up to `anHour`, whole hours
  rounded up to `mostHours`, and tomorrow beyond [`lily/Core/System/RoundedWait.swift:RoundedWait.init`].

- **2026-12-24, the last polish.** `RoundedWait(seconds:)` is total: a value that is not greater than `AppConfig.Waits.moment` (zero, a
  negative, minus infinity, NaN) is `.moment`, a value past the last counted hour (infinity included) is
  `.tomorrow`, and only a value inside the counted steps is converted to an integer
  [`lily/Core/System/RoundedWait.swift:RoundedWait.init`]. `holding(_:)` answers the range itself for a value
  inside it and moves the nearer end to a value outside [`lily/Core/System/ClosedRange+Holding.swift:ClosedRange.holding`].
- **2026-12-26 (part 11).** `LRUFiles.touch` and the eviction's "is it still there" ask the file system by
  `url.path(percentEncoded: false)` (read through `URL.diskPath` since the two steps were merged, 2026-12-26), so a
  folder whose path needs encoding as a URL is served like any other
  [`lily/Core/System/LRUFiles.swift:touch(_:usedAt:)`].

## Side Effects

- `removeItemIfPresent` deletes the item at `url` from disk [`FileManager+RemoveIfPresent.swift:FileManager.removeItemIfPresent(at:)`].
- `nextFullHour` is pure; `minute`, `hour` and `day` are constants.
- `LRUFiles` creates directories, writes, copies, re-dates and removes files under the directory it is given; no
  logging of its own (the cache that calls it logs what `Eviction` counts) [`LRUFiles.swift:LRUFiles`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/System`:
  `CalendarNextFullHourTests`, `FileManagerRemoveIfPresentTests`, `TimeIntervalUnitsTests`)
- The calendar editor had no suite there until 2026-12-13; since then `CalendarEventEditorTests` pins the event
  the editor opens on, with a place and without one (`CalendarDraft`'s place is optional since that date). What
  else is pinned, and what is not, is in the children's contracts.
- `LRUFiles` (2026-12-22) has no suite under `lilyTests/System`: it is pinned through the two caches that run it,
  `lilyTests/Chat/DiskAttachmentCacheFailureTests` (a listing and a sweep with a file that will not go, a write
  that re-dates) with the chat's other disk-cache suites, and `lilyTests/Media/PhotoCacheAndLoaderTests`
  (`theLeastRecentlyUsedFilesGoOnceTheBudgetIsSpent`).

- **2026-12-24.** `lilyTests/System/RoundedWaitTests`.

- **2026-12-24, the last polish.** `RoundedWaitTests.everyNumberAnswersAStep`, `.aMomentIsNotAMinuteInUkrainian`; `ClosedRangeHoldingTests`.
- 2026-12-26 (part 11): `DiskAttachmentCachePathTests.aHitInSuchAFolderCountsAsAUse`.
- **2026-12-26, the low bucket (T3).** `URL.diskPath` is `path(percentEncoded: false)`, what `FileManager`'s path calls take;
  `removeItemIfPresent(at:)`, `LRUFiles.touch(_:usedAt:)` and `LRUFiles.evict(_:limitBytes:)` read it
  [`lily/Core/System/URL+DiskPath.swift:URL.diskPath`]. Tests (unrun):
  `FileManagerRemoveIfPresentTests.aPathWithASpaceAndAnUmlautIsRemoved`, `LRUFilesTests` (2).

### The follow-up after the merge, 2026-12-26 (part 11)

- `LRUFileStore` (`final class`, `init(directory:limitBytes:name:logger:now:)`): the files of one cache
  directory over `LRUFiles`. `hit(_:)` answers the address when a file lies there and notes the use;
  `write(_:to:)` and `copy(_:to:)` store on a detached task and are followed by `evict()`, which logs
  "<name> evicted N files (B B)" at info and "<name> could not evict N files" at warning
  [`lily/Core/System/LRUFileStore.swift:LRUFileStore.evict`]. Held by `DiskPhotoCache` and `DiskAttachmentCache`;
  no suite of its own, it is pinned through the two caches' suites.
- `Pasteboard.copy(secret:for:)`: see `Interfaces` and `Implementations`.
