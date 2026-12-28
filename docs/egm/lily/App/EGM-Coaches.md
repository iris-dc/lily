# App: coaches and session packs

Source: `lily/App/` (15 of its files). Part of the directory's contract; the index and the rules all parts share
are in [EGM.md](EGM.md).

What the composition root holds and builds for the Coaches tab: the four boundaries as a set, the stores and writers
of the app's lifetime (bookings, the caller's own coach, packs, the review prompt, the request sheets' hosts), the
factories of every coaching screen, the links to a coach's page and where a notice about a booking or a pack leads.

Every screen writes a booking through the one booking writer and a pack through the one pack writer; nothing here
builds a second store of the caller's bookings, coach or packs, and no factory decides which pane a notice opens
(the notices' opener does).

## Interface

### The collaborators

- `lily/App/AppDependencies+Coaches.swift:CoachRepositories`: the four boundaries (`coaches`, `myCoach`,
  `bookings`, `packs`) and `raisesReviewPrompt`: `remote(client:logger:)`, or in a mock run
  `mock(world:raisesReviewPrompt:)` over one mock world.
- `lily/App/AppDependencies+Coaches.swift:CoachDependencies`: the coaches collaborators of the app's lifetime:
  `changes`, `myBookings`, `myCoach`, `myPacks`, `coachAnswers`, `bookingWriter`, `reviewPrompt`, `requestSheet`,
  `packSheet`, `bookingNotices`, `cache`, `preloader`, and `sessionObservers`.
- `lily/App/AppDependencies+Packs.swift:PackDependencies`: `repository`, `myPacks`, `writer`, `sessionObservers`.
- `lily/App/AppDependencies+Coaches.swift:makeCoachDependencies()`,
  `lily/App/AppDependencies+Packs.swift:makePackDependencies()`: what the lazy `coaches` and `packs` are built by.
- `lily/App/AppDependencies+CoachRequest.swift:makeRequestSheets(over:logger:)`: the hosts of the session
  request's sheet and of "Get a pack".
- `lily/App/AppDependencies+Coaches.swift:makeCoachFilterStore(startsFresh:defaults:logger:)`: Find's filter as
  last set.
- `lily/App/AppDependencies+Coaches.swift:wireBookingNotices()`: what a notice about a booking or a pack reaches.

### Accessors

- `coachRepository`, `myCoachRepository`, `bookingRepository`, `coachChanges`, `myBookings`, `myCoach`,
  `bookingWriter`, `reviewPrompt`, `bookingNotices`, `coachCache`, `coachPreloader`
  (`lily/App/AppDependencies+Coaches.swift:coachChanges`).
- `myPacks`, `packWriter` (`lily/App/AppDependencies+Packs.swift:packWriter`); `packNotices`
  (`lily/App/AppDependencies+PackNotices.swift:packNotices`); `packRequests`
  (`lily/App/AppDependencies+PlayerPacks.swift:packRequests`).
- `requestSheet`, `packSheet` (`lily/App/AppDependencies+CoachRequest.swift:requestSheet`).
- `coachDoorHints` (`lily/App/AppDependencies+CoachDoors.swift:coachDoorHints`); `coachPhotoWriter`
  (`lily/App/AppDependencies+CoachPhotos.swift:coachPhotoWriter`); `bookingSides`
  (`lily/App/AppDependencies+BookingSide.swift:bookingSides`).
- `bookingWords`, `calendarEditor` (`lily/App/AppDependencies+Sessions.swift:bookingWords`).
- `coachLinks`, `coachSharing` (`lily/App/AppDependencies+CoachShare.swift:coachLinks`).

### Factories

- Finding and booking: `lily/App/AppDependencies+Coaches.swift:makeCoachListViewModel`,
  `lily/App/AppDependencies+Coaches.swift:makeCoachPageViewModel`,
  `lily/App/AppDependencies+Coaches.swift:makeCoachReviewsViewModel`,
  `lily/App/AppDependencies+Coaches.swift:makeCoachReviewViewModel`,
  `lily/App/AppDependencies+CoachRequest.swift:makeCoachScheduleViewModel`,
  `lily/App/AppDependencies+PlayerPacks.swift:makePackRequestViewModel`,
  `lily/App/AppDependencies+CoachShare.swift:makeCoachShareViewModel`.
- My sessions: `lily/App/AppDependencies+Coaches.swift:makeMySessionsViewModel`,
  `lily/App/AppDependencies+PlayerPacks.swift:makeMyPacksViewModel`,
  `lily/App/AppDependencies+PlayerPacks.swift:refreshMySessions()`,
  `lily/App/AppDependencies+HomeNextSession.swift:makeHomeNextSessionViewModel`.
- A session's page: `lily/App/AppDependencies+Sessions.swift:makeSessionPageViewModel`,
  `lily/App/AppDependencies+Sessions.swift:makeSessionMessenger`,
  `lily/App/AppDependencies+Sessions.swift:makeRoomMessageSender`,
  `lily/App/AppDependencies+NewTime.swift:makeNewTimeViewModel`,
  `lily/App/AppDependencies+SessionNotes.swift:makeSessionNotesViewModel`,
  `lily/App/AppDependencies+ApproveInvite.swift:makeApproveInviteViewModel`.
- The coach's own side: `lily/App/AppDependencies+CoachingPane.swift:makeCoachingDashboardViewModel`,
  `lily/App/AppDependencies+CoachingPane.swift:makeCoachingPacksViewModel`,
  `lily/App/AppDependencies+CoachingPane.swift:makeCoachingPaneReads`,
  `lily/App/AppDependencies+CoachingPane.swift:makeCoachPaneCounts`,
  `lily/App/AppDependencies+CoachingPane.swift:makeCoachingScheduleViewModel`,
  `lily/App/AppDependencies+Coaches.swift:makeCoachProfileEditor`.
- Becoming a coach: `lily/App/AppDependencies+CoachDoors.swift:makeCoachDoor`,
  `lily/App/AppDependencies+CoachDoors.swift:makeCoachWizardModel`,
  `lily/App/AppDependencies+CoachPhotos.swift:makeCoachPhotosModel`,
  `lily/App/AppDependencies+CoachPhotos.swift:makeCoachFlowPhotosModel`.

### Links

- `lily/App/AppDependencies+CoachShare.swift:receiveLink(_:)`: a link the app is opened with, from a caller that
  cannot wait; `lily/App/AppDependencies+CoachShare.swift:openLink(_:)` opens it and answers whether a router
  took it.

## Invariants

### One of each

- One mock world stands behind all four boundaries in a mock run, so a request holds its time on the coach's
  slots and a review moves the rating (`lily/App/AppDependencies+Coaches.swift:CoachRepositories`).
- The review prompt is raised by itself always against the backend, and in a mock run only when the launch asks
  for it (`lily/App/AppDependencies+Coaches.swift:raisesReviewPrompt`).
- One store of the caller's packs: `CoachDependencies` builds it for the booking writer (a write on a pack's
  session moves that pack's count) and `PackDependencies` holds the same instance
  (`lily/App/AppDependencies+Packs.swift:makePackDependencies()`).
- Packs share the coaches' change counter (`lily/App/AppDependencies+Packs.swift:makePackDependencies()`).
- The coaches' session observers are the bookings, the own coach, the review prompt, the two request sheets'
  hosts, the preloader, the cache and the coach answers; the caller's packs are told through `PackDependencies`,
  once (`lily/App/AppDependencies+Coaches.swift:sessionObservers`).
- One host per sheet, made once: the session request's and the pack request's; both yield with the shell's
  sheets through `AppNavigation.lowersRequestSheets`
  (`lily/App/AppDependencies+CoachRequest.swift:makeRequestSheets(over:logger:)`).
- The review prompt lowers with the shell's sheets through `AppNavigation.lowersReviewSheet`
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies`).
- `coachPhotos` is one model for the app's lifetime, so an upload goes on while its page is left; the
  become-a-coach flow has a model of its own that defers adding until the coach is stored
  (`lily/App/AppDependencies+CoachPhotos.swift:makeCoachFlowPhotosModel`).

### Notices and stale data

- A notice about a booking and one about a pack reach the same opener, whichever way they arrive: the push
  coordinator is handed it for both (`lily/App/AppDependencies+Coaches.swift:wireBookingNotices()`,
  `lily/App/AppDependencies+PackNotices.swift:packNotices`).
- A live inbox item that carries a booking or a pack records a change on the coaches' counter; the realtime
  controller is handed the same counter (`lily/App/AppDependencies+Coaches.swift:wireBookingNotices()`).
- A coach is listed under the account's name and with its photo: a rename and a new photo each mark the caller's
  own coach stale (`lily/App/AppDependencies+Coaches.swift:wireBookingNotices()`).

### Pages on the Coaches path

- What a coaching page opens over itself (a conversation, the page of a new time, a session's page) is pushed on
  the Coaches path, so a landing finds it there (`lily/App/AppDependencies+CoachingPane.swift:makeCoachingDashboardViewModel`,
  `lily/App/AppDependencies+Sessions.swift:makeSessionPageViewModel`).
- The page of a session's new time is built for the entry on top of the Coaches path as it stands; when it
  leaves, that entry is popped only if the path is still that one (`AppNavigation.popCoaches(from:)`)
  (`lily/App/AppDependencies+NewTime.swift:makeNewTimeViewModel`).
- A request that went through leads to My sessions at the tab's root, from the host of its sheet
  (`lily/App/AppDependencies+CoachRequest.swift:makeCoachScheduleViewModel`).
- The numbers in the panes' titles are read off what the root already holds, with nothing asked of the backend
  (`lily/App/AppDependencies+CoachingPane.swift:makeCoachPaneCounts`).

### What is kept with the session

- The hints of how a caller answered the ways into coaching and the pack requests nobody saw land are kept with
  the session's snapshots: each caller's own, gone with the session and on a fresh start, nothing in a mock run
  (`lily/App/AppDependencies+CoachDoors.swift:coachDoorHints`,
  `lily/App/AppDependencies+PlayerPacks.swift:packRequests`).
- Find's filter is forgotten on a fresh start, like Explore's
  (`lily/App/AppDependencies+Coaches.swift:makeCoachFilterStore(startsFresh:defaults:logger:)`).

### Links

- A link is opened after the launch's session check has settled, once: `openLink(_:)` awaits
  `SessionController.restore()`, then offers the URL to the invite link router first and to the coach links
  second (`lily/App/AppDependencies+CoachShare.swift:openLink(_:)`).
- The coach link router keeps no state and is made where it is asked for
  (`lily/App/AppDependencies+CoachShare.swift:coachLinks`).
- A coach whose page has no link to hand out gets no share sheet model
  (`lily/App/AppDependencies+CoachShare.swift:makeCoachShareViewModel`).

## Side Effects

- `CoachDependencies.init` sets `AppNavigation.lowersReviewSheet`; `makeRequestSheets` sets
  `AppNavigation.lowersRequestSheets`.
- `wireBookingNotices()` sets the push coordinator's two openers, `InboxStore.onLiveItem`, the realtime
  controller's `coachChanges`, and `ProfileStore.onRenamed` and `onPhotoChanged`.
- `receiveLink(_:)` starts a task; `openLink(_:)` awaits the session's restore and may raise a sheet or land on
  the Coaches tab through the routers.
- `refreshMySessions()` reads the caller's sessions and packs again and reports a failure once.
- Factories log nothing; the collaborators they build do.

## Verification

- `./scripts/ci.sh unit`, under `lilyTests/App/`: `AppDependenciesCoachTests.swift`,
  `AppDependenciesCoachNoticeTests.swift`, `AppDependenciesCoachPackTests.swift`,
  `AppDependenciesPackTests.swift`, `AppDependenciesPackNoticeTests.swift`,
  `AppDependenciesPlayerPackTests.swift`, `AppDependenciesNewTimeTests.swift`,
  `AppDependenciesNewTimeMoveTests.swift`, `AppDependenciesRequestSentTests.swift`,
  `AppDependenciesSessionPageTests.swift`, `AppDependenciesOpenedLinkTests.swift` (a coach's link after the
  session check), `AppDependenciesSharingTests.swift`.
- Elsewhere: `lilyTests/Navigation/AppNavigationRequestSheetTests.swift` (the hosts yield with the shell's
  sheets), `lilyTests/Navigation/LinkHostsRoutingTests.swift` (a link on either host),
  `lilyTests/Coaches/CoachLinkRouterTests.swift`, `lilyTests/Coaches/BookingNoticeTests.swift`.
- `./scripts/ci.sh ui`: the coaching classes (`lilyUITests/LilyCoachesTests.swift`,
  `lilyUITests/LilyCoachBookingTests.swift`, `lilyUITests/LilyCoachSessionsTests.swift`,
  `lilyUITests/LilyCoachingTests.swift`, `lilyUITests/LilyCoachSetupTests.swift`,
  `lilyUITests/LilyCoachReviewTests.swift`) walk these factories on the mock world.
