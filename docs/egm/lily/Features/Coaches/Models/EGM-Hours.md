# Coaches: Models, part 2: dates and hours, slots, the week grid and the kept weeks

Source: `lily/Features/Coaches/Models/` (the files named below). One part of the directory's contract; the head
and the index of the parts are in [`EGM.md`](EGM.md).

The time values of coaching: a date and a time of day as the wire carries them, a coach's hours, the backend's
slot rules as a pure value, the answers of the slots and schedule routes, the week a page of starts draws, the
weeks such a page keeps, and the edits of the coach's own schedule that wait for their writes. Every conversion
between a date and an instant names its zone: the coach's for hours and overrides, the device's for a grid's
columns and rows. Nothing here asks the network or the clock: `now` is always passed in.

## Interface

- `lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay`: a date without a time, `yyyy-MM-dd` on the wire.
  - `lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.init(year:month:day:)`, `init(_:in:)`,
    `init(wireText:)`, `wireText`, `weekday`, `start(in:)`, `instant(at:in:)`, `moment(of:in:)`,
    `adding(days:)`, `days(until:)`.
  - `lily/Features/Coaches/Models/CalendarDay+QueryItems.swift:CalendarDay.rangeItems(days:)`: the `from` and
    `days` query of the slots and schedule routes.
- `lily/Features/Coaches/Models/ClockTime.swift:ClockTime`: a time of day, `"HH:mm"` on the wire, minutes from
  midnight here.
  - `lily/Features/Coaches/Models/ClockTime.swift:ClockTime.minutes`, `midnight`, `endOfDay`, `init(minutes:)`,
    `init(hour:minute:)`, `init(_:calendar:)`, `init(wireText:)`, `hour`, `minute`, `wireText`,
    `adding(minutes:)`, `isOn(step:)`.
- `lily/Features/Coaches/Models/HoursInterval.swift:HoursInterval`: one stretch of open hours on a day, `{from,
  to}` in the coach's zone: `isValid`, `contains(_:)`; on a list of them
  `lily/Features/Coaches/Models/HoursInterval.swift:merged`,
  `lily/Features/Coaches/Models/HoursInterval.swift:isOpen(at:)`,
  `lily/Features/Coaches/Models/HoursInterval.swift:toggling(_:step:)`.
- `lily/Features/Coaches/Models/HoursInterval.swift:WeeklyHours`: one rule of a coach's general availability:
  the same hours on each of `days`: `interval`, `isValid`; on a list of them
  `lily/Features/Coaches/Models/HoursInterval.swift:hours(onWeekday:)`,
  `lily/Features/Coaches/Models/HoursInterval.swift:availableDays`.
- `lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.clock(_:)`, `hours(from:to:)`,
  `weekdays(_:)`, `ago(_:relativeTo:)`, `ordinal(_:)`: how the coach's screens word hours, weekdays, how long
  ago and an ordinal.
- `lily/Features/Coaches/Models/CoachSlots.swift:CoachSlot`: a start inside a coach's hours for one offer, free
  or not; `canBeAskedFor(_:at:)`, `canBeProposed(_:at:)`.
