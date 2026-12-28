# Coaches: Views: booking and the time pickers

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `CoachScheduleView`, `CoachScheduleBar`, `CoachOfferControl`, `CoachStartsPicker`, `CoachStartsPage`,
`CoachStartsGrid`, `CoachWeekStarts`, `CoachWeekPager`, `CoachWeekGridView`, `CoachWeekDayHeader`, `CoachSlotRun`,
`CoachGridGap`, `CoachRequestSheet`, `RequestSentPage`, `SayHelloSection`, `NewTimeView`.

The page where a session is picked and asked for, the page where a session's new time is picked, the week pager
and grid both share, the request's sheet and the page it turns into. The models decide what is on screen
(`CoachScheduleViewModel`, `NewTimeViewModel`, `RequestSentModel`, each a `CoachStartsPicking` or behind it:
[`../ViewModels/EGM.md`](../ViewModels/EGM.md)); these views draw it and say when to read. They never read starts
themselves, never build a week's grid while the pages move, and never present the request's sheet (the tab does,
[`EGM-Root.md`](EGM-Root.md)). The grid views are also drawn by the coach's schedule editor
([`EGM-Editors.md`](EGM-Editors.md)).

## Interface

- `lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView`: the schedule page behind "Book a
  session", built for a `CoachScheduleDestination`.
- `lily/Features/Coaches/Views/NewTimeView.swift:NewTimeView`: the page where another start is picked for a
  session, built for a `NewTimeDestination`.
- `lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker`: the weeks of starts to pick one from,
  over any `CoachStartsPicking`, with the page's own top (`model`, `top`).
- `lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar`: the pinned bar of a page of starts
  (`start`, `end`, `format`, `title`, `selectionIdentifier`, `buttonIdentifier`, `note`, `isHeldBack`,
  `onContinue`).
- `lily/Features/Coaches/Views/CoachOfferControl.swift:CoachOfferControl`: which offer the session is asked for
  (`offers`, `selected`, `onChoose`).
- `lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage`,
  `lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPageContent`,
  `lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsRows`,
  `lily/Features/Coaches/Views/CoachStartsPage.swift:ScrollEdgeFades`: one week as a pager's page, what it draws,
  its scrolling rows and their edge fades.
- `lily/Features/Coaches/Views/CoachWeekStarts.swift:CoachWeekStarts` and
  `lily/Features/Coaches/Views/CoachWeekStarts.swift:CoachStartsLegend`: a week's state (awaited, its grid, none,
  failed) and the legend.
- `lily/Features/Coaches/Views/CoachStartsGrid.swift:CoachStartsGrid`: a week's starts as buttons (`grid`,
  `chosen`, `format`, `listsDays`, `onSelect`).
- `lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager`: the weeks side by side, one to a page
  (`weeks`, `shown`, `onShow`, `page`); with it `lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPaging`,
  `lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive`,
  `lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagesStand` and the environment value `weekPagesStand`.
- `lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekHeader`,
  `lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell`,
  `lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekGridView`,
  `lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekDaysView`,
  `lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachGridLegend`: the week's header with its arrows, one
  cell, the grid in seven columns, the week day by day, and the legend.
- `lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader`: the head of the day columns (`grid`,
  `format`, `isMarked`, `onReset`).
- `lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotRun` and
  `lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotBlock`: where a half hour stands in its booking on the
  coach's own grid, and the booking's block.
- `lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap`: the mark of the hours a grid leaves out.
- `lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet`: the request's form on the tab's sheet
  (`host`, `standing`, `errorCenter`).
- `lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentPage` and
  `lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentFrame`: what the sheet turns into once the
  request went through, and the frame a pack's sent page shares.
- `lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection`: the ready lines and the field on the sent
  page.

## Invariants

The two pages:

- Both hide the tab bar on a compact width and pin `CoachScheduleBar`
  (`lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body`,
  `lily/Features/Coaches/Views/NewTimeView.swift:NewTimeView.body`).
- Both read through `taskWhileActive(for: viewModel.loadKey)`: on the first appearance, for another offer or
  week, after every coach change and each time the scene is active again; the reads are the model's, and a move
  cancels none.
