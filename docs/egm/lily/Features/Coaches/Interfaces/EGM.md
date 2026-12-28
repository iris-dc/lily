# Coaches: Interfaces

Source: `lily/Features/Coaches/Interfaces/`

The protocol boundary of the Coaches feature: what the backend is asked (four repositories), the app-lifetime
state as a screen reads it (stores, caches, hints), the writes every coaching screen shares, and the seams
between screens (where a notice or a link leads, where a request's sheet stands, the rule for a word on a
booking, the grid of starts). View models, views and services depend on these protocols; the conformers are in
[`../Implementations/EGM.md`](../Implementations/EGM.md), [`../State/EGM.md`](../State/EGM.md),
[`../Services/EGM.md`](../Services/EGM.md) and [`../ViewModels/EGM.md`](../ViewModels/EGM.md), and
`lily/App/AppDependencies` wires them; a view model names a concrete type only as the no-op default of a
parameter (`NoOpCoachCache`, `NoOpCoachPreloader`, `NoOpCoachFilterStore`).

This directory never holds a concrete type, stored state, I/O or copy: a file is one protocol (two in
`BookingWordGating.swift`) and, at most, an extension of defaults built from the protocol's own requirements.

## Interface

### Repositories

- `lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository`: coaches as anyone may read them,
  signed in or not. Conformers: `RemoteCoachRepository`, `MockCoachRepository`.
  - `lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository.coaches(near:type:)`, `coach(id:)`,
    `slots(coachID:offerID:from:days:)`, `reviews(coachID:cursor:)`.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository`: the caller's own coach: the
  profile with its offers and general hours, the schedule with its per-date hours, the invitation text and the
  photos. Conformers: `RemoteMyCoachRepository`, `MockCoachRepository`.
  - `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.coach()`, `save(_:)`,
    `schedule(from:days:)`, `setHours(_:on:)`, `resetHours(on:)`, `saveInvitation(_:)`.
  - Photos: `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.requestPhotoUpload(_:)`,
    `addPhoto(_:)`, `orderPhotos(_:)`, `removePhoto(id:)`; the three writes answer the coach as stored.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository`: bookings: the request, both
  sides' lists, the answers, a new time and the starts it may take, the notes and the review. Conformers:
  `RemoteBookingRepository`, `MockCoachRepository`.
  - `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.request(_:)`, `bookings(as:)`,
    `booking(id:)`, `approve(id:message:)`, `decline(id:)`, `cancel(id:)`, `review(bookingID:_:)`.
  - A new time:
    `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.propose(id:startsAt:)`,
    `acceptProposal(id:proposalID:)`, `declineProposal(id:proposalID:)`, `withdrawProposal(id:)`,
    `moveSlots(bookingID:from:days:)`.
  - Notes: `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.saveNotes(id:_:)`,
    `removeNotes(id:)`.
- `lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository`: session packs: the request, both
  sides' lists, one pack and the four writes that follow a request. Conformers: `RemotePackRepository`,
  `MockCoachRepository`.
  - `lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.request(_:)`, `packs(as:)`,
    `pack(coachID:id:)`, `approve(coachID:id:)`, `decline(coachID:id:)`, `cancel(coachID:id:)`,
    `close(coachID:id:)`.

### Stores, caches and hints

- `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore`: the caller's bookings as the person who
  booked, for the app's lifetime: the one source for My sessions, the review prompt and "Write a review".
  Observable, and a `BookingHolding`. Conformer: `MyBookingsStore`.
  - State: `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.bookings`, `listState`,
    `isLoading`, `loadFailed`, `hasLoaded`, `booking(id:)`, `bookingToReview(coachID:)`.
  - Reads and writes:
    `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.loadIfStale(quietly:)`,
    `reload(quietly:)` (the forms without an argument read aloud), `takeUntoldFailure()`, `apply(_:)`.
