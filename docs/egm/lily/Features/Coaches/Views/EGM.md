# Coaches: Views

Source: `lily/Features/Coaches/Views/`

The SwiftUI views of the Coaches feature: the tab and its root, the pages pushed over them, the sheets and the
cards. The directory's contract is in parts, one per sub-area the file names show; each part is whole by itself
(Interface, Invariants, Side Effects, Verification). This file is the head and the index, with the rules every
part shares.

A view here draws what a model decides ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) and says when to read. It
never calls a repository, never decides what is offered, never keeps a second copy of a store's content as the
truth, and never runs a timer or a loop of its own.

## Parts

- [`EGM-Root.md`](EGM-Root.md): the tab's one stack, the root with its three panes, the registry of pushed pages,
  the request sheets' presenter, the door's card, and the shared pieces (the active task, the question alert, the
  captioned text area, the failed state, the share chip and sheet).
- [`EGM-Find.md`](EGM-Find.md): Find: the search, the coach cards and the filter's form.
- [`EGM-CoachPage.md`](EGM-CoachPage.md): a coach's page: the header, the numbers, the prices with their packs,
  the photos, the place and the pinned bar.
- [`EGM-Booking.md`](EGM-Booking.md): the schedule page, the new-time page, the week pager and grid they share,
  the request's sheet and the page it turns into.
- [`EGM-Session.md`](EGM-Session.md): a session's page: the header, the actions, the proposal's card, the
  timeline, the notes and their sheet, the approval's sheet.
- [`EGM-Sessions.md`](EGM-Sessions.md): My sessions and the Coaching pane, and the session cards both draw.
- [`EGM-Editors.md`](EGM-Editors.md): the coach's schedule editor, the offers and rules with their editors, the
  coach profile page and the fields it shares with the flow.
- [`EGM-Packs.md`](EGM-Packs.md): "Get a pack", "My packs", the packs on the Coaching pane and in an offer's
  editor.
- [`EGM-Reviews.md`](EGM-Reviews.md): the review sheet, the reviews on a coach's page and the list of all.
- [`EGM-Photos.md`](EGM-Photos.md): the page of a coach's photos, the grid of tiles and the library or camera.
- [`EGM-Wizard.md`](EGM-Wizard.md): the become-a-coach flow's pages.

## Interface

What other directories mount or call, each described in its part:

- `lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab`: the tab, mounted by the shell.
- `lily/Features/Coaches/Views/CoachSharingEnvironment.swift:coachSharing(dependencies:)`: set once on the root,
  with the invite links' sheets (`lily/Features/GroupChats/Views/InviteLinkPresenter.swift:coachSharing`).
- `lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet`: presented once by the shell
  (`lily/Features/Shell/Views/MainTabView.swift:CoachReviewSheet`).
- `lily/Features/Coaches/Views/NextSessionCard.swift:NextSessionCard`: drawn by Home
  (`lily/Features/Shell/Views/HomeNextSession.swift:NextSessionCard`).

Everything else is used inside the directory only; `coachDestinations(dependencies:)` is registered on the
Coaches stack's root by the tab.

## Invariants

- Every content screen starts with `ContentScreen`; a page pushed over the root hides the tab bar on a compact
  width (`hidesTabBarOnCompact()`) and pins its bar with `pinnedBottomBar`.
- Nothing spins: awaited content stands as a `LoadingSpace`, and what arrives fades in (`arrivalFade(on:)`,
  keyed by the load's phase).
- What a screen offers by the clock is judged against the minute the system hands a `TimelineView(.everyMinute)`;
  no view starts a timer.
- Reads that must run again when the app returns use `taskWhileActive(for:_:)`
  (`lily/Features/Coaches/Views/ActiveTask.swift:taskWhileActive`); the model decides whether a run reads.
- Pages are pushed by value on the stack they stand on; a view never builds another page's model itself, the
  composition root's factories do.
- One layer of sheets: a sheet presents no other sheet. What a sheet opens is a page on its own stack; a write
  that cannot be taken back asks in the centred alert (`lily/Features/Coaches/Views/QuestionAlert.swift:asks`).
- A sheet with one submit is a `lilyFormSheet(errorCenter:lockedWhile:)`; a page that writes hides its back
  button while the write is out.
- A button keeps its look while its write is out; the model drops a second tap.
- The accent colours a mark, never text below the headline size; stars alone wear the star colour.
- Motion that is not the user's own drag reads `\.motion`.
- At the accessibility type sizes rows that hold two things side by side stack them, and no time, number or date
  is cut.
- Identifiers come from `AccessibilityIdentifiers`; a container that carries one is an accessibility element
  that contains its children.
- Copy comes from `AppBranding` and failed states from `ErrorMessageMapper`; sizes come from `DesignTokens`.

## Side Effects

The views make no network request, write nothing to disk and log one line (a pack asked for on a coach's page).
They push values on the Coaches stack, present their own sheets, and call their models, the stores' reads, the
door, the request sheets' hosts and the review prompt. Each part lists its own.

## Verification

Each part names its suites. Hosted view suites run on `lilyTests/Support/CoachesRootHost.swift`; the UI classes
are `lilyUITests/LilyCoachesTests.swift`, `lilyUITests/LilyCoachBookingTests.swift`,
`lilyUITests/LilyCoachSessionsTests.swift`, `lilyUITests/LilyCoachingTests.swift`,
`lilyUITests/LilyCoachSetupTests.swift` and `lilyUITests/LilyCoachReviewTests.swift`, each with its `+Area` files.
Every change to a view is checked as rendered on a simulator.
