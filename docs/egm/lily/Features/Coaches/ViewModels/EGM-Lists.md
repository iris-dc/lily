# Coaches: ViewModels, part 4: My sessions, My packs, Home's next session and the Coaching pane

Source: `lily/Features/Coaches/ViewModels/` (the files named below). One part of the directory's contract; the
head and the index of the parts are in [`EGM.md`](EGM.md).

The lists of bookings and packs on both sides: My sessions and "My packs" for the person who booked (read from
`BookingsStore` and `PacksStore`), Home's card of the next session, and the Coaching pane for the coach (its own
list of bookings, the packs asked of the coach, and the reads behind the pane as one look). A cancel, a decline
and a close ask first; every word on a booking goes by `BookingWordGating`.

## Interface

- `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel`: My sessions: the caller's
  bookings from the bookings store laid out as an agenda, the cancel of one, and where its cards lead.
  - `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.Routes` (the messenger, the
    place keeper and the navigation; without them the cards lead nowhere), `confirmation`, `cancelling`,
    `state`, `agenda`, `moment`, `canCancel(_:)`, `askToCancel(_:)`, `cancel(_:)`, `reload()`, `open(_:)`,
    `offersMessage(for:)`, `message(_:)`, `preloadCoaches()`.
  - The folding sections:
    `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.fold(of:)`, `shown(_:)`,
    `shown(_:in:)`, `foldedCards(in:)`, `toggle(_:)`, `showMore(of:)`, `showLess(of:)`.
- `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel`: "My packs" on My sessions: the
  caller's packs as the person who asked, the two questions, and the way from a pack to the booking of its next
  session.
  - `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.Routes`, `question`, `writing`,
    `opening`, `listings`, `paneState(over:)`, `load()`, `askToClose(_:)`, `askToWithdraw(_:)`, `confirm(_:)`,
    `book(_:)`.
- `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel`: the caller's next
  session as Home shows it above its lists: `booking(at:)`, `offersMessage(for:)`, `open(_:)`, `message(_:)`.
- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel`: the Coaching
  pane: the coach's bookings laid out as what is to answer and the sessions agreed, and the three writes on
  them; a `BookingHolding`.
  - The list:
    `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.bookings`,
    `hasLoaded`, `loadFailed`, `state`, `loadIfStale()`, `preload()`, `reload()`, `write(on:_:)`, `copy(of:)`,
    `read(_:)`.
  - What waits for the coach's word:
    `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.inviting`,
    `declining`, `cancelling`, `busy`.
  - The pane at a moment:
    `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.rating`,
    `ownCoach`, `isPaused`, `calendar`, `isOnAnotherClock(at:)`, `agenda(at:)`, `waitingCount(at:)`.
  - What a card does:
    `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.open(_:)`,
    `canAnswer(_:)`, `canCancel(_:)`, `askToApprove(_:)`, `approve(_:)`, `approve(_:message:)`,
    `askToDecline(_:)`, `decline(_:)`, `askToCancel(_:)`, `cancel(_:)`, `paneLeft()`, `offersChat(for:)`,
    `openChat(with:)`, `offersChat(with:)`.
- `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel`: the packs on the
  Coaching pane: the requests that wait for the coach's answer and the approved packs clients hold, read off
  `PacksStore`, and the three writes on them: `declining`, `closing`, `busy`, `layout`, `hasAnswered`,
  `loadIfStale(quietly:)`, `reload(quietly:)`, `canAnswer(_:)`, `canClose(_:)`, `approve(_:)`,
  `askToDecline(_:)`, `decline(_:)`, `askToClose(_:)`, `close(_:)`.
- `lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads`: the reads behind the Coaching
  pane as one look with one voice: `loadIfStale()`, `reload()`, `refresh()`.

## Invariants

### My sessions and My packs

- `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel` holds no list:
  `BookingsStore` is the truth and reloads on its own rules;
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.agenda` lays its bookings out
  at the clock's moment.