- Both call `viewModel.endReads()` when they disappear.
- The schedule page dismisses itself when the model says the coach is closed (`isClosed`).
- The schedule page's bar begins the request (`beginRequest()`); it is held back, with a note that says why,
  while the page's request is still out with its sheet down (`awaitsItsRequest`).
- The bar's button is off until a start is chosen.
- The new-time page's bar names its button "Propose" and calls `viewModel.propose()`; it hands in its own
  identifiers.
- At the accessibility type sizes the bar stands the session over the button.
- A coach with one offer shows it as a plain line; with more, the chosen offer opens a menu, and the chosen one
  cannot be unticked (`lily/Features/Coaches/Views/CoachOfferControl.swift:CoachOfferControl.isChosen`).

The picker, the pages and the pager:

- The page's top, the week's header and the legend stand still; only a week's days and starts slide
  (`lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.layout`).
- At the accessibility type sizes there is no pager: everything scrolls as one page, each day carries its date
  and the legend ends the page.
- An arrow is off where the model has no such week (`previousWeek` and `nextWeek` answer `nil`).
- Pull-to-refresh on the rows calls `model.reload()`.
- `CoachStartsPage` and `CoachStartsPageContent` are `Equatable` and wrapped in `equatable()`: a page is drawn
  again only when its own week's state or the choice in it changes
  (`lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage`).
- A page takes up what its week holds only while the pages stand (`weekPagesStand.isAtRest`); a week read during
  a slide is built when the slide has ended (`lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage.drawing`).
- The week's day head stands through every state; a week's state fades from one to the next
  (`arrivalFade(on: state.phase)`), with a `LoadingSpace` while its starts are awaited.
- The rows end in a fade at both edges; the upper fade is as tall as what has scrolled under the head, up to
  `DesignTokens.Layout.pinnedBarFadeHeight` (`lily/Features/Coaches/Views/CoachStartsPage.swift:ScrollEdgeFades.top`).
- `CoachStartsGrid` is `Equatable` by its grid and the choice; a free start is a button, a taken one says so and
  does nothing, the chosen one stands in the accent.
- The pager's pages that are off screen stay built and are hidden from VoiceOver and from a test's queries.
- A move of `shown` that is not the user's drag slides the page in, and under Reduce Motion stands there at once
  (`lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager.slide`).
- Only the user's move tells the model a week (`onShow`): a drag, its momentum or the system's scroll; the
  model's own slide and a change of the window's width tell it nothing
  (`lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive.reported`,
  `lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive.phaseChanged`).
- A slide the model asked for runs its course; a week the model moves on to meanwhile is kept and the pages are
  sent there once they have come to rest (`lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive.modelShows`,
  `lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive.takeNext`).
- `WeekPaging` is pure: the page is the offset in whole pages, rounded, within the pages there are, and `nil`
  before the pages have a width.
- `WeekPagerDrive` is not observed: what the scroll view reports while it moves re-runs no body.

The grid:

- Rows are the times of day that hold a cell on any day; the row's time is drawn on the full hours and on a time
  off the half-hour grid (`lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekGridView.axis`).
- Where the rows skip hours the grid draws one `CoachGridGap` that names them; it is a button only on the coach's
  own grid (`onExpand`).
- A cell's time stands on one line while it fits the column and as the hour over the minutes otherwise; a time is
  never cut (`lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell.text`).
- The row and chip sizes scale with the type size (`@ScaledMetric`); the tokens are in
  `lily/Config/DesignTokens+Coaches.swift`.
- A day without a cell is drawn as off only where the grid shows what can be booked; on the coach's own grid a
  day whose hours are its own carries a dot and its date opens a menu that resets it
  (`lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.column`).
- On the coach's own grid a booking of several half hours is one block drawn from its first cell; a session that
  ends inside a half hour takes it whole (`lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotRun`,
  `AppConfig.Coaches.slotStepMinutes`).

The request's sheet:

- The form is the schedule page's model (`CoachScheduleViewModel`), which sends it through `submitRequest()`; the
  sheet is the host's once the request went through (`host.sent`)
  (`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet`).
