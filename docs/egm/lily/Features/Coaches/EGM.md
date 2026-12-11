# Coaches

Source: `lily/Features/Coaches/`

## Overview

The Coaches feature of the iskra app (code name lily): a regular user becomes a coach with offers, general hours and
a place; anyone finds coaches, picks a start from a coach's week and asks for a session; the coach approves or
declines; either side cancels before the start; the person who booked reviews the session once it ended. Slice Y1
of the coaches plan (2026-12-06) built the data layer alone. Slice Y2 (2026-12-06) built the first screens on it:
the Coaches tab, a fourth tab between Explore and Chats ([`../Shell/EGM.md`](../Shell/EGM.md)), whose root shows
Find, the coaches around the user with a search field and a filter; a coach's page with the prices, the place and
the newest reviews; and the list of all of a coach's reviews. The tab's stack is `AppNavigation.coachesPath`
([`../../Core/Navigation/EGM.md`](../../Core/Navigation/EGM.md)). Slice Y3 (2026-12-07) built booking: the
schedule page behind "Book a session" (the offer, the week of the device's calendar as a grid of the offer's
starts, the pinned bar that spells the chosen session, the request sheet) and My sessions, the root's second
pane, the caller's bookings as an agenda with the cancel of a request and of a confirmed session. A request
that went through lands the caller on the tab's root with My sessions showing (`AppNavigation.showCoaches(_:)`).
Slice Y4 (2026-12-07) built the coach's side. Becoming a coach: the card under Find's list opens a paged flow
in the creation wizard's chrome ([`../Create/EGM.md`](../Create/EGM.md)), five steps (the sports, the headline
and the text about the coach, the offers, the place, the general hours) over one draft, a full-screen cover on
a compact width and a form sheet elsewhere, or the sign-in sheet for a guest; with the coach stored the caller
lands on the root with Coaching showing. Coaching, the root's third pane, which only a coach is offered: the
requests to answer with Approve and Decline, the confirmed sessions of this week and of the weeks after with
their cancel, the chat with whoever asked, a line of numbers, and the ways to the coach's three own pages: the
schedule (general availability as weekly rules, each with its editor, over a week of the device's calendar as a
grid of half hours that a tap opens or closes on its date), the offers (each with its editor) and the coach
profile (the texts, the sports, the place and whether the coach is listed).
Slice Y5 (2026-12-07) built reviews and notifications. The review of a finished session is one sheet
(`CoachReviewSheet` over `CoachReviewViewModel`), presented once for the whole shell
([`../Shell/Views/EGM.md`](../Shell/Views/EGM.md)) and reached three ways through `ReviewPrompt`: "Rate" on a
finished session in My sessions, "Write a review" on a coach's page, and the prompt the shell raises by itself,
once per session and user on the device, never over another presentation and, since slice Y6a, never about the
sessions that were waiting beside the one it just asked about until the next launch or sign-in (the rule was
"never twice in a launch"). A review
can be reported from its card's menu, on the coach's page and in the list of all reviews, through the existing
report flow ([`../Groups/EGM.md`](../Groups/EGM.md), `ReportTarget.review`). A booking's notices reach the user
three ways, each outside this folder and each opening through `BookingNoticeOpening`: five kinds of inbox card
([`../Inbox/EGM.md`](../Inbox/EGM.md)), a tapped notification
([`../../Core/Push/EGM.md`](../../Core/Push/EGM.md)) and the request's card in the conversation between the two
([`../Chat/EGM.md`](../Chat/EGM.md)); a coach's notice lands on the Coaching pane, a booker's on My sessions.
The same slice brought the backend's later rules to the device: a request carries the offer's length and price
as the person saw them and is refused when the coach changed them since (`.offerChanged`, after which the
schedule page reads the coach again), the requests of a day are capped, and a request declined or withdrawn
leaves the lists a week later.
Slice Y6a (2026-12-07) fixed what the reviews of the feature found, with no new screen. A build without the tab
opens nothing of coaches: a landing moves nothing (`AppNavigation.shows(_:)`), a booking notice opens nothing,
the prompt is never raised, and outside this folder the booking inbox cards, the booking notifications and the
conversation's request card are left out. The Coaching pane's chat is pushed on the tab's path
(`AppNavigation.pushOnCoaches(_:)`), so a landing over it starts a new stack with its tab bar. The review sheet
goes down with the profile sheet for a screen shown under it (`AppNavigation.lowerShellSheets()`,
`ReviewPrompt.lower()`). A coach who is gone closes the page after one read and one popup, and the schedule
page, refused because the offer or the coach is gone, reads the coach once and shows what they offer now or
closes. Find's load is the model's own task, so a sport picked while a load is out is not lost with the view's
task. The coach's own grid takes a tap only while the week on screen is current, sends its reads and writes one
after another, and both grids draw the hours that hold something with one marked gap for the hours between,
which on the coach's grid is a button that draws them. The way into coaching is offered only once the backend
answered that the caller is no coach, and the flow's submit never replaces a stored profile
(`CoachProfileStore.offersBecomingCoach(signedIn:)`, `create(_:after:)`). My sessions has a fourth section, "Called
off", for declined and cancelled sessions whose time has not come. A refused booking request is logged at
warning, and the tests' contract samples are Laurel's own JSON.
Slice Y6b (2026-12-08), the close-out, walked the feature on a regular width (`LayoutMode`, never the device)
and changed three screens there, compact widths drawing as before: the filter sheet's submit is the form's last
row, the request sheet rests on the whole form sheet, and the request's card in a wide conversation keeps a
readable column ([`../Chat/Views/EGM.md`](../Chat/Views/EGM.md)). A half-typed offer or rule of the
become-a-coach flow survives a width change (`CoachWizardModel` keeps what is typed while the editor's entry
stands on the path).
No screen of the feature spins (2026-12-10): what a screen already knows draws at once and what it waits for
fades in where it is awaited (`LoadingSpace` and `arrivalFade(on:)`, [Components](../../Core/UI/Components/EGM.md)
and [Layout](../../Core/UI/Layout/EGM.md)). A coach's page never opens on an empty screen: it starts from the
opener's copy of the coach, else from the session's cache of the coaches the app read (`CoachCache`, filled by
Find's answers and every page read, cleared with the session), which My sessions fills ahead for the coaches
of its cards (`CoachPreloading`), else its header is drawn from what the opener knew (`CoachDestination.intro`,
a booking's name and sports of the coach) with the rest fading in under it. The cache is observable, so a page
that is already open on its header draws the coach the moment the fetch-ahead stores them, before its own read
lands. The two schedule pages name the week's days before the week answers, and the Coaching pane states no
count of the week's sessions before its first answer.
The root has the three segments `find`, `mySessions` and `coaching`, the first
two offered to everyone and the third to a coach; and the screens write a booking request, its answers and a
cancel, the caller's coach, a date's hours and, since slice Y5, a review. Its seven subdirectories follow
the app's layering: protocols in `Interfaces`, pure
value types in `Models`, the remote and mock repositories with the shared booking writes and the filter stores in
`Implementations`, the two app-lifetime stores and the review prompt in `State`, where a booking's notice leads
in `Services`, the screens' `@Observable` classes in `ViewModels` and
the SwiftUI in `Views`. Composition happens outside this folder in `lily/App/AppDependencies`
(`AppDependencies+Coaches.swift`, [`../../App/EGM.md`](../../App/EGM.md)), the only place that knows the concrete
types. The feature flag `AppConfig.FeatureFlags.coaches` and the launch arguments `-mock-coach`
(`AppConfig.LaunchArguments.mockCoach`) and, since slice Y5, `-mock-review-prompt`
(`AppConfig.LaunchArguments.mockReviewPrompt`) are declared in `lily/Config/AppConfig+Coaches.swift`; nothing in
this folder reads any of them: the flag is read by the shell, which shows the tab and loads the caller's bookings
and own coach behind it (`AppTab.shown`, `MainTabView`, `ShellSync`), and since slice Y5 by
`NotificationKind.offered` (`lily/Core/Push/Models/NotificationKind.swift`: the two booking switches in
Settings), the arguments by the composition root. Since slice Y6a the flag is also the default of what hides a
booking's notices in a build without the tab (`InboxItem.isVisible`, `PushPayload.tap(from:coaches:)`,
`ChatTimeline.Input.showsBookings`), and the one place in this folder that asks,
`BookingNoticeOpener.open`, asks the navigation whether the tab is drawn (`AppNavigation.shows(.coaches)`), as
the composition root does for the review prompt. Unit
tests live under `lilyTests/Coaches` with `lilyTests/App/AppDependenciesCoachTests.swift` and, since slice Y5,
`lilyTests/App/AppDependenciesCoachNoticeTests.swift`, `lilyTests/Push/BookingPushTests.swift` and
`lilyTests/Chat/BookingRequestRowTests.swift`, and, since slice Y6a,
`lilyTests/Navigation/AppNavigationCoachesTests.swift`; the screens are walked by
`lilyUITests/LilyCoachesTests`, for booking and My sessions `lilyUITests/LilyCoachBookingTests`, for the
coach's side `lilyUITests/LilyCoachingTests`, for reviews and notices `lilyUITests/LilyCoachReviewTests` and,
on a regular width since slice Y6b, `lilyUITests/LilyIPadTests+Coaches.swift`;
the wire
contract is section 2 of `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-plan.md`, the dated engineering
notes are in `docs/notes/coaches.md`.

## Subdirectories & Boundaries

- Interfaces: [`./Interfaces/EGM.md`](./Interfaces/EGM.md) - the three repository boundaries (`CoachRepository`, the
  anonymous reads; `MyCoachRepository`, the caller's own coach, schedule and per-date hours; `BookingRepository`, the
  request, both sides' lists, the answers, the cancel and the review), the two store protocols a screen reads
  (`BookingsStore`, `CoachProfileStore`), `BookingWriting`, the booking writes every screen shares,
  `CoachFilterStore`, where Find's filter is kept between launches, and, since slice Y5 (2026-12-07),
  `BookingNoticeOpening`, where a notice about a booking leads. Protocols
  only; the rules live as doc comments. Since slice Y6a (2026-12-07) `CoachProfileStore` also requires
  a create, the become-a-coach flow's write, which sends nothing unless the backend answered that the caller
  has no coach (`create(_:after:)` since slice Y7, 2026-12-08: it runs what the caller hands it between that
  answer and the save), and carries the directory's one rule in an extension,
  `offersBecomingCoach(signedIn:)`; `BookingsStore` has no `firstToReview` any more. Since 2026-12-10
  `CoachCache`, the coaches the app read this session by id for a page's first frame (observable), and
  `CoachPreloading`, the fetch-ahead of the coaches a list of bookings opens, a file each.
- Models: [`./Models/EGM.md`](./Models/EGM.md) - the `nonisolated`, `Sendable` value types: the wire records
  (`Coach`, `CoachOffer`, `CoachRating`, `WeeklyHours`, `CoachSlot`, `CoachSlots`, `ScheduleDay`, `CoachSchedule`,
  `Booking`, `CoachReview`), the tolerant kinds (`BookingStatus`, `BookingRole`, `ReviewTag`), the `Encodable`
  payloads, the inputs of the writes (`CoachDraft` with its validation against `AppConfig.Coaches` and, since
  slice Y4, its place kept as every create draft keeps one, `PlacePickingDraft`;
  `BookingRequest`, `ReviewDraft`), the two wire scalars (`ClockTime`, `CalendarDay`), the hours arithmetic
  (`HoursInterval`), the backend's slot rules as a pure value (`SlotCalendar`) and the week the grid draws
  (`WeekSpan`, `WeekGrid`); and the screens' values: the root's panes (`CoachesSegment`), Find's filter
  (`CoachFilter`, `PersistedCoachFilter`, `CoachPriceScale`) and state (`CoachFindState`), the navigation values
  (`CoachDestination`, `CoachReviewsDestination`, `CoachScheduleDestination` and, since slice Y4 of
  2026-12-07, `CoachingDestination`, `CoachOfferRoute` and `CoachRuleRoute` in the place of
  `BecomeCoachDestination`; `SessionReviewDestination`, added by slice Y3, was removed by slice Y5 the same day,
  the review being a sheet and no page), what a
  page offers (`CoachPageOffer`) and the wording of a card (`CoachFacts.swift`, `CoachWeekdays`); and, since
  slice Y3 (2026-12-07), the booking screens' values: the caller's bookings as My sessions lays them out
  (`SessionsAgenda`), what the schedule page shows for an offer and a week (`CoachScheduleState`) and the
  wording of days, times and weeks (`SessionTimeFormat`); and, since slice Y4 (2026-12-07), the values of the
  coach's side: the edits of a draft the wizard and the editors share (`CoachDraft+Editing.swift`), one offer
  and one weekly rule as their editor pages fill them (`CoachOfferDraft`, `HoursRuleDraft`), the become-a-coach
  flow's path element with its chrome copy (`CoachWizardStep`), the coach's bookings as the Coaching pane lays
  them out (`CoachingAgenda`) and the wording of a rule's hours and weekdays and of how long ago
  (`CoachHoursFormat.swift`, an extension of `SessionTimeFormat`). Since slice Y5 (2026-12-07) `BookingRequest`
  carries the offer's terms as shown (`offerID`, `minutes`, `price`), judged by `agrees(with:)` and
  `CoachOffer.hasSameTerms(as:)`. Since slice Y6a (2026-12-07): the one rule both grids draw their rows by
  (`WeekGrid.lines(within:)` with `WeekGrid.Line`, the coach's rows to open in `WeekGrid.EditorRows`, the starts
  past the booking horizon left out by `WeekGrid.init(slots:span:horizon:)`), My sessions' fourth list
  (`SessionsAgenda.calledOff`), a cancel that stamps no answer (`Booking.cancelling(by:)`) and a read that offers
  no review of a coach whose account is gone, a price scale that holds the cap in force and exists for a list at
  one price (`CoachPriceScale.init?(coaches:currencyCode:cap:)`), and the price line "Free · from €30"
  (`Coach.priceLine`). Since slice Y7 (2026-12-08): the name a coach is listed under on the draft
  (`CoachDraft.displayName`, never on the wire), judged by `CoachDraft.nameIssues` against the profile's limits
  (`AppConfig.DisplayName`), and `CoachSaveOutcome` (`CoachSaveOutcome.swift`), how a save of the caller's coach
  ended. No I/O.
- Implementations: [`./Implementations/EGM.md`](./Implementations/EGM.md) - `RemoteCoachRepository`,
  `RemoteMyCoachRepository` and `RemoteBookingRepository` over `APIClient` on the `/api/coaches`, `/api/me/coach`,
  `/api/me/bookings` and `/api/bookings` routes; the in-memory `MockCoachRepository` (one instance behind all three
  boundaries) with `MockCoachFixtures`, mirroring the backend's rules; `BookingWriter`, which runs a booking
  write through `CreateFlow`, `WriteGate` and `LostAnswer`; and the filter stores, `UserDefaultsCoachFilterStore`
  and `NoOpCoachFilterStore`. The repositories send once. Since slice Y5 (2026-12-07) the mock refuses an offer
  that changed since it was shown, caps the requests of a day, retires a declined or withdrawn request after a
  week, and answers the mock chat and moderation repositories (`requests(with:)`, `holdsReview(_:ofCoach:)`).
  Since slice Y6a (2026-12-07) `BookingWriter` logs a refused request at warning and a fault at error, logs a
  posted review without its stars, marks everything of coaches stale after a request refused because the offer
  or the coach is gone, and reads the booking back after a review refused because the coach is gone; the mock's
  cancel stamps no `answeredAt` and its `canReview` follows `coachDeleted`. Since 2026-12-10
  `InMemoryCoachCache` (bounded, observable, cleared with the session) and `CoachPreloader` (only a coach the
  cache lacks, never one whose read is out or failed this session, no more than
  `AppConfig.Coaches.pagePreloadLimit` out at a time, nothing for a guest; an answer a change to coaches
  overtook is dropped and asked for once more), with their no-op twins in their own files.
- State: [`./State/EGM.md`](./State/EGM.md) - `MyBookingsStore` (the one source of the caller's bookings as the
  person who booked) and `MyCoachStore` (the one source of the caller's own coach, with its writes), both loading
  through `StoreLoader` and cleared when the session ends, the bookings judged against the coach-changes counter
  and, since slice Y7 (2026-12-08), the own coach against a counter of its own (both against the shared one
  until then); and, since slice Y5
  (2026-12-07), `ReviewPrompt`, the one presentation of the review sheet: the session "Rate" and "Write a
  review" name, and the prompt with its rule and its per-user list of the sessions already asked about. Since
  slice Y6a (2026-12-07): `MyCoachStore`'s create reads the own coach first and sends nothing when that read
  fails or a coach exists; a write's answer marks a store fresh only when the change counter moved by that
  write's own step (`StoreLoader.acknowledge(version:after:)`), so a change it never loaded is still read; and
  the prompt holds back, for the signed-in session, the sessions that were reviewable when it came up, and goes
  down for a screen shown under it (`ReviewPrompt.lower()`). Since slice Y7 (2026-12-08) that acknowledgement
  is `MyBookingsStore`'s alone. `MyCoachStore` reads on what can change the caller's coach and on nothing
  else: a change to bookings costs it no read, "no coach" is held as long as any other answer, `markStale()`
  (the profile's rename) makes the next load ask, and a save's answer stands for every change recorded before
  the save was sent. Its `create(_:after:)` and `save(_:)` answer a `CoachSaveOutcome`, `.nameRequired` when
  the backend wants the account to have a display name first; a create answers `.existing` with the coach of
  a caller who turned out to be one, and runs its `prepare` (the flow's rename) only for a caller the backend
  answered is none, ending as `.notStored` when that refuses.
- Services: [`./Services/EGM.md`](./Services/EGM.md) - since slice Y5 (2026-12-07), `BookingNoticeOpener`, the
  `BookingNoticeOpening` behind the inbox's booking cards, a tapped notification and a conversation's request
  card: it marks everything of coaches stale, loads the caller's coach for a coach's notice and lands the shell
  on the pane of the side the notice was written for. Since slice Y6a (2026-12-07) it opens nothing, and says so
  at warning, in a build whose shell draws no Coaches tab. Since slice Y7 (2026-12-08) what it marks stale is
  what follows the coach-changes counter, which the caller's own coach no longer does, and for a coach's notice
  it reads a coach the store holds only when stale and asks again for an answer of "no coach".
- ViewModels: [`./ViewModels/EGM.md`](./ViewModels/EGM.md) - `CoachListViewModel` (Find: the backend's ranked
  list, the search and the filter judged on the device, the snapshot for the first frame; owned by `ShellLists`),
  `CoachPageViewModel` (a coach's page: the opener's copy, then the read with the first reviews, what the bar
  offers, the conversation with the coach), `CoachReviewsViewModel` (every review, a page at a time) and, since
  slice Y3 (2026-12-07), `CoachScheduleViewModel` (the schedule page: the offer and the week on screen, the
  starts kept per offer and week and read again when anything of coaches changes, the chosen start, the request
  and its sending) and `MySessionsViewModel` (the bookings store as an agenda, and the cancel of a booking);
  and, since slice Y4 (2026-12-07), `CoachProfileEditor` (the caller's coach as a draft, the one model behind
  every screen that edits it: a new coach's edits stay in the draft until the flow sends it, a coach's single
  edit of an offer or a rule is saved at once), `CoachWizardModel` (the become-a-coach flow behind the shared
  wizard chrome: the walk, the gate on Next, the dirty flag, the submit), `CoachingDashboardViewModel` (the
  Coaching pane: the coach's side of the bookings, read when the pane shows and when anything of coaches
  changes, the approve, the decline, the cancel and the chat with whoever asked) and
  `CoachingScheduleViewModel` (the coach's own schedule page: the week on screen as a grid of half hours, a tap
  that opens or closes one on its date, a day returned to the general hours); and, since slice Y5 (2026-12-07),
  `CoachReviewViewModel` (the review of one finished session: the stars, the quick tags, the text and the one
  write), with the page and the reviews list saying which session can be reviewed and which review the caller
  may report, the reviews list starting over when anything of coaches changed, and the schedule page reading
  the coach again on such a change and dropping a choice whose offer changed. Since slice Y6a (2026-12-07):
  Find's load is the model's own task, joined by a second caller and outliving a cancelled view task
  (`CoachListViewModel`, the filter and the search in `CoachListViewModel+Filter.swift`); a coach's page stops
  reading once the coach is gone, records its view once, on a successful read of someone else's page, and
  says when the reviews failed beside the coach, so their section can offer "Try again"
  (`CoachPageViewModel.isGone`, `reviewsFailed`); the schedule page, refused because the offer or the coach is
  gone, reads the coach once and closes when they are gone or paused (`CoachScheduleViewModel.isClosed`; the
  request in
  `CoachScheduleViewModel+Request.swift`); the coach's schedule page takes a tap only while its answer is
  current, runs its reads and writes one after another, calls off the writes queued behind one that failed,
  builds its grid once per schedule and minute however many cells ask, and keeps the hours the coach asked to
  see (`CoachingScheduleViewModel.isCurrent`, `expand(_:)`; the cells in
  `CoachingScheduleViewModel+Cells.swift`); the Coaching pane hands its conversation to the navigation
  (`onConversation`) instead of presenting it; and the flow's submit is a create, which ends the flow on the
  coach the caller already has when they turn out to be one. Since slice Y6b (2026-12-08) `CoachWizardModel`
  keeps what is typed on a pushed offer or rule editor while its entry stands on the path (`typedOffer(on:)`,
  `typedRule(on:)`, `keep(_:on:)`).
- Views: [`./Views/EGM.md`](./Views/EGM.md) - `CoachesTab` and its root `CoachesView`, `CoachFindView` with
  `CoachCard`, `CoachFilterButton` and `CoachFilterSheet`, `CoachPageView` with its sections, `CoachReviewsView`;
  since slice Y3 (2026-12-07) `CoachScheduleView` with `CoachOfferControl`, the week grid's views
  (`CoachWeekGridView.swift`), `CoachScheduleBar` and `CoachRequestSheet`, and `MySessionsView` with
  `SessionCard`; since slice Y4 (2026-12-07) the become-a-coach flow (`CoachWizardView` over the shared
  `WizardShell`, its five pages in `CoachWizardPages.swift`), the pieces the flow and the coach's own pages
  share (`CoachAboutFields` and `CoachPlaceFields`, `CoachOffersList` with `CoachOfferEditorPage`,
  `CoachRulesList` with `CoachRuleEditorPage`), the Coaching pane (`CoachingDashboardView` with
  `CoachingRequestCard` and `CoachingSessionCard`), the coach's schedule page (`CoachingScheduleView`, with
  `CoachWeekDayHeader` in a file of its own and `CoachSlotBlock`) and the pages behind the pane's other rows
  (`CoachingOffersView`, `CoachingOfferEditor`, `CoachingRuleEditor`, `CoachingProfileView`); and
  `coachDestinations(dependencies:)`. Since slice Y5 (2026-12-07) `CoachReviewSheet`, the review of a finished
  session, in the place of `CoachPlaceholderPage`, which that slice removed with its destination; "Write a
  review" in the page's reviews section and Report in a review card's menu. Since slice Y6a (2026-12-07):
  `CoachGridGap`, the mark of the hours a grid leaves out between two rows, which names them and on the coach's
  own grid is a button that draws them as rows; My sessions' fourth section, "Called off"; the reviews
  section's "Try again"; the offer, rule and profile editors' toolbar submit as the app's `ToolbarSubmitButton`
  ([`../../Core/UI/Components/EGM.md`](../../Core/UI/Components/EGM.md)); and the flow's five steps ending
  above the bar (`fadesIntoBar`). The flow's Cancel stands where the shared chrome puts it for every creation
  flow, at the leading edge ([`../Create/Views/EGM.md`](../Create/Views/EGM.md)). Since slice Y6b (2026-12-08),
  on a regular width `CoachFilterSheet`'s submit is the form's last row, as at the accessibility type sizes, and
  `CoachRequestSheet` has the one detent, the whole form sheet; and, for a width change in the middle of the
  flow, `CoachOfferEditorPage` and `CoachRuleEditorPage` start from what an earlier instance held (`typed:`)
  and report every change (`onTyped`), which the flow wires and the dashboard's editors do not.

## Invariants

- Everything of the caller's own coach changes through `MyCoachStore`, every booking write through `BookingWriter`;
  both record a change on the one `ChangeTracker` the composition root shares
  (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies.changes]`). Since slice Y2 Find's list
  (`CoachListViewModel`, through its freshness) and a coach's page (`CoachPageView`, its task keyed on the
  counter's version) reload on it, and the Coaches root's loads restart on it; since slice Y3 the schedule page
  reads the week on screen again on it (`CoachScheduleViewModel.loadKey`, each kept answer judged against the
  version it was asked at), which is how a start taken meanwhile leaves the grid; since slice Y4 the Coaching
  pane reads its list again on it (`CoachingDashboardView`, its task keyed on the counter's version;
  `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.loadIfStale]`)
  and the coach's own schedule page the week on screen (`CoachingScheduleViewModel.loadKey`), which is how a
  rule saved in its editor reaches the grid behind it. Since slice Y5 (2026-12-07) two more things record a
  change on it: a booking notice that is opened
  (`[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`) and one that arrives
  live in the inbox (`[lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices]`), so My
  sessions and the Coaching pane show what the notice says; a request refused as `.offerChanged` records one
  too (`BookingWriter`), as one refused as `.slotUnavailable` always did and, since slice Y6a, one refused as
  `.offerNotFound` or `.coachNotFound`
  (`[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.noteRefusal]`); a coach's page
  that finds its coach gone records one as well, so the lists behind let the coach go. Since slice Y6a a
  write's answer marks its holder fresh only when the counter moved by that write's own step, so a change made
  elsewhere meanwhile is still read: the two stores through `StoreLoader.acknowledge(version:after:)`
  ([`../../Core/Changes/EGM.md`](../../Core/Changes/EGM.md)), the Coaching pane and the coach's schedule page
  by the same comparison on their own kept version. Since slice Y7 (2026-12-08) `MyCoachStore` records its
  writes on that counter and no longer reads on it: a booking says nothing about the caller's own coach, so
  the store is judged against a counter of its own, which `MyCoachStore.markStale()` moves when the account is
  renamed (`[lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices]` sets
  `ProfileStore.onRenamed`), and a save's answer is acknowledged for that counter as it stood when the save was
  sent (`[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save]`); `acknowledge(version:after:)` is
  `MyBookingsStore`'s alone of the two. The root's loads are two tasks since the same slice
  (`[lily/Features/Coaches/Views/CoachesView.swift:CoachesView]`): the caller's bookings and own coach restart
  on the counter and on the caller; Find's list loads when Find comes on screen and, only while it is the pane
  on screen, on the counter and on another sport in the filter, so a booking made or answered on another pane
  costs no read of a list nobody is looking at. And two more readers follow it: the list of all reviews
  starts over
  (`[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refreshIfStale]`), which
  is how a review just posted shows there, and the schedule page reads the coach again before the starts
  (`CoachScheduleViewModel`), which is how an offer the coach edited reaches the page.
- A screen sends a booking write through `BookingWriting` alone and acts on the answer; it never repeats,
  reads back or reports a write's failure itself. Since slice Y3 the request is
  `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:submitRequest]` (an extension of
  `CoachScheduleViewModel`, in a file of its own since slice Y6a), under
  a `clientBookingId` the request keeps for its sheet's lifetime and takes up again when the sheet is reopened
  for the same offer and start, and the cancel is
  `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]`. My sessions reads
  the caller's bookings from `MyBookingsStore` alone and judges each by the clock (`SessionsAgenda`), not by the
  status a list loaded earlier holds. Since slice Y4 the coach's answers and cancel go the same way
  (`[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.approve]`,
  `decline`, `cancel`). The Coaching pane has no store: it holds the coach's side of the bookings itself, puts
  the writer's answer in the booking's place and, after a write that came back without one (the writer reported
  why), reads its list once more without a second popup; it too judges each booking by the clock
  (`CoachingAgenda`). Since slice Y5 (2026-12-07) the review is written the same way, by
  `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.post]` through
  `BookingWriting.review`; the sheet closes once the review is posted, or once the session, read again by the
  writer, can no longer be reviewed.
- The review sheet has one presentation, `ReviewPrompt.presented`, which the shell binds (slice Y5, 2026-12-07);
  no coaches screen presents it. "Rate" and "Write a review" call
  `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.open]` with their session, which counts
  as asked about from then on (since 2026-12-08), so the prompt does not bring the sheet back once it is closed.
  The prompt
  (`[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.offerWhenFree]`) asks about a finished session
  once per booking, per user, on the device, whatever the answer; never over another presentation (it looks a
  few times, then gives up until the next occasion); since slice Y6a never about the sessions that could be
  reviewed when the sheet last went up in the signed-in session, which wait for the next launch or sign-in, while a
  session that ends later is asked about in the same launch and another account about its own (the rule was
  "never twice in a launch", the process's); never in a build without the Coaches tab; and in a mock run only
  under `-mock-review-prompt`. Since slice Y6a the sheet goes down for a screen shown under or beside it, as the
  profile sheet does (`[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.lower]`, called through
  `AppNavigation.lowerShellSheets()`), and the session stays asked about. Which session can be reviewed is the
  backend's `canReview`, never judged here.
- A notice about a booking is opened through `BookingNoticeOpening` alone, whatever carried it (slice Y5,
  2026-12-07): the inbox, the push coordinator and the chat row pass the role the notice was written for and
  the booking's id, and never name a pane; the opener picks it.
- Everything a coach may set is written through `CoachProfileStore` alone, which reports its own failures
  (slice Y4): the draft by `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.save]`
  (the flow's last step, the coach profile page's Save) and, for a coach's single edit of an offer or a rule,
  `CoachProfileEditor.apply`; a date's hours by
  `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.tap(day:row:)]`
  and `resetDay`. The draft judges itself before anything is sent (`CoachDraft.issues`, mirroring the backend's
  limits), and one draft is behind the flow and every editor, so a rule is written once
  ([`./Models/EGM.md`](./Models/EGM.md)). Since slice Y6a (2026-12-07) a stored profile is never replaced by a
  draft that was not made from it: the flow's draft goes out as `CoachProfileStore.create(_:after:)`
  (`create(_:)` until slice Y7), which reads the own coach first and sends nothing when that read fails or a
  coach exists, and the way into the flow is offered to a signed-in caller only once the backend answered "no
  coach"
  (`[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:offersBecomingCoach(signedIn:)]`,
  `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.becomeCoach]`: a coach who taps the card anyway
  lands on Coaching). The coach's grid takes a tap only while the week on screen is the stored one
  (`[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:isCurrent]`), since a tap's new
  hours are computed from it. Since slice Y7 (2026-12-08) one thing a coach sets is not written through
  `CoachProfileStore`: the name the coach is listed under is the account's display name. The draft carries it
  (`CoachDraft.displayName`) and judges it by the profile's limits (`CoachDraft.nameIssues`, beside
  `CoachDraft.issues`), the editor writes it through the profile's rename before the coach is saved
  (`DisplayNaming`, `lily/Features/Profile/Interfaces/DisplayNaming.swift`; a rename that failed is reported
  by the editor and no coach is sent), and it never travels with the coach. In the flow the rename is the
  create's `prepare`: it happens only once the backend answered that the caller is no coach, so a caller who
  turns out to be one (`CoachSaveOutcome.existing`) is led on to their coach with the account's name as it
  was. The backend refuses the save of an account still under its default name (`DISPLAY_NAME_REQUIRED`,
  `AppError.displayNameRequired`), which the store reports and answers as `CoachSaveOutcome.nameRequired`, so
  the flow stands on the page that holds the name ([`./ViewModels/EGM.md`](./ViewModels/EGM.md)); the mock
  refuses the same
  (`[lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.save]`).
- Dates and hours are local to the coach's zone and travel as `CalendarDay` and `ClockTime`; starts travel as
  instants and are drawn in the device's zone (`WeekGrid`). No type here reads `TimeZone.current` except as the
  default of a new `CoachDraft` and, since slice Y4, of `CoachProfileEditor.init`, which hands it to one. The
  device's calendar, and with it the device's zone, comes in only as a default
  argument (`.current`): of `Coach.nextFreeLine(now:calendar:)` and `CoachWeekdays.ordered(calendar:)`,
  since slice Y3 of `CoachScheduleViewModel.init` and `SessionTimeFormat.init` and, since slice Y4, of
  `CoachingDashboardViewModel.init` and `CoachingScheduleViewModel.init`.
- The mock judges by `SlotCalendar` and the booking values' own rules, the same code the tests pin against the plan's
  section 2.3. The wire shapes are pinned against Laurel's own JSON since slice Y6a (2026-12-07): the contract
  samples of `lilyTests/Support/CoachFixtures.swift` and `lilyTests/Support/CoachNoticeSamples.swift` are copied
  from the backend's strict-JSON suites, each naming where it is from.
- A build without the Coaches tab opens nothing of coaches (slice Y6a, 2026-12-07). Every route to the tab from
  elsewhere ends in one of two places that ask the navigation whether the tab is drawn
  (`AppNavigation.shows(_:)`):
  `AppNavigation.showCoaches(_:)`, which then moves nothing, and
  `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`, which returns with a
  warning line before it records a change or loads the caller's coach. The composition root raises no review
  prompt there (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies]`), and outside this folder the
  booking inbox cards, the booking notifications' taps and the conversation's request card are left out
  ([`../Inbox/EGM.md`](../Inbox/EGM.md), [`../../Core/Push/EGM.md`](../../Core/Push/EGM.md),
  [`../Chat/EGM.md`](../Chat/EGM.md)). The flag is a compile constant, `true` in every configuration.