- `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore`: the caller's own coach, for the
  app's lifetime: the one source for whether the Coaching segment shows and for the profile, offers and hours
  editors, and where their writes go. Observable. Conformer: `MyCoachStore`.
  - State: `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.coach`, `isCoach`,
    `isLoading`, `loadFailed`, `hasLoaded`, `offersBecomingCoach(signedIn:)`.
  - Reads: `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.loadIfStale(quietly:)`,
    `reload(quietly:)`, `takeUntoldFailure()`, `markStale()`.
  - Writes: `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.create(_:after:)`,
    `save(_:)` (each answers a `CoachSaveOutcome`), `setHours(_:on:)`, `resetHours(on:)`, `saveInvitation(_:)`
    (each answers whether it landed).
- `lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore`: the caller's packs on each side (`.booker`: My
  sessions, a coach's page, the request sheet; `.coach`: the Coaching pane), for the app's lifetime. Observable.
  Conformer: `MyPacksStore`.
  - State: `lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.packs(as:)`, `listState(as:)`,
    `isLoading(as:)`, `loadFailed(as:)`, `hasLoaded(as:)`, `pack(id:)`, `bookablePack(coachID:offerID:)`.
  - Reads and writes: `lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.loadIfStale(as:quietly:)`,
    `reload(as:quietly:)`, `apply(_:)`, `listAnswers(as:)`, `countSession(_:was:sentAfter:recordedAfter:)`.
