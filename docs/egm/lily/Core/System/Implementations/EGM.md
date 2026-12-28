# System Implementations

Source: `lily/Core/System/Implementations/`

## Overview

The UIKit conformer of `Pasteboard` (`../Interfaces/EGM.md`) and, since 2026-12-11, the conformer of
`CalendarEditing` (same contract) over EventKitUI's own event editor.

## Interface

- `final class SystemPasteboard: Pasteboard` (main-actor; imports UIKit): `func copy(_ text: String)`
  [`lily/Core/System/Implementations/SystemPasteboard.swift:SystemPasteboard`].
- `struct SystemCalendarEditor: CalendarEditing` (2026-12-11; main-actor; imports CoreLocation, EventKit,
  EventKitUI, SwiftUI and UIKit): `let logger: any Logging`; `func editor(for draft: CalendarDraft) -> some View`
  [`lily/Core/System/Implementations/SystemCalendarEditor.swift:SystemCalendarEditor`,
  `SystemCalendarEditor.swift:SystemCalendarEditor.editor(for:)`]. The view it answers was file-private until
  2026-12-13 and is internal since, with `static func event(from draft: CalendarDraft, in store: EKEventStore) ->
  EKEvent` internal too, so a unit test builds the event without the controller:
  `CalendarEventEditor: UIViewControllerRepresentable` over `EKEventEditViewController`, with a `Coordinator`
  that is the controller's `EKEventEditViewDelegate`
  [`SystemCalendarEditor.swift:CalendarEventEditor`]. The app makes it in one place,
  `lily/App/AppDependencies+Sessions.swift:AppDependencies.calendarEditor`.

## Invariants

- `copy` assigns the text whole to `UIPasteboard.general.string`; nothing is transformed
  [`SystemPasteboard.swift:SystemPasteboard.copy(_:)`].
- `SystemCalendarEditor` (2026-12-11) asks for no calendar access and the app declares no calendar usage key
  (none among the `INFOPLIST_KEY_*` settings, none in `lily-Info.plist`): the editor is the system's own,
  hosted outside the app's process. Each editor is made with an `EKEventStore` of its own, which the app never
  reads from and never requests access to; the event it is handed is a new `EKEvent` of that store, and only
  the editor's own Add saves it [`SystemCalendarEditor.swift:CalendarEventEditor.makeUIViewController(context:)`].
- The event is filled in from the draft once, when the controller is made: `title`, `startDate`, `endDate`,
  `timeZone`, the place by name as `location` and as an `EKStructuredLocation` titled with that name whose
  `geoLocation` is the draft's coordinate, which gives the calendar its map (since 2026-12-13 only where the draft
  carries both a name and a coordinate: a draft without a place makes an event with neither `location` nor
  `structuredLocation`). `updateUIViewController` does
  nothing, so a draft that changes under an editor that is up does not refill it
  [`SystemCalendarEditor.swift:CalendarEventEditor.event(from:in:)`].
- The editor's view ignores the safe area and is `interactiveDismissDisabled()`: a swipe would lower the sheet
  round the editor, past its own question about what was typed, so the sheet goes down by the editor's Add and
  Cancel alone. The delegate lowers it: `eventEditViewController(_:didCompleteWith:)` calls the environment's
  `dismiss`, since the system leaves that to whoever presented the controller
  [`SystemCalendarEditor.swift:SystemCalendarEditor.editor(for:)`,
  `SystemCalendarEditor.swift:CalendarEventEditor.Coordinator`].

## Side Effects

- Writes the system-wide general pasteboard [`SystemPasteboard.swift:SystemPasteboard.copy(_:)`].
- `SystemCalendarEditor` (2026-12-11) puts the system's event editor on screen; what the user saves there goes
  into their calendar by the system's hand, not the app's. It logs one line under `.ui` at info when the editor
  closes, "Calendar editor closed, the event saved" for `.saved` and "Calendar editor closed, nothing saved" for
  any other outcome; the line carries no title, place or time
  [`SystemCalendarEditor.swift:CalendarEventEditor.Coordinator`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/System`)
- `SystemCalendarEditor` had no unit test until 2026-12-13: it is EventKitUI's controller in a representable.
  Since then the event it opens on is pinned without the controller, by `CalendarEventEditorTests`
  (`lilyTests/System/CalendarEventEditorTests.swift`, over `CalendarEventEditor.event(from:in:)` and an
  `EKEventStore` nothing is saved to): `aDraftWithoutAPlaceMakesAnEventWithoutOne` (no `location`, no
  `structuredLocation`; the title, the times and the zone as the draft's) and
  `aDraftWithAPlaceMakesAnEventAtItsSpot` (the name as `location` and as the structured location's title, its
  `geoLocation` the draft's coordinate). No run of the suite is recorded here. The
  draft it is filled in from is pinned where it is built (`../Models/EGM.md`). On a simulator
  `LilyCoachBookingTests.testAConfirmedSessionsPageShowsThePlaceTheActionsAndWhereItStandsAndIsCancelledThere`
  (`lilyUITests/LilyCoachBookingTests+Session.swift`, `./scripts/ci.sh ui`) asserts only that a confirmed
  session's page offers the calendar button (`session-action-calendar`); no test taps it, so the editor
  coming up without a permission prompt, its filled-in fields, the refused swipe and the log line are pinned
  by no test.

### The follow-up after the merge, 2026-12-26 (part 11)

- `SystemPasteboard.copy(secret:for:)` sets one plain-text item (the type `string` writes) with `.localOnly`
  and an `.expirationDate` of now plus the lifetime
  [`lily/Core/System/Implementations/SystemPasteboard.swift:SystemPasteboard.copy(secret:for:)`]. Not verified
  on a device that such an item pastes wherever `copy(_:)`'s did.
