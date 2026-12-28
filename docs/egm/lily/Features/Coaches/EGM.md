# Coaches

Source: `lily/Features/Coaches/`

This file is the feature's blueprint: its sub-directories, who owns what, and the flows across them. The rules of
each directory are in that directory's contract, linked below; nothing is repeated here.

Coaches lets a user become a coach (a profile, one to six offers, general hours, photos), lets anyone find a
coach, open their page, pick a start from their week and ask for a session, and gives both sides one page per
session: approval, a new time, cancellation, notes, a review. A coach may sell packs of sessions. The feature is
the shell's Coaches tab with three panes (`lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment`:
Find, My sessions, Coaching) and the pages pushed over them.

The feature never selects its tab in a build without it, never shows one caller another caller's bookings, coach
or packs, never polls, and never writes around its writers and stores: every booking write goes through
`BookingWriting`, every pack write through `PackWriting`, every write of the caller's coach through
`CoachProfileStore`.

## Sub-directories

- Models: [`./Models/EGM.md`](./Models/EGM.md). The `nonisolated`, `Sendable` values: the wire records
  (`Coach`, `Booking`, `SessionPack`, `CoachReview`, `CoachSlots`), the drafts the editors fill (`CoachDraft`,
  `CoachOfferDraft`, `HoursRuleDraft`), the rules as values (`SlotCalendar`, `WeekGrid`, `SessionsAgenda`,
  `CoachingAgenda`, `SessionStanding`), the navigation values (`CoachDestination`, `SessionDestination`,
  `NewTimeDestination`, `CoachesSheet`, `SentRequest`) and the formats (`SessionTimeFormat`, `CoachHoursFormat`).
  Models import no store, repository or view.
- Interfaces: [`./Interfaces/EGM.md`](./Interfaces/EGM.md). The four boundaries (`CoachRepository`,
  `MyCoachRepository`, `BookingRepository`, `PackRepository`), the stores' protocols (`BookingsStore`,
  `CoachProfileStore`, `PacksStore`, `CoachSideAnswers`), the writes (`BookingWriting`, `PackWriting`,
  `CoachPhotoWriting`), the rule for a word on a booking (`BookingWordGating`), the session's cache
  (`CoachCache`, `CoachPreloading`), what the device keeps (`CoachFilterStore`, `CoachDoorHints`,
  `PackRequestKeeping`), the sheets' raisers (`RequestSheetRaising`, `PackSheetRaising`, `RequestSheetStanding`)
  and the routes other features call (`BookingNoticeOpening`, `CoachLinkOpening`, `SessionMessaging`).
- Implementations: [`./Implementations/EGM.md`](./Implementations/EGM.md). The Laurel repositories
  (`RemoteCoachRepository`, `RemoteMyCoachRepository`, `RemoteBookingRepository`, `RemotePackRepository`), the one
  mock world behind all four boundaries (`MockCoachRepository` and its fixtures), the writers (`BookingWriter`,
  `CoachSideBookingWriter`, `PackWriter`, over the shared frame `AnsweredWrite`), `BookingWordGate`, the session's
  cache and its fetch-ahead (`InMemoryCoachCache`, `CoachPreloader`), and the device stores
  (`UserDefaultsCoachFilterStore`, `SnapshotCoachDoorHints`, `SnapshotPackRequestLedger`).
