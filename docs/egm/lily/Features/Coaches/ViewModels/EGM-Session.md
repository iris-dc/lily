# Coaches: ViewModels, part 3: a session's own page, the notes sheet and the invitation sheet

Source: `lily/Features/Coaches/ViewModels/` (the files named below). One part of the directory's contract; the
head and the index of the parts are in [`EGM.md`](EGM.md).

A session's own page, for the person who booked and for the coach, and the two sheets it and the Coaching pane
raise: the coach's notes on a finished session and the invitation an approval carries. The page draws at once
the booking its opener holds and reads the booking behind that; every write is the caller's word on the booking
as they saw it and goes by `BookingWordGating`.

## Interface

- `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel`: a session's own page; a
  `BookingHolding`.
  - State: `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.destination`,
    `bookingID`, `booking`, `phase`, `role`, `isWriting`, `isGone`, `tookNewTimeFirst`, `confirmation`, `asked`,
    `inviting`.
  - Reads and the one way of a write:
    `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.loadIfStale()`, `retry()`,
    `take(_:)`, `write(for:about:_:)` with its `WriteOutcome` (`landed`, `refused`, `moved`, `unsent`),
    `copy(of:)`, `read(_:)`.
  - Writes that ask first:
    `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToApprove()`,
    `approve()`, `approve(message:)`, `askToDecline()`, `askToCancel()`, `raise(_:)`, `confirm(_:)`,
    `send(_:on:_:)`.
  - A new time:
    `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.proposedTime(at:)`,
    `hasAnswerToGive(at:)`, `answersProposal`, `withdrawsProposal`, `newTimeDestination`, `pickNewTime()`,
    `acceptProposal()`, `askToDeclineProposal()`, `askToWithdrawProposal()`, `withdrawProposal(_:)`,
    `saysNewTimeWasTaken(at:)`.
  - What the page offers at a moment:
    `lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.actions(at:)`,
    `steps(at:)`, `offersAnswer(at:)`, `cancel(at:)`, `calendarDraft`, `message()`; each of the first four also
    as a property judged by the page's own clock.
- `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel`: the sheet a coach writes
  a finished session's notes on; a `DraftSubmitting`: `booking`, `draft`, `removalAsked`, `isSubmitting`,
  `isDone`, `issues`, `isEdit`, `canSubmit`, `canRemove`, `prepare()`, `submit()`, `askToRemove()`, `remove()`.
- `lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel`: the sheet a coach
  approves a request on: `booking`, `format`, `invitation`, `savesUsualText`, `isApproving`, `offerLine`,
  `packLine`, `send()`, `approveWithoutMessage()`.

## Invariants

### Reading the booking

- `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.loadIfStale()` reads `GET
  /api/bookings/{id}` on the first appearance, whenever anything of coaches changed, and once each time the app
  comes back from the background to the page (`AppStays`, through
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.words`); never on a timer,
  never twice for one occasion, and never again for a booking that is gone.
- A read is the page's own, keyed by the change count and the stay it is sent for: a call made while a read for
  the same occasion is out joins it, and a view's task that restarts takes no request down
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.read(_:)`).
- An answer is dropped when the caller changed meanwhile, when a write landed after the read is sent, and when
  it is asked in an earlier stay than what is on screen
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.writesLanded`).
- The page's first read is judged against the copy it opened on, and a read after a return against the copy from
  before it: a booking that differs records a change on `ChangeTracker`, so the lists behind the page read
  again; any other read records nothing, so no read leads to another
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.show(_:readFor:tellingTheLists:)`).
- `.bookingNotFound` sets
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.isGone` and records one
  change; any other failure keeps what is on screen, is reported unless the read is the quiet one after a
  refused write, and offers a retry only with nothing to draw.
- `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.retry()` starts nothing
  beside a read that is out.
- `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.phase` is `gone`, `arrived`,
  `failed` or `waiting`; a booking read again in place is no new arrival.
- `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.role` is what the booking
  says once it is known, else what the opener said.
- `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.take(_:)` takes the booking
  a page pushed over this one hands back, at once, as a write's answer is taken; `nil` marks the booking gone.

### A write is the caller's word

- `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.write(for:about:_:)` is the
  one way a write leaves the page: one at a time (a second is `unsent`); the page's copy is held against the
  booking the caller saw by `BookingWordGating.standing`; the opener's copy counts as unread (its stay is
  `nil`), so a word on it waits for the page's own read; a booking that moved is not written on (`moved`); a
  copy that could not be read is `unsent`.
- The writer's answer takes the booking's place at once and no second read follows it; without an answer the
  writer reported why, and the booking is read again quietly (`refused`).
- `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.copy(of:)` answers `nil` for
  another booking's id and for a booking that is gone.
- A question remembers the booking it is raised over
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.asked`);
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.confirm(_:)`
  writes on that one, and judges an answer or a decline again by the page's own clock, because a question may
  stand open past the session's start.
- A cancel that still stands as asked is sent also past the start: the backend's refusal says what happened; one
  that moved is not sent, and its question is put again only where `BookingWordGating.asksAgain` says so
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToCancel()`).
- `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToApprove()`
  raises the invitation's sheet where the person who booked can be written to (`SessionMessaging.offersChat`),
  and approves at once where they cannot.