- A cancel asks first, a request's withdrawal as a confirmed session's
  (`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.askToCancel(_:)`); nothing is
  asked of a booking that can no longer be cancelled or whose cancel is out.
- `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel(_:)` is the caller's
  word on the booking as it stood when asked: the store's copy is held against it by
  `BookingWordGating.standing` (a copy from before the app's last return is read first); one that still stands
  is cancelled through the writer, also past its start; one that moved is not, and the question is put again
  only where `asksAgain` says so. A second tap while a cancel is out is dropped.
- The writer puts the answer back into the store, so the row moves without a reload, and reports a failure
  itself.
- `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.open(_:)` pushes the session's
  page on the Coaches tab's path as the booker;
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.message(_:)` pushes the
  conversation there only while the pane still stands for a signed-in caller who asked (`PlaceKeeping`, guests
  refused).
- "Called off" and "Past" start folded and open a batch of `AppConfig.Coaches.foldedSessionsBatch` at a time;
  how each stands is kept for as long as the pane is
  (`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.fold(of:)`).
- `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.preloadCoaches()` offers the
  fetch-ahead the coaches of the cards that are drawn, in the order the cards stand: waiting, upcoming, then
  what the open folds show; a folded section draws no card.
- `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.listings` are the approved packs
  first, then the requests that wait, each group in the store's order; a pack that ended is not listed.
- `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.paneState(over:)` lets the sessions
  speak first; where there are none, packs to list are content, and packs still awaited keep the pane waiting,
  so "No sessions yet" never stands over a pack about to arrive.
- A close and a withdrawal ask first
  (`lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.askToClose(_:)`);
  `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.confirm(_:)` goes through
  `PackWriting`, which keeps the store right and reports a failure; a second tap for the same pack is dropped.
- `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.book(_:)` needs a pack with a
  session left, no other pack opening and a signed-in caller; it reads the coach from `CoachCache`, else from
  the backend, stores them in the cache, and pushes the coach's schedule with the pack's offer chosen, or the
  coach's page when they take no bookings; nothing opens for a caller who left or moved on meanwhile.
- A coach of a pack who is gone records a change, so the lists read again, and is reported
  (`lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.book(_:)`).
- `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.booking(at:)` is
  `nil` for a guest and in a build without the Coaches tab; otherwise `SessionsAgenda.next` of the store's
  bookings at the moment Home names.
- `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.open(_:)` lands on
  My sessions with the session's page alone over it;
  `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.message(_:)` opens
  the conversation on Home's own stack, and not for a caller who moved on from the card.

### The Coaching pane

- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel` has no store:
  it reads `BookingRepository.bookings(as: .coach)` when the pane shows and, ahead of that, for the count in the
  pane's title; then again once the list is stale by the lists' rules (`ContentFreshness`) or anything of
  coaches changed; one request at a time (`SingleFlight`), never polled; the app's return by itself reads no
  single booking again: only a word on one asks.
- A list held for another caller is dropped before anything is read, and a guest has none
  (`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.loadIfStale()`).
- A change that arrives while a request is out earns one more request in the same run.
- A failure is told once, by who asked: the pane's read reports at once; a read made for the title
  (`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.preload()`)
  keeps its failure until the pane is looked at; a read after a refused write tells nothing, because the writer
  reports.
- `.coachNotFound` on the list empties it and reloads the own coach's store, which settles whether the caller is
  a coach.
- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.bookings` shows,
  in place of the list's copy, a booking a write on another screen answered after the list is read
  (`CoachSideAnswers.answer(to:after:)`), and restores the backend's order by start and id.
- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.write(on:_:)`
  puts the writer's answer in the card's place with no second read; without an answer the list is read again
  quietly.
- Each copy carries the stay it is read in (`BookingStamps`);
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.read(_:)` reads
  one booking again for a word on it: an answer that differs takes the copy's place, is kept in
  `CoachSideAnswers` and records a change; the same one only becomes a copy of this stay.
- Every answer and cancel is the coach's word on the booking as its card, sheet or question showed it: one word
  on a booking at a time; `BookingWordGating.standing` decides; nothing is sent when the copy could not be read,
  is gone or moved, nor when the clock at the tap no longer allows the write
  (`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.approve(_:message:)`).
- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.askToApprove(_:)`
  raises the invitation's sheet where the person who booked can be written to, and approves at once where they
  cannot; a decline and a cancel ask first; a proposed time is answered on the session's own page, never here.
- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.cancel(_:)`
  puts its question again only where `BookingWordGating.asksAgain` says so.
- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.paneLeft()`
  clears the invitation's sheet and the two questions, so none presents itself again, unasked, when the pane
  comes back.
- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.calendar`
  is the device's calendar on the coach's own clock (the own coach's zone, else the first booking's, else the
  device's): today, the week and every time the pane words are the coach's wherever the device is.
- `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.waitingCount(at:)`
  counts each booking that waits for the coach once, at the minute the pane is drawn at.
- `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel` holds no list:
  `PacksStore` reads the coach's side by its own rules;
  `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.hasAnswered` is true
  once the store answered or failed, before which the pane does not say that nothing waits.
- `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.canAnswer(_:)` and
  `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.canClose(_:)` go by the
  pack as the store holds it at the tap, whatever a row drawn earlier shows, and are false while a write is out
  for it; a decline and a close ask first; nothing is read here after a write: the writer keeps the store right.
- `lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads.loadIfStale()` asks the bookings
  and, quietly, the packs together; a look that failed is told once: the bookings' failure speaks first, and the
  packs' kept failure is told only when the bookings answered.
- `lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads.refresh()` reads the own coach
  only after both lists answered.

## Side Effects

- Network, through protocols: `BookingRepository.bookings(as:)` and `booking(id:)`
  (`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.loadIfStale()`);
  `BookingsStore`, `PacksStore` and `CoachProfileStore` reads; `BookingWriting` and `PackWriting` writes;
  `CoachRepository.coach(id:)`
  (`lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.book(_:)`);
  `SessionMessaging.conversation`; `CoachPreloading.preload`.
- Other screens: `ChangeTracker.recordChange` for a booking that moved behind the pane and for a pack's coach
  who is gone; `CoachSideAnswers.keep`; `CoachCache.store`.
- Popup: the pane's failed read, a failed read of a pack's coach; the writers and the stores report their own.
- Navigation: `AppNavigation.pushOnCoaches`, `showCoaches(_:pushing:)` and `openInHome`
  (`lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.open(_:)`); the
  pane's `onSession` and `onConversation` closures.

## Verification

Run `./scripts/ci.sh unit`. Suites under `lilyTests/Coaches/`: `MySessionsViewModelTests.swift`,
`MySessionsCancelQuestionTests.swift`, `MySessionsFoldTests.swift`, `MySessionsRefreshTests.swift`,
`FoldedSessionsSectionTests.swift`, `SessionsAgendaTests.swift`, `MyPacksViewModelTests.swift`,
`MyPacksStaleCardTests.swift`, `HomeNextSessionViewModelTests.swift`, `CoachesAwaitedPlaceTests.swift`,
`CoachingDashboardViewModelTests.swift`, `CoachingDashboardAnswerTests.swift`,
`CoachingDashboardWordTests.swift`, `CoachingDashboardInviteTests.swift`, `CoachingDashboardPreloadTests.swift`,
`CoachingDashboardClockTests.swift`, `CoachingPacksViewModelTests.swift`, `CoachingPacksRefusalTests.swift`,
`CoachingPackChatTests.swift`, `CoachingPaneReadsTests.swift`, `CoachingPaneQuestionsHostedTests.swift`,
`CoachSideAnswersTests.swift`, `CoachPaneCountsTests.swift`. UI: `lilyUITests/LilyCoachSessionsTests.swift` with
its `+Cards`, `+ChatCards` and `+ToAnswer` files, `LilyCoachingTests.swift` with its `+Cancel`, `+Cards`,
`+ChatCards`, `+PackCards`, `+Pane` and `+Recent` files, `LilySmokeTests+NextSession.swift`.