- Find's list is one object for the app's lifetime (`ShellLists.coaches`,
  [`../Shell/Services/EGM.md`](../Shell/Services/EGM.md)): it is not loaded at launch, it loads when the tab
  first shows, and it is cleared when the session ends. A coach's page hands the coach it just read back to it
  (`[lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel]` passes
  `lists.coaches.replace`), so the card behind the page is right without a request.
- A coach's page has a first frame whenever anything is known of the coach (2026-12-10). One `InMemoryCoachCache`
  lives for the app's lifetime (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies.cache]`), holds the
  coaches the app read this session by id and is cleared when the session ends; Find's list stores every answer
  it keeps and the snapshot it starts from, a page stores what it read and removes a coach found gone. A page
  draws its own read, else the opener's copy, else the cache's coach, and reads the coach either way: the cache
  is a hint. The cache is `@Observable` and the page reads it whenever it draws without a copy of its own, so
  a coach stored while the page is open shows at once. My
  sessions offers its cards' coaches to one `CoachPreloader`
  (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies.preloader]`), which reads the ones the cache
  lacks, none whose read is out or failed this session, and nothing for a guest. `AppConfig.Coaches.pagePreloadLimit`
  (6) bounds what is in flight, however often the list is offered: a coach who finds no room waits for the
  next offer. An answer older than a change to coaches is dropped, so a coach a page has just found gone is
  not put back, and that coach is asked for once more, since the list may not be offered again; an answer a
  second change overtook as well waits for the next offer. A read that failed is not tried again this
  session and is logged, a fault at error and a coach who is gone at warning (the refusal an old booking's
  card expects)
  (`[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.preload(coachesOf:)]`,
  `[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.fetch(_:for:at:)]`,
  `[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.ask(for:by:at:)]`;
  [`./Implementations/EGM.md`](./Implementations/EGM.md)).
  The bookings store, which
  also loads at launch, never does, so a caller who does not open My sessions costs no coach read. A page
  opened with nothing cached draws its header from `CoachDestination.intro`. The session's end is told to the
  preloader and the cache in one turn, in no order that matters
  (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies.sessionObservers]`).