- `lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache`: the coaches the app read this session, by id,
  for a coach's page's first frame, each with what this device calls the surroundings of their spot. Observable.
  Conformers: `InMemoryCoachCache`, `NoOpCoachCache`.
  - `lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache.coach(id:)`, `store(_:)` (one coach, or a
    list's answer), `remove(id:)`, `areaName(of:)`, `store(areaName:of:)`.
- `lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:CoachSideAnswers`: the bookings a write just answered
  for the caller as their coach, so the Coaching pane, which keeps its list in no store, draws an answer made on
  another screen. Observable. Conformer: `CoachAnswerLedger`.
  - `lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:CoachSideAnswers.answer(to:after:)`, `keep(_:at:)`.
- `lily/Features/Coaches/Interfaces/CoachFilterStore.swift:CoachFilterStore`: where Find's filter outlives the
  process. Conformers: `UserDefaultsCoachFilterStore`, `NoOpCoachFilterStore`.
  - `lily/Features/Coaches/Interfaces/CoachFilterStore.swift:CoachFilterStore.load()`, `save(_:)`, `clear()`.
- `lily/Features/Coaches/Interfaces/CoachDoorHints.swift:CoachDoorHints`: whether a caller put Find's
  become-a-coach card away on this device. Conformer: `SnapshotCoachDoorHints`.
  - `lily/Features/Coaches/Interfaces/CoachDoorHints.swift:CoachDoorHints.isCardPutAway(for:)`,
    `putCardAway(for:)`.
- `lily/Features/Coaches/Interfaces/PackRequestKeeping.swift:PackRequestKeeping`: the pack requests the caller
  sent from this device and never saw land, each under the id it went out with. Conformer:
  `SnapshotPackRequestLedger`.
  - `lily/Features/Coaches/Interfaces/PackRequestKeeping.swift:PackRequestKeeping.request(coachID:offer:pack:)`,
    `keep(_:)`, `settle(_:)`.

### Shared writes and the rule for a word

- `lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting`: the booking writes every coaching
  screen shares; a screen keeps its own busy flag and acts on the answer. Conformers: `BookingWriter`,
  `CoachSideBookingWriter`.
  - Each answers the booking as it stands, or `nil` after a failure:
    `lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting.request(_:)`, `cancel(_:)`,
    `approve(_:message:)`, `decline(_:)`, `propose(_:startsAt:)`, `acceptProposal(_:)`, `declineProposal(_:)`,
    `withdrawProposal(_:)`, `saveNotes(_:_:)`, `removeNotes(_:)`.
  - `lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting.review(_:_:)` answers whether the
    review is posted.
- `lily/Features/Coaches/Interfaces/PackWriting.swift:PackWriting`: the pack writes every coaching screen
  shares. Conformer: `PackWriter`.
  - Each answers the pack as it stands, or `nil` after a failure:
    `lily/Features/Coaches/Interfaces/PackWriting.swift:PackWriting.request(_:)`, `approve(_:)`, `decline(_:)`,
    `cancel(_:)`, `close(_:)`.
- `lily/Features/Coaches/Interfaces/CoachPhotoWriting.swift:CoachPhotoWriting`: the writes of the caller's
  coach's photos, apart from the profile's save: a photo is added, moved or removed by itself. Conformer:
  `MyCoachStore`.
  - `lily/Features/Coaches/Interfaces/CoachPhotoWriting.swift:CoachPhotoWriting.requestPhotoUpload(_:)` (the one
    member that throws), `addPhoto(uploadID:width:height:quietly:)` (a `Result` of the stored photo or the
    `AppError`), `orderPhotos(_:)`, `removePhoto(id:)` (each answers whether it landed).
- `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding`: a screen's own copy of a booking,
  as the rule for a word on it asks for it. Conformers: `MyBookingsStore` (through `BookingsStore`),
  `SessionPageViewModel`, `CoachingDashboardViewModel`.
  - `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding.copy(of:)`, `read(_:)`.
- `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating`: the one rule for a write that is
  the caller's word on a booking: a cancel, a decline, an approval, an answer to a proposed time, from the
  session's page and from the lists alike. Conformer: `BookingWordGate`.
  - `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating.stay`, `standing(of:about:in:)`,
    `asksAgain(toCancel:after:at:)`.

### Seams between screens

- `lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening`: where a notice about a
  booking leads (an inbox card, a tapped notification, a session's card in a conversation, a row): the session's
  own page over the pane of the side it is addressed to. Conformer: `BookingNoticeOpener`.
  - `lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.open(for:bookingID:from:tellingTheLists:)`
    (the form without the last argument passes `true`), `openCard(for:bookingID:)`, `openRow(of:as:from:)`.
- `lily/Features/Coaches/Interfaces/CoachLinkOpening.swift:CoachLinkOpening`: where a link to a coach's page
  leads: a universal link, a debug launch's `-open-url`, a tap on the link in a chat message. Conformer:
  `CoachLinkRouter`.
  - `lily/Features/Coaches/Interfaces/CoachLinkOpening.swift:CoachLinkOpening.receive(_:)`.
- `lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging`: the direct conversation a
  session's card or page offers with the other side of the booking, or with a person alone (someone who asked
  for a pack). Conformer: `SessionMessenger`.
  - `lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging.offersChat(with:)`,
    `conversation(with:)`, `offersChat(for:as:)`, `conversation(for:as:)`, `send(_:about:as:)`.
- `lily/Features/Coaches/Interfaces/CoachPreloading.swift:CoachPreloading`: fetches ahead, into `CoachCache`,
  the coaches a list of bookings opens. Conformers: `CoachPreloader`, `NoOpCoachPreloader`.
  - `lily/Features/Coaches/Interfaces/CoachPreloading.swift:CoachPreloading.preload(coachesOf:)`.
- `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising`: where the sheet of a session
  request stands: above the page the request is made on, so the sheet outlives that page. Conformer:
  `RequestSheetHost`.
  - `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.raise(_:on:)`,
    `takeDown(_:)`, `say(_:of:on:)`, `leadOn(with:of:)`, `cameToNothing(_:)`.
- `lily/Features/Coaches/Interfaces/PackSheetRaising.swift:PackSheetRaising`: where "Get a pack" stands: above
  the coach's page it is asked on. Conformer: `RequestSheetHost`.
  - `lily/Features/Coaches/Interfaces/PackSheetRaising.swift:PackSheetRaising.say(_:of:)`, `cameToNothing(_:)`.
- `lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding`: what a request's sheet is
  up for, as `RequestSheetHost` needs it; `Identifiable`, with an associated `Sent`. Conformers:
  `SessionRequestStanding`, `PackRequestViewModel`.
  - `lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.logName`, `isOut`,
    `sentRequest(of:)`, `sheetClosedUnsent()`, `ledNowhere()`, `holdsSheet(saying:)` (`false` unless a conformer
    says otherwise).
- `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking`: the weeks of a coach's starts
  to pick one from, as the view that draws the grid reads them. Conformers: `CoachScheduleViewModel` ("Book a
  session"), `NewTimeViewModel` (a session's new time).
  - Reads: `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.calendar`, `coachZone`,
    `weeks`, `week`, `state(of:)`, `selectedStart`, `canShowPreviousWeek`, `canShowNextWeek`.
  - Actions: `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.select(_:)`,
    `show(_:)`, `reload()`.
  - Defaults: `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.showNextWeek()`,
    `showPreviousWeek()`, `showsOwnZone(in:)`, `nextWeek`, `chosenWeek`.

## Invariants

What a conformer promises its callers; how each conformer keeps a promise is in that conformer's contract.

### Repositories

- Every repository failure arrives as an `AppError`, ready for the popup
  (`lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository`).
- `lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository.coaches(near:type:)` answers at most
  `AppConfig.Coaches.listLimit` coaches, each with `nextFreeAt`; `type` narrows on the server and every other
  criterion is filtered on the device.
- `lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository.coach(id:)` answers a paused coach
  too, and throws `.coachNotFound` for one that is gone, deleted or suspended.
- `lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository.slots(coachID:offerID:from:days:)`
  takes 1 to 14 dates (`AppConfig.Coaches.daysPerRequestRange`) in the coach's zone; a paused coach's starts are
  all taken; it throws `.coachNotFound` or `.offerNotFound`.
- `lily/Features/Coaches/Interfaces/CoachRepository.swift:CoachRepository.reviews(coachID:cursor:)` answers
  newest first and takes the last page's `nextCursor`, `nil` for the first page.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.coach()` answers `nil` for someone
  who is no coach (the backend's `COACH_NOT_FOUND`): an answer, not a failure.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.save(_:)` leaves the rating and
  the counts as they are.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.setHours(_:on:)` with no interval
  closes the day, never touches an existing booking, and is refused for a date in the past or beyond the booking
  horizon.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.resetHours(on:)` succeeds for a
  date without an override.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.saveInvitation(_:)` clears the
  text for a blank one or none, and throws `.coachNotFound` for someone who is no coach.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.requestPhotoUpload(_:)` needs no
  coach yet, so the become-a-coach flow uploads before the coach exists.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.addPhoto(_:)` answers the coach as
  stored for an upload already added, and throws `.photo(.limitReached)` for a coach who holds as many as one
  may.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.orderPhotos(_:)` takes exactly the
  coach's ids, or the backend names the race.
- `lily/Features/Coaches/Interfaces/MyCoachRepository.swift:MyCoachRepository.removePhoto(id:)` answers the
  coach as stored for an id the coach does not hold.
- Every booking write answers what the backend holds, and a repeat of a write that already landed answers it
  again; a second proposal is the exception, settled by the booking read back
  (`lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.propose(id:startsAt:)`).
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.request(_:)` is idempotent by
  `clientBookingId`: the same id with the same details answers the stored booking, other details under that id
  are `.bookingAlreadyRequested`.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.bookings(as:)` reaches back
  `AppConfig.Coaches.bookingsLookback`, by start; the coach's side carries `sessionsTogether` and throws
  `.coachNotFound` for someone who is no coach.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.booking(id:)` throws
  `.bookingNotFound` for anyone but the booking's two parties.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.approve(id:message:)` delivers a
  message to the person who booked in the conversation of the two, after the confirmation; a blank message
  counts as none; a repeat of an approval that landed sends nothing more; the message is stored as written,
  and no rule judges what it says.
- Approve, decline and cancel act before the session's start; a decline or a cancel frees the time
  (`lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.cancel(id:)`).
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.review(bookingID:_:)` is for the
  booker of an approved session that ended, once, inside the review window (`AppConfig.Coaches.reviewWindow`).
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.propose(id:startsAt:)` is for
  either side of a confirmed session and the coach of a request, before the start, one proposal at a time; the
  session keeps its length; the time is a start of the coach's hours nobody else holds, the booking's own half
  hours do not count, no lead is owed, and a paused coach may still move the sessions they have; a second
  proposal is `.proposalExists`, a time that cannot be had `.slotUnavailable`.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.acceptProposal(id:proposalID:)` is
  for the side that did not propose; it moves the session and approves a request; `proposalID` names the
  proposal the caller saw, and another one standing in its place, or none left to accept, is `.proposalNotFound`
  with nothing moved.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.declineProposal(id:proposalID:)`
  is `.proposalNotFound` when another proposal stands in the named one's place, and answers the booking again
  when none stands, whatever the call names.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.withdrawProposal(id:)` with no
  proposal standing answers the booking as it stands, which is at the proposed time when the other side accepted
  first.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.saveNotes(id:_:)` is
  `.bookingNotEnded` before the session ended and `.bookingNotActive` for a booking that is no confirmed session
  or whose booker's account is gone.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.removeNotes(id:)` tells nobody,
  and a repeat with no notes answers the booking again.
- `lily/Features/Coaches/Interfaces/BookingRepository.swift:BookingRepository.moveSlots(bookingID:from:days:)`
  answers, for the two parties, the coach's hours for the booking's own length over 1 to 14 dates, with the half
  hours the booking itself holds free and no lead owed, whether or not the coach still takes requests.
- `lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.request(_:)` is idempotent by
  `clientPackId`; other details under that id, and an id another person holds, are `.packIDReused`; a pack the
  offer no longer lists, or lists for another length, is `.offerChanged`; a fourth waiting request is
  `.tooManyPackRequests` (`AppConfig.Coaches.pendingPacksLimit`); one more than
  `AppConfig.Coaches.maxPackRequestsPerDay` within a day is `.rateLimited`.
- `lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.packs(as:)` answers, newest first, every
  waiting request, every approved pack, a request declined or taken back within
  `AppConfig.Coaches.requestRetention` and a pack that ended within `AppConfig.Coaches.bookingsLookback`; a
  backend that has no packs answers none, not a failure.
- `lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.pack(coachID:id:)` throws
  `.packNotFound` for anyone but the two parties, and once the pack's list no longer keeps it.
- `lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.approve(coachID:id:)` is
  `.packNotPending` for a request that no longer waits, and `.notYourPack` for the person who asked.
- `lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.cancel(coachID:id:)` is for the person
  who asked, before the answer; the coach is `.notYourPack`.
- `lily/Features/Coaches/Interfaces/PackRepository.swift:PackRepository.close(coachID:id:)` is `.packNotActive`
  for a pack that is not approved; a pack the backend ended by itself is answered again as it stands; the pack's
  sessions stay as they are.
- A session is booked from a pack through `BookingRequest.packID` on the bookings boundary, never through
  `lily/Features/Coaches/Interfaces/PackWriting.swift:PackWriting` or `PackRepository`.

### Stores, caches and hints

- The three stores are cleared when the session ends, and a guest costs no request: the list or the coach is
  cleared instead (`lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.loadIfStale(as:quietly:)`).
- `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.loadIfStale(quietly:)` asks once per
  `AppConfig.Lists.staleAfter`, or sooner when a booking changed anywhere or the caller changed; `PacksStore`
  does the same per side, for a booking or a pack.
- `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.loadIfStale(quietly:)` asks once
  per `AppConfig.Lists.staleAfter`, or sooner when the caller changed or after `markStale()`; an answer of "no
  coach" is held as long as any other, and somebody's booking, cancel or review costs no read.
- `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.reload(quietly:)` and
  `CoachProfileStore.reload(quietly:)` always ask the backend, also within the wait after a failed load.
- A read made `quietly` reports no failure; the store's next read that is not quiet tells it, unless one
  answered first
  (`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.reload(quietly:)`).
- `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.takeUntoldFailure()` hands the failure a
  quiet read kept to a screen that tells it itself; no later read then tells it; `nil` where none is kept.
  `CoachProfileStore` has the same member.
- `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.loadFailed` is true from a failed load
  until the next successful one, and
  `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.hasLoaded` means an answer landed after
  the last sign-in; the other two stores read alike.
- `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.bookings` is by start, earliest first, as
  the backend answers.
- `lily/Features/Coaches/Interfaces/BookingsStore.swift:BookingsStore.apply(_:)` replaces a booking in place or
  puts it where its start belongs, leaves out one the caller did not book, and lets sibling screens learn of the
  change.
- `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.coach` is `nil` for someone who is
  no coach, a guest, or before any answer or snapshot; until `hasLoaded` it is the last run's snapshot.
- `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.markStale()` reads nothing itself,
  and does nothing for someone who is no coach.
- `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.create(_:after:)` sends a draft
  only once the backend answered that the caller has no coach: a draft never takes a stored profile's place nor
  gives its offers new ids. `prepare` runs between that answer and the save, and ends the create when it answers
  false. It answers the stored coach; `.existing` (nothing sent, `coach` holds it); `.nameRequired`, reported;
  `.notStored`, reported, when the read failed, `prepare` refused or the save failed.
- `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.save(_:)` answers the stored
  coach, `.nameRequired` or `.notStored`, the last two reported.
- `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.saveInvitation(_:)` keeps `coach`
  in step with the text, clears it for a blank one or none, and sends nothing for someone who is no coach.
- `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:CoachProfileStore.offersBecomingCoach(signedIn:)` is
  true for a guest and for a caller the backend answered is no coach; never while that read is out or failed.
- `lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.packs(as:)` is newest first and empty for a side
  this build cannot name.
- `lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.apply(_:)` replaces a pack in place on the side
  the caller holds it, or puts it where its age belongs, and leaves out one the caller is no party to.
- `lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.bookablePack(coachID:offerID:)` is approved, has
  a session left, and is the oldest such pack, so one pack is used up before the next is begun.
- `lily/Features/Coaches/Interfaces/PacksStore.swift:PacksStore.countSession(_:was:sentAfter:recordedAfter:)`
  moves the count of the pack a session came from only when the side took in no list answer after the write went
  out (`answers` equals `listAnswers(as:)`); otherwise the count is left alone and the side owes a read. A side
  whose count is settled this way stays fresh for that one change.
- `lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache` is a hint, never the truth: whoever starts from
  it still reads the coach.
- `lily/Features/Coaches/Interfaces/CoachCache.swift:CoachCache.store(areaName:of:)` keeps a name for the spot
  the coach has, for as long as the coach is kept, and none for a coach the cache does not hold.
- `lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:CoachSideAnswers.answer(to:after:)` answers a booking
  only when a write answered it after the change counter stood at `version`, so a list read later wins over the
  kept answer.
- `lily/Features/Coaches/Interfaces/CoachFilterStore.swift:CoachFilterStore.load()` answers `nil` when nothing
  is saved and when the stored filter no longer reads; never a failure.
- `lily/Features/Coaches/Interfaces/CoachDoorHints.swift:CoachDoorHints.isCardPutAway(for:)` is kept per caller,
  a guest (`nil`) being one, and gone with the session; a lost hint only brings the card back.
- `lily/Features/Coaches/Interfaces/PackRequestKeeping.swift:PackRequestKeeping.request(coachID:offer:pack:)`
  reuses a kept id only for the same coach, offer, length and pack while that request may still wait unseen;
  `lily/Features/Coaches/Interfaces/PackRequestKeeping.swift:PackRequestKeeping.settle(_:)` spends the id. The
  ledger is per caller, outlives the sheet and the page, and is gone with the session.

### Shared writes and the rule for a word

- Every `BookingWriting` and `PackWriting` write repeats one `TRY_AGAIN`, reads a lost answer back before
  anything is reported, logs the key event with ids only, tells the caller's store and every sibling screen, and
  reports a failure to the shared popup; the calling screen reports nothing more
  (`lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting`).
- `lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting.propose(_:startsAt:)` answers the
  booking also when this very proposal already stood; after a failure the screen that offered the start reads
  its starts again.
- `lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting.acceptProposal(_:)` and
  `declineProposal(_:)` act on the proposal the passed booking carries and no other; one replaced meanwhile is
  refused, reported and read back.
- `lily/Features/Coaches/Interfaces/BookingWriting.swift:BookingWriting.withdrawProposal(_:)` answers the
  booking without the proposal: at its own time, or at the proposed one when the other side's accept came first.
- `lily/Features/Coaches/Interfaces/PackWriting.swift:PackWriting.request(_:)` answers the pending pack also
  when this very request already stood.
- `lily/Features/Coaches/Interfaces/CoachPhotoWriting.swift:CoachPhotoWriting.addPhoto(uploadID:width:height:quietly:)`
  reports its failure unless `quietly`: the become-a-coach flow adds several at once and tells of them together.
- `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding` is `@MainActor` by name, because the
  bookings store's protocol inherits it and is conformed to outside the module.
- `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingHolding.read(_:)` reads aloud (`GET
  /api/bookings/{id}`) and takes the answer in place of the copy.
- `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating.standing(of:about:in:)` reads the
  booking first when the holder's copy is from before the app's last return, or is one the screen is handed and
  never reads itself; nothing is written when that read fails, nor on a booking that no longer stands as the
  caller saw it. Nothing is read on the return itself: only a word asks.
- `lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating.asksAgain(toCancel:after:at:)` is
  true only where the question's words change (a request that became a session); where the same words would name
  another time the caller is told through the popup, and where nothing is left to cancel the screen already
  shows why: false.

### Seams between screens

- `lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.open(for:bookingID:from:tellingTheLists:)`:
  `role` is the side the notice is addressed to and picks the pane (Coaching for a coach's notice, My sessions
  for a booker's); `source` is for the log; `tellingTheLists` is true for news that a booking moved.
- `lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.openCard(for:bookingID:)`
  and `openRow(of:as:from:)` are no news: the coaches' lists are left as they are.
- `lily/Features/Coaches/Interfaces/CoachLinkOpening.swift:CoachLinkOpening.receive(_:)` shows the page only for
  a coach's share link in a build that has coaches, and leaves any other URL alone.
- `lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging.offersChat(for:as:)` is false where
  chat is out of the build and for an account that is gone.
- `lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging.conversation(for:as:)` answers `nil`
  where none is offered, while another one is opening, and after a failure, which it reports.
- `lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging.send(_:about:as:)` answers
  `.dropped` where no conversation is offered, while another message or conversation is on its way, and where
  the conversation did not open; `.failed` after a send that failed, which it reports.
- `lily/Features/Coaches/Interfaces/CoachPreloading.swift:CoachPreloading.preload(coachesOf:)` returns at once,
  asks for the first cards' coaches first, and reports no failure.
- `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.raise(_:on:)` answers whether
  it raised the sheet: one sheet stands at a time.
- `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.takeDown(_:)` leaves a sheet
  that already says the request went through.
- `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.leadOn(with:of:)` leads the
  caller on at once when the sheet is down, unless it had yielded to a screen they asked for, which leads
  nowhere and has the page told so
  (`lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.ledNowhere()`).
- `lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising.cameToNothing(_:)` and
  `lily/Features/Coaches/Interfaces/PackSheetRaising.swift:PackSheetRaising.cameToNothing(_:)`: a sheet that
  yields while the request is out waits for no answer of it.
- `lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding.isOut` is true while the
  request is out or about to go out, whatever becomes of its sheet.
- `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.weeks` runs from the week that
  holds today to the last that begins within the booking horizon (`AppConfig.Coaches.bookingHorizon`), and the
  week on screen is always one of them.
- `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.selectedStart` stays chosen
  while its week is off screen;
  `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.select(_:)` chooses a free start
  and lets the chosen one go again, and nothing else is a choice.
- `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.state(of:)` holds a week's grid
  before it comes on screen when the week is read ahead.
- `lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.showNextWeek()` and
  `showPreviousWeek()` do nothing past either end.

## Side Effects

- None. The directory declares protocols; the requests, the disk, the logs, the popup and the navigation are the
  conformers'.
- The default extensions call the protocol's own requirements only;
  `lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.openCard(for:bookingID:)`
  passes the source `"a conversation"` to the conformer's log.

## Verification

Run `./scripts/ci.sh unit`. The protocols are covered through their conformers; the fakes that stand in for them
are in `lilyTests/Support` (`CoachDoubles.swift`, `PackDoubles.swift`, `CoachScreenDoubles.swift`,
`SessionDoubles.swift`, `HeldCoachRepository.swift`, `CoachDoorDoubles.swift`). Suites, under
`lilyTests/Coaches/` unless a folder is named:

- Repositories: `RemoteCoachRepositoryTests.swift`, `RemoteCoachVenueTests.swift`,
  `SessionChangeRequestTests.swift`, `ApproveInviteRequestTests.swift`, `PackRoutesTests.swift`,
  `CoachPhotoWritesTests.swift`, `MockCoachRepositoryTests.swift`, `MockBookingRulesTests.swift`,
  `MockProposalRulesTests.swift`, `MockNotesRulesTests.swift`, `MockMoveSlotsTests.swift`,
  `MockPackRulesTests.swift`, `MockPackBackendRulesTests.swift`.
- Stores: `MyBookingsStoreTests.swift`, `MyBookingsStoreRereadTests.swift`, `MyCoachStoreTests.swift`,
  `MyCoachStoreFreshnessTests.swift`, `MyCoachStoreInvitationTests.swift`, `MyPacksStoreTests.swift`,
  `CoachWizardGuardTests.swift` (`offersBecomingCoach`, `create(_:after:)`),
  `lilyTests/Changes/StoreLoaderQuietTests.swift` (`quietly`, `takeUntoldFailure`).
- Caches and hints: `CoachCacheTests.swift`, `CoachPageAreaTests.swift`, `CoachPreloaderTests.swift`,
  `CoachPreloaderInFlightTests.swift`, `CoachSideAnswersTests.swift`, `CoachFilterTests.swift`,
  `CoachDoorHintsTests.swift`, `PackRequestRepeatTests.swift`.
- Shared writes: `BookingWriterTests.swift`, `BookingWriterProposalTests.swift`,
  `BookingWriterNotesTests.swift`, `BookingWriterInvitationTests.swift`, `BookingWriterPackCountTests.swift`,
  `BookingWriterPackReplayTests.swift`, `BookingWriterStaleAnswerTests.swift`, `PackWriterTests.swift`,
  `PackWriterOutcomeTests.swift`, `BookingWordGateTests.swift`, `SessionPageWordTests.swift`,
  `CoachingDashboardWordTests.swift`.
- Seams: `BookingNoticeTests.swift`, `BookingNoticeOpenerReadTests.swift`, `CoachLinkRouterTests.swift`,
  `SessionMessengerTests.swift`, `RequestSheetHostTests.swift`, `RequestSheetYieldTests.swift`,
  `PackSheetHostTests.swift`, `CoachScheduleWeeksTests.swift`, `NewTimeWeeksTests.swift`,
  `CoachStartsReturnTests.swift`.
- UI: `lilyUITests/LilyCoachesTests.swift`, `LilyCoachBookingTests.swift`, `LilyCoachSessionsTests.swift`,
  `LilyCoachingTests.swift`, `LilyCoachSetupTests.swift`.