- `lily/Features/Coaches/Models/CoachSlots.swift:CoachSlots`: the answer of `GET /api/coaches/{id}/slots` (and
  of a booking's move slots): `timeZone`, `stepMinutes`, `from`, `days`, `slots`.
- `lily/Features/Coaches/Models/CoachSlots.swift:ScheduleDay` and
  `lily/Features/Coaches/Models/CoachSlots.swift:CoachSchedule`: the answer of `GET /api/me/coach/schedule`:
  each date's effective hours, whether they are its own, and the pending and approved bookings in the range;
  `zone`, `day(_:)`, `lily/Features/Coaches/Models/WeekGrid.swift:CoachSchedule.toggling(_:)`,
  `lily/Features/Coaches/Models/PendingScheduleEdits.swift:CoachSchedule.replacing(_:)`.
- `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar`: the backend's slot rules as a pure value, for
  the mock and for anything that must agree with it.
  - `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.halfHours(from:minutes:stepMinutes:)`,
    `starts(in:on:zone:minutes:stepMinutes:)`, `isOverridden(_:)`, `hours(on:)`, `starts(on:minutes:)`,
    `isStart(_:minutes:)`, `isFree(_:minutes:now:)`, `isOpen(_:minutes:now:)`, `isUnheld(_:minutes:)`,
    `slots(from:days:minutes:now:)`, `nextFree(minutes:now:)`.
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekSpan`: seven consecutive days of the device's calendar:
  `init(containing:calendar:)`, `days`, `start`, `end`, `next`, `previous`, `contains(_:)`, `query(in:)`.
  - `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.hasPrevious(at:calendar:)`, `hasNext(at:)`,
    `pageable(at:calendar:)`, `choice(_:)`, `query(through:in:)`, `isOnAnotherClock(than:)`.
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid`: a week as the grid draws it in the device's zone:
  seven day columns, the time-of-day rows that hold anything, and what stands in each cell.
  - Built by `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(slots:span:horizon:)` (someone booking),
    `init(schedule:span:now:editor:)` (the coach's own grid) and `init(span:)` (a week nothing is known of yet).
  - `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Cell` (`closed`, `free`, `taken`, `open`, `requested`,
    `booked`, `proposed`, with `startsAt`, `booking`, `waitingBooking`), `Day`, `Line` (`row`, `gap`),
    `EditorRows`.
  - `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.span`, `days`, `stepMinutes`, `rows`,
    `lines(within:)`, `isEmpty`, `cell(day:row:)`, `hasCells(onDay:)`, `isFree(_:)`, `instant(day:row:)`.
- `lily/Features/Coaches/Models/CoachScheduleState.swift:CoachScheduleState`: what a page of starts shows for a
  week (`loading`, `grid`, `empty`, `failed`), and `phase`, the state without its grid.
- `lily/Features/Coaches/Models/KeptWeeks.swift:StartsRead`: one read of a coach's starts: the week, the week
  after it where one request holds both, the coach's dates to ask for, and whether nobody waits for it; `weeks`.
- `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks`: the starts a page of starts has read, week by week,
  and what it reads next: `state(of:)`, `grid(of:)`, `isFresh(_:at:)`, `read(showing:next:at:in:)`,
  `readAhead(of:showing:at:in:)`, `keep(_:of:at:horizon:)`, `fail(_:)`, `renewed()`.
- `lily/Features/Coaches/Models/PageReadStarts.swift:PageReadStarts`: the next free start of the coaches whose
  page is read a moment before a list answers: `note(_:at:)`, `applied(to:at:)`, `reset()`.
- `lily/Features/Coaches/Models/StartsOccasion.swift:StartsOccasion`: what one run of a page's task is for: its
  key and whether the scene is active.
- `lily/Features/Coaches/Models/PendingScheduleEdits.swift:PendingScheduleEdits`: the dates the coach changed
  whose writes have no outcome yet: `Edit`, `edits`, `holds(_:)`, `applied(to:of:)`, `add(_:in:over:)`,
  `remove(_:)`, `removeEdits(of:notStandingOn:)`.

## Invariants

### Dates and times of day

- `lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.init(wireText:)` reads `yyyy-MM-dd` of a date that
  exists and nothing else; decoding anything else throws.
- `lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.weekday` is ISO: Monday 1, Sunday 7, as
  `WeeklyHours.days` counts; day arithmetic runs in GMT, which has no clock changes
  (`lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.adding(days:)`).
- `lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.start(in:)` is midnight in the zone, or the first
  instant after it where a clock change skips midnight.
- `lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.instant(at:in:)` is `nil` for a time a clock
  change skips, the first occurrence of a time that occurs twice, and the start of the next day for `24:00`.
- `lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.moment(of:in:)` reads an interval's end as the
  backend does: a skipped time is the moment the clocks jump, a repeated one its first occurrence, `24:00` the
  next midnight.
- `lily/Features/Coaches/Models/ClockTime.swift:ClockTime.init(minutes:)` clamps into `0...1440`, so arithmetic
  never leaves the day; `lily/Features/Coaches/Models/ClockTime.swift:ClockTime.init(wireText:)` reads two
  digits each and refuses a time past `24:00`.
- `lily/Features/Coaches/Models/HoursInterval.swift:HoursInterval.isValid` is `from` before `to`, both on the
  grid of `AppConfig.Coaches.slotStepMinutes`; the start is included, the end is not
  (`lily/Features/Coaches/Models/HoursInterval.swift:HoursInterval.contains(_:)`).
- `lily/Features/Coaches/Models/HoursInterval.swift:merged` sorts, joins touching and overlapping intervals and
  drops the invalid: how a date's hours are read.
- `lily/Features/Coaches/Models/HoursInterval.swift:toggling(_:step:)` opens a closed half hour and closes an
  open one; an interval the half hour cuts through is split in two.
- `lily/Features/Coaches/Models/HoursInterval.swift:WeeklyHours.isValid` needs at least one weekday, each of
  `AppConfig.Coaches.weekdays` and named once, and valid hours.
- `lily/Features/Coaches/Models/HoursInterval.swift:availableDays` are the weekdays with general hours, Monday
  first: what `Coach.availableDays` carries.
- `lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.hours(from:to:)` joins hours that close
  at the day's end itself, because the system's interval format would name both dates across midnight.
- `lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.weekdays(_:)` names a run of three days
  or more by its ends and lists shorter runs.
- `lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.ago(_:relativeTo:)` reads a moment the
  clocks put after `now` as that moment itself.
- `lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.ordinal(_:)` is an ordinal in English
  and the plain number in every other language.

### Slots

- `lily/Features/Coaches/Models/CoachSlots.swift:CoachSlot.canBeAskedFor(_:at:)` is the backend's lead rule
  for a booking request (`AppConfig.Coaches.minLead`): a free start a page keeps stops being one as its time
  comes, and no notice says so.
- `lily/Features/Coaches/Models/CoachSlots.swift:CoachSlot.canBeProposed(_:at:)` is the backend's rule for a
  session's new time: the start lies strictly after the moment, and owes no lead.
- `lily/Features/Coaches/Models/CoachSlots.swift:CoachSchedule.zone` reads a zone name the device does not know
  as GMT.
- `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.hours(on:)` is the date's override when one
  exists, else the weekly rules of its weekday, merged.
- `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.starts(in:on:zone:minutes:stepMinutes:)` steps
  real time from an interval's opening while the session fits before its end: the night the clocks go forward
  has fewer starts, the night they go back walks the repeated hour twice.
- `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.isFree(_:minutes:now:)` needs the lead
  (`AppConfig.Coaches.minLead`), the horizon (`AppConfig.Coaches.bookingHorizon`) and no held half hour;
  `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.isOpen(_:minutes:now:)`, for a booking that
  moves, needs only a start ahead of `now`, the horizon and no held half hour.
- `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.isUnheld(_:minutes:)` judges a held half hour by
  overlap, so a session that ends inside one is refused by it whole.
- `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.halfHours(from:minutes:stepMinutes:)` rounds the
  session's length up to whole steps: what a request holds.
- `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.nextFree(minutes:now:)` is the first free start
  within the horizon: a coach's `nextFreeAt`.

### The week and its grid

- `lily/Features/Coaches/Models/WeekGrid.swift:WeekSpan.init(containing:calendar:)` starts the week on the
  calendar's first weekday; a week has `AppConfig.Coaches.weekLength` days.
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekSpan.query(in:)` asks for the coach's dates from the one the
  week begins on to the one its last instant falls on: a week of the device can touch eight of the coach's
  dates.
- `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.hasPrevious(at:calendar:)` never shows a week
  before the one that holds `now`; `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.hasNext(at:)`
  never one that begins past `AppConfig.Coaches.bookingHorizon`;
  `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.pageable(at:calendar:)` lists the weeks between
  by those rules, this one among them.
- `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.choice(_:)` is `nil` for a start chosen in
  another week.
- `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.isOnAnotherClock(than:)` compares the two zones
  at both ends of the week.
- Every `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Cell` keeps its instant, so a tap is answered in
  the coach's zone whatever zone the grid is drawn in.
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(slots:span:horizon:)` leaves out a start past the
  horizon: it cannot be asked for yet, and is not drawn as taken.
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(schedule:span:now:editor:)` lays the open half
  hours first, over them the half hours a standing proposal holds, and over both the half hours of the pending
  and approved bookings, so a session keeps every half hour of its own whatever is proposed for it; an approved
  booking draws `booked`, a pending one `requested`.
- Two instants that show the same time on one day (the hour a clock change repeats) share a cell, which keeps
  the earlier one (`lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.cell(day:row:)`).
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.rows` are the times of day that hold a cell on any day;
  `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.lines(within:)` marks one gap wherever the rows skip a
  step or more, and rows less than a step apart follow each other.
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.EditorRows` adds `margin` minutes around every occupied
  time and the ranges the coach expanded; a week that holds nothing shows `whole`
  (`AppConfig.Coaches.scheduleEditorRows`, `AppConfig.Coaches.scheduleEditorMargin`).
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.isFree(_:)` is how a choice made earlier is judged
  against a newer answer: true only for a `free` cell at exactly that instant.
- `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.instant(day:row:)` answers the instant of a closed cell
  too, and `nil` for a day outside the week or a time that day does not have.
- `lily/Features/Coaches/Models/WeekGrid.swift:CoachSchedule.toggling(_:)` answers the date in the coach's zone
  and its hours with the half hour toggled, ready to be sent as that date's override; `nil` for a date the
  schedule does not hold.
- `lily/Features/Coaches/Models/CoachScheduleState.swift:CoachScheduleState.phase` is what a screen's fade is
  keyed on, so a grid that changes in place stays the view it is.

### Kept weeks and pending edits

- `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks` keeps an answer with the coach-changes version it is
  asked at: a change anywhere makes it stale, and a stale week keeps its grid until it is read again
  (`lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.isFresh(_:at:)`).
- `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.read(showing:next:at:in:)` is `nil` while the week is
  fresh; it brings the next week in the same request when that one is not fresh either and both fit in
  `AppConfig.Coaches.daysPerRequestRange`.
- `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.readAhead(of:showing:at:in:)` reads a week off screen
  only while the week on screen is fresh; its failure is told to nobody
  (`lily/Features/Coaches/Models/KeptWeeks.swift:StartsRead.isAhead`).
- `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.fail(_:)` marks only a week on screen that has nothing
  to show.
- `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.state(of:)` is `empty` for a kept grid without a cell,
  `failed` for a marked week and `loading` otherwise.
- `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.renewed()` makes every kept answer stale, its grid
  staying up, and clears the failures.
- `lily/Features/Coaches/Models/PageReadStarts.swift:PageReadStarts.applied(to:at:)` gives a coach a page read
  within `AppConfig.Coaches.nextFreeHintLifetime` the start that page read, and forgets older reads: the list's
  hint may trail a booking just made.
- `lily/Features/Coaches/Models/PendingScheduleEdits.swift:PendingScheduleEdits.applied(to:of:)` draws a week's
  edits over its answer in the order they are made; the answer stays what the backend is last known to hold.
- `lily/Features/Coaches/Models/PendingScheduleEdits.swift:PendingScheduleEdits.add(_:in:over:)` records the
  date as it is drawn when the edit is made (`base`): a date's override is written whole, so an edit whose base
  is no longer what is stored is not sent.
- `lily/Features/Coaches/Models/PendingScheduleEdits.swift:PendingScheduleEdits.removeEdits(of:notStandingOn:)`
  keeps an edit only when a date's first edit is computed over the stored hours and every later one over the
  edit before it, and answers the ones it takes out.
- `lily/Features/Coaches/Models/PendingScheduleEdits.swift:CoachSchedule.replacing(_:)` changes nothing for a
  date the schedule does not hold.

## Side Effects

- None: no network, disk, log or navigation, and no clock: every member that needs the moment takes `now`. The
  wording members read `AppBranding.Coaches.Hours` and the format's own locale and calendar
  (`lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.clock(_:)`).

## Verification

Run `./scripts/ci.sh unit`. Suites under `lilyTests/Coaches/`: `CoachTimeValuesTests.swift` (`CalendarDay`,
`ClockTime`), `HoursIntervalTests.swift`, `CoachHoursFormatTests.swift`, `SlotCalendarTests.swift`,
`SlotCalendarNewTimeTests.swift`, `WeekGridTests.swift`, `WeekGridLinesTests.swift`,
`WeekGridProposalTests.swift`, `KeptWeeksTests.swift`, `PageReadStartsTests.swift`,
`PendingScheduleEditsTests.swift`, `CoachStartsReturnTests.swift` (`canBeAskedFor`, `canBeProposed`),
`CoachingDashboardClockTests.swift` (`isOnAnotherClock`), `CoachCodingTests.swift` (the wire shapes),
`MockCoachRepositoryTests.swift` and `MockMoveSlotsTests.swift` (the calendar behind the mock).