- Of Find's filter the sport alone reaches the backend (`type`); the distance, the price cap, the rating floor,
  the weekdays and the search are judged on the device over the loaded list
  (`[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.matches(_:from:)]`). The filter is the device's:
  it is kept in `UserDefaults` and survives a sign-out.
- The coach screens are pushed by value, and the six destinations (`CoachDestination`,
  `CoachReviewsDestination`, `CoachScheduleDestination` and, since slice Y4, `CoachingDestination`,
  `CoachOfferRoute` and `CoachRuleRoute`; seven until slice Y5 removed `SessionReviewDestination`) are
  registered by
  `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:View.coachDestinations]` on the root of the
  Coaches tab's stack alone (`CoachesTab`); no other stack answers a `CoachDestination` today. Two pushes are
  not by value on that stack (slice Y4): the become-a-coach flow has a stack of its own, bound to its typed
  path of `CoachWizardStep`s, on which an offer's editor, a rule's editor and the map are path elements too;
  and the coach profile page pushes its map picker with `navigationDestination(isPresented:)`
  (`[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView]`). A coach's page pushes the
  conversation with the coach in place, by an item binding (`chatDestination(item:)`); the page itself stands on
  the path. Since slice Y6a (2026-12-07) what a pane of the root opens over itself is pushed on the path, never
  by an item binding: the Coaching pane's conversation goes through `AppNavigation.pushOnCoaches(_:)`
  (`[lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachingDashboardViewModel]`), because a landing
  (`AppNavigation.showCoaches(_:)`) judges by the path whether the root is on top, and a chat it could not see
  kept the old stack and its hold on the tab bar. The tab's stack registers the group and event destinations
  too, for what a chat leads on to (`[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab]`).
