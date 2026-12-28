# Coaches: State

Source: `lily/Features/Coaches/State/`

The feature's observable state that outlives one screen: the caller's bookings, their own coach and their packs
(one source each, for the app's lifetime), the answers a coach's writes brought, the review sheet's one
presentation and its prompt, the one sheet of a request above the Coaches stack, and the door into coaching on
the Coaches root. Every type here takes protocols (`Interfaces/`) and is built by the composition root. Nothing
here draws, builds a view model of its own accord (the door takes a factory), or keeps a caller's content past
the end of their session; a store never applies an answer that belongs to a caller who left.

Protocols: [`../Interfaces/EGM.md`](../Interfaces/EGM.md). Values: [`../Models/EGM.md`](../Models/EGM.md). The
writers that feed the stores: [`../Implementations/EGM.md`](../Implementations/EGM.md). The loader, the write
gate and the lost-answer read: `lily/Core/Changes/StoreLoader.swift:StoreLoader`,
`lily/Core/Networking/WriteGate.swift:WriteGate`, `lily/Core/Networking/LostAnswer.swift:LostAnswer`.

## Interface

App-lifetime objects are held by `lily/App/AppDependencies+Coaches.swift:CoachDependencies` (`myBookings`,
`myCoach`, `myPacks`, `coachAnswers`, `reviewPrompt`, `requestSheet`, `packSheet`) and are swept as
`SessionObserver`s when the session ends.

- `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore`: the `BookingsStore` and `BookingHolding`
  of the caller's bookings as the person who booked (`GET /api/me/bookings?role=booker`).
  - `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.bookings`, `listState`, `isLoading`,
    `loadFailed`, `hasLoaded`: what the screens draw from.
  - `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.booking(id:)` and
    `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.bookingToReview(coachID:)`: lookups in the
    held list.
  - `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.loadIfStale(quietly:)` and
    `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.reload(quietly:)`: the list's reads.
  - `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.takeUntoldFailure`: hands over the failure
    a quiet read kept.
  - `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.apply(_:)`: places a write's answer.
  - `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.copy(of:)` and
    `lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.read(_:)`: the copy with the stay it was
    read in, and one booking read again for a word on it.
- `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore`: the `CoachProfileStore` of the caller's own coach
  (`GET /api/me/coach`), and the `CoachPhotoWriting` of its photos.
  - `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.coach`, `isCoach`, `isLoading`, `loadFailed`,
    `hasLoaded`: the answer and its load state.
  - `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.loadIfStale(quietly:)`,
    `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.reload(quietly:)`,
    `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.takeUntoldFailure`: the reads.
  - `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.markStale`: the caller's coach changed where
    this store did not get the answer.
  - `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.create(_:after:)` and
    `lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save(_:)`: write the profile and answer a
    `CoachSaveOutcome`.
  - `lily/Features/Coaches/State/MyCoachStore+Hours.swift:MyCoachStore.setHours(_:on:)` and
    `lily/Features/Coaches/State/MyCoachStore+Hours.swift:MyCoachStore.resetHours(on:)`: one date's hours.
  - `lily/Features/Coaches/State/MyCoachStore+Invitation.swift:MyCoachStore.saveInvitation(_:)`: the text the
    coach usually sends with an approval.
  - `lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.requestPhotoUpload(_:)`,
    `lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.addPhoto(uploadID:width:height:quietly:)`,
    `lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.orderPhotos(_:)`,
    `lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.removePhoto(id:)`: the coach's photos.
- `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore`: the `PacksStore` of the caller's packs, one list
  per side (`GET /api/me/packs?role=booker|coach`).
  - `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.packs(as:)`, `listState(as:)`, `isLoading(as:)`,
    `loadFailed(as:)`, `hasLoaded(as:)`: a side's list and load state.
  - `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.pack(id:)` and
    `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.bookablePack(coachID:offerID:)`: lookups.
  - `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.loadIfStale(as:quietly:)` and
    `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.reload(as:quietly:)`: a side's reads.
  - `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.apply(_:)`: places a write's answer.
  - `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.listAnswers(as:)` and
    `lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.countSession(_:was:sentAfter:recordedAfter:)`:
    how a booking write moves its pack's count.
- `lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger`: the `CoachSideAnswers`: the latest
  answer per booking that a coach's write brought.
  - `lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger.keep(_:at:)` and
    `lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger.answer(to:after:)`.
- `lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt`: the one presentation of the review sheet.
  - `lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.presented`: the session the sheet is up for; the
    shell presents the sheet while it is set.
  - `lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.candidateID`: what moves when the prompt may be
    due.
  - `lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.open(_:)`: "Rate" and "Write a review".
  - `lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.offerWhenFree(shellIsUp:)`: the prompt, run by
    the shell.
  - `lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.lower`: the sheet goes down for a screen shown
    under it (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.lowersReviewSheet`).
- `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost`: the sheet of a request, generic over what
  stands on it (`RequestSheetStanding`).
  - `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.presented`, `sent`, `isHeld`: what the
    tab's presenter draws from.
  - `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.raise(_:)`,
    `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.takeDown(unsent:)`,
    `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.say(_:of:)`,
    `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.leadOn(sheetDownFor:named:showing:)`,
    `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.forget(yielded:)`: the request's side.
  - `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.finish`,
    `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.dismissed`,
    `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.sheetGone`: the presenter's side.
  - `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.yield`: the navigation's side, for a
    screen shown under or beside the sheet.
- `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding` and
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestSheetHost`: a session's request with
  the schedule page's model its form is filled on; the host is the `RequestSheetRaising` (`raise(_:on:)`,
  `takeDown(_:)`, `say(_:of:on:)`, `leadOn(with:of:)`, `cameToNothing(_:)`).
- `lily/Features/Coaches/State/RequestSheetHost+Packs.swift:PackRequestSheetHost`: the host of "Get a pack", whose
  standing is the `PackRequestViewModel` itself; it is the `PackSheetRaising` and adds
  `lily/Features/Coaches/State/RequestSheetHost+Packs.swift:RequestSheetHost.takeDown(outdatedBy:)` and
  `lily/Features/Coaches/State/RequestSheetHost+Packs.swift:RequestSheetHost.takeDown(goneCoach:)`.
- `lily/Features/Coaches/State/CoachDoor.swift:CoachDoor`: the ways into coaching on the Coaches root. The tab
  makes one and keeps it (`lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachDoor`).
  - `lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.sheet` and
    `lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.wizard`: what the tab presents (the sign-in sheet or
    the flow) and the flow's model.
  - `lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.placement`: how Find offers the door (`hidden`,
    `card`, `row`).
  - `lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.occasion`: everything a kept ask is judged by; the tab
    calls `settle()` whenever it changes.
  - `lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.recall`, `open`, `putCardAway`, `sheetDismissed`,
    `settle`: the tab's calls.

## Invariants

Shared by the three stores:

- Every list read goes through a `StoreLoader`: one request at a time, an answer for a caller who left dropped, a
  quiet read's failure kept and told once (`lily/Core/Changes/StoreLoader.swift:StoreLoader.loadIfStale`).
- A read is due when the content never loaded, is older than `AppConfig.Lists.staleAfter`, belongs to another
  caller, or the store's version counter moved; after a failed load the loader waits
  `AppConfig.Lists.retryAfterFailure` (`lily/Config/AppConfig.swift:staleAfter`).
- `reload` always asks the backend.
- A guest is asked nothing: a read for a guest clears the store and returns.
- `sessionDidEnd()` clears the content and resets the loader.
- A write's answer placed in a store records the change on the counter the siblings follow and acknowledges the
  store's own loader for that one change (`acknowledge(version:after:)`), so the store does not read for its own
  write and still owes a read for a change it had not read before.

`MyBookingsStore`:

- The loader's version is the coach-changes counter (`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.loader`).
- `apply` leaves out a booking whose `bookerId` is not the caller, with one debug line; a guest's `apply` places
  nothing (`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.apply`).
- `apply` replaces the copy with the same id and inserts in the backend's order: by `startsAt`, the id settling a
  tie (`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.startsBefore`).
- Each copy is stamped with the app's stay it was asked for in: a list read stamps every copy with the stay taken
  before the request, a write's answer and a single read stamp their booking
  (`lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps`, `lily/Core/Changes/AppStays.swift:AppStays`).
- Nothing is read when the app returns; a word on an old copy has it read first through `read(_:)`
  (`lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating`).
- `read(_:)`: a fresh answer that differs from the held copy is placed as a write's is; the same one only becomes
  a copy of the stay the read was asked in; a booking the store left out keeps its old stamp
  (`lily/Features/Coaches/State/MyBookingsStore.swift:MyBookingsStore.read`).
- `read(_:)`: `gone` removes the booking and records one coach change; `unanswered` changes nothing.
- `bookingToReview(coachID:)` answers the first held booking of that coach with `canReview`.
- Log lines pinned by tests: info "Loaded `<n>` bookings"; debug "Bookings cleared on sign-out"; the loader's
  failure line with the noun "bookings".

`MyCoachStore`:

- The loader's version is the store's own counter, `ownChanges`, not the coach-changes counter: a booking asked
  for, cancelled or reviewed costs no read of the caller's coach
  (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.ownChanges`).
- "No coach" is an answer, not a failure: it is held and kept on the device as a coach is.
- The last answer is kept per user under `ListSnapshotKey(list: AppConfig.Lists.myCoachSnapshot, userID:)` and is
  the first frame of the next launch; it is a hint, and the load still runs
  (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.keep`, `lily/Config/AppConfig+Coaches.swift:myCoachSnapshot`).
- A caller who signs in after launch gets their snapshot on the first `loadIfStale`, only while nothing loaded.
- An answer asked before a change made here (a save, a photo write, the usual invitation, `markStale`) is never
  applied, in the store or on the device; the loader reads once more
  (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.applyMine`).
- `markStale()` does nothing while the store holds no coach.
- `create` reads the own coach first, always: a read that failed answers `.notStored`; a caller who is a coach
  answers `.existing(coach)` and nothing is sent; only "no coach" runs `prepare` and then `save`
  (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.create`).
- `prepare` answering `false` ends the create with `.notStored` and no save.
- `save` goes through `WriteGate` (one `TRY_AGAIN` repeated) and reads a lost answer back: `.network` and
  `.coachUpdateFailed` leave the outcome unknown, and the write landed when the coach read back matches the draft
  (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save`).
- A save's answer is kept only for the caller who sent it.
- A save that landed keeps the coach, acknowledges the loader for the version read before the send, records one
  own change (acknowledged) and one coach change, in that order.
- A save refused with `.displayNameRequired` answers `.nameRequired`; every other failure answers `.notStored`.
- A save refused with `.offerHasPacks` records one coach change, so the packs asked of the coach read again
  (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.showWhatHoldsTheOffer`).
- Every write's failure is reported to the `ErrorCenter` by the gate; `.displayNameRequired` and `.offerHasPacks`
  log at warning (`lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.writeGate`).
- `setHours` and `resetHours` keep nothing in the store: they record one coach change when they landed. A lost
  answer (`.network`, `.availabilityUpdateFailed`) is read off that date's schedule: set landed when the day is
  overridden with the merged hours asked for, reset when it is not overridden
  (`lily/Features/Coaches/State/MyCoachStore+Hours.swift:MyCoachStore.writeHours`).
- `saveInvitation` needs a signed-in caller who is a coach, sends the trimmed text or `nil` for a blank one, and
  moves this store's coach alone: it records an own change and no coach change
  (`lily/Features/Coaches/State/MyCoachStore+Invitation.swift:MyCoachStore.saveInvitation`).
- `saveInvitation` expects `.coachNotFound` (warning, not error), and reads a lost answer off the own coach's
  `invitationText`. The text is stored as written: no rule judges what it says.
- Each photo write answers the whole coach, which becomes the store's; it acknowledges and records as a save does
  (`lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.writePhotos`).
- A photo write's lost answer (`.network`, `.photo(.uploadFailed)`, `.photo(.updateFailed)`) is read off the own
  coach: add landed when the photo's id is there, order when the ids are in that order, remove when the id is gone.
- `addPhoto(quietly: true)` reports nothing to the `ErrorCenter`; the failure is the returned `Result`'s.
- A photo write for a guest fails with `.sessionExpired`; a failure nothing named answers `.photo(.updateFailed)`.
- `orderPhotos` refused with `.tryAgain` marks the store stale and reads the own coach quietly, so the next try is
  made over what the coach holds (`lily/Features/Coaches/State/MyCoachStore+Photos.swift:MyCoachStore.orderPhotos`).
- Log lines carry ids and counts, never a text. Pinned by tests: "Coach profile created|saved for user `<id>`
  (`<n>` offers, listed|paused)"; "Saving the coach profile ... failed"; "Coach profile not created: ... could
  not be read"; "The caller is no coach"; "... asked before a change made here; dropped"; "A pack holds an
  offer ... read again"; "Hours of `<day>` set (`<n>` intervals)"; "Hours of `<day>` reset ..."; "Usual
  invitation saved|cleared for user `<id>`"; "Saving the usual invitation ... failed"; "Adding photo `<id>` ...
  landed ... (`<n>` photos)"; and the lost-answer line "landed despite".

`MyPacksStore`:

- Each side has its own list and its own loader, both judged against the coach-changes counter; a read of one
  side never reads or reports for the other (`lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.loaders`).
- `AppError.coachNotFound` on the coach's side is an empty list, not a failure
  (`lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.fetch`).
- `apply` places a pack on the side the caller has in it (`SessionPack.role(of:)`), in the lists' order
  (`SessionPack.listsBefore`); a pack that is not the caller's is left out with one debug line.
- `bookablePack(coachID:offerID:)` answers, of the booker's packs that can be booked from for that coach and
  offer, the one that lists first.
- `pack(id:)` looks on both sides.
- `listAnswers(as:)` counts the list answers a side took in and is never reset by a sign-out: it is only compared.
- `countSession` moves a held pack's `used` by one when the booking's hold on its time (`Booking.holdsTime`)
  differs from the hold the copy before had in the same pack, then acknowledges the side's loader for the write's
  own change (`lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.countSession`).
- `countSession` counts nothing when the side took in a list after the write was sent (`listAnswers` moved): the
  side is left to its next read.
- `countSession` does nothing for a booking that is not the caller's or whose pack the side does not hold.
- Nothing is kept on the device.
- Log lines pinned by tests: info "Loaded `<n>` packs as the `<role>`"; debug "Packs cleared on sign-out"; the
  loaders' failure lines with the nouns "packs asked for" and "packs to coach".

`CoachAnswerLedger`:

- One entry per booking, the latest kept; `answer(to:after:)` answers it only when its version is greater than
  the version asked about, so a list read after the write wins
  (`lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger.answer`).
- The ledger is emptied when the session ends.

`ReviewPrompt`:

- One presentation: `open` does nothing while a review is presented, and there is no candidate while one is
  (`lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.open`).
- Showing the sheet is the asking, whichever way it went up: the session's id joins the asked list before
  `presented` is set (`lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.show`).
- The asked ids are kept per user as a sorted list under
  `ListSnapshotKey(list: AppConfig.Lists.askedReviewsSnapshot, userID:)`, cut at each showing to the bookings that
  can still be reviewed (`lily/Config/AppConfig+Coaches.swift:askedReviewsSnapshot`).
- A showing holds back every booking that can be reviewed at that moment for the rest of the signed-in session:
  the prompt asks about one session per occasion, and a session that ends later is a new occasion.
- The candidate is the first held booking with `canReview` that is neither held back nor asked about; there is
  none before the bookings loaded, for a guest, or in a run that does not raise the prompt (`raisesPrompt`)
  (`lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.candidate`).
- The asked list is read from the device only when a booking waits.
- The prompt never lands on another presentation: `offerWhenFree` looks at `PresentationProbing.isPresenting` up
  to `AppConfig.Coaches.reviewPromptLooks` times, `AppConfig.Coaches.reviewPromptWait` apart, and then gives up
  with one debug line (`lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.offerWhenFree`,
  `lily/Config/AppConfig+Coaches.swift:reviewPromptLooks`).
- `offerWhenFree` raises nothing when `shellIsUp` is false or when its wait is cancelled.
- `lower()` takes the sheet down and leaves the session asked about.
- `sessionDidEnd()` clears `presented` and the held-back set; the asked list goes with the session's snapshots.
- Log lines pinned by tests: "Review of booking `<id>` opened"; "Review prompt raised for booking `<id>`";
  "Review prompt held back ..."; "... lowered for a screen shown under it".

`RequestSheetHost`:

- One sheet stands at a time: `raise` answers `false` with one warning while another stands
  (`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.raise`).
- `takeDown(unsent:)` clears the sheet only while nothing was sent and the ids match.
- `say(_:of:)` for the sheet that stands sets `sent` and leads the caller on under the sheet
  `DesignTokens.Duration.requestSheetGrowth` later, once (`lily/Config/DesignTokens+Coaches.swift:requestSheetGrowth`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.leadOnUnderSheet`).
- `say(_:of:)` for a sheet that is down goes to `leadOn(sheetDownFor:named:showing:)`: a session that ended leads
  nowhere; a sheet that yielded with that request out leads nowhere and tells its standing `ledNowhere()`;
  otherwise the caller is led on at once.
- `finish()` is dropped while nothing was sent, no sheet stands, the sent page is held (`isHeld`) or a leaving is
  under way (`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.finish`).
- `finish()` before the caller was led on leads on first and closes the sheet one frame later; after, it closes.
- A form closed unsent tells its standing `sheetClosedUnsent()`; one that yields with its request out is
  remembered by id until the request is answered or `forget(yielded:)` is called
  (`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost.close`).
- A sent page that closes before the caller was led on owes the landing, paid by `sheetGone()` in a task of its
  own, one turn after the view's word; one that yields owes nothing and tells `ledNowhere()`.
- `sent` stays set after the sheet goes down, until the next `raise`.
- `raise` clears `sent`, the owed landing and the session-over mark, and keeps the other requests' yielded
  entries.
- `sessionDidEnd()` cancels both waits and clears everything; an answer that comes after it moves nobody.
- A session's sent page holds the sheet while its first message is sending
  (`lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding.holdsSheet`).
- A session's standing is identified by the request's own id (`BookingRequest.id`) and is out while the form is
  requesting; a landing for it carries `.session(id:)` of the booking.
- `takeDown(outdatedBy:)` and `takeDown(goneCoach:)` take down only a pack request still to send, for that coach.
- Log lines pinned by tests: "Leading on under the sheet of `<name>`"; "The sent page of `<name>` closed"; "The
  sheet of `<name>` has gone; leading on"; "... had yielded to another screen ..."; "The session had ended
  when `<name>` went through ..."; "... lowered for a screen shown under it".

`CoachDoor`:

- `placement` is `hidden` unless the store offers becoming a coach (`CoachProfileStore.offersBecomingCoach`) and
  the device was asked about the caller (`recall()`); then `row` when the card is put away, else `card`
  (`lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.placement`).
- `recall()` reads the device's hint once per caller; `placement` reads no file.
- `putCardAway()` writes the hint for the caller (a guest is `nil`) once.
- `open()` over a sheet that is already up opens nothing.
- A guest's `open()` raises the sign-in sheet and keeps the ask as `.signIn`; the flow never opens over it.
- A signed-in ask: a coach gets the Coaching pane (`coachesSegment = .coaching`), never the flow; a failed read
  opens nothing; an answer of "no coach" makes one flow model and raises the flow; a read still out keeps the ask
  as `.answer` (`lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.answer`).
- `sheetDismissed()` with a flow up books the close with the flow (`CoachWizardModel.noteClosed()`) and lets the
  model go; with the sign-in sheet closed by a sign-in it answers the kept ask; closed without one, the ask is
  dropped (`lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.sheetDismissed`).
- `settle()` takes an ask made elsewhere once (`AppNavigation.takeCoachWizard()`), then settles an ask kept as
  `.answer`: dropped when the caller signed out, left the tab's root or raised the profile; dropped when the
  answer would open something and something else is presented (`PresentationProbing.isPresenting`)
  (`lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.settle`).
- An ask kept as `.answer` ends after `AppConfig.Coaches.doorAskWait` (`lily/Config/AppConfig+CoachDoors.swift:doorAskWait`);
  the wait is cancelled when the ask changes and when the door is deallocated.
- `occasion.hasLeftRoot` is true only while an ask waits as `.answer`.
- Log lines pinned by tests: info "Sign-in asked for to become a coach" (`.auth`); "Become-a-coach ask
  dropped: `<reason>`" ("the sign-in was closed", "the caller moved on before the answer", "something else is
  presented", "no answer in time", "a sheet is already up", "... could not be read"); "Become-a-coach ask kept
  through the sign-in".

## Side Effects

- Network: `MyBookingsStore` reads `BookingRepository.bookings(as: .booker)` and, through `BookingReread`, one
  booking; `MyCoachStore` reads and writes through `MyCoachRepository` (the coach, the save, a date's hours and
  schedule, the usual invitation, the photos and their upload ticket); `MyPacksStore` reads
  `PackRepository.packs(as:)`. The ledger, the prompt, the host and the door make no request.
- Disk: `MyCoachStore` saves each answer to the `ListSnapshotStore`; `ReviewPrompt` saves the asked ids there;
  `CoachDoor` reads and writes the card's hint through `CoachDoorHints`. Bookings and packs are not kept on the
  device.
- Other stores: `MyBookingsStore.apply`, `MyPacksStore.apply`, a landed save, hours write and photo write, a
  booking found gone and a save refused for a pack each record a change on the coach-changes `ChangeTracker`,
  which the lists, pages and panes of coaches reload on.
- Errors: a failed aloud read is reported by the `StoreLoader`; a failed write by the `WriteGate` (not for a quiet
  photo add); `MyBookingsStore.read` reports through `BookingReread`.
- Navigation: `CoachDoor` sets `AppNavigation.coachesSegment` for a coach and takes the pending wizard ask;
  `RequestSheetHost` calls the two landings it was built with; `ReviewPrompt.lower` is called by the navigation
  when the shell's sheets go down.
- Logs: `.coaches` for loads, writes, the prompt, the sheet and the door; `.cache` for placements, clears and
  dropped answers; `.auth` for the door's sign-in ask.
- Notifications: none.

## Verification

- `lilyTests/Coaches/MyBookingsStoreTests.swift`, `lilyTests/Coaches/MyBookingsStoreRereadTests.swift`,
  `lilyTests/Coaches/BookingWriterTests.swift`, `lilyTests/Coaches/BookingWriterStaleAnswerTests.swift`,
  `lilyTests/Coaches/BookingWriterProposalTests.swift`: `MyBookingsStore`.
- `lilyTests/Coaches/MyCoachStoreTests.swift`, `lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`,
  `lilyTests/Coaches/MyCoachStoreInvitationTests.swift`, `lilyTests/Coaches/CoachPhotoWritesTests.swift`,
  `lilyTests/Coaches/CoachWizardGuardTests.swift`, `lilyTests/Coaches/CoachProfileEditorPackTests.swift`,
  `lilyTests/Coaches/CoachNameTests.swift`: `MyCoachStore` and its extensions.
- `lilyTests/Coaches/MyPacksStoreTests.swift`, `lilyTests/Coaches/BookingWriterPackCountTests.swift`,
  `lilyTests/Coaches/BookingWriterPackReplayTests.swift`, `lilyTests/Coaches/PackWriterTests.swift`,
  `lilyTests/Coaches/PackWriterOutcomeTests.swift`: `MyPacksStore`.
- `lilyTests/Coaches/CoachSideAnswersTests.swift`: `CoachAnswerLedger`.
- `lilyTests/Coaches/ReviewPromptTests.swift`, `lilyTests/Coaches/ReviewPromptSessionTests.swift`:
  `ReviewPrompt`.
- `lilyTests/Coaches/RequestSheetHostTests.swift`, `lilyTests/Coaches/RequestSheetYieldTests.swift`,
  `lilyTests/Coaches/RequestSheetPresenterTests.swift`, `lilyTests/Coaches/PackSheetHostTests.swift`,
  `lilyTests/Navigation/AppNavigationRequestSheetTests.swift`: `RequestSheetHost` and its two hosts.
- `lilyTests/Coaches/CoachDoorTests.swift`, `lilyTests/Coaches/CoachDoorWaitTests.swift`,
  `lilyTests/Coaches/CoachDoorPlacementTests.swift`, `lilyTests/Coaches/CoachDoorHintsTests.swift`: `CoachDoor`.
- UI: `lilyUITests/LilyCoachBookingTests+RequestSent.swift` (the request's sheet),
  `lilyUITests/LilyCoachReviewTests.swift` (the review sheet and its prompt),
  `lilyUITests/LilyCoachSetupTests+Becoming.swift` (the door).
