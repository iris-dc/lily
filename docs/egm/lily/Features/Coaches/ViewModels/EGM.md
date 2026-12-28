# Coaches: ViewModels

Source: `lily/Features/Coaches/ViewModels/`

The view models of the Coaches feature: what each screen holds, reads and writes, and what it offers at a
moment. The directory's contract is in parts, one per group of screens; each part is whole by itself, with its
own Interface, Invariants, Side Effects and Verification. Read the part of the screen you touch.

A view model takes the protocols of [`../Interfaces/EGM.md`](../Interfaces/EGM.md) and names a concrete type
only as the no-op default of a parameter, for previews and tests (`NoOpCoachCache`, `NoOpCoachPreloader`,
`NoOpCoachFilterStore`); `lily/App/AppDependencies` builds it with the real ones. It never draws, never holds a
view, and never reports a failure a writer or a store already reported.

## Parts

- [`EGM-Find.md`](EGM-Find.md): Find's list with its search and filter, a coach's page and the name of its area,
  every review, the review form, the share sheet, the panes' counts.
- [`EGM-Booking.md`](EGM-Booking.md): the schedule behind "Book a session" and the page of a session's new time
  (the two pages of starts), the request and the pack it is taken from, "Request sent" with "Say hello", "Get a
  pack".
- [`EGM-Session.md`](EGM-Session.md): a session's own page with its writes and questions, the notes sheet, the
  invitation sheet of an approval.
- [`EGM-Lists.md`](EGM-Lists.md): My sessions and "My packs", Home's next session, the Coaching pane with its
  packs and the reads behind it.
- [`EGM-Setup.md`](EGM-Setup.md): the coach's own schedule editor, the profile editor behind the offers, hours
  and profile pages, the photos, the become-a-coach wizard.

## Interface

The types and members are listed in the parts. The types, by part:

- Find: `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel`,
  `lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea`,
  `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel`,
  `lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel`,
  `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel`,
  `lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts`.
- Booking: `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel`,
  `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel`.
- Session: `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel`,
  `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel`,
  `lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel`.
- Lists: `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel`,
  `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel`,
  `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel`,
  `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel`,
  `lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads`.
- Setup: `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor`,
  `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel`,
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel`.

## Invariants

What holds for every view model of the directory; the screens' own rules are in the parts.

- Every model lives on the main actor (the app target's default isolation) and is `@Observable`, except the two
  value types that only combine other models
  (`lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts`,
  `lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads`) and
  `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel`, which holds no
  state of its own.
- A screen draws at once what it already knows (the opener's copy, a snapshot, the session's cache) and reads
  behind that; what it shows stays while a read runs and when it fails, and a retry is offered only with nothing
  to show (`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.loadFailed`).
- Nothing polls. A read is made on an appearance, on a change recorded by `ChangeTracker`, when content is stale
  by the lists' rules (`AppConfig.Lists.staleAfter`), or, where a screen says so, once after the app's return
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.loadIfStale()`).
- A read that outlives its view's task is the model's own, so a task restarted by SwiftUI takes no request down;
  an answer for a caller who signed out or changed meanwhile is dropped
  (`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.load()`).
- Every write goes through `BookingWriting`, `PackWriting`, `CoachProfileStore` or `CoachPhotoWriting`, which
  report their own failures; the model drops a second tap while one is out and acts on the answer
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.isWriting`).
- A write that is the caller's word on a booking (a cancel, a decline, an approval, an answer to a proposed
  time) goes by `BookingWordGating`: it is sent only on a copy read in the app's current stay that still stands
  as the caller saw it
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.write(for:about:_:)`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel(_:)`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.cancel(_:)`).
- A write that cannot be taken back asks first; the question remembers what it is raised over
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.raise(_:)`).
- What a screen offers is judged at a moment the view hands in for drawing and at the model's own clock (`now`)
  for a tap, so a control that left the screen by the minute cannot be acted on
  (`lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.actions(at:)`).
- A page or a conversation that is waited for opens only while the screen that asked still stands for the caller
  who asked (`PlaceKeeping`)
  (`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.message()`).
- Log lines carry ids only, never a note, a message, a name, the search text or the notes' words; one "opened"
  line per screen instance, however often the view's task restarts
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load()`).

## Side Effects

- Listed per part: network through the repository and store protocols, the list's snapshot and the filter on
  disk, the popup, `ChangeTracker`, the session's caches, navigation through closures and `AppNavigation`.

## Verification

Run `./scripts/ci.sh unit`; the suites are named in each part, under `lilyTests/Coaches/`, with their harnesses
in `lilyTests/Support` (`CoachScheduleHarness.swift`, `NewTimeHarness.swift`, `CoachingHarness.swift`,
`CoachesRootHost.swift`). The screens are driven end to end by `lilyUITests/LilyCoachesTests.swift`,
`LilyCoachBookingTests.swift`, `LilyCoachSessionsTests.swift`, `LilyCoachingTests.swift` and
`LilyCoachSetupTests.swift` over the mock world.