- `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.approve(message:)`
  is the coach's word on the request the sheet is raised for; the sheet closes
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.inviting` is cleared) once
  the request is no longer one to answer or the booking is gone.
- A decline, a cancel, a proposed time's decline and its withdrawal ask first; accepting a proposed time asks
  nothing
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.acceptProposal()`).
- A word about a proposed time is held against the proposal's id (`BookingWord.proposal`): another proposal
  behind the question is not answered on it
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.send(_:on:_:)`).
- `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.withdrawProposal(_:)`
  sets `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.tookNewTimeFirst` when
  the landed answer stands at another start than the question named: the other side's accept came first; the
  line shows until the booking changes again or a new time is proposed
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.saysNewTimeWasTaken(at:)`).
- `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.newTimeDestination`
  is `nil` for a side that may not propose; its `SessionHandOver` holds the page weakly;
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.pickNewTime()` does
  nothing while a write is out.
- The view hands in the minute it is drawn at, so the controls leave when the start passes; a tap is judged by
  the page's own clock
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.actions(at:)`).
- `lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.message()` opens the
  conversation only while the page still stands for the caller who asked (`PlaceKeeping`).
- Logs under `.coaches`: "Session … opened as the …" once per screen instance, "Loaded booking …" at info, "is
  gone; its page says so" and "changed behind …; nothing is sent" at warning, a failed read at error; a moved
  booking is one debug line under `.cache`
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.loadIfStale()`).

### The notes sheet

- `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel` opens on the notes the
  booking carries, or empty for the first write.
- `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.canSubmit` needs a valid
  draft that differs from the notes the sheet opened on;
  `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.canRemove` needs existing
  notes; neither while a write is out.
- `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.submit()` and
  `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.remove()` go through
  `BookingWriting`, which reports a failure itself; with an answer the sheet hands a `SessionNotesWrite` (the
  answer beside the notes it opened on) to whoever raised it and is done; without one it stays as it is.
- A removal asks first
  (`lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.askToRemove()`) and
  removes the notes for both sides, whatever the draft says by then.
- The log says whether the sheet opened for an edit or a first write, never the words
  (`lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.prepare()`).

### The invitation sheet

- `lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel` words the day and the
  time in the app's language on the coach's own clock (the own coach's zone, else the booking's), and opens on
  the invitation composed from the request and the usual text `CoachProfileStore` holds.
- Either button approves through the closure the raising screen handed in, which runs the write as it runs its
  others; this model only keeps the sheet locked for the wait and drops a second tap
  (`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.isApproving`).
- `lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.send()` needs a message
  the backend takes (`ApproveInvitation.canSend`).
- After an approval that landed, and only with the switch on while it is offered, the usual part is saved
  through `CoachProfileStore.saveInvitation`; no usual part with the switch on removes the stored text; a
  failure of that save is reported by the store, logged here at warning, and changes nothing about the approval.
- The switch turns off whenever its meaning flips between keeping a text and removing the stored one
  (`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.invitation`).

## Side Effects

- Network, through protocols: `BookingRepository.booking(id:)`
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.loadIfStale()`); every
  write through `BookingWriting`; `SessionMessaging.conversation`; `CoachProfileStore.saveInvitation`
  (`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.send()`).
- Other screens: `ChangeTracker.recordChange` when the booking moved behind the page or is gone; the writer
  tells the stores of every answer.
- Popup: a failed read that is not the quiet one; every write's failure is the writer's to report; the word gate
  reports a cancel whose session moved in time.
- Navigation: `onConversation` and `onNewTime` push pages on the tab's path
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.pickNewTime()`).
- Tasks: one unstructured task per read occasion, held in the model until it answers.

## Verification

Run `./scripts/ci.sh unit`. Suites under `lilyTests/Coaches/`: `SessionPageViewModelTests.swift`,
`SessionPageWriteTests.swift`, `SessionPageWordTests.swift`, `SessionPageCancelQuestionTests.swift`,
`SessionPageReturnTests.swift`, `SessionPageReturnHostedTests.swift`, `SessionPageNewsTests.swift`,
`SessionPageOpenerCopyTests.swift`, `SessionPageHandOverTests.swift`, `SessionPageInviteTests.swift`,
`SessionPageProposalTests.swift`, `SessionPageProposalOutcomeTests.swift`, `SessionActionTests.swift`,
`SessionTimelineTests.swift`, `SessionNotesViewModelTests.swift`, `SessionNotesRemovalTests.swift`,
`SessionNotesCompositionTests.swift`, `ApproveInviteViewModelTests.swift`, `ApproveInvitationTests.swift`,
`BookingWordGateTests.swift`. UI: `lilyUITests/LilyCoachSessionsTests.swift` with its `+Session`, `+NewTime`,
`+NewTimeTold`, `+Notes`, `+MeetingPoint` files, `LilyCoachingTests+ApproveInvite.swift`,
`LilyCoachingTests+Notes.swift`.
