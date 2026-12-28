# Coaches: Views: the tab, its root and the shared pieces

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `CoachesTab`, `CoachesView`, `CoachDestinationsModifier`, `RequestSheetPresenter`, `CoachDoorCard`,
`SessionsLandingReveal`, `ActiveTask`, `CaptionedTextArea`, `InitialsBeside`, `LoadFailedState`, `QuestionAlert`,
`CoachSharingEnvironment`, `CoachShareChip`, `CoachShareSheet`.

The tab's one stack, the root with its three panes, the registry of the pages pushed over them, the presenter of
the request's sheets, and the small views every other part reuses. These views wire and draw: they never decide a
rule the stores, the door or the hosts own, never present a sheet from inside the stack's identity that must
outlive a landing, and never read a list for a pane nobody is looking at aloud.

## Interface

- `lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab`: the Coaches tab, mounted by the shell. It is the one
  `NavigationStack` on `AppNavigation.coachesPath`, owns the `CoachDoor` and presents the become-a-coach flow, the
  guest's sign-in sheet and the two request sheets.
- `lily/Features/Coaches/Views/CoachesView.swift:CoachesView`: the root: a segmented picker over one pane (Find,
  My sessions, Coaching), the filter's toolbar button, pull-to-refresh and the two tasks that keep the panes
  fresh.
- `lily/Features/Coaches/Views/CoachDestinationsModifier.swift:coachDestinations(dependencies:)`: on a stack's
  root, registers every coach page pushed by value.
- `lily/Features/Coaches/Views/RequestSheetPresenter.swift:requestSheet(of:content:)`: presents what stands on a
  `RequestSheetHost` as a sheet.
- `lily/Features/Coaches/Views/CoachDoorCard.swift:CoachDoorCard`: the way into coaching as the card that stands
  first on Find (`onStart`, `onNotNow`).
- `lily/Features/Coaches/Views/SessionsLandingReveal.swift:landingPlace(_:)` and
  `lily/Features/Coaches/Views/SessionsLandingReveal.swift:landingShows(_:in:then:)`: name a section's place on My
  sessions and bring it to the top for a landing made for a request.
- `lily/Features/Coaches/Views/ActiveTask.swift:taskWhileActive(for:_:)`: runs an action for a key while the
  scene is active.
- `lily/Features/Coaches/Views/CaptionedTextArea.swift:CaptionedTextArea`: a growing text field under its caption,
  with the over-the-limit hint (`title`, `text`, `lines`, `identifier`, `crossedLimit`, `caption`, `focus`,
  `beside`).
- `lily/Features/Coaches/Views/InitialsBeside.swift:InitialsBeside`: a person's initials, or their photo, beside
  the lines about them.
- `lily/Features/Coaches/Views/LoadFailedState.swift:loadFailed(for:retry:)` and
  `lily/Features/Coaches/Views/LoadFailedState.swift:loadFailed(titled:retry:)`: the failed state of a screen of
  the feature, on `EmptyStateView`.
- `lily/Features/Coaches/Views/QuestionAlert.swift:asks(_:in:confirm:)`: the centred question before a write that
  cannot be taken back, over a `QuestionWording`.
- `lily/Features/Coaches/Views/CoachSharingEnvironment.swift:coachSharing(dependencies:)` and the environment
  value `lily/Features/Coaches/Views/CoachSharingEnvironment.swift:coachSharing`: hand one `CoachSharing` down
  from the root.
- `lily/Features/Coaches/Views/CoachShareChip.swift:CoachShareChip`: the Coaching pane's share chip.
- `lily/Features/Coaches/Views/CoachShareSheet.swift:CoachShareSheet`: a coach's page to pass on: the QR code, the
  link, the system's share and Copy.

## Invariants

The tab (`CoachesTab`):

- One `NavigationStack` is bound to `AppNavigation.coachesPath`; its root registers the coach, group and event
  destinations, because a coach's chat is pushed there and leads on to profiles, groups and games
  (`lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body`).
