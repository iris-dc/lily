# Coaches: ViewModels, part 2: booking a session, the pages of starts, "Request sent" and "Get a pack"

Source: `lily/Features/Coaches/ViewModels/` (the files named below). One part of the directory's contract; the
head and the index of the parts are in [`EGM.md`](EGM.md).

The two pages that draw a coach's starts through `CoachStartsPicking` (the schedule behind "Book a session" and
the page where a session's new time is picked), the request for the chosen start with the pack it may be taken
from, what the request's sheet says once the request went through, and the request for a pack. The sheets are
not the pages': they stand above the tab's stack (`RequestSheetRaising`, `PackSheetRaising`), so a request that
went through outlives the page it is made on.

## Interface

- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel`: the schedule page of
  one coach: which offer and week are on screen, the starts of that pair as a `WeekGrid`, the start the caller
  chose, and the request for it; a `CoachStartsPicking`.
  - State: `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.coach`,
    `calendar`, `offer`, `week`, `weeks`, `selectedStart`, `request`, `isRequesting`, `sent`, `isClosed`,
    `hasBooked`, `loadKey`, `coachZone`, `state(of:)`, `canShowPreviousWeek`, `canShowNextWeek`.
  - Picking and reading:
    `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.select(_:)`,
    `chooseOffer(id:)`, `show(_:)`, `load()`, `reload()`, `endReads()`, `readCoach()`,
    `requestLedNowhere(after:)`, `dropChoiceIfGone()`.
  - The reads of the starts:
    `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.LoadKey`,
    `startsVersion`, `readShownWeek()`, `readChosenWeek()`, `readNextWeek()`, `followWithNextWeek()`,
    `readAfterAStartsTimeCame()`.
  - The request:
    `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.selectedEnd`,
    `note`, `isNoteTooLong`, `canSubmitRequest`, `awaitsItsRequest`, `resumableRequest`, `beginRequest()`,
    `submitRequest()`, `requestSheetClosed()`.
  - The pack a session is taken from:
    `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.bookablePack`,
    `awaitsPacks`, `requestPack`, `offersPackChoice`, `paysSingly`, `chosenSessionPack`, `loadPacks()`,
    `paysAsShown()`, `settleRequestPack()`, `holdRequestToPacks()`.
- `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel`: the page where another start is
  picked for a session: the starts the booking could move to, a week at a time, opening on the week the session
  stands in; a `CoachStartsPicking`.
  - State: `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.booking`, `role`,
    `calendar`, `week`, `weeks`, `selectedStart`, `selectedEnd`, `isProposing`, `hasLeft`, `loadKey`,
    `coachZone`, `state(of:)`, `canShowPreviousWeek`, `canShowNextWeek`.
  - Actions: `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.select(_:)`, `show(_:)`,
    `load()`, `reload()`, `endReads()`, `propose()`, `leave(with:)`, `newTimes(in:)`, `dropChoiceIfGone()`.
  - The reads of the starts:
    `lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.startsVersion`,
    `readShownWeek()`, `readChosenWeek()`, `readNextWeek()`, `followWithNextWeek()`, `readWeekBeforeOpening()`,
    `readAfterAStartsTimeCame()`.
- `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel`: what a session request's sheet
  shows once the request went through: the booking as it waits, and "Say hello": `booking`, `moment`, `text`,
  `sentLines`, `isSending`, `cooldownUntil`, `offersHello`, `coachCalledName`, `isTextTooLong`, `hasTextToSend`,
  `isCoolingDown`, `cooldownSeconds`, `canSendNow`, `isSent(_:)`, `send(_:)`, `sendText()`.
- `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel`: "Get a pack": one request
  for one of an offer's packs, from the tap on its row to the page that says it is sent; a
  `RequestSheetStanding` whose `Sent` is `SessionPack`: `id`, `coach`, `offer`, `request`, `isRequesting`,
  `sent`, `pack`, `logName`, `isOut`, `savingText`, `canSubmit`, `submit()`, `sentRequest(of:)`,
  `isOutdated(by:)`.

## Invariants

### The pages of starts (both)

- The weeks are pages from the week that holds today to the last that begins within
  `AppConfig.Coaches.bookingHorizon` (`WeekSpan.pageable`), and
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.show(_:)` takes only one
  of them; the choice stays where it is made while its week is off screen.
- Answers are kept per week in `KeptWeeks` while the screen lives and are stamped with
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.startsVersion`,
  the sum of the coach-changes count and the app's stays: a change anywhere and the app's return from the
  background both make every kept week stale, and a stale week keeps its grid until it is read again.
- The reads are the page's own, one at a time (`StartsFlight`), not the view's task's: a move asks for what the
  page then needs and cancels nothing, and
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.endReads()` ends what is
  out when the page leaves the screen.
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load()` reads, in order,
  the week on screen (with the next where one request holds both), the week that holds the choice, and the week
  the pages lead on to;
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.reload()` makes every
  kept answer stale first and does not wait for the next week.