- It is a `lilyFormSheet(errorCenter:lockedWhile:)`: the popup is mounted on the sheet, and the swipe is locked
  while the request is out or the sent page is held.
- The submit is off while the note is over `AppConfig.Coaches.noteMaxLength` and while the caller's packs are
  still being read (`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.submitAction`).
- Where the caller holds a pack of the offer with a session left, the pack's line stands in the price's place
  over a switch that pays for this one instead; while the packs are being read and none is known, the place is a
  `LoadingSpace`.
- The sheet offers the same two heights whatever it holds (`RequestSheetHeight`); it grows to its whole height
  when it comes to offer the pack's choice and when the request went through
  (`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.raise`).
- Half holds the form only on a compact width below the accessibility type sizes; elsewhere the sheet is whole.
- The form fades into the sent page in place (`arrivalFade(on: isSent)`).
- Done on the sent page, and a drag that leaves it below its whole height, call `host.finish()`; a drag is not
  taken while a first message is on its way (`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged`).
- `RequestSentPage` is drawn from the booking as it was answered.
- `SayHelloSection`: a chip sends its line once and then stands as sent; the send control is off while the field
  holds nothing to send; while a message is on its way or the backend's pause runs, the unsent lines and the
  send control take no tap, and a caption counts the pause down (`lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.countDown`).

Identifiers: `coachScheduleSelection`, `coachScheduleContinue`, `coachScheduleOffer`, `coachWeekTitle`,
`coachWeekGrid`, `coachSlot(day:time:isFree:)`, `coachDay(_:)`, `coachDayReset`, `coachHoursGap(_:)`,
`coachRequestSummary`, `coachRequestPack`, `coachRequestPaySingly`, `coachRequestSubmit`, `requestSentSummary`,
`requestSentStatus`, `requestSentDone`, `sayHello`, `sayHelloLine(_:)`, `sayHelloSend`, `newTimeCurrent`.

## Side Effects

- Reads: `CoachStartsPicking.load` through `taskWhileActive`, `reload` on pull-to-refresh; `endReads()` on
  leaving.
- Writes: the request through `CoachScheduleViewModel.submitRequest`, the proposal through
  `NewTimeViewModel.propose`, a first message through `RequestSentModel`; a refusal shows in the popup of the
  sheet or screen it was written on.
- The host: the sheet calls `RequestSheetHost.finish`; the tab's presenter tells the host of a dismissal.
- Navigation: the schedule page dismisses itself for a closed coach; the new-time page is left by its model.
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/WeekPagerTests.swift`: `WeekPaging`, `WeekPagerDrive`, `WeekPagesStand`.
- `lilyTests/Coaches/CoachStartsPageTests.swift`: what a page draws while the pages move and stand, the grid's
  equality, the edge fades.
- `lilyTests/Coaches/RequestSheetHeightTests.swift`: the sheet's heights.
- `lilyTests/Coaches/WeekGridTests.swift`, `lilyTests/Coaches/WeekGridLinesTests.swift`,
  `lilyTests/Coaches/WeekGridProposalTests.swift`: the grid the views draw.
- `lilyTests/Coaches/CoachScheduleViewModelTests.swift`, `lilyTests/Coaches/CoachScheduleRequestTests.swift`,
  `lilyTests/Coaches/CoachScheduleWeeksTests.swift`, `lilyTests/Coaches/CoachScheduleReturnHostedTests.swift`,
  `lilyTests/Coaches/NewTimeViewModelTests.swift`, `lilyTests/Coaches/NewTimeWeeksTests.swift`,
  `lilyTests/Coaches/RequestSentModelTests.swift`: the models behind the pages.
- UI: `lilyUITests/LilyCoachBookingTests.swift`, `lilyUITests/LilyCoachBookingTests+Weeks.swift`,
  `lilyUITests/LilyCoachBookingTests+RequestSent.swift`, `lilyUITests/LilyUITestCase+RequestSent.swift`,
  `lilyUITests/LilyCoachesTests+Packs.swift` (the pack's line on the request),
  `lilyUITests/LilyCoachSessionsTests+NewTime.swift` (the new-time page).