- The stack's identity is `AppNavigation.coachesStack`: a landing that left pages behind gets a new stack.
- The door, the flow, the sign-in sheet and both request sheets hang outside that identity, so a landing that
  replaces the stack leaves them up (`lily/Features/Coaches/State/CoachDoor.swift:CoachDoor`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost`).
- The flow is presented through the shared `wizardPresenter`: a full-screen cover on a compact width, a form sheet
  elsewhere; its dismissal is reported to `CoachDoor.sheetDismissed`
  (`lily/Features/Create/Views/CreationWizardPresenter.swift:wizardPresenter`).
- `door.wizard` is read in the tab's body, not in the presenter's closure.
- Whenever `door.occasion` changes, and once as the tab appears, the tab calls `door.recall()` without animation
  and then `door.settle()`.
- The tab bar's fade follows the path's depth (`lily/Core/UI/Layout/TabBarHiding.swift:animatesTabBar`).

The root (`CoachesView`):

- The picker is drawn only while more than one pane is offered (`CoachesSegment.offered(isCoach:)`); a pane that
  stops being offered falls back to Find (`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.segments`).
- The picker's titles carry the number that waits on each pane (`CoachPaneCounts`) and are drawn against the
  minute, in a `TimelineView(.everyMinute)`; the numbers are read off the lists the panes hold, and nothing is
  asked for them (`lily/Features/Coaches/Views/CoachesView.swift:CoachPanePicker`).
- Find draws the app-lifetime `ShellLists.coaches`; the root keeps the Coaching pane's two models
  (`CoachingDashboardViewModel`, `CoachingPacksViewModel`) across a change of pane.
- The list's task is keyed by Find being on screen, the coach-changes version and the filter's sport, and loads
  only while Find is the pane on screen (`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadListIfStale`).
- The caller's task is keyed by the user and the coach-changes version and runs again each time the scene is
  active (`taskWhileActive`): it waits for `SessionController.restore()`, then loads the bookings and the own
  coach when stale (`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadCallerIfStale`).
- For a coach, while Coaching is not the pane on screen, the caller's task also preloads the coach's bookings and
  reads the packs asked of the coach, both quietly.
- Pull-to-refresh reloads the visible pane alone: Find's list, `refreshMySessions()`, or the Coaching pane's reads
  as one (`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.refresh`).
- The scroll view's identity is `AppNavigation.coachesLanding`: a landing opens the pane from its top.
- A change of pane tells the filter form (`FindFilterForm.paneChanged(to:)`) and, on leaving Coaching, the pane's
  model (`paneLeft()`); a landing calls `paneLeft()` too.
- The filter's toolbar button stands only on Find.
- The picker carries `AccessibilityIdentifiers.coachesSegment`.

The destinations (`CoachDestinations`):

- Nine values are registered: `CoachDestination`, `CoachReviewsDestination`, `CoachScheduleDestination`,
  `SessionDestination`, `NewTimeDestination`, `CoachingDestination`, `CoachPhotoStep`, `CoachOfferRoute`,
  `CoachRuleRoute` (`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations`).
- Each page is built through `StackPage`, only while the Coaches path holds its entry
  (`lily/Core/UI/Layout/StackPage.swift:StackPage`, `lily/Core/Navigation/AppNavigation+Coaches.swift:coachesPagePath`).
- Each page's model comes from the composition root's factory for that destination; the photos page and the
  library or camera pushed over it share the root's one `CoachPhotosModel` (`AppDependencies.coachPhotos`).
- The library or camera page takes itself off the stack only while the path is the one it stood on top of
  (`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachPhotoSourcePage`,
  `lily/Core/Navigation/AppNavigation+CoachesPop.swift:popCoaches`).

The request sheets' presenter:

- The sheet's item is `host.presented`; the system clearing it calls `host.dismissed()`, and the sheet's
  `onDismiss` calls `host.sheetGone()` (`lily/Features/Coaches/Views/RequestSheetPresenter.swift:RequestSheetPresenter`).
- The presenter is a modifier of its own, so what the host raises and lowers runs its body and not the tab's.

Shared pieces:

- `taskWhileActive` runs as the view appears, when the key moves and each time the scene is active again; nothing
  runs for a scene that is not active (`lily/Features/Coaches/Views/ActiveTask.swift:ActiveTask`,
  `lily/Features/Coaches/Models/StartsOccasion.swift:StartsOccasion`).
- `asks` shows a centred alert with a destructive confirm, which runs `confirm` in a task, and a cancel that
  writes nothing (`lily/Features/Coaches/Models/ConfirmQuestion.swift:QuestionWording`).
- `CaptionedTextArea` draws its caption over the field when the caption is `.over` or at the accessibility type
  sizes, else as the placeholder; the field carries the identifier it is given.
- `InitialsBeside` stands the initials over the lines at the accessibility type sizes.
- `landingShows` asks the page in the frame after the one that laid the section out; `nil` asks for nothing; it
  reads `\.motion` (`lily/Features/Coaches/Views/SessionsLandingReveal.swift:SessionsLandingReveal`).
- `CoachDoorCard` carries `coachDoorCard`; its start keeps `coachBecome`, the identifier the quiet row carries
  too; "Not now" carries `coachDoorNotNow`.
- `CoachShareChip` raises `CoachShareSheet` with one `CoachShareViewModel` per presentation; with no
  `CoachSharing` in the environment it is the system's share of the link alone (`ShareButton`); for a coach with
  no link it draws nothing (`lily/Features/Coaches/Views/CoachShareChip.swift:CoachShareChip`).
- `CoachShareSheet` is a `lilyFormSheet()` with no popup mounted: nothing on it can fail or is written.
- `coachSharing(dependencies:)` keeps one `CoachSharing` for the life of the view it is on.

## Side Effects

- Navigation: the tab binds the Coaches path; the root writes `coachesSegment` and calls
  `AppNavigation.letTabBarMinimize()` when the user scrolls; the photos page appends `CoachPhotoStep` to the path.
- Reads: the root's tasks call `CoachListViewModel.loadIfStaleNearTheUser`, `BookingsStore.loadIfStale`,
  `CoachProfileStore.loadIfStale`, `CoachingDashboardViewModel.preload` and `PacksStore.loadIfStale(as: .coach,
  quietly: true)`; pull-to-refresh calls the pane's reload.
- Other state: the tab drives `CoachDoor` (`recall`, `settle`, `sheetDismissed`) and the two `RequestSheetHost`s
  (`dismissed`, `sheetGone`).
- An event's page built on this stack records an event change when it changes its event.
- No network, disk or log of its own.

## Verification

- `lilyTests/Support/CoachesRootHost.swift` hosts the tab; `lilyTests/Coaches/CoachesRootReturnHostedTests.swift`,
  `lilyTests/Coaches/CoachingPaneQuestionsHostedTests.swift`, `lilyTests/Coaches/SessionPageReturnHostedTests.swift`
  and `lilyTests/Coaches/CoachScheduleReturnHostedTests.swift` run on it.
- `lilyTests/Coaches/RequestSheetPresenterTests.swift`: the presenter.
- `lilyTests/Coaches/SessionsLandingRevealTests.swift`: the landing's reveal.
- `lilyTests/Coaches/CoachPaneCountsTests.swift`: the titles' numbers.
- `lilyTests/Coaches/CoachShareViewModelTests.swift`: the share sheet's model and its environment.
- `lilyTests/Navigation/AppNavigationCoachesTests.swift`: the landings the root follows.
- UI: `lilyUITests/LilyCoachBookingTests.swift` (the picker), `lilyUITests/LilyUITestCase+CoachDoors.swift` and
  `lilyUITests/LilyCoachesTests.swift` (the door's card), `lilyUITests/LilyCoachesTests+Link.swift` (the share
  sheet), `lilyUITests/LilyCoachSetupTests+SystemShare.swift` and `lilyUITests/LilyCoachingTests+Cards.swift`
  (the share chip).
