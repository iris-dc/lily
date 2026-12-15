# System Models

Source: `lily/Core/System/Models/`

## Overview

What the system's calendar editor is filled in with for a new event (2026-12-11): a plain value, so the screen that
offers "Add to calendar" and the model that builds the event's facts name no EventKit type. The seam that takes it is
`CalendarEditing` (`../Interfaces/EGM.md`), its conformer `SystemCalendarEditor` (`../Implementations/EGM.md`).

## Interface

- `CalendarDraft` (`lily/Core/System/Models/CalendarDraft.swift:CalendarDraft`): `nonisolated struct: Hashable,
  Sendable`; `title: String`; `locationName: String?` (the place by name); `coordinate: Coordinate?` (its spot, for the
  calendar's map and travel time; `lily/Core/Location/Models/Coordinate.swift:Coordinate`; both optional since
  2026-12-13 and absent where the event has no place, until then `String` and `Coordinate`); `start: Date`;
  `end: Date`; `timeZone: TimeZone` (the zone the event is kept in). All `let`; the memberwise initializer is the
  only one.

## Invariants

- The draft judges nothing: it holds what its maker gives it, and nothing checks that `end` follows `start` or that
  the name is not empty (`CalendarDraft.swift:CalendarDraft`).
- `timeZone` is meant to be the place's own zone, so the event reads right on a device elsewhere. The session
  page's maker, `Booking.calendarDraft(for:)` (`lily/Features/Coaches/Models/SessionCalendarDraft.swift`), passes
  the coach's zone with the session's start and end, the coach's venue by name and its coordinate (since
  2026-12-13 `venue?.name` and `venue?.coordinate`: a session whose coach named no venue is an event without a
  place, since the spot alone is the centre of the coach's area; until then always the place and its coordinate),
  and a title that names the offer and the other person of the booking for the side that asks. A second maker
  stands in the conversation since 2026-12-11, `BookingRef.calendarDraft(with:in:)`
  (`lily/Features/Chat/Models/BookingRef+Update.swift`), which answers no draft at all for a row without a place
  and keeps the event in the device's zone.
- The user saves or discards the event in the system's editor; the app keeps no draft and learns nothing of what
  was saved beyond the editor's outcome (`../Implementations/EGM.md`).

## Side Effects

- None; a value type.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). No suite under `lilyTests/System` builds a draft; it is
  pinned where it is made, under `lilyTests/Coaches`:
  `SessionActionTests.theCalendarDraftIsTheSessionAtItsPlaceInTheCoachsZone` (the title for either side, the place
  and its coordinate, the start and the end, the coach's zone) and
  `SessionPageWriteTests.theCalendarDraftIsTheSessionOnScreen` (what a session's page hands to the editor).
- Since 2026-12-13 a draft without a place is pinned on both sides of the seam:
  `SessionVenueTests.theCalendarEventOfASessionWithoutAVenueHasNoPlace` (`lilyTests/Coaches/SessionVenueTests.swift`:
  what a session without a venue hands over) and `CalendarEventEditorTests`
  (`lilyTests/System/CalendarEventEditorTests.swift`: what the editor makes of a draft with and without a place,
  `../Implementations/EGM.md`). No run of either is recorded here.