- State: [`./State/EGM.md`](./State/EGM.md). What outlives a screen: `MyBookingsStore`, `MyCoachStore`,
  `MyPacksStore`, `CoachAnswerLedger`, `ReviewPrompt`, `RequestSheetHost` (a session's request and "Get a pack")
  and `CoachDoor`.
- Services: [`./Services/EGM.md`](./Services/EGM.md). `BookingNoticeOpener` (where a notice lands),
  `CoachLinkRouter` (where a coach's link lands), `SessionMessenger` (the conversation with the other side),
  `BookingReread`, `MySessionsRefresh`, `StartsFlight`, `CoachSharing` and the awaited place of a conversation.
- ViewModels: [`./ViewModels/EGM.md`](./ViewModels/EGM.md). One model per screen: Find (`CoachListViewModel`), a
  coach's page (`CoachPageViewModel`), all reviews (`CoachReviewsViewModel`), the schedule page
  (`CoachScheduleViewModel`), the sent request (`RequestSentModel`), "Get a pack" (`PackRequestViewModel`), My
  sessions (`MySessionsViewModel`, `MyPacksViewModel`), a session's page (`SessionPageViewModel`), a new time
  (`NewTimeViewModel`), the Coaching pane (`CoachingDashboardViewModel`, `CoachingPacksViewModel`,
  `CoachingPaneReads`, `CoachPaneCounts`), the approval and the notes sheets (`ApproveInviteViewModel`,
  `SessionNotesViewModel`), the coach's own schedule (`CoachingScheduleViewModel`), the profile draft
  (`CoachProfileEditor`), the photos (`CoachPhotosModel`), the become-a-coach flow (`CoachWizardModel`), the
  review (`CoachReviewViewModel`), the share sheet (`CoachShareViewModel`) and Home's next session
  (`HomeNextSessionViewModel`).
- Views: [`./Views/EGM.md`](./Views/EGM.md). The tab and its root (`CoachesTab`, `CoachesView`), Find and its
  filter, a coach's page, the schedule page and its week pager, the request's sheet, My sessions, a session's
  page, the Coaching pane and the coach's editors, packs, reviews, photos and the become-a-coach flow. The
  contract is in parts (`EGM-Root.md`, `EGM-Find.md`, `EGM-CoachPage.md`, `EGM-Booking.md`, `EGM-Session.md`,
  `EGM-Sessions.md`, `EGM-Editors.md`, `EGM-Packs.md`, `EGM-Reviews.md`, `EGM-Photos.md`, `EGM-Wizard.md`), with
  the index in its `EGM.md`.

The composition root builds everything in `lily/App/`: the app-lifetime objects in
`lily/App/AppDependencies+Coaches.swift:CoachDependencies` and `lily/App/AppDependencies+Packs.swift:PackDependencies`,
the screens' models in `AppDependencies+Coaches`, `+CoachRequest`, `+Sessions`, `+SessionNotes`, `+CoachingPane`,
`+PlayerPacks`, `+CoachPhotos`, `+CoachDoors`, `+CoachShare`, `+HomeNextSession` and `+PackNotices`. Constants are
in `lily/Config/AppConfig+Coaches.swift` and `lily/Config/AppConfig+CoachDoors.swift`, tokens in
`lily/Config/DesignTokens+Coaches.swift`, copy in `AppBranding`'s coach files, refusals' copy in
`ErrorMessageMapper+Coaches`.

## Who owns what

- The feature flag: `AppConfig.FeatureFlags.coaches` (`lily/Config/AppConfig+Coaches.swift:coaches`). The shell
  shows the tab and loads the caller's bookings and coach only while it is on
  (`lily/Features/Shell/Services/ShellSync.swift:ShellSync.loadBlocksThenCoaching`).
- The coach-changes counter: one `ChangeTracker` (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.changes`,
  handed out as `AppDependencies.coachChanges`). Every list, page and pane of coaches reloads when it moves; the
  writers and stores record on it; a live inbox notice and a booking's or pack's realtime row record on it
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`).
- The caller's bookings as the person who booked: `MyBookingsStore`, the one source for My sessions, Home's next
  session, the review prompt and "Write a review".
- The caller's own coach: `MyCoachStore`. `isCoach` decides whether the Coaching pane is offered
  (`lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.offered`); the profile editor, the hours,
  the usual invitation and the photos all write through it. A rename or a new account photo marks it stale.
- The caller's packs on both sides: `MyPacksStore`.
- The bookings a coach holds for others: no store. The Coaching pane's model reads its own list
  (`CoachingDashboardViewModel`), and `CoachAnswerLedger` keeps what the coach's own writes answered until that
  list has read them.
- Find's list: `CoachListViewModel`, kept for the app's lifetime by
  `lily/Features/Shell/Services/ShellLists.swift:ShellLists.coaches`, with its filter on the device
  (`CoachFilterStore`) and its last answer as a snapshot.
- The coaches read this session: `InMemoryCoachCache`, a first-frame hint for a coach's page; `CoachPreloader`
  fills it ahead for the cards of My sessions.
- The Coaches stack and the selected pane: `AppNavigation` (`coachesPath`, `coachesSegment`, the landings in
  `lily/Core/Navigation/AppNavigation+Coaches.swift:AppNavigation.showCoaches`). `CoachesTab` is the one
  `NavigationStack` on that path; pages are pushed by value and built in
  `lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations`.
- The sheets above the stack: the request's and the pack's sheet (`RequestSheetHost`, presented by `CoachesTab`),
  the become-a-coach flow and its sign-in (`CoachDoor.sheet`), and the review (`ReviewPrompt.presented`, presented
  once on the shell).
- A booking's writes: `BookingWriter` behind `CoachSideBookingWriter`
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.bookingWriter`). A pack's writes: `PackWriter`
  (`lily/App/AppDependencies+Packs.swift:PackDependencies.writer`).
- Time: hours and dates are the coach's zone's; the device shows starts in its own. The slot rule is one value
  (`lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar`), which the mock judges by too.

## Flows

Each step names the type that does it; the rules are in that type's directory.

Finding and asking for a session:

1. Find draws `CoachListViewModel`'s coaches (`CoachFindView`, `CoachCard`); the filter is a full-screen form
   (`CoachFilterSheet`).
2. A card pushes `CoachDestination`; `CoachPageViewModel` starts from the opener's copy or the session's cache
   and reads the coach and their reviews (`CoachRepository`).
3. "Book a session" pushes `CoachScheduleDestination`; `CoachScheduleViewModel` reads the starts a week at a time
   through its `StartsFlight` and draws them in the week pager.
4. A start and Continue raise the request's sheet (`RequestSheetRaising.raise`); the form sends through
   `BookingWriting.request` under the request's client id.
5. The answer is placed in `MyBookingsStore` by the writer; the sheet says "Request sent" (`RequestSentModel`,
   with "Say hello" through `SessionMessaging.send`), and the host leads the caller on to My sessions under the
   sheet (`lily/Core/Navigation/AppNavigation+Coaches.swift:AppNavigation.landOnCoaches`, with a `SentRequest`).

A session, both sides:

1. My sessions (`MySessionsViewModel` over `MyBookingsStore`, as a `SessionsAgenda`) and the Coaching pane
   (`CoachingDashboardViewModel`, as a `CoachingAgenda`) list sessions as cards; a card pushes
   `SessionDestination`.
2. `SessionPageViewModel` holds one booking for one side (`BookingRole`) and offers what that side may do at that
   moment (`SessionAction`, `SessionStanding`): approve (with an invitation, `ApproveInviteViewModel`), decline,
   cancel, propose a new time (`NewTimeDestination`, `NewTimeViewModel`), answer a proposed time, write or remove
   notes (`SessionNotesViewModel`), message the other side, review.
3. Before a word is written on a copy from before the app's last return, the copy is read again
   (`BookingWordGating`, `BookingReread`).
4. Every write goes through `BookingWriting`: the booker's answer lands in `MyBookingsStore`, the coach's in
   `CoachAnswerLedger`, a pack's session moves its pack's count in `MyPacksStore`, and the coach-changes counter
   moves.

The coach's side:

1. A door on the Coaches root (`CoachDoor`, drawn by `CoachDoorCard`) opens the become-a-coach flow
   (`CoachWizardModel` over the shared wizard chrome), for a guest after the sign-in sheet; a request from Profile
   reaches the same door (`lily/Core/Navigation/AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizard`).
2. The flow and the editors fill one draft model (`CoachProfileEditor` over `CoachDraft`) and write through
   `MyCoachStore.create` and `save`; photos go through `CoachPhotosModel` and `CoachPhotoWriting`.
3. The Coaching pane pushes the coach's own pages (`CoachingDestination`: schedule, offers, profile, photos); the
   schedule editor (`CoachingScheduleViewModel`) writes one date's hours through `MyCoachStore.setHours` and
   `resetHours`.

Packs:

1. An offer lists its packs on the coach's page; a pack's row raises "Get a pack" on the tab's sheet
   (`PackRequestSheetHost`, `PackRequestViewModel`), sent through `PackWriting.request` under an id kept on the
   device (`PackRequestKeeping`).
2. The coach answers on the Coaching pane (`CoachingPacksViewModel`); the person who asked sees the pack under
   "My packs" (`MyPacksViewModel`) and books its sessions on the coach's schedule page, through
   `BookingWriting.request` with the pack's id.

Reviews:

1. `ReviewPrompt` raises the review sheet for a finished session the device has not asked about; "Rate" and
   "Write a review" open it for the session they name.
2. `CoachReviewViewModel` posts through `BookingWriting.review`; the coach's page and all reviews
   (`CoachReviewsViewModel`) reload on the counter.

Notices, links and the rest of the app:

- Inbox cards, tapped notifications, a session's or a pack's card in a conversation and a row of Activity open
  through `BookingNoticeOpening` and `PackNoticeOpening` (`BookingNoticeOpener`): the session's page over its
  side's pane, or the pack's pane (`lily/Features/Inbox/ViewModels/InboxViewModel.swift:InboxViewModel`,
  `lily/Core/Push/PushCoordinator.swift:PushCoordinator`, `lily/Features/Chat/Views/BookingRowView.swift:BookingRowView`,
  `lily/Features/Chat/Views/PackRowView.swift:PackRowView`,
  `lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader`).
- A coach's share link (`CoachShareLink`, `https://iskra.red/coach/<id>`) opens their page through
  `CoachLinkOpening` (`CoachLinkRouter`), from a universal link, `-open-url` or a link in a chat message
  (`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener`).
- Home shows the caller's next session (`HomeNextSessionViewModel`, drawn by
  `lily/Features/Shell/Views/HomeNextSession.swift`) from `MyBookingsStore`.
- The conversation with the other side is a direct conversation of the People feature, started through
  `ConversationStarting`; messages from outside a chat go through `RoomMessageSending`.

## Invariants

- Without the flag the feature moves nothing: no tab, no landing, no load, no prompt
  (`lily/Core/Navigation/AppNavigation.swift:AppNavigation.shows`,
  `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`,
  `lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter.receive`).
- One source per kind of content (the three stores above); a screen that needs it takes the store's protocol and
  never keeps a second copy as the truth.
- Reads follow the lists' staleness rules and the coach-changes counter; nothing reads in a loop or on a timer
  (`lily/Core/Changes/StoreLoader.swift:StoreLoader`).
- Every write is repeated once on `TRY_AGAIN`, reads a lost answer back before anything is reported, logs its key
  event with ids only and reports a failure to the shared popup
  (`lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite`,
  `lily/Core/Networking/WriteGate.swift:WriteGate`).
- Creates are idempotent by a client id: a session's request (`BookingRequest.clientBookingId`) and a pack's
  request (`PackRequestKeeping`).
- An answer that arrives for a caller who left, or after the caller moved on from the place they asked at, is
  dropped (`lily/Core/Auth/Interfaces/IdentityProvider.swift:IdentityProvider.isStillCaller`,
  `lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping`).
- Everything held for a caller is cleared when their session ends: the stores, the ledger, the cache, the
  preloader, the review prompt and both request sheets are `SessionObserver`s
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.sessionObservers`,
  `lily/App/AppDependencies+Packs.swift:PackDependencies.sessionObservers`).
- Wire kinds tolerate values the app does not know (`BookingStatus`, `BookingRole`, `BookingEvent`, `ReviewTag`,
  `PackStatus`, `PackEvent` as `WireNamedKind`).
- The mock world keeps the backend's rules and order, one instance behind all four boundaries
  (`lily/Features/Coaches/Implementations/MockCoachRepository.swift:MockCoachRepository`).
- Logs use `LogCategory.coaches` and carry ids and counts only: never a name, a note, a review's text or stars,
  a message or a query.
- One layer of sheets: what a page inside a sheet opens is a page pushed on that sheet's stack.
- Pages hide the tab bar on a compact width and pin their action bar; layout switches on `LayoutMode`, never the
  device.

## Side Effects

- Network: Laurel's coach routes (`lily/Config/AppConfig+Coaches.swift`: `/api/coaches`, `/api/me/coach`,
  `/api/me/bookings`, `/api/bookings`, the packs' routes), through the four repositories.
- Disk: the caller's coach, Find's last answer, the asked reviews, the door's hint and the kept pack requests as
  per-user snapshots swept with the session; Find's filter in `UserDefaults`.
- Navigation: the Coaches tab's stack and pane, the shell's sheets lowered by a landing.
- Other features: the inbox, push, chat rows, Profile's Activity and Home read and open through the protocols
  above; direct conversations and room sends go through People and Chat.
- Notifications: none are scheduled here; booking and pack pushes arrive through `Core/Push`.

## Verification

- Unit suites: `lilyTests/Coaches/` (the stores, writers, models and view models), with the feature's cases in
  `lilyTests/Inbox/`, `lilyTests/Push/`, `lilyTests/Chat/`, `lilyTests/Profile/`, `lilyTests/Navigation/` and
  `lilyTests/App/`. Harnesses: `lilyTests/Support/CoachHarness.swift`, `lilyTests/Support/CoachingHarness.swift`,
  `lilyTests/Support/CoachScheduleHarness.swift`, `lilyTests/Support/CoachScreenDoubles.swift`,
  `lilyTests/Support/SessionDoubles.swift`, `lilyTests/Support/PackDoubles.swift`.
- UI classes: `lilyUITests/LilyCoachesTests.swift` (Find, the filter, a coach's page, links, share, photos),
  `lilyUITests/LilyCoachBookingTests.swift` (the schedule page, the request, packs),
  `lilyUITests/LilyCoachSessionsTests.swift` (My sessions and a session's page),
  `lilyUITests/LilyCoachingTests.swift` (the Coaching pane), `lilyUITests/LilyCoachSetupTests.swift` (becoming a
  coach and the editors), `lilyUITests/LilyCoachReviewTests.swift` (reviews), each with its `+Area` files.
- Each sub-directory's contract names its own suites.
