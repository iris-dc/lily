# Coaches: ViewModels

Source: `lily/Features/Coaches/ViewModels/`

## Overview

The ten `@Observable final class` view models of the Coaches screens (three since 2026-12-06, slice Y2 of the
coaches plan; two more since 2026-12-07, slice Y3, booking and My sessions; four more since 2026-12-07, slice
Y4, the coach's side; one more since 2026-12-07, slice Y5, the review of a session),
all without an isolation annotation and so main-actor isolated under the app target's default.
`CoachListViewModel` (with its `+Filter` file) drives Find: the listed coaches as the backend ranks them around the
user, narrowed on the device by the search field and the filter; `ShellLists` owns it for the app's lifetime
([`../../Shell/Services/EGM.md`](../../Shell/Services/EGM.md)), it starts from the last answer kept on the device
and reloads on the lists' shared rules (`ContentFreshness`), on the coach-changes counter and when the filter names
another sport, the one criterion the backend applies. `CoachPageViewModel` owns a coach's page: the opener's copy
of the coach first, then the backend's answer with the first page of reviews beside it, what the pinned bar offers
(the chat, the booking) and the direct conversation with the coach; since 2026-12-07 (slice Y5) it also says
which finished session of the caller with this coach is still to be reviewed, read from the bookings store, and
whether the caller may report a review. `CoachReviewsViewModel` pages every review of a coach, starting from
what the page had already loaded; since slice Y5 it starts over when anything of coaches changed and reads the
coach again with the first page, so the rating over the list is that of the reviews listed.
`CoachScheduleViewModel` (2026-12-07) owns the schedule
page of one coach: which offer and which week of the device's calendar are on screen, the starts of that pair
as a `WeekGrid`, kept per offer and week while the screen lives, the start the caller chose and the request for
it, which it sends; since slice Y5 it reads the coach again when anything of coaches changed, and lets the choice
and the request go when the chosen offer's length or price is no longer what the screen showed.
`MySessionsViewModel` (2026-12-07) lays the caller's bookings out as an agenda over the
bookings store and cancels one; since 2026-12-10 it also offers the cards' coaches to the fetch-ahead
(`CoachPreloading`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md)), and Find's list and a coach's page fill the
session's `CoachCache`, which a page whose opener holds no copy of the coach starts from. `CoachReviewViewModel` (2026-12-07, slice Y5) is the review of one finished
session behind the review sheet: the stars, up to four tags, an optional text and the one post; the sheet
starts as the question and the first star makes it the form. `CoachProfileEditor` (2026-12-07, slice Y4) holds
the caller's coach profile as
a `CoachDraft`, the one model behind every screen that edits it: the become-a-coach flow fills a new one and
sends it at its end; behind the dashboard an offer's and a rule's editor save their one edit at once and the
coach profile page sends the draft with its own Save. Since 2026-12-08 (slice Y7) the draft also carries the
name the coach is listed under, which is the account's display name and no part of the coach's route: the
editor fills the field from the profile and, before it sends the whole draft, writes a name the profile does
not hold through the profile's one rename (`DisplayNaming`,
[`../../Profile/Interfaces/EGM.md`](../../Profile/Interfaces/EGM.md)).
`CoachWizardModel` (2026-12-07) is the become-a-coach
flow's state behind the shared wizard chrome (`WizardControlling` with `CoachWizardStep` as its step,
[`../../Create/Interfaces/EGM.md`](../../Create/Interfaces/EGM.md)): the five steps, the path of entered pages,
the gate on Next, the dirty flag behind the discard question and the submit; its draft is its editor's.
`CoachingDashboardViewModel` (2026-12-07) owns the Coaching pane: the coach's side of the bookings, read when
the pane shows and again when anything of coaches changed, laid out as a `CoachingAgenda`, with the approve,
the decline and the cancel of one and the chat with whoever booked. `CoachingScheduleViewModel` (2026-12-07)
owns the coach's own schedule page: one week of the device's calendar as a `WeekGrid` of half hours, kept per
week while the screen lives, a tap that opens or closes a half hour on its date and the return of a day's own
hours to the general ones. Every dependency is a protocol (`CoachRepository`, `MyCoachRepository`,
`BookingRepository`, `CoachProfileStore`, `IdentityProvider`, `LocationService`, `GeocodingService`,
`CoachFilterStore`, `ListSnapshotStore`, `ConversationStarting`, `InteractionRecorder`, `BookingWriting`,
`BookingsStore`, `DisplayNaming`, `Logging`) or a shared object (`ChangeTracker`, `ErrorCenter`);
`CoachWizardModel` alone takes
a class of this directory, its `CoachProfileEditor`, and `CoachReviewViewModel` a value of the feature's models,
the `SessionTimeFormat` its session line is worded with. Bookings are written only through `BookingWriting`
([`../Interfaces/EGM.md`](../Interfaces/EGM.md)), which repeats, reads back, reports and tells the store and
the sibling screens: the two view models of slice Y3 send a request and a cancel, `CoachingDashboardViewModel`
the coach's approve, decline and cancel and, since 2026-12-07 (slice Y5), `CoachReviewViewModel` the review of a
session. The caller's coach and a date's hours are written only through
`CoachProfileStore` ([`../State/EGM.md`](../State/EGM.md)), which does the same for them: `CoachProfileEditor`
saves the coach, `CoachingScheduleViewModel` sets and resets a date's hours. The account's name is written only
through `DisplayNaming.rename(to:)`, the profile's own write; a rename that failed is reported by
`CoachProfileEditor` itself, since no store stands between them. A review is reported through the
groups' report flow ([`../../Groups/Models/EGM.md`](../../Groups/Models/EGM.md)), not from here: the two review
lists only say who may report one. The values they hold are in
[`../Models/EGM.md`](../Models/EGM.md), the screens in [`../Views/EGM.md`](../Views/EGM.md), the factories in
`lily/App/AppDependencies+Coaches.swift` ([`../../../App/EGM.md`](../../../App/EGM.md)).

The review-fix pass of 2026-12-07 (slice Y6a) changed seven of them, and the directory now holds thirteen files:
three types keep part of themselves in an extension file with no stored property (`CoachListViewModel+Filter`,
and new in that pass `CoachScheduleViewModel+Request` and `CoachingScheduleViewModel+Cells`). In short, with the
detail under Invariants: Find's load is the list's own task, which a second caller joins and which goes on until
the list is the one the filter names; a coach's page stops reading once the coach is gone, records its view
itself and says when its reviews failed; the schedule page, refused because the offer or the coach is gone,
reads the coach once and shows what they offer now or closes; the Coaching pane hands the conversation it opened
to the Coaches stack's path and stamps a write's answer only when nothing else changed meanwhile; the coach's
own schedule page runs every read and write through one queue and takes a tap only on a week that is current;
the profile editor creates through the store's guarded create, and the flow leads a caller who is a coach
already on to their coach. The close-out (slice Y6b) added one thing here: `CoachWizardModel` keeps what is
typed on its pushed offer and rule editors while their entry stands on the path, so a width change that makes
the pages again loses nothing.

Slice Y7 (2026-12-08) changed two of them, `CoachProfileEditor` and `CoachWizardModel`: a coach is listed under
a real name. In short, with the detail under Invariants: the editor's draft carries the name, filled from the
profile and judged first among the issues; a save of the whole draft answers a `CoachSaveOutcome`
([`../Models/EGM.md`](../Models/EGM.md)) instead of an optional coach, and renames the account before the coach
is saved when the typed name is not the one the profile holds, for a new coach only once the backend has
answered that the caller is none; a create for a caller who is a coach already answers `.existing` with that
coach, which the flow leads on to with nothing written, the name included; a save the backend refuses for want
of a name tells the profile its name is unset and empties a name field nobody touched; the flow, sent back so,
stands on the about page, which holds the field, and a name the profile filled in is no edit to ask about on
Cancel.

## Interface

- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.init]`:
  `init(repository: any CoachRepository, identity: any IdentityProvider, locationService: any LocationService,
  changes: ChangeTracker, errorCenter: ErrorCenter, logger: any Logging, currencyCode: @escaping () -> String, now:
  @escaping () -> Date = { .now }, sleep: @escaping Sleep = systemSleep, filterStore: any CoachFilterStore =
  NoOpCoachFilterStore(), snapshots: any ListSnapshotStore = NoOpListSnapshotStore(), cache: any CoachCache =
  NoOpCoachCache())` (`cache` since 2026-12-10); reads the stored filter and
  the snapshot under `ListSnapshotKey(list: AppConfig.Lists.coachesSnapshot, userID: identity.currentUserID)`.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.coaches]`: state `private(set)
  coaches: [Coach]`, `private(set) filter: CoachFilter`, `var query = ""` (what is typed in the search field,
  never sent), `private(set) isLoading`, `private(set) userLocation: Coordinate?`, `private(set) contentSport:
  EventType?` (the sport `coaches` was asked for), `private(set) startedFromSnapshot` (not observed),
  `private(set) freshness = ContentFreshness.standard`. `identity`, `changes`, `logger`, `now` and `currencyCode`
  are internal `let`s for the `+Filter` file; `repository`, `locationService`, `errorCenter`, `sleep`,
  `filterStore`, `snapshots`, `attemptedSport`, `loadGeneration` and, since 2026-12-07 (slice Y6a), `loadRun:
  Task<Void, Never>?` (the run of loads in flight, not observed) are private, as is the nested `Snapshot:
  Codable { sport: EventType?; coaches: [Coach] }` the device keeps between launches.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStale]`: `loadIfStale()
  async`, `load() async` (pull to refresh), `loadIfStaleNearTheUser() async` (the tab's load: the position first,
  then the list), `loadUserLocation() async`, `updateFilter(_ change: (inout CoachFilter) -> Void)`, `replace(_
  coach: Coach)`, `clear()`, `distanceText(for coach: Coach) -> String?`, `stalenessReason: String?`.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.visibleCoaches]`: computed
  `visibleCoaches: [Coach]`, `isInitialLoad`, `loadFailed`, `awaitsAnswerForSport`, `state: CoachFindState`,
  `priceScale: CoachPriceScale?`, `priceCurrencyCode: String` (2026-12-07, slice Y6a); `clearFilter()`,
  `showEverything()`, `filterPanelOpened()`. The file holds no stored property.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.init]`: `init(destination:
  CoachDestination, repository: any CoachRepository, bookings: any BookingsStore, identity: any IdentityProvider,
  conversations: any ConversationStarting, changes: ChangeTracker, errorCenter: ErrorCenter, recorder: any
  InteractionRecorder, logger: any Logging, now: @escaping () -> Date = { .now }, cache: any CoachCache = NoOpCoachCache(), onChange:
  @escaping @MainActor (Coach) -> Void = { _ in })` (`cache` since 2026-12-10); the initializer reads nothing:
  `coach` is computed. `bookings` (2026-12-07, slice Y5) is the
  caller's bookings store, private like every other collaborator.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.coach]`: state `destination`,
  `private(set) isGone`, `private(set) reviews:
  [CoachReview]`, `private(set) hasLoadedReviews`, `private(set) reviewsFailed` (2026-12-07, slice Y6a),
  `private(set) isStartingConversation`, `var openedConversation: SportGroup?` (a plain `var`: the conversation
  whose chat the view pushes; SwiftUI clears it on Back); computed `coach: Coach?` and `loadFailed: Bool`
  (both stored until 2026-12-10; the page's own copy and whether its read failed are private), `coachID`,
  `title`, `isOwnPage`, `chat:
  CoachPageOffer`, `booking: CoachPageOffer`, `shownReviews`, `reviewsDestination: CoachReviewsDestination?` and,
  since 2026-12-10, `intro: CoachIntro?` and `state: ListState`
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.intro`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.state`];
  `load() async`, `message() async` and, since 2026-12-10, `retry() async`
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.retry`]. Since 2026-12-07
  (slice Y5): computed `sessionToReview: Booking?` and
  `canReport(_ review: CoachReview) -> Bool`
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.sessionToReview`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReport`]. The public
  `recordViewed()` was removed 2026-12-07 (slice Y6a): the view records nothing, `load()` does (see
  `recordViewedOnce` under Invariants). Both of the page's "Try again" buttons, the screen's and the reviews
  section's, call `retry()` (until 2026-12-10 the view called `load()` for both)
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.init]`: `init(destination:
  CoachReviewsDestination, repository: any CoachRepository, identity: any IdentityProvider, changes:
  ChangeTracker, errorCenter: ErrorCenter, logger: any Logging)` (`identity` and `changes` since 2026-12-07, slice
  Y5); state `private(set) coach: Coach` (a `private(set) var` since slice Y5: a refresh replaces it),
  `private(set) reviews: [CoachReview]`, `private(set) isLoadingMore`; computed `canLoadMore`; `loadMore() async`,
  `refresh() async` and, since slice Y5, `refreshIfStale() async` and `canReport(_ review: CoachReview) -> Bool`
  [`lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refreshIfStale`,
  `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.canReport`]. Private:
  `nextCursor`, `generation`, `version` (the coach-changes version the list on screen is good for) and the
  injected collaborators.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.init]` (2026-12-07,
  slice Y3): `init(coach: Coach, repository: any CoachRepository, writer: any BookingWriting, bookings: any
  BookingsStore, changes: ChangeTracker, errorCenter: ErrorCenter, logger: any Logging, calendar: Calendar =
  .current, now: @escaping () -> Date = { .now }, onBooked: @escaping @MainActor (Booking) -> Void = { _ in })`;
  `offer` starts as `coach.offers.first` and `week` as `WeekSpan(containing: now(), calendar: calendar)`.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.state]` (2026-12-07):
  state `private(set) coach: Coach` (a `let` until 2026-12-07, slice Y5: the coach is read again when anything of
  coaches changed), `let calendar: Calendar` (the device's week and zone, which the grid is drawn in),
  `private(set) offer: CoachOffer?`, `private(set) week: WeekSpan`, `private(set) selectedStart: Date?`, `var
  request: BookingRequest?` (a plain `var`: the request the sheet fills and the sheet's item; SwiftUI clears it
  when the sheet is swiped away), `isRequesting`, and since 2026-12-07 (slice Y6a) `private(set) isClosed` (the
  coach is gone or takes no bookings any more: the view pops the page). Nested `LoadKey: Hashable { offerID:
  String?; week: CalendarDay; version: Int }`. Computed `loadKey: LoadKey`, `state: CoachScheduleState`,
  `canShowPreviousWeek`, `canShowNextWeek`. `isSelected(_ cell: WeekGrid.Cell) -> Bool`, `select(_ cell:
  WeekGrid.Cell)`, `chooseOffer(id: String)`, `showNextWeek()`, `showPreviousWeek()`, `load() async`, `reload()
  async`. Private: the answers kept per offer and week (`answers`, keyed by the nested `WeekKey`, each an `Answer`
  with its grid and the coach-changes version it was asked at), `failed`, `hasLoggedOpen`, since 2026-12-07 (slice
  Y5) `coachVersion` (the coach-changes version the coach on screen was read at), and the collaborators
  `repository`, `changes`, `errorCenter`, `logger` and `now`.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest]` (in
  a file of its own since 2026-12-07, slice Y6a): the request for the chosen start and what the pinned bar and the
  sheet read of it. Computed `selectedEnd: Date?`, `showsOwnZone`, `var note: String` (read and written through
  `request`), `isNoteTooLong`, `canSubmitRequest`; `beginRequest()`, `submitRequest() async`. The extension holds
  no stored property, so what it needs of the main type is internal there, not private, and is not for a view to
  set: `var isRequesting`, `var lastRequest: BookingRequest?`, `var hasBooked` (slice Y5: the request went through
  and the caller is being led on) and the `let`s `writer`, `bookings` and `onBooked`.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.init]` (2026-12-07, slice Y3):
  `init(store: any BookingsStore, writer: any BookingWriting, logger: any Logging, preloader: any CoachPreloading
  = NoOpCoachPreloader(), now: @escaping () -> Date = { .now })` (`preloader` since 2026-12-10); state `var confirmation: Booking?` (a plain `var`: the confirmed session whose cancel waits for the
  caller's word, the alert's item), `private(set) cancelling: Set<String>` (the ids of the bookings a cancel is out
  for; their buttons stay as they are and a second tap is dropped); computed `state: ListState`, `agenda:
  SessionsAgenda`, `moment: Date`; `canCancel(_ booking: Booking) -> Bool`, `askToCancel(_ booking: Booking)
  async`, `cancel(_ booking: Booking) async`, `reload() async` and, since 2026-12-10, `preloadCoaches()`
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.preloadCoaches`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.init]` (2026-12-07, slice
  Y5): `init(booking: Booking, writer: any BookingWriting, bookings: any BookingsStore, format: SessionTimeFormat
  = SessionTimeFormat(), logger: any Logging, now: @escaping () -> Date = { .now })`; state `let booking:
  Booking` (the finished session the review is of), `private(set) draft: ReviewDraft` (starts as
  `ReviewDraft()`: no star, no tag, no text), `private(set) isPosting`, `private(set) isDone` (the sheet has
  nothing more to do and closes); computed `title: String`, `sessionLine: String`, `stars: Int`, `isWriting`,
  `isTextTooLong`, `canPost`, `var text: String` (read and written through `draft`); `rate(_ stars: Int)`,
  `isChosen(_ tag: ReviewTag) -> Bool`, `toggle(_ tag: ReviewTag)`, `post() async`. Private: the injected
  collaborators.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.init]` (2026-12-07, slice Y4;
  the signature since 2026-12-08, slice Y7): `init(store: any CoachProfileStore, names: any DisplayNaming,
  services: Services, errorCenter: ErrorCenter, logger: any Logging, timeZone: TimeZone = .current)`, where the
  nested `Services { location: any LocationService; geocoder: any GeocodingService; currencyCode: () -> String }`
  is what the draft's place and prices lean on
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.Services`]; until slice Y7 the
  three were parameters of their own and the editor took neither `names` nor `errorCenter`. State `var draft:
  CoachDraft` (a plain `var`: the forms bind to it), `private(set) isSaving`, `private(set) refusal:
  CoachDraft.Issue?` (why the last single edit was not saved) and, since slice Y7, `private(set) filledName:
  String` (the name the field was last filled with from the profile)
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.filledName`]; computed `isNew`,
  `issues: [CoachDraft.Issue]`, `hasChanges`, `canSave`; `prepare() async`, `placeSuggestions(for query: String)
  async -> [PlaceSuggestion]`, `offerDraft(id: String?) -> CoachOfferDraft`, `ruleDraft(at index: Int?) ->
  HoursRuleDraft`, `apply(_ change: (inout CoachDraft) -> Void) async -> Bool`, `save() async ->
  CoachSaveOutcome` (`Coach?` until slice Y7; `lily/Features/Coaches/Models/CoachSaveOutcome.swift`). The
  computed `storedCoach: Coach?` of 2026-12-07 (slice Y6a) is gone (removed 2026-12-08, slice Y7): the outcome
  says what it was read for. Private: `saved: CoachDraft?` (the draft as the stored
  coach reads, `nil` for someone who is no coach yet), `position: Coordinate?` (the user's position as
  `prepare()` read it), the injected collaborators, the steps of a write (`send(_:)`, a single edit's;
  `settle(_:)`, what an outcome means for the draft; `adopt(_:)`) and, since slice Y7, those of the name
  (`fillName()`, `refillName()`, `saveName()`).
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.init]` (2026-12-07, slice Y4):
  `init(editor: CoachProfileEditor, logger: any Logging, onDone: @escaping @MainActor (Coach) -> Void)`; the
  class conforms to `WizardControlling` (`lily/Features/Create/Interfaces/WizardControlling.swift`) with
  `CoachWizardStep` as its `Step`. State `let editor: CoachProfileEditor`, `var path: [CoachWizardStep]` (a plain
  `var`: the flow's stack is bound to it), `private(set) isDirty`, `private(set) isDone`; computed `steps:
  [CoachWizardStep]`, `isSubmitting`, `canSubmit`; `prepare() async`, `noteDraftChanged()`, `advance(from step:
  CoachWizardStep)`, `pop(to step: CoachWizardStep)`, `allowsNext(from step: CoachWizardStep) -> Bool`,
  `blockingMessage(on step: CoachWizardStep) -> String?`, `blockedEarlierStep(before step: CoachWizardStep) ->
  CoachWizardStep?`, `submit() async`, `noteClosed()`; since 2026-12-08 (slice Y6b) `typedOffer(on step:
  CoachWizardStep) -> CoachOfferDraft?`, `typedRule(on step: CoachWizardStep) -> HoursRuleDraft?`, `keep(_ draft:
  CoachOfferDraft, on step: CoachWizardStep)` and `keep(_ draft: HoursRuleDraft, on step: CoachWizardStep)`.
  Private: `pristine: CoachDraft` (the editor's draft as the flow began), `hasClosed`, `logger`, `onDone` and,
  since slice Y6b, `typedOffers: [CoachWizardStep: CoachOfferDraft]` and `typedRules: [CoachWizardStep:
  HoursRuleDraft]`, both `@ObservationIgnored`; `path` has a `didSet` that forgets what was typed on an entry
  that left it.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.init]`
  (2026-12-07, slice Y4): `init(repository: any BookingRepository, identity: any IdentityProvider, writer: any
  BookingWriting, store: any CoachProfileStore, conversations: any ConversationStarting, changes: ChangeTracker,
  errorCenter: ErrorCenter, logger: any Logging, calendar: Calendar = .current, now: @escaping () -> Date = {
  .now }, onConversation: @escaping @MainActor (SportGroup) -> Void = { _ in })`. `onConversation` (2026-12-07,
  slice Y6a) is where the conversation a card's chat circle opened goes; it took the place of the state
  `openedConversation`.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.bookings]`
  (2026-12-07): state `private(set) bookings: [Booking]`, `private(set) hasLoaded`, `private(set) loadFailed`, `var
  declining: Booking?`, `var cancelling: Booking?` (plain `var`s: the request whose decline and the confirmed
  session whose cancel wait for the coach's word, each an alert's item), `private(set) busy: Set<String>` (the ids
  of the bookings a write is out for). There is no `openedConversation` any more (removed 2026-12-07, slice Y6a):
  the pane pushes no chat of its own. Computed `state: ListState` (`lily/Core/Changes/ListState.swift`), `agenda:
  CoachingAgenda`, `moment: Date`, `rating: CoachRating`, `isPaused`. `canAnswer(_ booking: Booking) -> Bool`,
  `canCancel(_ booking: Booking) -> Bool`, `loadIfStale() async`, `reload() async`, `approve(_ booking: Booking)
  async`, `askToDecline(_ booking: Booking)`, `decline(_ booking: Booking) async`, `askToCancel(_ booking:
  Booking)`, `cancel(_ booking: Booking) async`, `openChat(with booking: Booking) async`, computed `offersChat:
  Bool`. Private: `loadedFor` (the nested `LoadKey: Equatable { userID: String; version: Int }`: whose list is held
  and the coach-changes version it was read at), `isOpeningChat` and the injected collaborators.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.init]`
  (2026-12-07, slice Y4): `init(repository: any MyCoachRepository, store: any CoachProfileStore, changes:
  ChangeTracker, errorCenter: ErrorCenter, logger: any Logging, calendar: Calendar = .current, now: @escaping ()
  -> Date = { .now }, onOpenRequest: @escaping @MainActor (Booking) -> Void = { _ in })`; `week` starts as
  `WeekSpan(containing: now(), calendar: calendar)`.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.state]`
  (2026-12-07): state `let calendar: Calendar` (the device's week and zone, which the grid is drawn in),
  `private(set) week: WeekSpan`, `private(set) hitStretchLimit`, and since 2026-12-07 (slice Y6a)
  `private(set) expandedRows: [ClosedRange<ClockTime>]` (the hours the coach asked to see whole, kept while the
  page lives) and `private(set) gridBuilds: Int` (how often a grid was built, not observed, read by a test).
  Nested `LoadKey: Hashable { week: CalendarDay; version: Int }`. Computed `loadKey: LoadKey`, `state:
  CoachScheduleState`, `grid: WeekGrid?`, `canShowPreviousWeek`, `canShowNextWeek`. `showNextWeek()`,
  `showPreviousWeek()`, `load() async`, `reload() async`, `expand(_ range: ClosedRange<ClockTime>)` (slice Y6a),
  `canToggle(day: Int, row: ClockTime) -> Bool`, `tap(day: Int, row: ClockTime) async`, `resetDay(_ column: Int)
  async`. Private: `failed`, `hasLoggedOpen`, and since slice Y6a `lastAsked: Task<Void, Never>?` (the read or
  write asked for last; it took the place of `lastWrite: Task<Bool, Never>?`), `writeEpoch` (bumped by a write
  that failed), `builtGrid` (the grid of the week on screen with the week and the minute it was built for, not
  observed), and the collaborators `repository`, `store`, `errorCenter`, `logger` and `onOpenRequest`.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isCurrent]`
  (2026-12-07, slice Y6a: a file of its own): what a cell and a column of the grid are. Computed `isCurrent:
  Bool`; `isChanged(day column: Int) -> Bool`; `canToggle(day: Int, row: ClockTime, on grid: WeekGrid, of
  schedule: CoachSchedule) -> Bool` and `changedDates(inColumn column: Int) -> [CalendarDay]`, internal for the
  main file. The extension holds no stored property, so what it reads of the main type is internal there and
  not for a view to set: `var answers: [CalendarDay: Answer]` (the answers kept per week, keyed by the week's
  first day), the nested `Answer { var schedule: CoachSchedule; var version: Int }` (what the grid shows, the
  week as last read with this screen's edits since, and the coach-changes version it is good for), and the
  `let`s `changes` and `now`.

## Invariants

- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.init]`: the filter is the stored
  one, else the default, passed through `CoachFilter.judged(in: currencyCode())`. A snapshot is a hint for the
  first frame, never an answer: `freshness` stays `ContentFreshness.standard` after seeding, so the first
  `loadIfStale` still requests. A snapshot kept for another sport than the filter names is not used. Since 2026-12-10 the coaches of a
  snapshot that is used go into `cache` (`cache.store(snapshot.coaches)`): what Find shows on its first frame
  is what a page opened elsewhere may start from.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.updateFilter]`: the one way the
  filter changes. The change is applied to a copy, judged in the user's currency again (a price cap set in another
  currency goes), stored through `filterStore.save` and logged; nothing is requested here. A new sport reaches the
  backend through the next `loadIfStale`, which the root's task starts
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStale]`: loads only for a
  reason. `freshness.decision(now:version:userID:position:)` answers `.stale(reason)` (never loaded, changed
  elsewhere, caller changed, older than `AppConfig.Lists.staleAfter`, a position that arrived or moved), which
  loads; `.fresh`, which loads only when `contentSport != filter.sport`; or `.waitAfterFailure`
  (`AppConfig.Lists.retryAfterFailure`), which loads only when the filter names another sport than the one the
  failed request carried (`attemptedSport`).
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.load]` (rewritten 2026-12-07,
  slice Y6a; it was a `guard !isLoading` inside the caller's task): the load is the model's own task. A call
  made while a run is in flight (`loadRun` set) awaits that run and asks nothing itself; otherwise the load
  generation is captured, an unstructured `Task` holding the model weakly is stored in `loadRun` and awaited.
  The run belongs to the list, not to the view's task that asked: that task is keyed on the sport and cancelled
  by every change of it, and a caller cancelled meanwhile takes no request down with it.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.runLoads]` (2026-12-07, slice
  Y6a): one request after another until the list is the one the filter names. `isLoading` is true for the whole
  run. Each turn is one `performLoad(near: userLocation, sport: filter.sport)`, both read at that moment. After
  an answer that was kept, a non-nil `stalenessReason` (a sport picked, a sign-in, a position that arrived or
  moved, a change recorded while the request was out) earns the next request at once; after one that was not (a
  failure, a cancellation, an answer dropped for a caller who signed out) the run goes on only when the filter
  has since named another sport than the one the request carried (`attemptedSport != filter.sport`). A `clear()`
  meanwhile ends the run right after its request, without touching `isLoading` or `loadRun`, which `clear()`
  already reset for the next caller. The run ends by clearing `isLoading` and `loadRun`.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.performLoad]`: the version, the
  caller and the sport are taken before the request. A signed-in caller's answer is dropped when
  `identity.currentUserID` changed in flight; a guest's is kept. A kept answer sets `contentSport`, goes through
  `keep`, goes into `cache` (2026-12-10: `cache.store(loaded)`, after the caller's check, so an answer for a
  caller who signed out is not kept for the next) and records a success; a cancellation is swallowed; any other failure records a failure, is logged at
  error and reported, and the coaches on screen stay.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.keep]`: every list write goes
  through `keep(_:for:)`, which sets `coaches` and saves the snapshot (the sport with the coaches) in one step: a
  load saves under the caller captured before the request, `replace` under the current caller; `clear()` saves
  nothing.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStaleNearTheUser]`:
  `HeadStart.give(AppConfig.Location.firstFixWait, ...)` lets `loadUserLocation` run before `loadIfStale`, so the
  first answer is the one ranked around the user. `loadUserLocation` asks for the position on every call, keeps a
  fix, and calls `loadIfStale` when the position is not the one the content was loaded for and no load is in
  flight.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.replace]`: takes a coach as their
  page just read them. A coach the list does not hold is not added (the backend's order cannot be guessed), an
  equal one changes nothing, one who is no longer `listed` leaves the list, any other replaces the card in place.
  It records no change on the tracker.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.clear]`: bumps the load
  generation, cancels and forgets the run in flight (`loadRun`, since 2026-12-07, slice Y6a), resets `isLoading`,
  `coaches`, `query`, `contentSport`, `attemptedSport`, `startedFromSnapshot` and `freshness`. The filter stays:
  it is the device's, not the account's.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.visibleCoaches]`: the
  coaches that pass `filter.matches(_:from: userLocation)` and answer the search, in the backend's order. The
  search reads the name, the headline and the sports' names through `String.matchesSearch`
  (`lily/Core/Localization/String+SearchMatching.swift`).
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.state]`:
  `CoachFindState.resolve` over `isInitialLoad || awaitsAnswerForSport`, `loadFailed`, whether coaches are held
  for the sport the filter names, whether any is visible, and whether the filter is active or the trimmed query
  non-empty. `isInitialLoad` is `!startedFromSnapshot && !freshness.hasLoaded && !loadFailed`, false when any
  snapshot (even an empty one) was found. `awaitsAnswerForSport` is true while the held coaches were asked for
  another sport than the filter names and no load failed.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.filterLine]` (2026-12-10):
  `CoachFilterLine(filter).text` while `filter.isActive`, else `nil`: the criteria in words, what Find says
  beside the button's count ([Models](../Models/EGM.md); `CoachFilterLineTests`).
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.filterPanelOpened]`: drops
  a price cap kept from before the user changed their currency, through `updateFilter`, and does nothing
  otherwise. `showEverything()` empties the query and clears the filter; `priceScale` is cut to `coaches` (not the
  visible ones) in the user's currency. Since 2026-12-07 (slice Y6a) it is `CoachPriceScale(coaches:
  currencyCode: cap: filter.maxPrice)`: a cap in force is always on the scale, a list at one price runs from
  nothing up to it, and the scale is `nil` only when no coach on the list is priced in the user's currency and
  no cap is set in it ([`../Models/EGM.md`](../Models/EGM.md)); the filter's price row then names the currency
  from `priceCurrencyCode` (`currencyCode()`) instead of showing a slider that cannot move.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.chat]`: `.none` with
  `AppConfig.FeatureFlags.chat` off, before there is a coach, for a deleted coach and on the caller's own page;
  otherwise `.signIn` for a guest and `.open` for a signed-in caller. `booking` is `.none` before there is a
  coach, for one who is not `listed`, for a deleted one and on the caller's own page; otherwise the same two. A
  paused coach therefore offers the chat alone.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load]`: reads the coach and the
  first page of reviews side by side (`async let`). A read coach becomes the page's own copy, which `coach`
  answers first, clears the failure, goes
  into `cache` (2026-12-10) and is handed to `onChange`. `.coachNotFound` sets `isGone`, keeps the coach the
  page was drawing as its own copy (it closes on what it shows), removes the coach from
  `cache` (2026-12-10) and records a change on the tracker; any other failure is noted, and `loadFailed` is
  that note while there is no coach to show, so a failed reload keeps the page. Such a failure also makes the
  coach the page was drawing its own copy (2026-12-10): a page that drew the cache's coach keeps them when the
  cache lets them go (pushed out by newer ones, swept with the session), so what is on screen never gives way
  to the retry; with nothing drawn there is nothing to keep, and a coach stored later is still read from the
  cache. One popup at most: the
  coach's failure is reported, the reviews' failure only when the coach was read. A cancellation is silent in
  both. A reviews answer replaces `reviews` and the cursor and sets `hasLoadedReviews`.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.retry]` (2026-12-10): every
  `load()` that sends its reads first clears both failure notes (the coach's and `reviewsFailed`), so what
  failed last time is awaited again while the reads are out: `state` goes from `.failed` back to `.loading`
  and the reviews section from its retry to its wait, and a read that fails again brings the retry back. A
  cancelled read leaves the notes cleared; the view's task reads again. `load()` counts the reads that are out
  (`readsOut`), and `retry()` is `load()` unless one is: a second tap, or a tap beside the view's own reload,
  sends nothing and reports nothing, since the answer on its way is the one awaited. `load()` itself is not
  held back by the count: the view's task restarts it on every change to coaches, and that read must go out.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load]` (2026-12-07, slice Y6a):
  a coach who is gone is not asked for again. `load()` returns at once while `isGone`, before the "opened" line
  and before either request: the change the gone coach recorded restarts the view's task, which is keyed on the
  counter, and that run must ask nothing. So a gone coach costs one read of the coach, one popup, one change
  recorded and the pop, however often the page is asked to load. It is logged at warning, not at error: a state
  the page expects.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.reviewsFailed]` (2026-12-07,
  slice Y6a): true when the reviews were asked for and never answered: a failed reviews read sets it to
  `!hasLoadedReviews`, so reviews already on the page keep it false, and an answer clears it. Since 2026-12-10
  the start of every read clears it too (`retry`, below), so a cancellation leaves it false. The section
  offers "Try again" where the cards were awaited, which reads the page again (`retry()`).
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.coach]` (2026-12-10): a coach's
  page never opens on nothing when anything is known of the coach. `coach` is computed on every read: what the
  page read itself, else the opener's copy (`destination.preview`), else the coach the session's cache holds
  for the id; the opener's copy wins over the cache, since the list that handed it over is kept current by
  `onChange`. The cache is observable ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) and is read only while
  the page has neither of the other two, so a coach the fetch-ahead stores while the page is open, its own
  read still out or failed, shows at once with the bar, and a view that drew the page without a coach is told.
  The cache is a hint: `load()` reads the coach on every call whatever the page draws, and stores what
  it read. `loadFailed` is true while the page's last read failed, none has been sent since, and there is no
  coach to show, so a coach stored after a failed read takes the retry's place. `intro` is `destination.intro` while there is no coach and `nil` once there is one: what a booking's
  card knew of the coach (the name and the sports, [`../Models/EGM.md`](../Models/EGM.md)), which the header
  draws meanwhile. `title` is the coach's shown name, else the intro's, else empty (a page opened on an id
  alone), so the bar is titled from the first frame whenever a name is known. `chat` and `booking` stay
  `.none` while only the intro is known: nothing can be offered of a coach who was not read
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.title`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.intro`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.state]` (2026-12-10): how far
  the page has come, as a `ListState` its view's fades are keyed on: `.content` with a coach, whatever a later
  read does; without one `.loading` until a read failed and `.failed` from then (`loadFailed`), `.loading`
  again while the next read is out, and `.content` when one answers or the cache gains the coach. Never
  `.empty`.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.reviewsDestination]`: `nil` until
  the reviews loaded and while `coach.rating.count` is not greater than `shownReviews.count`; otherwise the coach,
  every loaded review and the next cursor. `shownReviews` is the first `AppConfig.Coaches.pageReviewCount` (4).
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.message]`: single flight (`guard
  chat == .open, !isStartingConversation`, the flag reset with `defer`); `openedConversation` is set only when
  `conversations.start(with:)` answers a conversation, which is then already in Mine
  ([`../../People/Implementations/EGM.md`](../../People/Implementations/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.recordViewedOnce]` (private;
  2026-12-07, slice Y6a, in place of the public `recordViewed()` the view called on appearance): one
  `coach_viewed` per instance, recorded from `load()` once the coach answered, however often the page loads
  after that. Never for the caller's own page (a coach looking at their own page is no visitor) and never for a
  page whose coach did not answer (one that is gone, a failed read). One "opened" log line per instance
  (`logOpenOnce`), however often the view's task restarts.
  `title` is `coach.shownName` (the tombstone's name for a deleted coach, [`../Models/EGM.md`](../Models/EGM.md)),
  empty until a coach opened by id alone answered.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.sessionToReview]` (2026-12-07,
  slice Y5): `bookings.bookingToReview(coachID: coachID)`, read on every access: the first of the caller's
  bookings with this coach whose `canReview` the backend set ([`../State/EGM.md`](../State/EGM.md)), `nil` when
  there is none, for a session with another coach and once the session was reviewed. The view model holds no
  booking and judges no eligibility itself; while the value is non-nil the page offers "Write a review"
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReport]` (2026-12-07, slice
  Y5): a review may be reported by anyone signed in but its author: `false` for a guest
  (`identity.currentUserID == nil`) and for a review whose `authorId` is the caller's id, `true` otherwise. It
  reads the identity at the call and sends nothing. `CoachReviewsViewModel.canReport(_:)` is the same rule
  [`lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.canReport`].
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.loadMore]`: runs only with
  a cursor and no page in flight (`canLoadMore`); the page is appended without a review already held (by id) and
  the cursor moves on, so the last page ends the paging. `refresh()` bumps a generation, and a page that answers
  for an older generation is dropped; its own answer replaces `reviews` and the cursor. A failure of either keeps
  the list, is logged at error and reported; a cancellation is silent.
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refresh]` (2026-12-07,
  slice Y5): a refresh reads the coach and the first page side by side (`async let`), having taken
  `changes.version` before the two requests. Only with both in hand, and only for the newest generation, `coach`,
  `reviews` and the cursor are replaced and `version` becomes the version taken, so the average and its bars are
  those of the reviews listed. When either read fails nothing is replaced and `version` stays, so the list is
  still stale for the next occasion. `version` starts as `changes.version` in `init`: the page handed its reviews
  over at that one.
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refreshIfStale]`
  (2026-12-07, slice Y5): does nothing while `version == changes.version`; otherwise it is `refresh()`. The view
  runs it on every appearance and on every change to anything of coaches
  ([`../Views/EGM.md`](../Views/EGM.md)), so a review just posted starts the list over and an unchanged counter
  costs no request.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.state]` (2026-12-07,
  slice Y3): `.empty` without an offer (a coach who has none). With an answer kept for the offer and week on
  screen, `.empty` when its grid holds no cell and `.grid` otherwise; without one, `.failed` when the pair's read
  failed and `.loading` until then. `loadKey` is the offer's id, the week's first day and `changes.version`: the
  view keys its task on it, so another offer, another week and every change to anything of coaches ask for the
  starts on screen.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load]` (2026-12-07):
  does nothing without an offer, and nothing when the answer kept for the pair was asked at the current
  coach-changes version, so going back to a week or an offer the screen has seen costs no request. Otherwise it
  asks for the starts of the offer over `week.query(in: coach.zone)`, the coach's dates the device's week
  touches (seven, or eight where the zones differ), and keeps `WeekGrid(slots:span:horizon:)` (since 2026-12-07,
  slice Y6a, with `now()` plus `AppConfig.Coaches.bookingHorizon` as the horizon: a start past it is left out of
  the grid rather than drawn as taken, [`../Models/EGM.md`](../Models/EGM.md)) under the pair and the
  version taken before the request, so an answer that lands after the week was flipped is stored for its own
  week and never drawn as another's. A kept answer clears the pair's failure and is followed by
  `dropChoiceIfGone()`. A change to anything of coaches makes every kept answer stale, not gone: the pair on
  screen is read again while its old grid stays up, another week when it is next shown. A cancellation is
  silent; any other failure is logged at error and reported, and marks the pair failed only when no answer is
  kept for it, so a failed first read offers a retry and a failed re-read keeps the grid. The method is not
  single flight; the view's task cancels the read it replaces. Since 2026-12-07 (slice Y5) two steps come before
  all of this: once `hasBooked` is set (a request went through, below) `load()` reads nothing at all, and the
  coach is read again first when the counter moved (`readCoach`, below), so the starts are asked for the offer
  as it now is. Since 2026-12-07 (slice Y6a) a page that closed (`isClosed`) reads nothing either, and the read
  of the starts is the private `readStarts(recovering:)`, which `load()` runs once with `recovering: true` (the
  entry after next).
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readCoach]` (private;
  2026-12-07, slice Y5 as `refreshCoachIfStale`, renamed and widened in slice Y6a): a change to anything of
  coaches may be an offer the coach edited or removed (a request refused as `OFFER_CHANGED`, `OFFER_NOT_FOUND`
  or `COACH_NOT_FOUND` says so, and the writer then records a change,
  [`../Implementations/EGM.md`](../Implementations/EGM.md)). `coachVersion` starts as `changes.version` in
  `init`: the opener's copy counts as read when it was handed over. `load()` calls `readCoach()` only while
  `coachVersion` differs from the counter's version. It asks `repository.coach(id:)`; with an answer,
  `coachVersion` becomes the version taken before the request and the answer goes through `adopt(_:)`. It
  answers whether the page now shows a coach who can be asked: `true` for a listed coach; `false`, after
  `close()`, for one who is no longer `listed` (adopted first, closed silently: a warning line and no popup, the
  page behind says why) and for `AppError.coachNotFound` (a warning line and that error reported, the one popup
  of a coach who is gone); `false` without closing for any other failure, which is logged at warning and not
  reported: the starts' read that follows reports its own, one popup; `coachVersion` stays, so the next load
  asks again. A cancellation is silent. `reload()` does not force this read: it runs through `load()` and reads
  the coach only when the counter moved.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readStarts]` (private;
  2026-12-07, slice Y6a): a read of the starts refused as `AppError.offerNotFound` or `AppError.coachNotFound`
  says the coach on screen is not the coach the backend holds (the page was opened on a copy that is no longer
  true, a Find card kept from the last launch). It earns, once per `load()`: a warning line, one `readCoach()`
  and, when that answered `true`, one more read of the starts with `recovering: false`, now for the offer
  `adopt(_:)` left on screen (the same id if the coach still has it, else their first offer; none asks nothing
  and the page is `.empty`). No error line and no popup for the refusal in that case. When `readCoach()` closed
  the page nothing more is read, and the refusal itself is neither logged at error nor reported (the popup of a
  coach who is gone is `readCoach`'s). When the coach could not be read for another reason, or the second read
  is refused again, the refusal is an ordinary failure: logged at error, reported, and the pair marked failed
  when no answer is kept for it.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.isClosed]` (2026-12-07,
  slice Y6a): set by the private `close()` and never cleared: `selectedStart`, `request` and `lastRequest` go
  with it, which closes the request sheet, and the view pops the page when the flag turns true
  ([`../Views/EGM.md`](../Views/EGM.md)). A closed page reads neither the coach nor the starts again, however
  often its task restarts. The same path serves a refusal under a request: the writer reports it (its popup) and
  records a change for `OFFER_NOT_FOUND` and `COACH_NOT_FOUND`, the view's task restarts, and `load()` reads the
  coach: an offer that is gone closes the sheet over what the coach offers now (`adopt`), a paused coach closes
  the page with no second popup, and a coach who is gone closes it with `readCoach`'s report after the writer's:
  the same refusal is presented twice, the second popup taking the first one's place (`ErrorCenter` keeps one).
  No test pins that last case.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.adopt]` (2026-12-07,
  slice Y5): the coach as just read replaces `coach`. The offer on screen follows its id (`Coach.offer(id:)`);
  when the coach no longer has it, `offer` becomes the coach's first offer, `nil` for a coach without one. While
  the offer found has the same terms as the one the screen showed (`CoachOffer.hasSameTerms(as:)`: the id, the
  length and the price; the name is no term, [`../Models/EGM.md`](../Models/EGM.md)) nothing else changes, so a
  renamed offer, or an edit of another offer, keeps the choice and the request sheet. Otherwise (another length,
  another price, or the offer is gone) every answer kept for the shown offer's id is dropped, `selectedStart`,
  `request` and `lastRequest` are cleared, which closes the request sheet, and the drop is logged at info; the
  starts of the offer now on screen are then asked for anew, and the next request is a new one with a new id
  and the new terms. A page that showed no offer adopts the coach and its first offer and drops nothing.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.reload]` (2026-12-07):
  pull to refresh and Try again. Every kept answer is marked stale (a version no counter holds), the failure of
  the pair on screen is cleared, so the page shows the awaited week's empty place or its old grid, and `load()` runs.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.canShowPreviousWeek]`
  (2026-12-07): false on the week that holds `now()`, so the page never shows a week before this one.
  `canShowNextWeek` is false when the next week begins later than `AppConfig.Coaches.bookingHorizon` from
  `now()`: nothing in it could be asked for. `showPreviousWeek()` and `showNextWeek()` do nothing where the
  matching flag is false; a week that is shown clears the choice.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.select]` (2026-12-07):
  the choice is always a free start of the grid on screen, one at a time. Only a `.free` cell is a choice: a
  tap on it sets `selectedStart`, a tap on the chosen one clears it, and a taken or closed cell changes nothing.
  `chooseOffer(id:)` with the offer on screen, or with an id the coach does not have, changes nothing; another
  offer replaces `offer` and clears the choice, since it has other starts. `selectedEnd` is the chosen start
  plus the offer's minutes, `nil` without a choice. `isSelected(_:)` is true for the `.free` cell of the chosen
  start alone.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.dropChoiceIfGone]`
  (2026-12-07): after every answer that lands, a chosen start the grid kept for the pair on screen no longer
  offers free (`WeekGrid.isFree(_:)`) is cleared, and `request` with it, which closes the request sheet; logged
  at info. A re-read that still offers the start leaves the choice and the sheet alone. This is how a start
  taken meanwhile closes the sheet: the view model never looks at the refusal, the writer makes the grid stale
  (`BookingWriter`, [`../Implementations/EGM.md`](../Implementations/EGM.md)) and the fresh grid says so.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.showsOwnZone]`
  (2026-12-07): true when the device's offset from GMT differs from the coach's at the week's first instant or
  at its last second. It compares clocks, not zone names: a device in Warsaw under a coach in Berlin is false.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest]`
  (2026-12-07): needs an offer, a chosen start and no request up; an open request is never replaced. The
  `didSet` of `request` remembers the request as its sheet last closed (`lastRequest`, set whenever `request`
  goes from a value to `nil`). A request started again for the same offer and start takes that one up, its
  `clientBookingId` and its note with it, so a repeat after an answer that never arrived finds the stored
  booking instead of asking for a second; another offer or start gets a new `BookingRequest` with a new id.
  Since 2026-12-07 (slice Y5) "the same offer" is `lastRequest.agrees(with: offer)`: the offer's id, length and
  price as the request carries them ([`../Models/EGM.md`](../Models/EGM.md)), and a new request is
  `BookingRequest(coachID:offer:startsAt:)`, which takes the length and the price of the offer on screen.
  `note` reads `request?.note` (empty without a request) and writes it; `isNoteTooLong` is the request's;
  `canSubmitRequest` is a request up, a note within `AppConfig.Coaches.noteMaxLength` and no request out
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.request`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.canSubmitRequest`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest]`
  (2026-12-07): single flight (`guard let request, canSubmitRequest`; `isRequesting` is set for the length of
  `writer.request(_:)`). With the booking in hand, from the writer's answer or, when the writer answered `nil`,
  from `bookings.booking(id: request.clientBookingId)` (the earlier request under this id stands and the writer
  read the caller's bookings again), `request` is cleared, which closes the sheet, and `onBooked(booking)` leads
  on. Without one nothing changes here: the writer reported the refusal, and the sheet stays for another try
  with the same request unless the grid, read again, no longer offers the start. The view model reports no
  error of a request itself. Since 2026-12-07 (slice Y5) `hasBooked` is set with the booking in hand, before the
  sheet closes: the change the writer recorded restarts the view's task, and `load()` then reads neither the
  coach nor the starts on a page that is being left. A request refused because the coach changed the offer
  (`AppError.offerChanged`) leaves the sheet up at first like any other refusal; the load the recorded change
  starts reads the coach again and `adopt(_:)` closes the sheet. Since 2026-12-07 (slice Y6a) a request refused
  as `AppError.offerNotFound` or `AppError.coachNotFound` goes the same way: the offer that is gone, the paused
  coach and the coach who is gone are settled by that load (`isClosed`, above), not here.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.agenda]` (2026-12-07, slice
  Y3): the bookings store is the truth and loads on its own rules ([`../State/EGM.md`](../State/EGM.md)); this
  type holds no booking. `state` is `store.listState`; `agenda` is `SessionsAgenda(bookings: store.bookings, now:
  now())`, built on every read, so a row moves to the past ones by the clock alone; `moment` is `now()`, the
  moment the rows are worded against. `reload()` is `store.reload()`.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.preloadCoaches]` (2026-12-10):
  hands the agenda's bookings to the preloader in the order their cards stand (waiting, upcoming, called off,
  past), so the coaches of the first cards are asked for first. It decides nothing else: which coaches are
  missing, what is out or failed already, the bound on what is out and the guest are the preloader's
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). The view calls it when the agenda appears and
  whenever it changes ([`../Views/EGM.md`](../Views/EGM.md)); the bookings store, which also loads at launch
  for the review prompt, never does, so a caller who does not open My sessions costs no coach read.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.askToCancel]` (2026-12-07): does
  nothing unless `canCancel(_:)` (so neither the alert nor a cancel is raised for a booking that started, is over
  or has a cancel out). A
  booking whose stored status is `.approved` sets `confirmation` and sends nothing; any other goes to
  `cancel(_:)` at once, so a request the coach has not answered is withdrawn at the tap. `confirmation` is
  cleared by whoever presents it (the alert's binding), never here.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-07): runs
  only while `canCancel(_:)`: the booking can be cancelled at `now()` (`Booking.canCancel(now:)`: pending or
  approved before its start) and no cancel is out for it, so a second tap is dropped and nothing that started or
  is over is sent. The id stands in `cancelling` for the length of `writer.cancel(_:)` (removed by `defer`). The
  row moves because the writer puts the answer into the store; nothing is reloaded. A `nil` answer is logged at
  debug and changes nothing here: the writer reported the failure and, for a refusal a stale row earned, put the
  booking as the backend now holds it into the store
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.canCancel`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.title]` (2026-12-07, slice
  Y5): `AppBranding.Coaches.Review.title(coach:)` over `booking.shownCoachName` (the tombstone's name for a
  deleted coach). `sessionLine` is `AppBranding.Groups.caption` over the offer's name and
  `SessionTimeFormat.session(from:to:relativeTo:)` of the session's start and end worded against `now()`: which
  session the question is about. Both are computed from the booking the sheet was opened with, which never
  changes here
  [`lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.sessionLine`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.rate]` (2026-12-07): a tap
  on a star sets that many, as often as the caller likes; a number outside `AppConfig.Coaches.starsRange`
  (`1...5`) and a tap while the post is out change nothing, so a rating once given never goes back to none.
  `stars` is the draft's; `isWriting` is `draft.stars > 0`: the sheet is the question until the first star and
  the whole form from then on
  [`lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.isWriting`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.toggle]` (2026-12-07):
  dropped while the post is out; otherwise `ReviewDraft.toggle(_:)`: a tag that was off goes on while fewer than
  `AppConfig.Coaches.maxReviewTags` (4) are chosen, one that was on goes off, the tags kept in the order they
  were chosen. `isChosen(_:)` is whether the draft holds the tag. `text` reads and writes `draft.text` and is
  not gated by the post; `isTextTooLong` is the draft's (the trimmed text over
  `AppConfig.Coaches.reviewTextMaxLength`, 600). `canPost` is `draft.isValid && !isPosting`: at least one star, a
  text within its length and no post out ([`../Models/EGM.md`](../Models/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.canPost`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.post]` (2026-12-07): single
  flight (`guard canPost`; `isPosting` is set for the length of `writer.review(_:_:)`), so a second tap while the
  post is out is dropped and a draft without a star or with a text over its limit is never sent. A posted review
  sets `isDone`. When the writer answers `false` it has reported why, and `isDone` is set only when the bookings
  store no longer says the session can be reviewed (`bookings.booking(id:)?.canReview != true`: the booking the
  writer read back after `REVIEW_NOT_ALLOWED`, or a booking the store no longer holds), which is logged at info;
  after any other failure the sheet stays with the stars, the tags and the text for another try. A repeat after
  a lost answer is the backend's stored review again
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). `isDone` is never reset: the sheet closes on it
  ([`../Views/EGM.md`](../Views/EGM.md)). The view model reports no error itself.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.init]` (2026-12-07, slice Y4):
  with a coach in the store, `draft` and `saved` both start as `CoachDraft(coach:)` of it; without one the
  draft is `CoachDraft(timeZone:)` (the device's zone unless one is given) with `weeklyHours` set to
  `[.firstOffered]`, the first rule of general availability, and `saved` stays `nil`. Since 2026-12-08 (slice
  Y7) either draft, and `saved` with it, starts under `names.chosenName ?? ""` as its `displayName`, which is
  also `filledName`: an account still under the backend's default name, or a profile not known yet, starts the
  field empty. `isNew` is `saved == nil`: the edits of someone who is no coach yet stay in the draft until the
  flow sends it. `issues` is `draft.nameIssues + draft.issues` since slice Y7 (`draft.issues` alone before):
  everything that keeps the whole draft from being saved, the name's first, as the about page asks the name
  first. `hasChanges` is true for a new draft and otherwise whether the draft says anything the stored coach
  does not (`!draft.hasSameContent(as:)`, the place bookkeeping aside,
  [`../Models/EGM.md`](../Models/EGM.md)); the name counts, so a coach's changed name alone is something to
  save. `canSave` is no save out, no issue and `hasChanges`
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.canSave`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.issues`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.filledName]` (2026-12-08,
  slice Y7): the name field follows the profile only while nobody touched it. `filledName` is the name the
  field was last filled with from the profile (in `init`, by a fill and whenever a stored coach is adopted). A
  fill (the private `refillName`) reads `names.chosenName ?? ""` and does nothing when that is `filledName`
  already or when `draft.displayName` is no longer `filledName`, which is a name the user typed; otherwise the
  name becomes `draft.displayName`, `saved?.displayName` and `filledName` at once, so a name the profile brought
  is no change (`hasChanges` stays as it was) and no edit of the user's (`CoachWizardModel.noteDraftChanged`
  below). A fill runs at the start of every `prepare()`, after `names.loadIfNeeded()`, and after a write the
  backend refused for want of a name (`save` below). Adopting a stored coach (the private `adopt`, after a
  write that landed and from a coach's `prepare()`) makes `draft` and `saved` `CoachDraft(coach:)` under
  `names.chosenName ?? ""`, never under the coach's own `displayName`: the profile is the one source of the
  name here [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.refillName`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.adopt`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.prepare]` (2026-12-07): since
  2026-12-08 (slice Y7) it first reads the profile when it is not known yet (`names.loadIfNeeded()`) and fills
  the name field, for a coach's editor and a new one alike. Then two
  cases. A coach's editor calls `store.loadIfStale()` and then takes the store's coach as `draft` and `saved`,
  but only while `draft == saved`: an edit is never overwritten by an answer, and an edit never starts from the
  last launch's snapshot. A new editor does nothing when the draft already has a coordinate; otherwise it reads
  `locationService.currentLocation()`, keeps the answer as `position` and sets it as the draft's `coordinate`
  only if the draft still has none when the answer arrives, so a spot chosen meanwhile is kept. The proposed
  spot sets neither `spotPickedOnMap` nor `suggestedName`: it is a proposal, not the user's choice. Without a
  position the coordinate stays `nil` and the spot is left to the map.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.placeSuggestions(for:)]`
  (2026-12-07): `geocoder.suggestions(for:near:)` biased to the draft's `coordinate`, else to `position`, else
  to nothing. `offerDraft(id:)` is `CoachOfferDraft(offer:currencyCode:)` of the draft's offer with that id,
  and `CoachOfferDraft(currencyCode:)`, a new one, for `nil` or an id the draft does not hold; the currency is
  `currencyCode()` as read at the call. `ruleDraft(at:)` is `HoursRuleDraft(rule:)` of the draft's rule at that
  index, and a new `HoursRuleDraft()` for `nil` or an index the rules do not have
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.offerDraft(id:)`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.ruleDraft(at:)`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.apply]` (2026-12-07): one edit
  of the offers or the rules; it answers whether the edit stands. Dropped (`false`) while a save is out. The
  change is made to a copy of the draft. For a new editor the copy becomes the draft and the answer is `true`:
  nothing is judged, nothing is sent and `refusal` is not touched. For a coach's editor `refusal` becomes the
  copy's first issue; with one the answer is `false` and the draft stays; a copy equal to the draft answers
  `true` and sends nothing; any other copy is sent through `store.save` and the answer is whether it landed.
  The draft follows only a save that landed (the stored coach becomes `draft` and `saved`), so after a failed
  save it still reads as stored. What is sent is the draft with the edit, which is the stored coach with the
  edit while the editor holds no other change (the offer's and the rule's editor make none,
  [`../Views/EGM.md`](../Views/EGM.md)). Since 2026-12-08 (slice Y7) a single edit is judged by the route's
  issues only (`changed.issues`, never `nameIssues`) and writes no name: an offer or a rule is not held back by
  a name field the page that edits it does not show. `isSaving` is set here for the length of the store's write
  (reset with `defer`). When the store answers `.nameRequired` the edit does not stand (`false`), `refusal`
  stays `nil` (the store's popup says why), the profile is told its name is unset and an untouched name is
  emptied, as under `save` below, so the coach profile page, opened next, asks for the name before its Save.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.save]` (2026-12-07): sends the
  whole draft: the flow's last step and the coach profile page's Save. Since 2026-12-08 (slice Y7) it answers a
  `CoachSaveOutcome`, how the save ended, where it answered the stored coach or `nil`. `.notStored`, and nothing
  sent, while a save is out or `issues` holds one, the name's included; it does not ask `hasChanges` (the
  page's button does, through `canSave`). `isSaving` is set for the length of the rename and the store's write
  (reset with `defer`). The name is written before the coach is saved (the private `saveName`): when
  `names.chosenName` is not `draft.trimmedDisplayName` (a name that is new, or an account that never chose
  one) the editor calls `names.rename(to:)` with the trimmed name, so the coach is stored under it and the
  profile agrees; a profile that already holds the name is not written. A rename that throws ends the save as
  `.notStored` with no save sent: a cancellation silently, anything else logged at error and reported through
  `errorCenter`, the one error the editor reports itself. Since 2026-12-07 (slice Y6a) the write depends on
  the editor, and since 2026-12-08 (slice Y7) so does the moment of the rename. A coach's draft: `saveName()`
  first, then `store.save(_:)`. A new editor's (`isNew`): `store.create(draft, after: saveName)`, so the store
  reads the own coach first, sends nothing when that read fails or a coach exists, and runs `saveName` only
  once the backend answered that the caller is no coach; the save follows a rename that went through
  ([`../State/EGM.md`](../State/EGM.md)). Every outcome of the store passes through the private `settle` and
  is answered as it is. `.stored(coach)` is adopted as `draft` and `saved`, under the profile's name;
  `.notStored` (a failure, which whoever found it reported) changes nothing. `.existing(coach)`, a create for
  a caller who is a coach already, changes nothing either: a flow begun before the device heard of the
  caller's coach never replaces the stored profile and never renames the account; the draft and `isNew` stay
  as they were, and the store now holds the coach. `.nameRequired` (the backend holds no name of the
  account's own, `DISPLAY_NAME_REQUIRED`, which the store reported) says the name held here was stale:
  `settle` calls `names.noteNameIsUnset()`, so the profile says so too without a read, and fills the name
  again, which empties a field that still showed the stale name and leaves a typed one. With the field empty
  `issues` starts with `.nameMissing`, and the next save, the name typed, renames before it saves. A coach's
  single edit (`apply`) goes through the private `send`, which is `store.save(_:)` and the same `settle`, and
  never writes a name. (From slice Y6a until `.existing` was added in slice Y7 the editor had a computed
  `storedCoach`, `store.coach` read at every access, by which the flow told a caller who was a coach already
  from a failure; and in slice Y7 at first a new editor renamed before the store had read the own coach.)
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.saveName`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.send`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.settle`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.steps]` (2026-12-07, slice Y4):
  `CoachWizardStep.walk`, the five steps (`sports`, `about`, `offers`, `place`, `hours`). `path` holds the
  entries beyond the stack's root: steps, and the pages a step pushes over itself (`.offer(id:)`,
  `.rule(index:)`, `.map`). `isSubmitting` is `editor.isSaving`; `canSubmit` is no save out and no issue in
  `editor.issues`, the name's included since 2026-12-08 (slice Y7). `prepare()` is `editor.prepare()`
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.canSubmit`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.noteDraftChanged]` (2026-12-07):
  a latch. Once `isDirty` it stays; until then it is `isUserEdit(since: pristine)`
  (`lily/Features/Events/Models/PlacePickingDraft.swift`) of the editor's draft, where `pristine` is the
  editor's draft as the flow began, so the spot `prepare()` proposed is no edit and a picked sport or a spot set
  on the map is. Since 2026-12-08 (slice Y7) the draft is judged with its name put back to `pristine`'s while it
  is still `editor.filledName`: a name the profile filled in after the flow began is no edit and the flow closes
  without the discard question, and a name the user typed is one.
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.advance(from:)]` (2026-12-07): only
  the page on top may advance (`path.last ?? steps.first` must be the step), so a double-tapped Next never skips
  a step and a step under one of its pushed pages does not move. A step that owns a live issue is refused.
  Otherwise the step after it on the walk is appended to `path`; from the last step nothing is pushed.
  `pop(to:)` makes `path` the steps up to and including the one named, minus the first, which is the root; a
  value that is not on the walk changes nothing
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.pop(to:)`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.allowsNext(from:)]` (2026-12-07):
  true exactly when the step owns none of the live issues: the step's issue is the first of `editor.issues`, in
  the editor's order (the name's issues, then the draft's own), that `CoachWizardStep.owning(_:)` gives to it;
  since 2026-12-08 (slice Y7) the three name issues are the about step's, so Next is off there until the name
  field holds a name of the caller's own. `blockingMessage(on:)` is
  `AppBranding.Coaches.Become.message(for:)` of that issue and `nil` for a clean page.
  `blockedEarlierStep(before:)` is the earliest step of the walk before the one named that does not allow Next,
  `nil` when none does and for a value that is not on the walk
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.blockedEarlierStep(before:)`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit]` (2026-12-07): runs only while
  `canSubmit`, and sends the draft once through `editor.save()`, the name before the coach when it is new.
  Since 2026-12-08 (slice Y7) it switches on the four outcomes of that save and reads nothing else of the
  editor. `.stored`: `isDone` is set, one info line is written and `onDone(coach)` leads on. `.notStored`:
  nothing changes: the failure was reported, by the store or, for the rename, by the editor, and the flow
  stays for another try; a read of the own coach that failed ends here, with the store's popup. `.existing`,
  the guard of 2026-12-07 (slice Y6a) for a caller who is a coach already (the own-coach store's create found
  a coach the device had not heard of when the flow began): `isDone` is set, one warning line is written and
  `onDone` leads on with the coach the caller has, the one the outcome carries; nothing was sent, the
  account was not renamed and nothing reaches the popup. (Until slice Y7 that answer was `nil`, and then
  `.notStored`, like a failure's, and the model told the two apart by `editor.storedCoach`, which is gone.)
  `.nameRequired` (slice Y7): the backend asks for a name first, because it does not hold the one this
  device believed it did. One warning line is written and the flow pops to the about step (`pop(to: .about)`),
  the page that holds the name field, which the editor emptied; `isDone` stays `false`, `onDone` is not called,
  and the store's popup says why. The refusal is a state the screen expects, not a fault: nothing is logged at
  error. `noteClosed()` is the flow's
  one real dismissal as its presenter reports it: the first call marks the flow closed and, unless `isDone`, counts
  as abandoned; every later call does nothing
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.noteClosed`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.keep]` (2026-12-08, slice Y6b):
  what is typed on a pushed offer or rule editor is the model's while that editor's entry (`.offer(id:)`,
  `.rule(index:)`) stands on `path`. A width change re-hosts the flow (cover to sheet or back) and makes its
  pages again from the path; a page made again starts from `typedOffer(on:)` or `typedRule(on:)` instead of
  from nothing, and reports every change of its draft through `keep(_:on:)`
  ([`../Views/EGM.md`](../Views/EGM.md)). `keep` stores only for a step that is on the path at that moment, so a
  page that has already left cannot bring its draft back. Every change of `path` (`didSet`, the private
  `forgetLeftEditors`) drops what was kept for an entry no longer on it: an editor that was saved, deleted or
  backed out of takes its typed draft along, and the next one opened for the same offer or rule starts from
  the editor's draft. The two dictionaries are not observed: a page reads them once, as it is made, and typing
  redraws nothing through the model. Nothing here touches `editor.draft` or `isDirty`
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.typedOffer`,
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.typedRule`,
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.forgetLeftEditors`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.state]`
  (2026-12-07, slice Y4): the view model has no store: it holds the coach's side of the bookings itself. `state` is
  `ListState(isInitialLoad: !hasLoaded && !loadFailed, isEmpty: bookings.isEmpty, loadFailed:)`, judged over the
  bookings held, not over the agenda: a list of bookings that are all over reads `.content`, and a failed reload
  keeps what is held. `agenda` is `CoachingAgenda(bookings:now:calendar:)` at `now()`, built on every read, so a
  request whose start passed leaves the requests by the clock alone; `moment` is `now()`, the moment the cards are
  worded against. `rating` is the store's coach's, `.none` without one; `isPaused` is true only for a stored coach
  who is not `listed`. `canAnswer(_:)` is `Booking.canAnswer(now:)` at `now()` and no write out for the booking;
  `canCancel(_:)` the same over `Booking.canCancel(now:)`
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.canAnswer`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.loadIfStale]`
  (2026-12-07): never polled. A guest's list is cleared without a request. The list is not read when it was
  read for this caller at the current coach-changes version (`loadedFor`). A list held for another caller, or
  for nobody, is cleared first (`bookings`, `hasLoaded`, `loadFailed`, `loadedFor`); then it loads and reports
  a failure. `reload()` (pull to refresh and Try again) loads and reports whatever is held. The pane keys its
  task on the counter's version ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.reload`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.load]`
  (2026-12-07): does nothing without a caller. The caller and the version are taken before
  `repository.bookings(as: .coach)`. An answer for a caller who changed in flight is dropped
  (`IdentityProvider.isStillCaller`); a kept one replaces `bookings`, sets `hasLoaded`, clears `loadFailed` and
  sets `loadedFor`. `.coachNotFound` (the snapshot said coach and the backend says otherwise) is no failure:
  the bookings are emptied, `hasLoaded` is set, `loadFailed` cleared and `store.reload()` settles whether the
  caller is a coach, the pane going with it; `loadedFor` is left as it was. A cancellation is silent. Any
  other failure sets `loadFailed`, keeps the bookings and is reported only by a load that reports (every one
  but the quiet read after a write without an answer).
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.approve]`
  (2026-12-07): `approve(_:)` and `decline(_:)` run only while `canAnswer(_:)`, `cancel(_:)` only while
  `canCancel(_:)`, so a second tap while a write is out is dropped and nothing whose start passed is sent.
  `askToDecline(_:)` and `askToCancel(_:)` send nothing: under the same guards they set `declining` and
  `cancelling`, which whoever presents them clears (the alerts' bindings), never this type. An approval asks
  nothing first
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.askToDecline`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.askToCancel`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.write]`
  (2026-12-07): every write goes through the booking writer with the booking's id in `busy` for its length (removed
  by `defer`). The writer's answer is the booking as the backend now holds it: it takes the place of the held
  booking of its id, and `loadedFor` moves to the counter's version after the write, so the change the writer
  recorded costs no second read. Since 2026-12-07 (slice Y6a) that stamp is conditional: the counter's version is
  taken before the write, and `loadedFor` moves only when the list was held at that version and the counter then
  stands exactly one step further, the write's own. A change that arrived while the write was out (a request just
  made) or one the list had not read before it leaves `loadedFor` as it was, so the next `loadIfStale` still reads;
  the answer takes the card's place either way. Without an answer the writer reported why (a refusal, a failure)
  and the list is read again without reporting, so a booking that moved meanwhile shows as it stands and one that
  did not keeps its card for another try. The view model reports no error of a write itself.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.openChat(with:)]`
  (2026-12-07): single flight (`isOpeningChat`, reset with `defer`): a second tap while a conversation is opening
  is dropped. What `conversations.start(with: booking.bookerId)` answers is handed to `onConversation` (2026-12-07,
  slice Y6a; until then it was kept in `openedConversation` for a push by item); after a failure, which the starter
  reported, nothing is handed on ([`../../People/Implementations/EGM.md`](../../People/Implementations/EGM.md)).
  The composition root passes `navigation.pushOnCoaches(ChatDestination(group:))`, so the chat stands on the
  Coaches stack's path, which a landing judges the stack by
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)); the view model itself holds no
  conversation. `offersChat` is `AppConfig.FeatureFlags.chat`: a build without chat offers no conversation from a
  card, and `openChat(with:)` then starts nothing
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.offersChat`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.state]` (2026-12-07,
  slice Y4): `.grid` once the schedule of the week on screen answered, however few hours it holds; without an
  answer `.failed` when the week's read failed and `.loading` until then. It never answers `.empty`. `grid` is
  `WeekGrid(schedule:span:now:editor:)` over the kept schedule at `now()`, `nil` until the week answered. Since
  2026-12-07 (slice Y6a) its editor rows are `WeekGrid.EditorRows(whole: AppConfig.Coaches.scheduleEditorRows,
  margin: AppConfig.Coaches.scheduleEditorMargin, expanded: expandedRows)`: every row of the editor on a week that
  holds nothing, so the coach has rows to open; otherwise an hour of closed rows around the hours that hold
  something, the rest behind a gap's mark, and the ranges the coach asked to see whole
  ([`../Models/EGM.md`](../Models/EGM.md)). It is no longer built on every read: every cell asks for it, so the
  grid is kept for the week and the minute it was built in (a request whose start passed leaves the grid with the
  minute) and dropped by whatever changes what it shows: a read that landed, an edit or a reset put into the kept
  answer, `expand(_:)`. `gridBuilds` counts the builds. `loadKey` is the week's first day and `changes.version`:
  the view keys its task on it, so another week and every change to anything of coaches ask for the week on screen
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.grid`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.expand]`
  (2026-12-07, slice Y6a): a tap on a gap's mark. The range the mark stood for is appended to `expandedRows` and
  the kept grid dropped, so the next grid draws those hours as rows, closed half hours to open. The ranges are
  never removed: they hold for every week while the page lives. Nothing is read or written.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.enqueue]`
  (private; 2026-12-07, slice Y6a): one serial queue for the page. Every read the view asks for (`load()`,
  `reload()`) and every write (a toggle, a reset) is a piece of work that runs in an unstructured task of its own
  after everything asked before it (`lastAsked`), and the caller awaits it; the read that follows a failed write
  or a reset is no piece of its own: it runs inside that write's, before anything queued behind it. So an
  answer is never applied over a write sent after it, a read's answer is the week as stored once every write
  asked before it was answered and takes the kept answer's place whole, and the view's task that asked may be
  cancelled (another week) without the order changing or the work being dropped.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isCurrent]`
  (2026-12-07, slice Y6a): whether the week on screen is, as far as the device knows, what the backend holds:
  the version of its kept answer equals `changes.version`. An answer is current when it was read at the
  counter's version or brought to it by this screen's own write alone (see `write`). It is not while a read is
  owed: a change anywhere moved the counter (a rule edited, a request made), `reload()` or a failed write
  marked the answer stale, or a day is being reset. Only a current week is a base for an edit.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.load]` (2026-12-07):
  reads nothing when the answer kept for the week is good for the current coach-changes version, so going back to a
  week the screen has seen costs no request. Otherwise it asks `repository.schedule(from:days:)` for the coach's
  dates the device's week touches (`week.query(in:)` in the store's coach's zone, the week's own zone without a
  coach) and keeps the answer under the week and the version taken before the request. Since 2026-12-07 (slice Y6a)
  the read runs in its turn on the page's queue (the private `read(_:force:)` behind `enqueue`), and the version is
  taken, and the kept answer judged, when that turn comes, not when `load()` was called: a write asked before it
  has moved the counter and stamped the answer by then. A kept answer clears the week's failure. A change to
  anything of coaches makes every kept answer stale, not gone: the week on screen is read again while its old grid
  stays up. A cancellation is silent; any other failure is reported and marks the week failed only when no answer
  is kept for it, so a failed first read offers a retry and a failed re-read keeps the grid. A grid kept over a
  failed re-read is not current, so it takes no taps until a read lands. `reload()` (pull to refresh and Try again)
  marks every kept answer stale (a version no counter holds) and reads the week on screen whatever it holds
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.reload`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.canShowPreviousWeek]`
  (2026-12-07): false on the week that holds `now()`: a past date takes no hours. `canShowNextWeek` is false
  when the next week begins later than `AppConfig.Coaches.bookingHorizon` from `now()`: no date in it takes
  hours of its own. `showPreviousWeek()` and `showNextWeek()` do nothing where the matching flag is false; a
  flip changes `week` and clears `hitStretchLimit`, which spoke of a tap on the week that was on screen
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.show`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.canToggle(day:row:)]`
  (2026-12-07): true only for an `.open` or a `.closed` cell of the grid on screen whose instant
  (`WeekGrid.instant(day:row:)`) is later than `now()` and falls, in the schedule's zone, on a date no later
  than the date `AppConfig.Coaches.bookingHorizon` from `now()` falls on. A requested or a booked half hour is
  no toggle, nothing of the past is, and neither is a cell of a week without an answer or a time its day does
  not have. Since 2026-12-07 (slice Y6a) no cell is a toggle while the week is not current (`isCurrent`), so
  the view, which makes a half hour a button only where this answers true, offers no toggle while a read is
  owed ([`../Views/EGM.md`](../Views/EGM.md)). The cell's own rule is the internal
  `canToggle(day:row:on:of:)` of the `+Cells` file, which the public one hands the grid on screen
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.canToggle`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.tap(day:row:)]`
  (2026-12-07): does nothing without an answer for the week. A `.requested` cell hands its booking to
  `onOpenRequest` and writes nothing, current week or not; a `.booked` one does nothing. Since 2026-12-07 (slice
  Y6a) a toggle is taken only while the week is current (`isCurrent`): a tap while a rule edit has not been
  read, while the week is being read, or while a day is being reset waits for nothing and writes nothing,
  because it would be computed from hours that are no longer the date's. A cell that `canToggle` is toggled on
  its date in the coach's zone (`CoachSchedule.toggling(_:)`, the date's hours with the half hour opened or
  closed). A result of more stretches than `AppConfig.Coaches.maxOverrideIntervals` (6) sets `hitStretchLimit`
  and writes nothing; any other clears the flag, puts the date's new hours into the kept answer as an
  overridden day, so the grid shows them at once, and writes them through `store.setHours(_:on:)`. The edit is
  computed from the kept answer, so a second tap on a day starts from the first one's hours; a tap while an
  earlier toggle is still out is taken (the week is current until that write is answered) and waits its turn
  behind it. The toggle rule reads the grid the tap already holds (`canToggle(day:row:on:of:)`).
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.write]` (2026-12-07;
  rewritten 2026-12-07, slice Y6a): writes go out one after another in the order of the taps, on the queue the
  reads share (`enqueue`; it was a chain of writes alone, `lastWrite`), so two quick taps on one day never undo
  each other. A write that landed leaves the kept answer as shown; it is stamped good for the version the write
  moved the counter to only when the answer was good for the version before the write and the counter then stands
  exactly one step further, the write's own, so no read follows. A change that arrived while the write was out (a
  request just made) leaves the answer owed a read, which the next `load()` makes. A write that failed, which the
  store reported, bumps `writeEpoch`, marks the week's answer stale and reads the week again in the same turn, so
  the grid shows what is stored. A write remembers the epoch it was asked in and is not sent when its turn comes in
  another: the writes queued behind one that failed are called off, because they were computed over hours that
  never landed; the coach sees the stored grid and taps again. It answers whether the write landed. The view model
  reports no error of a write itself.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isChanged(day:)]`
  (2026-12-07): whether any of the coach's dates the column's day touches has hours of its own: the schedule's
  days that are `overridden`, are today or later in the coach's zone and overlap the device's day of that
  column (one date where the two share a clock, two where they do not). A column outside the week and a week
  without an answer are false. `resetDay(_:)` does nothing for a column that is not changed; otherwise it
  clears `hitStretchLimit`, returns each of those dates to the general hours through `store.resetHours(on:)`,
  one after another in one piece of work that waits its turn on the queue, and then reads the week again,
  forced, in the same turn: what the general hours of those dates are is the backend's to say. Since 2026-12-07
  (slice Y6a) the reset shows at once (it put nothing into the kept answer before): each date is put into the
  kept answer as not overridden with the general hours the store's coach holds for its weekday
  (`[WeeklyHours].hours(onWeekday:)`, merged; nothing is shown without a stored coach), and the week's answer
  is marked stale before the first reset goes out, so the week is no base for an edit, and takes no toggle,
  until that read is in. Every date is attempted even when an earlier one failed; a reset that did not land
  was reported by the store and bumps `writeEpoch`, calling off the toggles queued behind it, and the read
  brings back what is stored, so the day stays changed. The week is read once either way. A reset is not held
  back by a week that is not current, nor called off by an earlier write that failed
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.resetDay`,
  `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.changedDates`].