- Only the read of the week on screen reports its failure and marks the week for a retry; a read of a week off
  screen, and a failure of a read the page no longer asks for, are logged and told to nobody
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readShownWeek()`).
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.select(_:)` chooses a
  free start and lets the chosen one go again; a start that can no longer be asked for
  (`CoachSlot.canBeAskedFor`, `AppConfig.Coaches.minLead`) is no choice and makes the page read again
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readAfterAStartsTimeCame()`).
- A choice the newest answer for its week no longer offers is dropped, and a request for it closes with it
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.dropChoiceIfGone()`).
- Starts past the horizon are left out of a kept grid (`KeptWeeks.keep(_:of:at:horizon:)`).

### The schedule behind "Book a session"

- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel` opens on the offer it
  is given, or the coach's first when that one is not the coach's;
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.chooseOffer(id:)` lets
  the choice go, because another offer has other starts.
- After a change to anything of coaches the coach is read again before the starts, because an offer may be what
  changed (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readCoach()`).
- A read of the starts refused with `.offerNotFound` or `.coachNotFound` earns one read of the coach and, where
  the page then still asks for those starts, one more read of them.
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readCoach()` closes the
  page (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.isClosed`) for a
  coach who is gone, which is reported, and for one who takes no bookings any more, which is left to the page
  behind to say; any other failure is left to the starts' read: one popup.
- A fresh coach whose chosen offer has another length or price, or is gone, drops the choice, the request and
  the kept starts of that offer; the request's sheet goes down with the request
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.request`).
- Nothing closes the page or the sheet once the request went through
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.hasBooked`): the caller
  is being led on, and nothing here is read again unless
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.requestLedNowhere(after:)`
  says the request led nowhere; the page then stands as before a request and reads again.
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest()`
  needs a chosen start that can still be asked for, no request up, none out and none that went through; it takes
  up the request of the sheet as it last closed when that one is for the same offer terms and start, so a repeat
  goes out under the same `clientBookingId`; a request whose sheet cannot be raised is dropped.
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.canSubmitRequest`
  is false while the note is too long, while a request is out, once it went through, and while the caller's
  packs are being read.
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest()`
  sends the request as it stands on the sheet Send is tapped on, once the packs answered what it is paid from; a
  sheet that went down during that wait sends nothing, and the caller is told `.bookingRequestFailed`.
- The booking in hand comes from the writer's answer or, when the earlier request under the id is the one that
  stands, from the caller's bookings; one that no longer holds its time (declined or cancelled meanwhile) is no
  request sent: the request is asked anew under an id of its own
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest()`).
- With the booking in hand the sheet is handed a `RequestSentModel` (`RequestSheetRaising.say`), or, with the
  sheet down by then, the caller is led on at once (`leadOn`); a request that came to nothing tells the sheet's
  host (`cameToNothing`), and a refused one that named a pack reads the caller's packs again.
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetClosed()`
  keeps an unsent request for the next Continue on the same session.
- A request is taken from the caller's pack of its offer (`PacksStore.bookablePack`, the oldest first) unless
  they chose to pay for it by itself; that holds whenever the packs answer, before or after the request is begun
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.holdRequestToPacks()`).
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.loadPacks()` reads
  the booker's packs quietly: a failure beside a coach's times is told where the packs are shown.
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.paysAsShown()`
  reads the packs aloud when they never answered in this launch; without an answer nothing is sent; an answer
  that changes what the sheet says of the pack is not sent on the tap made before it is shown.
- `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.paysSingly` changes
  nothing for a request that is out or went through; the choice stays with the request while its sheet is
  closed.
- Logs, info under `.coaches`, ids only: "Schedule of coach … opened" once per screen instance, "Loaded N
  starts", "went through; its sheet says so", "led nowhere", "is taken from pack".

### A session's new time

- `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel` reads `BookingRepository.moveSlots`
  for the booking's own length and opens on the week the session stands in, or the week that holds today when
  the session is in the past of it.
- The start the session has is never free on this page, whatever the read says
  (`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.newTimes(in:)`), and never a choice
  (`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.select(_:)`); nothing is chosen
  while a proposal is out.
- A new time owes no lead: `select(_:)` chooses, and `propose()` sends, any free start that lies ahead
  (`CoachSlot.canBeProposed`), a start inside the next hour included, as the backend's move slots offer it and
  its proposal route takes it. A start that is not ahead any more is no choice and is not sent, and makes the
  page read again
  (`lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readAfterAStartsTimeCame()`):
  the fresh answer holds it as taken, so its cell turns and a choice of it is dropped. The hour's lead
  (`CoachSlot.canBeAskedFor`) is the booking page's alone.