- `CoachesSegment.offered(isCoach:)` decides the root's panes: Find and My sessions are anyone's, Coaching a
  coach's (`MyCoachStore.isCoach`). A pane that stops being offered (a sign-out while on Coaching) is replaced
  by Find, so the root is never without a pane
  (`[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]`).
- No sheet of the feature presents another sheet. The sheets are the filter sheet on the root
  (`CoachFilterButton`, which mounts `.errorPopup` on it), the shared sign-in sheet raised from a coach's page
  and, since slice Y3, from My sessions' guest prompt (`GuestSignInPrompt`), and, since slice Y3, the request
  sheet on the schedule page (`CoachRequestSheet`, the popup mounted and the swipe locked while the request is
  out through `lilyFormSheet(errorCenter:lockedWhile:)`). The confirmation of a confirmed session's cancel is
  the app's centred alert, not a sheet
  (`[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.agenda]`). Since slice Y4 the root presents
  one item, `CoachesSheet`, through the shared `wizardPresenter`: the become-a-coach flow (a cover on a compact
  width, a form sheet elsewhere, with its own popup, discard question and locks, `WizardShell`) or a guest's
  sign-in sheet, never both; what the flow opens (an offer's editor, a rule's editor, the map) is a page on the
  flow's stack; and the coach's decline of a request and cancel of a session ask through centred alerts
  (`[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView]`). Since slice Y5
  (2026-12-07) a coach's page and the list of all reviews each present the shared report sheet for one review
  (`ReportSheet`, `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView]`,
  `[lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView]`), and the review sheet is the shell's,
  raised by the prompt only when nothing else is presented. Since slice Y6b (2026-12-08), on a regular width,
  where the filter sheet and the request sheet are form sheets, the filter's submit is the form's last row
  instead of a pinned bar (`[lily/Features/Coaches/Views/CoachFilterSheet.swift:submitsInForm]`) and the request
  sheet's one detent is `.large`
  (`[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet]`); both decide by `LayoutMode`,
  never the device, and a compact width draws as before.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; `lilyTests/Coaches/*`, `lilyTests/App/AppDependenciesCoachTests.swift`
  and, since slice Y5, `lilyTests/App/AppDependenciesCoachNoticeTests.swift`, `lilyTests/Push/BookingPushTests.swift`,
  `lilyTests/Chat/BookingRequestRowTests.swift`; since slice Y6a
  `lilyTests/Navigation/AppNavigationCoachesTests.swift`).