## Side Effects

- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.performLoad]`:
  `repository.coaches(near:type:)`; `filterStore.load()` and `snapshots.load` in `init`, `filterStore.save` on
  every `updateFilter`, `snapshots.save` on every kept answer and every `replace`; `cache.store` of the snapshot's coaches in
  `init` and of every kept answer (2026-12-10);
  `locationService.currentLocation()` per `loadUserLocation`; a `HeadStart` sleeping at most
  `AppConfig.Location.firstFixWait` on the injected `sleep`; `errorCenter.report` on a failed load. Logs:
  `.coaches` info "Loaded N coaches; with position: ..., sport: ..." (flags, never the sport or the position),
  error "Loading coaches failed: <error>", debug "Loading coaches cancelled" and "Coach filter changed; active:
  ..., visible: N"; `.cache` debug for every skip, reload, dropped answer and "Coach <id> replaced on Find"
  ("Coaches need no reload", "Coaches are stale (<reason>); reloading", "Coaches changed while loading; reloading",
  "Coaches answered for a caller who signed out; dropped"). The query and the filter's criteria are never logged.
  Since 2026-12-07 (slice Y6a) one unstructured `Task` per run of loads, held in `loadRun`, holding the model
  weakly, cancelled by `clear()`
  [`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.load`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load]`: `repository.coach(id:)`
  and `repository.reviews(coachID:cursor: nil)` on every call until the coach is gone; `onChange(coach)` after a
  read (the composition root passes Find's `replace`); since 2026-12-10 `cache.coach(id:)` on every read of
  `coach` while the page has no copy of its own and the opener gave none (`load()` itself no longer asks the
  cache), `cache.store` after a read and `cache.remove(id:)` when the coach
  is gone; `changes.recordChange()` when the coach is gone, once per
  instance; `errorCenter.report` as above; `recorder.record(.coachViewed(coachID:at:))` once, after the first read
  that answered a coach who is not the caller; `conversations.start(with: coachID)` from `message()`. No request at
  all once the coach is gone. Logs under `.coaches`: info "Coach <id> opened" once and "Loaded coach <id>", warning
  (2026-12-07, slice Y6a) "Coach <id> is gone; the page closes", error "Loading coach <id> failed: <error>" (any
  other failure) and "Loading reviews of coach <id> failed: <error>". Since 2026-12-10, for a page opened
  without the opener's copy, one line under `.cache` at debug beside "opened": "Coach <id> opens on the cached
  coach", or "Coach <id> opens with no cached coach; header known: <true|false>"
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.logOpenOnce`]. Since 2026-12-07 (slice Y5) `sessionToReview`
  reads the bookings store (`bookings.bookingToReview(coachID:)`) and `canReport(_:)` the identity, each on every
  access; neither asks the backend, writes or logs.
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.loadMore]`:
  `repository.reviews(coachID:cursor:)` per page and per refresh; `errorCenter.report` on a failure. Logs under
  `.coaches`: debug "Reviews page appended for coach <id>: N reviews" and "Reviews of coach <id> refreshed: N
  reviews", error "Paging the reviews of coach <id> failed: <error>" and "Refreshing the reviews of coach <id>
  failed: <error>". Since 2026-12-07 (slice Y5) a refresh also asks `repository.coach(id:)`, beside the first page,
  and `refreshIfStale()` asks for both only when the counter moved; the view model reads `changes.version` and
  records no change itself
  [`lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refresh`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load]` (2026-12-07,
  slice Y3): `repository.slots(coachID:offerID:from:days:)` for a pair without a good answer;
  `errorCenter.report` on a failed read; `writer.request(_:)` from `submitRequest()`, which sends the request,
  reports a refusal, puts the booking into the caller's bookings and records the change
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); a read of `bookings.booking(id:)` when the writer
  answered `nil`; `onBooked(booking)` once the booking is in hand (the composition root passes
  `navigation.showCoaches(.mySessions)`, [`../../../App/EGM.md`](../../../App/EGM.md)). It reads
  `changes.version` and records no change itself. Logs under `.coaches`: info "Schedule of coach <id> opened"
  once per instance, however often the view's task restarts, "Loaded N starts of coach <id>, offer <id>, week
  of <date>" and "The chosen start of coach <id> is no longer free; the choice is dropped"; error "Loading
  starts of coach <id>, offer <id>, week of <date> failed: <error>". The note is never logged. Since 2026-12-07
  (slice Y5): `repository.coach(id:)` before the starts whenever the counter moved since the coach was read, and
  no request at all once a request went through; two more lines under `.coaches`: warning "Reading coach <id>
  again for the schedule failed: <error>" and info "Offer <id> of coach <id> changed; the choice is dropped"
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readCoach`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.adopt`]. Since
  2026-12-07 (slice Y6a): one more `repository.coach(id:)` and at most one more
  `repository.slots(coachID:offerID:from:days:)` per `load()` after a read of the starts refused as
  `OFFER_NOT_FOUND` or `COACH_NOT_FOUND`; `errorCenter.report(AppError.coachNotFound)` when that read, or the
  one a moved counter earned, finds the coach gone, and no report for a coach who paused; no request at all
  once the page closed; three more lines under `.coaches`, all at warning: "Starts of coach <id>, offer <id>
  refused (<error>); reading the coach again", "Coach <id> takes no bookings any more; the schedule closes" and
  "Coach <id> is gone; the schedule closes"
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readStarts`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-07):
  `writer.cancel(_:)`, which reports a failure and keeps the store right either way; `store.reload()` from
  `reload()`; reads of `store.bookings` and `store.listState`; since 2026-12-10
  `preloader.preload(coachesOf:)` from `preloadCoaches()`, which returns at once and logs nothing here. One log line, under `.coaches` at debug: "Booking
  <id> was not cancelled; the row stays as the store has it". It reports no error itself.
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.post]` (2026-12-07, slice
  Y5): `writer.review(_:_:)`, which posts the review, reads the booking back after a lost answer and after a
  refusal a stale screen earned, reports a failure, puts the booking into the caller's bookings and so records
  the change, and logs the post ([`../Implementations/EGM.md`](../Implementations/EGM.md)); a read of
  `bookings.booking(id:)` after a post that did not land; `now()` per read of `sessionLine`. It records no
  change and reports no error itself. One log line, under `.coaches` at info: "Booking <id> can no longer be
  reviewed; the review sheet closes". The stars, the tags and the text are never logged here.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.save]` (2026-12-07, slice Y4):
  `store.save(_:)` from a coach's `save()` and `apply(_:)`, which sends `PUT /api/me/coach`, reads a lost answer
  back, reports a failure, keeps the coach, records the change on the coach-changes counter and logs the save
  ([`../State/EGM.md`](../State/EGM.md)); since 2026-12-07 (slice Y6a) `store.create(_:after:)` (`create(_:)`
  until slice Y7) from a new editor's `save()`, which reads the own coach (`GET /api/me/coach`), then, for a
  caller who is no coach, runs the editor's rename and only then does the same; `store.loadIfStale()` from
  a coach's `prepare()`; `locationService.currentLocation()` from a new editor's `prepare()`, at most once per
  call; `geocoder.suggestions(for:near:)` per `placeSuggestions(for:)`; `currencyCode()` per `offerDraft(id:)`; a
  read of `store.coach` in `init` and after a coach's `prepare()` (and, until it was removed in slice Y7, per
  `storedCoach`). Since 2026-12-08 (slice
  Y7), through `names` ([`../../Profile/State/EGM.md`](../../Profile/State/EGM.md)): `names.loadIfNeeded()` per
  `prepare()`, which reads the profile (`GET /api/profile`) only when it is not loaded for the caller;
  `names.rename(to:)` from `save()`, at most once per call and only when the profile does not hold the typed
  name (a new editor's only after the store's read answered "no coach": none for a caller who is a coach
  already or whose coach could not be read), which writes the display name (`PUT /api/profile`), keeps the
  profile and its snapshot and tells whoever listens for a rename; `names.noteNameIsUnset()` after a write
  the store answered `.nameRequired`,
  from `save()` and `apply(_:)` alike, which sets a profile that held a name, and its snapshot, to the default
  name without a request; a read of `names.chosenName` in `init`, per fill, per adopted coach and per `save()`.
  It records no change. It reports one error itself, the failed rename (`errorCenter.report`), which no store
  stands behind; every other failure is the store's to report. Two log lines: under `.location` at debug, from
  a new editor's `prepare()`, "No position for the new coach; the spot is set on the map" or "New coach proposed
  at the user's position"; under `.coaches` at error, since slice Y7, "Coach name update failed: <error>" from
  a rename that threw anything but a cancellation. Nothing of the draft is logged: the error line carries the
  error, never the name.
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit]` (2026-12-07, slice Y4):
  `editor.save()`, with the effects above, and `onDone(coach)` once the coach is stored (the composition root
  passes `navigation.showCoaches(.coaching)`, [`../../../App/EGM.md`](../../../App/EGM.md)); `editor.prepare()`
  from `prepare()`. Logs under `.coaches`: info "Coach wizard begun" from `init`, "Coach wizard submitted" and,
  from `noteClosed()`, "Coach wizard abandoned", once and never after a submit that landed or that found the
  caller a coach already; warning (2026-12-07, slice Y6a) "Coach wizard closed: the caller is a coach already",
  with `onDone(coach)` of the `.existing` outcome; warning (2026-12-08, slice Y7) "Coach wizard sent back to
  the name: the backend asks for one first", with the path set to the about step; debug "Coach wizard refused
  Next: <issue>" with the
  issue's case name, never what was typed. The typed drafts of slice Y6b are kept in memory only and never
  logged.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.load]`
  (2026-12-07, slice Y4): `repository.bookings(as: .coach)` per load; `store.reload()` when the backend answers
  `.coachNotFound`; `errorCenter.report` on a failed load that reports; `writer.approve(_:)`, `writer.decline(_:)`
  and `writer.cancel(_:)`, which send the write, report a refusal and record the change
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); `conversations.start(with:)` from `openChat(with:)`
  and, with a conversation, `onConversation(_:)` (the composition root pushes the chat on the Coaches path,
  [`../../../App/EGM.md`](../../../App/EGM.md)); reads of `store.coach` for the rating and the pause. It reads
  `changes.version` and records no change itself. Logs under `.coaches`: info "Loaded N bookings of the caller's
  coach", warning "The caller's coach is gone; reading the own coach again", error "Loading the coach's bookings
  failed: <error>", debug "Booking <id> was not changed; the coach's list is read again"; under `.cache` at debug
  "The coach's bookings for a previous caller dropped" (`IdentityProvider.isStillCaller`). The note of a request
  and the booker's name are never logged.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.load]` (2026-12-07,
  slice Y4): `repository.schedule(from:days:)` for a week without a good answer, on a reload, after a write that
  failed and after a reset; `errorCenter.report` on a failed read; `store.setHours(_:on:)` per toggled half hour
  and `store.resetHours(on:)` per date a reset returns, each of which sends the write, reads a lost answer back,
  reports a failure and records the change ([`../State/EGM.md`](../State/EGM.md)); `onOpenRequest(booking)` from a
  tap on a requested half hour (the composition root passes `navigation.showCoaches(.coaching)`); a read of
  `store.coach` for the zone to ask in and, in a reset, for the general hours shown meanwhile. Since 2026-12-07
  (slice Y6a) one unstructured `Task` per read the view asks for and per write (it was per write), which waits
  for the one asked before it; the read after a failed write or a reset shares its write's task; the work it runs
  holds the view model weakly, and a write queued behind one that failed is not sent.
  It reads `changes.version` and records no change itself. Logs under `.coaches`: info "The coach's schedule
  opened" once per instance, however often the view's task restarts, and "Loaded the coach's schedule, week of
  <date> (N bookings)"; error "Loading the coach's schedule, week of <date>, failed: <error>".