- `lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readWeekBeforeOpening()`
  reads, once, the week before the one a page that opened a page in opened on, after the week on screen is
  fresh.
- A read of the week on screen that fails with `.bookingNotFound` is reported and the page is left with `nil`;
  any other failure is reported and offers a retry where the week has nothing to show.
- `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.propose()` sends through
  `BookingWriting.propose`; a second tap while it is out is dropped; with the booking in hand the page is left
  with it.
- After a refusal, which the writer reported, the booking is read quietly: one that can take no new time any
  more leaves the page with that booking, one that is gone leaves it with `nil`, and otherwise the page stays
  and reads its starts again when no change is recorded meanwhile.
- `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.leave(with:)` runs once, ends the
  reads that are out and calls `onLeave`.

### "Request sent" and "Get a pack"

- `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.offersHello` follows
  `SessionMessaging.offersChat` for the booker's side; where no conversation is offered, nothing of "Say hello"
  is.
- `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.send(_:)` sends a ready line once;
  `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.sendText()` clears the field when
  its text went, unless other words are typed meanwhile, and keeps it after a failure.
- One message is on its way at a time, and after one refused as rate limited nothing goes for the time the
  backend asked, or `AppConfig.Chat.rateLimitCooldownFallback` where it named none; what is asked for meanwhile
  is dropped and logged at debug
  (`lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.canSendNow`).
- `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.isCoolingDown` follows the clock,
  not a stored flag.
- Log lines name a message by its line's raw value or "typed", never by its words
  (`lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.sendText()`).
- `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel` takes its request from
  `PackRequestKeeping`, so a repeat after an answer that never arrived goes out under the kept id; the id is
  kept before every sending and settled once the pack is in hand.
- `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit()` drops a second tap
  while one is out; the pack in hand is the writer's answer or what the caller's packs hold under the id; one
  that has ended is asked anew under a new id; a pack that still waits is "went through", one the caller already
  holds asks for nothing and is told to the sheet the same way.
- A request that came to nothing tells the sheet's host (`PackSheetRaising.cameToNothing`) and keeps the sheet
  for another try.
- `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.isOutdated(by:)` is true
  when the same coach, read again, takes no bookings or no longer lists this pack at this session length; never
  once the request went through, and never for another coach.

## Side Effects

- Network, through protocols: `CoachRepository.slots` and `coach(id:)`
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load()`),
  `BookingRepository.moveSlots` and `booking(id:)`
  (`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.load()`), `BookingWriting.request`
  and `propose`, `PackWriting.request`, `PacksStore.loadIfStale` and `reload`, `SessionMessaging.send`.
- The sheets: `RequestSheetRaising.raise`, `takeDown`, `say`, `leadOn`, `cameToNothing` and
  `PackSheetRaising.say`, `cameToNothing`
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest()`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit()`).
- Popup: the starts' failure on screen, a coach or a booking that is gone, a request whose sheet went down while
  the packs are read; every write's failure is reported by its writer.
- Disk: none here; the kept pack request ids are `PackRequestKeeping`'s.
- Navigation: `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.leave(with:)` calls
  `onLeave`; the schedule only sets
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.isClosed`, which its
  view pops on.
- Tasks:
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readAfterAStartsTimeCame()`
  and `lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readAfterAStartsTimeCame()`
  each start one unstructured reload that holds the model weakly.

## Verification

Run `./scripts/ci.sh unit`. Suites under `lilyTests/Coaches/`: `CoachScheduleViewModelTests.swift`,
`CoachScheduleWeeksTests.swift`, `CoachScheduleReadsTests.swift`, `CoachScheduleSentReadsTests.swift`,
`CoachScheduleRequestTests.swift`, `CoachScheduleRepeatTests.swift`, `CoachScheduleLandingTests.swift`,
`CoachSchedulePackTests.swift`, `CoachSchedulePackReadTests.swift`, `CoachScheduleUnreadPacksTests.swift`,
`CoachScheduleReturnHostedTests.swift`, `CoachStartsPageTests.swift`, `CoachStartsReturnTests.swift`,
`OfferChangedTests.swift`, `KeptWeeksTests.swift`, `NewTimeViewModelTests.swift`, `NewTimeWeeksTests.swift`,
`NewTimeRefusalTests.swift`, `RequestSentModelTests.swift`, `RequestSheetHostTests.swift`,
`RequestSheetYieldTests.swift`, `PackRequestViewModelTests.swift`, `PackRequestRepeatTests.swift`,
`PackSheetHostTests.swift`. UI: `lilyUITests/LilyCoachBookingTests.swift` with its `+Packs`, `+PackCards`,
`+RequestSent`, `+Venue`, `+Weeks` and `+Withdrawal` files, `LilyCoachSessionsTests+NewTime.swift`.