- The review fixes (2026-12-07, slice Y6a), under the same command, each suite in `lilyTests/Coaches/` unless a
  path is given: `CoachesFlagTests` (a build without the tab), `ReviewPromptSessionTests` (the prompt's rule
  per signed-in session), `AppNavigationCoachesTests` in `lilyTests/Navigation/` (a pane's page on the path, the
  routes that lower the review sheet), `CoachGoneTests` (a coach who is gone or paused, an offer that is gone),
  `CoachListSportChangeTests` (Find's load as its own task), `CoachingScheduleTruthTests` (the coach's grid: the
  reset and rule-edit sequences, a failed write, a change that arrived during a write, the grid built once),
  `CoachWizardGuardTests` (an existing coach and the flow), `CoachesFreshStampTests` (a write's answer over a
  change it never loaded), `BookingRefusalTests` (how a refused write is logged, repeated and settled),
  `WeekGridLinesTests` (the rows and gaps of both grids, the horizon) and, in suites that were there,
  `SessionsAgendaTests`, `CoachPriceScaleTests` and `CoachFactsTests`. The close-out (slice Y6b):
  `CoachWizardModelTests.whatIsTypedOnAPushedEditorOutlivesItsPageAndGoesWithItsEntry`.
- Slice Y7 (2026-12-08), under the same command, three new files in `lilyTests/Coaches/`: `CoachNameTests.swift`
  (`CoachNameTests`: the name on the draft, filled from and written through the profile, the flow led back to
  it when the backend asks for one; `MockCoachNameTests`: the mock's refusal, the flow and the rename's wiring
  through the composition root), `CoachRequestCountTests.swift` (what a booker's write costs on the wire,
  counted at the API client: no read of the caller's own coach) and `MyCoachStoreFreshnessTests.swift`
  (`MyCoachStoreFreshnessTests`: what the own-coach store reads on, `markStale()`, a save refused for want of
  a name, a create that runs its preparation only for someone who is no coach and answers `.existing` for one
  who is, an hours write that costs no read). In suites that were there: `MyCoachStoreTests` (the save's
  `.stored` and `.notStored`), `CoachWizardGuardTests` (`.existing`, and no rename, for a flow begun before
  the own coach answered), `CoachesFreshStampTests` (a save's answer and a change recorded while it was out)
  and `BookingNoticeOpenerTests` in
  `lilyTests/Coaches/BookingNoticeTests.swift` (a coach the store holds read only when stale, "no coach" asked
  for again).
- The screens: the UI class `lilyUITests/LilyCoachesTests` (`./scripts/ci.sh ui`; shard 5 of `UI_SHARDS` in
  `scripts/ci.sh`), which walks the tab, the search, the filter, a coach's page and the pinned bar against the
  mock world, and, since 2026-12-07 (slice Y3), `lilyUITests/LilyCoachBookingTests` (shard 5 too), which walks
  the schedule page, a request from the grid to My sessions, a taken start, the offer menu, the sections of
  My sessions with both cancels and "Rate" (since slice Y6a a cancelled session that is still ahead under
  "Called off", not "Past"), and a guest's sign-in prompt; and, since 2026-12-07 (slice Y4),
  `lilyUITests/LilyCoachingTests` (shard 5), which walks becoming a coach through the paged flow to the
  Coaching pane and, as the mock coach (`-mock-coach`), a request approved and another declined, a half hour
  closed and its day reset, since slice Y6a a gap on the grid that draws its hours to open
  (`testAGapOnTheGridDrawsItsHoursToOpen`), and an offer added; and, since 2026-12-07 (slice Y5),
  `lilyUITests/LilyCoachReviewTests` (shard 5), which walks the prompt under `-mock-review-prompt` ("Not now",
  then "Rate" opening the same sheet, a review posted and shown on the coach's page), "Write a review" and a
  review's report from its menu, and, as the mock coach, a request's inbox card opening the Coaching pane and
  the request's card in the conversation leading there too (since slice Y6a with the tab bar back after the
  landing). `LilyCoachBookingTests` now ends "Rate" on the review sheet. The shard numbers are `UI_SHARDS` as it
  stands on 2026-12-09 (the four classes share shard 5 with `LilyProfileTests`); the script is the authority.
- A regular width (2026-12-08, slice Y6b): `./scripts/ci.sh ui-ipad`, the extension of `LilyIPadTests` in
  `lilyUITests/LilyIPadTests+Coaches.swift`: `testTheCoachesTabOpensOnAGridAndACoachsPageKeepsAReadableColumn`,
  `testTheCoachesFilterIsAFormSheetWithItsSubmitUnderTheForm` and
  `testTheSessionRequestShowsItsApprovalLineOnAFormSheet`. `LilyIPadTests` is in no shard.
- The first frame of a coach's page and the fades (2026-12-10): under `./scripts/ci.sh unit`, `CoachCacheTests`,
  `CoachPreloaderTests` and `CoachPreloaderInFlightTests` (`lilyTests/Coaches`; the last holds the reads out:
  the bound on what is in flight, and an overtaken answer asked for once more), and the production wiring of the cache and the fetch-ahead in
  `AppDependenciesCoachTests.theCoachCacheIsFilledByFindAndTheFetchAheadAndEmptiedWithTheSession`
  (`lilyTests/App/AppDependenciesCoachTests.swift`); under `./scripts/ci.sh ui`,
  `LilyCoachBookingTests.testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling`, which ends
  on a coach's page opened from a card of My sessions with its numbers drawn. The mock answers at once, so no
  UI test sees a fade or a page opened ahead of its coach: the fades, the header drawn from a booking and the
  week heads that stand before their week answers are checked as rendered, against a backend slow enough to
  see them.