- The injected `CoachFilterStore` (`UserDefaults`) and `ListSnapshotStore` (files under Caches) are the only
  storage reached from this directory; no timers or notifications, and two kinds of spawned task (2026-12-07,
  slice Y6a; it was the write of a date's hours alone): Find's run of loads (`CoachListViewModel.loadRun`) and
  the reads and writes of the coach's schedule page on its queue (`CoachingScheduleViewModel`, above). What the
  become-a-coach flow keeps of its pushed editors (slice Y6b) is memory of the model, gone with it.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `CoachListViewModelTests` (the first load with the
  position, a guest's load, freshness and the TTL, another sport asked for, a criterion judged on the device
  asking nothing, a sport picked mid-flight earning one reload and a second caller joining the run
  (`aSportPickedWhileALoadIsOutEarnsOneReload`), the failure cooldown and its exception, a
  cancelled load, a late position, the snapshot as the first frame, an empty one, one kept for another sport, the
  session's end disowning a load, `replace`), `CoachListSportChangeTests` (2026-12-07, slice Y6a, over a held
  load: `aSportPickedWhileALoadIsOutIsLoadedThoughTheTaskOfThatLoadWasCancelled` and
  `aSportPickedWhileALoadThatFailsIsOutIsStillAskedFor`), `CoachListFilterTests` (the search, the filter on the
  device, the filter kept for the next launch, the states, the price scale, a cap in another currency),
  `CoachPriceScaleTests` (the scale's rule: `aCapInForceIsAlwaysOnTheScale`,
  `aListAtOnePriceRunsFromNothingUpToIt`, `thereIsNoScaleWithoutAPriceInTheCurrency`),
  `CoachPageViewModelTests` (the preview then the read, the retry, a failed reload, a coach who is gone, the shown
  reviews and the hand-over, reviews that fail beside the coach reported and offered again
  (`reviewsThatFailBesideTheCoachAreReported`), both offers per caller, the view recorded once on a read that
  answered (`openingThePageIsRecordedOnce`) and not for a page that is gone or the caller's own
  (`aPageThatIsGoneAndTheCallersOwnPageAreNotRecorded`), the conversation's single flight),
  `CoachGoneTests.aCoachWhoIsGoneIsReadOnceHoweverOftenThePageIsAskedToLoad` (2026-12-07, slice Y6a: one read,
  one popup, one change, no error line) and
  `CoachReviewsViewModelTests` (the hand-over, paging without repeats, the last page, a refresh, a failed page),
  over `lilyTests/Support/CoachScreenDoubles.swift` (`CoachListHarness`, `SpyCoachFilterStore`,
  `FakeConversationStarter`) and `lilyTests/Support/CoachDoubles.swift` (`FakeCoachRepository`).
- Reviews and the changed offer (2026-12-07, slice Y5), under the same command: `CoachReviewViewModelTests` (the
  question naming the coach and the session, a star making it the form and a number off the scale being no
  rating, up to four tags and a text over its limit not posted, a posted review marking the session and closing
  the sheet, a repeat after a lost answer, a session that can no longer be reviewed closing the sheet, another
  failure keeping the sheet with what was written), over `lilyTests/Support/CoachDoubles.swift` (`CoachHarness`:
  the booking writer and the bookings store real over `FakeBookingRepository`);
  `CoachPageViewModelTests.thePageOffersAReviewWhileASessionWithTheCoachIsStillToBeReviewed` and
  `CoachPageViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor`;
  `CoachReviewsViewModelTests.aRefreshBringsTheCoachsRatingToo`,
  `CoachReviewsViewModelTests.theListStartsOverOnlyWhenSomethingOfCoachesChanged`,
  `CoachReviewsViewModelTests.aFailedRefreshKeepsTheListAndTriesAgainNextTime` and
  `CoachReviewsViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor`; and `OfferChangedTests`
  (`lilyTests/Coaches/OfferChangedTests.swift`, over `CoachScheduleHarness`): the schedule page reading the coach
  again after a request refused as `OFFER_CHANGED`, showing the offer as it now is, closing the sheet and asking
  for the starts anew, the next request being a new one with the new length
  (`theSchedulePageReadsTheCoachAgainAndClosesTheSheet`, which also pins the info line by its fragment), a change
  that leaves the terms alone keeping the choice and the sheet (`aChangeThatLeavesTheTermsAloneKeepsTheSheet`), a
  coach that cannot be read again raising no popup and logging one warning
  (`aCoachThatCannotBeReadAgainLeavesThePageAsItIs`) and a request that landed reading nothing more
  (`aRequestThatLandedReadsNothingMore`). The three as the composition root wires them:
  `AppDependenciesCoachNoticeTests.aReviewPostedThroughTheSheetShowsOnTheCoachsPage`
  (`lilyTests/App/AppDependenciesCoachNoticeTests.swift`: a review posted through `makeCoachReviewViewModel(for:)`
  shows on the coach's page and in the list of all reviews, the page then offers no review and no report of the
  caller's own). No unit test pins a star, a tag or a second post tapped while the post is out, or a refresh
  whose answer arrives after a newer one began.
- Booking and My sessions (2026-12-07, slice Y3), under the same command: `CoachScheduleViewModelTests` (the
  first offer and this week, the starts as the grid, answers kept per offer and week, a change anywhere reading
  the week again while its grid stays, the weeks stopping at this week and at the horizon, only a free start
  chosen, another offer or week letting the choice go, a device in New York asking for eight of the coach's
  dates and saying whose clock the times are on, the zone named only when the clocks differ, a failed read and a
  failed re-read, a cancelled read, a coach with one offer and with none), `CoachScheduleRequestTests` (Continue
  opening the request, a request that lands, a start taken meanwhile closing the sheet once the grid says so, a
  re-read that still offers the start, another refusal keeping the sheet and the same request, a request started
  again for the same session keeping its id, an earlier request that stands, a lost answer, a note over the
  limit, no caller) and `MySessionsViewModelTests` (the awaited list, the empty and the failed state, the agenda
  judged by the clock, a request withdrawn at once, a confirmed session asking first, a failed cancel, a cancel
  refused by a stale row, only what is still ahead being cancelled), over
  `lilyTests/Support/CoachScheduleHarness.swift` (`CoachScheduleHarness`: the slots boundary scripted, the
  booking writer and the bookings store real over a fake bookings boundary, the clock held) and
  `lilyTests/Support/CoachDoubles.swift` (`CoachHarness`, `FakeCoachRepository`, `FakeBookingRepository`). The
  two as the composition root wires them: `AppDependenciesCoachTests.aRequestFromTheSchedulePageLandsOnMySessions`
  (`lilyTests/App/AppDependenciesCoachTests.swift`).
- The coach's side (2026-12-07, slice Y4), under the same command: `CoachProfileEditorTests` (someone who is no
  coach starting from an empty draft with the first rule offered, the device's position proposed and a chosen
  spot kept, no position leaving the spot to the map, the place lookups' bias, an edit of a new draft sending
  nothing, a coach's edit saved at once, one that breaks a rule refused, one that fails to save keeping the
  draft as stored, the whole draft sent once it has no issue, the coach profile page saving only what changed
  and is valid, the offer's and the rule's drafts, a fresher coach adopted only while nothing was edited),
  `CoachWizardModelTests` (the five steps from the root, Next gated by the issues the step owns, only the page
  on top advancing and a refused Next logged, the walk to the last page and the pop back to any step, an issue
  on an earlier page blocking the submit and naming its step, the proposed spot as no edit and a picked sport
  or a spot set on the map as one, the submit leading on with the coach, a draft with an issue not sent, a
  failed save keeping the flow open, abandoned logged once and never after the submit, every issue with a step
  of the walk and a message), `CoachingDashboardViewModelTests` (the first load in sections, a request whose
  start passed leaving the requests, the list read again only after something of coaches changed, another
  caller's list dropped and a guest's cleared without a request, a coach the backend does not know left to the
  store, a failed load and a failed reload, a cancelled load, the chat with whoever booked, the rating and the
  pause following the store's coach), `CoachingDashboardAnswerTests` (an approval standing at once without a
  second read, a decline and a confirmed session's cancel asking first, a second tap while a write is out
  dropped, a refusal reading the list again, a failed write keeping the card, nothing asked or sent once the
  start passed), `CoachingScheduleViewModelTests` (this week read once, a change elsewhere reading the week
  again while its grid stays, the weeks stopping at this week and at the horizon, a half hour that began and a
  date past the horizon as no toggle, a requested half hour leading to its request and a booked one doing
  nothing, a changed day reset, a past date's own hours not offered for reset, a failed reset, a failed read
  and a failed re-read, a cancelled read) and `CoachingScheduleOverrideTests` (a tap writing its date's hours
  with the half hour toggled, a date with hours of its own edited from them, the grid showing the edit at once
  and a landed write costing no read, two taps on one day written in order, a failed write reading the week
  again, a tap that would make a seventh stretch writing nothing), over
  `lilyTests/Support/CoachingHarness.swift` (`CoachingDashboardHarness`: the bookings boundary scripted, the
  booking writer and the own-coach store real, the clock held; `ParkedBookingWriter`;
  `ScriptedScheduleRepository`; `CoachingScheduleHarness`), `lilyTests/Support/CoachDoubles.swift`
  (`CoachHarness`, `FakeMyCoachRepository`, `FakeBookingRepository`), `lilyTests/Support/LocationDoubles.swift`
  (`FakeLocationService`, `FakeGeocodingService`) and `lilyTests/Support/CoachScreenDoubles.swift`
  (`FakeConversationStarter`). The flow and the pane as the composition root wires them:
  `AppDependenciesCoachTests.becomingACoachLandsOnTheCoachingPane` and
  `AppDependenciesCoachTests.theMockCoachsPaneListsTheRequestsAndAnApprovalMovesOne`
  (`lilyTests/App/AppDependenciesCoachTests.swift`).
  `CoachingScheduleViewModelTests.aResetThatFailedIsReportedAndTheDayStaysChanged` pins that a reset which did
  not land costs one more read of the week, not two, and
  `CoachingScheduleOverrideTests.aTapThatWouldMakeASeventhStretchWritesNothing` that another week clears the
  stretch hint. No unit test pins a reset that waits behind a toggle still out, or the pane without chat.
- The review fixes (2026-12-07, slice Y6a), under the same command. The offer or the coach that is gone:
  `CoachGoneTests` (`lilyTests/Coaches/CoachGoneTests.swift`, over `CoachScheduleHarness`):
  `aCoachWhoIsGoneIsReadOnceHoweverOftenThePageIsAskedToLoad` (the coach's page),
  `aScheduleOpenedOnAnOfferThatIsGoneShowsWhatTheCoachOffersNow` (two reads of the starts, no popup),
  `anOfferRemovedUnderARequestClosesTheSheetOverWhatTheCoachOffersNow`,
  `aCoachWhoPausedClosesTheScheduleWithItsRequest` (the writer's popup, once),
  `aCoachWhoIsGoneClosesTheScheduleAndIsNotAskedForAgain` and
  `aRequestRefusedBecauseTheOfferOrTheCoachIsGoneMarksTheCoachStale` (the writer's bump, for both codes). No
  unit test pins a second refusal after the coach was read again, or the schedule page's three warning lines.
  The coach's grid: `CoachingScheduleTruthTests` (`lilyTests/Coaches/CoachingScheduleTruthTests.swift`, over
  `CoachingScheduleHarness` with held reads and writes): `aTapWhileADayIsBeingResetWritesNothing`,
  `theTapAfterAResetEditsTheGeneralHours`,
  `aTapBeforeTheGridReadARuleEditWritesNothingAndTheNextOneEditsTheNewHours`,
  `aTapWhileTheWeekIsBeingReadWritesNothing`,
  `aWriteQueuedBehindOneThatFailedIsNotSentAndTheGridShowsWhatIsStored`,
  `theGridIsBuiltOncePerScheduleHoweverManyCellsAsk` (through `gridBuilds`) and
  `aChangeThatArrivedWhileAWriteWasOutIsStillRead`. No unit test calls `expand(_:)` on the view model: the rows
  it asks for are pinned on the model (`WeekGridLinesTests.aGapTheCoachAskedToSeeIsDrawnAsRows`) and the tap by
  `LilyCoachingTests.testAGapOnTheGridDrawsItsHoursToOpen`. The Coaching pane:
  `CoachesFreshStampTests.theCoachingPaneStillReadsAChangeThatArrivedWhileItsWriteWasOut` (the conditional stamp)
  and `AppNavigationCoachesTests.theCoachingPanesChatIsPushedOnThePath`
  (`lilyTests/Navigation/AppNavigationCoachesTests.swift`: `onConversation` as the composition root wires it).
  The become-a-coach flow: `CoachWizardGuardTests` (`lilyTests/Coaches/CoachWizardGuardTests.swift`, the editor
  over a real own-coach store): `aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile` (since
  2026-12-08, slice Y7, `.existing` with the stored coach, nothing saved and no rename, though the draft's
  name was another), `aFlowWhoseOwnCoachReadFailsSendsNothing` (`.notStored`, the popup),
  `theFlowOfSomeoneWhoTurnsOutToBeACoachLeadsOnToTheirCoach` (the flow done on the stored coach with nothing
  saved, and two warnings mentioning `the caller is a coach already`: the store's and the flow's),
  `theWayIntoCoachingIsOfferedOnlyOnceTheBackendSaidNoCoach` and `someoneWhoIsNoCoachIsCreated`.
- The close-out (2026-12-08, slice Y6b), under the same command:
  `CoachWizardModelTests.whatIsTypedOnAPushedEditorOutlivesItsPageAndGoesWithItsEntry` (nothing kept for a page
  that is not on the path, a page made again starting from what was typed, an editor backed out of or popped
  taking its draft along). The width change itself is not walked by a test.
- The name a coach is listed under (2026-12-08, slice Y7), under the same command. Since this slice every
  suite that makes an editor of its own builds it through `CoachHarness.makeEditor` over a `FakeDisplayNames`
  (`lilyTests/Support/CoachEditorDoubles.swift`: the chosen name, what a load brings, the renames asked for, an
  error to refuse them with, the unset notes). `CoachNameTests` (`lilyTests/Coaches/CoachNameTests.swift`):
  `theFieldStartsFromTheChosenNameAndIsRequired` (the field under the chosen name, empty for an account still
  under the default, `.nameMissing` the first of `issues`, Next off on the about step with the name's message),
  `aNameThatArrivesLaterFillsAnUntouchedFieldAndIsNoEdit` (one load of the profile per `prepare()`, the filled
  name leaving `isDirty` off, a typed one setting it, a typed name never overwritten by a fill),
  `aNameThatIsNewIsRenamedBeforeTheCoachIsSaved` (one rename with the trimmed name, one save, the draft adopted
  under that name with nothing to save, and no rename by a later editor whose profile holds the name),
  `aRenameThatFailsIsReportedAndTheCoachIsNotSent` (one rename asked for, one read of the own coach, which
  the create asks first, and no save; the popup, the flow where it was and still able to submit, one error
  line mentioning `Coach name update failed`, the name in no
  error line), `aCoachsPageSavesAChangedNameThroughTheProfile` (a changed name alone as `hasChanges` and
  `canSave`), `theFlowLeadsBackToTheNameWhenTheBackendAsksForOne` (the path set to the about step, `isDone`
  off, the popup, one unset note and no rename, the field emptied and Next off, one warning mentioning `sent
  back to the name`, nothing at error, and the next try writing the typed name before its save) and
  `aCoachWithoutANameIsToldByThePopupAndAskedOnTheProfilePage` (a single edit answered `.nameRequired`: not
  applied, `refusal` still `nil`, one unset note; the page's editor made next starting empty, and the default
  name typed there as `.nameIsPlaceholder`). The outcome's other answers:
  `CoachProfileEditorTests.saveSendsTheWholeDraftOnceItHasNoIssue` (`.notStored` while an issue stands, and no
  rename when the profile already holds the name),
  `CoachWizardGuardTests.aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile` (`.existing` for a
  caller who is a coach already, and the account not renamed) and, for the order the store keeps,
  `MyCoachStoreFreshnessTests.aCreateRunsItsPreparationOnlyForSomeoneWhoIsNoCoach`
  (`lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`). As the composition root wires them, over the mock
  world: `MockCoachNameTests` (`lilyTests/Coaches/CoachNameTests.swift`):
  `theMockCallerWhoIsACoachHasAName`, `theFlowNamesTheAccountAndListsTheCoachUnderIt` and
  `aNameTheBackendNoLongerHoldsIsAskedForAgain`. On screen:
  `LilyCoachingTests.testBecomingACoachLandsOnCoaching` (no way on without a name or under the name every
  account starts with, and Find listing the new coach under the typed one). No unit test pins a cancelled
  rename (silent, nothing sent), a typed name left in the field after `.nameRequired`, or a rename that landed
  before a save that failed.
- The screens over these view models are walked by `lilyUITests/LilyCoachesTests`, for booking and My
  sessions `lilyUITests/LilyCoachBookingTests`, for the coach's side (2026-12-07, slice Y4)
  `lilyUITests/LilyCoachingTests` (`testBecomingACoachLandsOnCoaching`,
  `testARequestIsApprovedAndAnotherDeclined`, `testAHalfHourIsClosedAndTheDayReset`,
  `testAGapOnTheGridDrawsItsHoursToOpen`, `testAnOfferIsAdded`) and,
  for the review sheet and a review's report (2026-12-07, slice Y5), `lilyUITests/LilyCoachReviewTests`
  (`testThePromptAsksOnceAndAPostedReviewShowsOnTheCoachsPage`,
  `testWriteAReviewOpensTheSheetAndAReviewCanBeReported` and, since slice Y6a,
  `testARequestsNoticeOpensCoachingAndItsConversationShowsTheRequest`, the pane's chat on the path)
  (`./scripts/ci.sh ui`).
- The first frame of a coach's page (2026-12-10), under `./scripts/ci.sh unit`: `CoachCacheTests`
  (`lilyTests/Coaches/CoachCacheTests.swift`): `aCachedCoachIsTheFirstFrameAndTheReadStillRuns` (a page opened
  from a booking starts on the cached coach with its bar, reads once and stores the answer, one `.cache` debug
  line mentioning `opens on the cached coach`), `theOpenersCopyWinsOverTheCache`,
  `aPageWithNothingCachedDrawsWhatItsOpenerKnew` (`.loading`, the title and the intro from the booking, both
  offers `.none`, then `.content` and no intro; one line mentioning `no cached coach` and `header known: true`),
  `aFailedReadKeepsTheOpenersHeader` (`.failed` with the intro kept, `.content` after the retry),
  `aCoachCachedAfterThePageWasMadeIsShownWhenItLoads`,
  `aCachedCoachOnScreenAfterAFailedReadOutlivesTheCache` (a cached coach, a read that fails, then the cache
  swept with the session: the page still draws the coach, `.content`, no retry),
  `aCoachStoredWhileThePageReadsShowsBeforeItsOwnAnswer` (the page's read parked on
  `FakeCoachRepository.coachHold`: a store tells whoever observed `coach`, the cached coach and the bar show,
  and the read, released, still decides; one read in all),
  `aCoachStoredAfterAFailedReadTakesTheRetrysPlace`, `aCoachWhoIsGoneLeavesTheCache` (the closing page keeps
  the coach it drew; a page made after it finds none),
  `findsListFillsTheCacheFromItsAnswersAndItsSnapshot` (one list request, the second cache filled by the
  snapshot alone) and `aListAnswerForACallerWhoLeftIsNotCached`; `CoachPreloaderTests`
  (`lilyTests/Coaches/CoachPreloaderTests.swift`): `mySessionsOffersItsCoachesInTheCardsOrder` and
  `mySessionsFetchesEachCoachOfItsCardsOnce` (two coaches over three bookings, offered twice: two reads). On
  screen: `LilyCoachBookingTests.testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` now
  ends on the coach's page with its numbers drawn. Through the composition root:
  `AppDependenciesCoachTests.theCoachCacheIsFilledByFindAndTheFetchAheadAndEmptiedWithTheSession`
  (`lilyTests/App/AppDependenciesCoachTests.swift`): a page made by id draws from the cache Find filled, loses
  the coach with the cache's entry and draws them again once My sessions' fetch-ahead stored them. The retry:
  `CoachPageViewModelTests.aRetryWaitsAgainAndASecondTapStartsNoOtherRead`
  (`lilyTests/Coaches/CoachPageViewModelTests.swift`): after a failed read of a page opened by id, `retry()`
  with the coach's read parked on `FakeCoachRepository.coachHold` shows `.loading` and no `loadFailed`, a
  second `retry()` meanwhile leaves the reads at two (the page's and the one retry), and the released read
  ends on `.content`. No test taps the reviews section's retry twice, or a retry beside the view's own
  reload. No test
  walks the two reads of one coach racing (the fetch-ahead and the page's own, both out);
  `CoachPreloaderTests.anAnswerThatAPageReadOvertookIsDropped` pins that the page's answer is the one kept.
