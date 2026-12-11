# App

Source: `lily/App/`

## Overview

The composition root of iskra (code name lily): the only place in the app that knows concrete types; everywhere else
a caller depends on a protocol. `LilyApp`, the `@main` App, builds one `AppDependencies` through `makeDefault()`,
installs `LilyAppDelegate` for the UIKit push callbacks, mounts `AppRootView` and attaches `ShellCommands`.
`AppDependencies.swift` holds the stored collaborators, the memberwise `init` and `makeDefault` (which reads the launch
arguments once); `AppDependencies+Repositories.swift` holds `Repositories`, which binds every protocol to either the
remote set over one `URLSessionAPIClient` or the in-memory mock set, `AuthWiring` and the data-layer factories. The other
`+Area.swift` files add the store factories, argument parsing, the helper structs `GroupRepositories`,
`GroupDependencies`, `AttachmentDependencies`, `PushDependencies`, the coaches' `CoachRepositories`,
`CoachDependencies` and (2026-12-07) `MockCoachOptions`, the two filters' `FilterStores` (2026-12-06), the
preview root `makeMock` and one
`make*ViewModel` factory per screen. Every literal read here is declared in [Config](../Config/EGM.md).

## Interface

- `LilyApp` (`lily/App/LilyApp.swift:LilyApp`): `@main struct LilyApp: App`; `@UIApplicationDelegateAdaptor(LilyAppDelegate.self)`;
  `private let dependencies = AppDependencies.makeDefault()`; body `WindowGroup { AppRootView(dependencies:).tint(Color.lilyAccent) }`
  with `.commands { ShellCommands(dependencies:) }`.
- `LilyAppDelegate` (`lily/App/LilyAppDelegate.swift:LilyAppDelegate`): `didFinishLaunching` sets
  `UNUserNotificationCenter.current().delegate = self` and calls `LaunchAnimations.freeze()`; the token and failure
  callbacks forward to `PushEventRelay.shared.deliver(token:)` and `.fail(_:)`; the `nonisolated` notification-center
  methods answer `[.banner, .sound, .list]` and route `PushPayload.tap(from:)` to `PushEventRelay.shared.notificationTapped(_:)`
  (since 2026-12-07 the call leaves `tap(from:coaches:)`'s second parameter at its default,
  `AppConfig.FeatureFlags.coaches`, so a booking notification asks for nothing in a build without the feature).
- `AppRootView` (`lily/App/AppRootView.swift:AppRootView`): `init(dependencies:)` seeds `@State sync`;
  body is `MainTabView(dependencies:, showsContent: showsShell && !showsInterests)` (the terms sheet and its yield
  machinery were removed 2026-11-08 — owner decision: the app never prompts to accept terms) keyed by
  `navigation.shellGeneration` and wearing `.allowsHitTesting(!navigation.isLeavingShell)` (2026-12-04), under
  `InterestsOnboardingScreen(viewModel: dependencies.makeInterestsViewModel(), prompt: dependencies.interestsPrompt)`
  while `showsInterests` (2026-12-01: `showsShell && dependencies.interestsPrompt.isDue`; the shell's tabs hold
  nothing under the page, as under the landing), under `LandingView`
  keyed by `language.language` while `showsLanding` (2026-12-04: `!showsShell ||
  dependencies.navigation.isLeavingShell`, so the landing is also drawn over the shell ahead of a sign-out asked
  for inside the app; `!showsShell` alone before. `showsShell` is
  `session.state.showsShell && !dependencies.interestsPrompt.holdsLanding` since 2026-12-01, and the landing takes
  touches only while `!session.state.isSignedIn`), with `.errorPopup(dependencies.errorCenter)`,
  then `.motionProvider()` outermost (`lily/Core/UI/Layout/MotionPreference.swift`), so every sheet reads `\.motion` too;
  `private struct SyncKey { phase; userID; language }` keys `.task(id:) { await sync.run(active:user:) }`.
- `ShellCommands` (`lily/App/ShellCommands.swift:ShellCommands`): new event Cmd-N (`navigation.requestCreate(.game)`),
  new group Cmd-Shift-N (only if `AppConfig.FeatureFlags.groups`), new tournament Cmd-Shift-T (only if
  `AppConfig.FeatureFlags.tournaments`), Cmd-1 to Cmd-N select `AppTab.shown`; `private func inShell(_:)` gates every action
  (the session's shell showing and, since 2026-12-01, `interestsPrompt.coversShell` false: no interests page and no
  landing held for a registration's check; since 2026-12-04 also `navigation.isLeavingShell` false: not in a shell
  on its way out under the landing).
- `AppDependencies` (`lily/App/AppDependencies.swift:AppDependencies`): `final class` storing the services typed by their
  protocols and the stores and controllers by their concrete types: the session (`authService`, `tokenProvider?`, `sessionController`, `identity`), the data
  layer (`eventRepository`, `profileRepository`, `profile: ProfileStore`, `feedbackRepository`, `interactionRecorder`, `locationService`, `geocoder` (`GeocodingService`, default `MockGeocodingService()` so tests need no wiring),
  `eventFilterStore`, `coachFilterStore: any CoachFilterStore` (2026-12-06, slice Y2 of the coaches plan: Find's
  filter between launches), `eventChanges`, `listSnapshots: any ListSnapshotStore`), `logger`, `errorCenter`, `freezesAurora`, `language: LanguageStore`,
  `currency: CurrencyStore`, `groups: GroupDependencies`, `push: PushDependencies`, `navigation = AppNavigation()`,
  `coachRepositories: CoachRepositories` and `private(set) lazy var coaches: CoachDependencies` (2026-12-06; lazy
  like `lists`, first built in `finishWiring`, where its two stores and, since 2026-12-07 (slice Y5), its review
  prompt register as session observers and `wireBookingNotices()` hands its booking-notice opener on),
  `private(set) lazy var inviteLinks: InviteLinkRouter` (2026-12-02: the group chat invite link the app was opened
  with; built over `navigation` and `logger` when `finishWiring` registers it),
  `private(set) lazy var lists: ShellLists`, `private(set) lazy var interestsPrompt: InterestsPrompt` (2026-12-01,
  over `profile`, `identity`, `logger` and, since 2026-12-02, `snapshots: listSnapshots`, the store the profile's
  snapshot is in too; lazy like `lists`, first built in `finishWiring`, where it registers as a
  session observer, so it exists from `init` on: it reads there the user the app launched signed in as, whether the
  snapshots hold that user's pending flag (an account that registered on this device and has not closed the page)
  and that user's profile snapshot, which is how the page can be on the first frame, and it hears of every later
  sign-in, and whether it completed a registration, in the turn the state changes). The `sessionStore` parameter
  feeds `SessionController` and is not stored.
- `init(logger:sessionStore:authService:tokenProvider:sessionExpiry:identity:eventRepository:profileRepository:feedbackRepository:interactionRecorder:locationService:geocoder:groupRepositories:coachRepositories:pushRegistrar:deviceRepository:language:currency:filterStores:listSnapshots:errorCenter:freezesAurora:defaults:)`
  (`coachRepositories` since 2026-12-06, required like `groupRepositories`; `filterStores: FilterStores =
  FilterStores()` since slice Y2 of 2026-12-06 in place of `eventFilterStore:`, the two filters a launch restores
  as one argument, stored as `eventFilterStore` and `coachFilterStore`)
  (`lily/App/AppDependencies.swift:AppDependencies.init`): optionals default to `nil`, the stores to the `NoOp*` types;
  builds `SessionController`, sets `identity.session`, builds `ProfileStore`, `GroupDependencies` and `PushDependencies`, calls `finishWiring(recorder:expiry:)`.
- `static func makeDefault(arguments: [String] = AppConfig.LaunchArguments.isHonored ? CommandLine.arguments : [], defaults: UserDefaults = .standard, apply: @escaping (AppLocale.Context) -> Void = AppLocale.set) -> AppDependencies`
  (`lily/App/AppDependencies.swift:AppDependencies.makeDefault`): `startsFresh(arguments:logger:)` (`+Session.swift`), then
  the `make*` factories below, `makeAuthService`, `makeRepositories`, `makeLocationService`, `makeGeocoder` (`+Repositories.swift`), `makeErrorCenter`, `freezesAurora`.
- `static func mockAuthBehavior(from: [String]) -> MockAuthBehavior?` (`lily/App/AppDependencies+Repositories.swift:AppDependencies.mockAuthBehavior`);
  `makeAuthService(arguments:store:language:logger:) -> Auth` binds `MockAuthService` (`tokenProvider: nil`, `expiry: nil`) or `CognitoAuthService(client: AmplifyCognitoClient(logger:), ...)`
  as `AuthService`, `AuthTokenProvider` and `SessionExpiryReporter` (`struct AuthWiring { service; tokenProvider?; expiry? }`, internal, in the same file); `makeLocationService(arguments:logger:)` binds `MockLocationService()` or
  `CachedLocationService(upstream: CoreLocationService(logger:), logger:)`; `makeRepositories(arguments:identity:tokenProvider:logger:) -> Repositories`.
- `struct Repositories` (`lily/App/AppDependencies+Repositories.swift:Repositories`): `events`, `profile`, `feedback`, `interactions`,
  `groups: GroupRepositories`, `coaches: CoachRepositories` (2026-12-06), `devices`, `pushRegistrar`.
  `remote(baseURL:realtimeEndpoint:identity:tokenProvider:logger:)`
  binds the `Remote*` set over one `URLSessionAPIClient` plus `SystemPushRegistrar`;
  `mock(identity:logger:autoReplies:mockPicker:systemPush:eventsFailFirst:deletedUser:asksInterests:coaching:)` binds the `Mock*` set
  (`asksInterests`, 2026-12-01, builds `MockProfileRepository(asksInterests:)`: a mock profile that has never
  answered what it is into; `coaching: MockCoachOptions = MockCoachOptions()` since 2026-12-07, slice Y5 of the
  coaches plan, in place of the `callerIsCoach:` Bool of 2026-12-06: the `-mock-coach` and `-mock-review-prompt`
  knobs as one value. `mock` builds the coaches world itself, `MockCoachRepository(identity:logger:profiles:
  callerIsCoach: coaching.callerIsCoach)`, before the group set, hands it to `GroupRepositories.mock(coaching:)`
  and wraps it as `CoachRepositories.mock(world:raisesReviewPrompt: coaching.raisesReviewPrompt)`. Since
  2026-12-08 the world is handed the profile mock (`profiles:`), off which it reads the caller's name, as the
  backend stores a coach under the account's name, and the profile mock is built with `startingName:
  coaching.callerName`, so the mock caller who is a coach already starts under a name),
  `NoOpInteractionRecorder()` and `SystemPushRegistrar` only when `systemPush`, else `MockPushRegistrar`.
- `GroupRepositories` (`lily/App/AppDependencies+Groups.swift:GroupRepositories`): `groups`, `invites`, `inbox`, `me`,
  `moderation`, `chat`, `users`, `groupChats: any GroupChatRepository` (2026-12-01: what only a group chat has —
  create, candidates, add, rename; `remote` binds `RemoteGroupChatRepository(client:)`, `mock` binds
  `MockGroupChatRepository(groups: mocks.groups, identity:, logger:)` over the shared group mock, so a chat made in
  a mock run is a room in Mine), `tournaments`, `tournamentInvites`, `eventInvites` (the event-invite seam,
  2026-11-15), `realtimeTransport`,
  `makeRealtimeEndpointProvider: @MainActor (MeStore) -> any RealtimeEndpointProvider`, `attachmentUploader`,
  `mediaPreparer`, `attachmentSession: URLSession`. `remote(client:realtimeEndpoint:identity:tokenProvider:logger:)` binds the
  `Remote*Repository` set, `AppSyncRealtimeTransport(socket: URLSessionEventsSocket(), tokenProvider:, logger:)`,
  `RemoteRealtimeEndpointProvider(override:me:)`, `URLSessionAttachmentUploader`,
  `DeviceMediaPreparer`, `URLSession(configuration: .default)`;
  `mock(identity:logger:events:profiles:coaching:autoReplies:mockPicker:deletedFixtures:)` (the Bools default to
  false; `deletedFixtures` adds the deleted-flagged chat, tournament and inbox fixtures, 2026-11-08; `coaching:
  MockCoachRepository? = nil` since 2026-12-07, slice Y5, is the coaches world when the run has one)
  binds the `Mock*Repository` set (in `lily/App/AppDependencies+GroupMocks.swift` since 2026-11-15, split under the
  file-length limit; it also closes the `events.rooms = groups` loop, so the event mock's writes reach the rooms, and
  hands the inbox mock the event mock; since 2026-12-07 three of the mocks read the coaches world:
  `MockInboxRepository(... bookingNotices:)` is given the notices `MockInboxFixtures.bookingNotices(coaches:
  coaching.storedCoaches, bookings: coaching.storedBookings, now: coaching.now())` writes from the world as it
  starts (the file's private `bookingNotices(of:)`, an empty list without a world), `MockChatRepository(...
  bookings: coaching)` shows a session request as a row of its conversation, and `MockModerationRepository(logger:,
  reviews: coaching)` judges a report of a review against the world's reviews), `MockRealtimeTransport`,
  `FixedRealtimeEndpointProvider(url: AppConfig.Realtime.mockEndpoint)`,
  `MockAttachmentUploader(store:)` and `MockAttachmentURLProtocol.makeSession()`.
- `GroupDependencies` (`lily/App/AppDependencies+Groups.swift:GroupDependencies`): `init(repositories:identity:tokenProvider:errorCenter:logger:snapshots:)`
  builds `MyGroupsStore` (the one reader of `snapshots`, which is not stored), `MeStore`, `InboxStore`, `BlockListStore`, `InMemoryChatHistoryCache`,
  `ChatOutbox`, `UnreadCenter`, `ChatCatchUp`, `AttachmentDependencies`, `RealtimeSessionController` and, since
  2026-11-29, the tournament detail's first-frame pair — `tournamentDetails = InMemoryTournamentDetailCache(logger:)` and
  `tournamentPreloader = TournamentDetailPreloader(repository: repositories.tournaments, cache: tournamentDetails,
  identity:, logger:)`, one of each for the app's lifetime; stores `repositories: GroupRepositories`
  (the root's repository pass-throughs read `groups.repositories.<name>`; it has no forwarders of its own); `pasteboard: any Pasteboard = SystemPasteboard()`;
  `sessionObservers` is `[myGroups, me, inbox, blocks, chatHistory, catchUp, outbox, unreadCenter, attachments.loader,
  attachments.cache, realtime, tournamentPreloader, tournamentDetails]` (the loader drains its downloads before the
  cache sweeps; the last two since 2026-11-29, the preloader ahead of the cache it fills, so its requests are
  cancelled before the details are swept and one account's rosters never open for the next).
- `FilterStores` (`lily/App/AppDependencies+Events.swift:FilterStores`, 2026-12-06, slice Y2): `var events: any
  EventFilterStore = NoOpEventFilterStore()`, `var coaches: any CoachFilterStore = NoOpCoachFilterStore()`, where
  the lists' filters are kept between launches; nothing is stored unless a launch says so, so previews and tests
  (`makeMock`, a bare `init`) keep none. `static makeFilterStores(startsFresh:defaults:logger:)` (same file)
  builds both for `makeDefault` from `makeEventFilterStore` and `makeCoachFilterStore`.
- `CoachRepositories` (`lily/App/AppDependencies+Coaches.swift:CoachRepositories`, 2026-12-06): `coaches: any
  CoachRepository`, `myCoach: any MyCoachRepository`, `bookings: any BookingRepository`. `remote(client:)` binds
  `RemoteCoachRepository`, `RemoteMyCoachRepository` and `RemoteBookingRepository` over the shared client;
  `mock(world: MockCoachRepository, raisesReviewPrompt: Bool = false)` (2026-12-07, slice Y5;
  `mock(identity:logger:callerIsCoach:)`, which built the world itself, until then) binds the one world it is
  handed behind all three, so a request holds its time on the coach's slots and a review moves the rating, and the
  inbox, chat and moderation mocks read the same world. `var raisesReviewPrompt = true` (2026-12-07): whether the
  review prompt is raised over the shell by itself — `remote` leaves it true, `mock` sets it from its parameter.
- `MockCoachOptions` (`lily/App/AppDependencies+Coaches.swift:MockCoachOptions`, 2026-12-07, slice Y5): what a
  mock run asks of the coaches world. `var callerIsCoach = false`, `var raisesReviewPrompt = false`;
  `init(callerIsCoach:raisesReviewPrompt:)` with both defaulting to false, and `init(arguments: [String], logger:
  any Logging)`, which reads `AppConfig.LaunchArguments.mockCoach` and `mockReviewPrompt` and logs an info line
  under `.coaches` for each one present. `var callerName: String` (2026-12-08), the name the mock account starts
  under: `AppBranding.Groups.Create.mockOwnerName` for a caller who is a coach already, who has a name of their
  own as every coach on the backend does, and `AppConfig.DisplayName.backendDefault` for anyone else
  (`lily/App/AppDependencies+Coaches.swift:MockCoachOptions.callerName`).
- `CoachDependencies` (`lily/App/AppDependencies+Coaches.swift:CoachDependencies`, 2026-12-06):
  `init(repositories:identity:navigation:errorCenter:logger:snapshots:)` (`navigation: AppNavigation` since
  2026-12-07) builds `changes = ChangeTracker()` (the coach-changes
  counter), `myBookings: MyBookingsStore`, `myCoach: MyCoachStore` (the one reader of `snapshots` until
  2026-12-07; the review prompt keeps what it asked about there too) and
  `bookingWriter: BookingWriter` over the same bookings store and counter and, since 2026-12-07 (slice Y5),
  `reviewPrompt: ReviewPrompt` (the review sheet's one presentation and the prompt that raises it: `bookings:
  myBookings`, `identity`, `snapshots`, `probe: WindowPresentationProbe()`, `raisesPrompt:
  repositories.raisesReviewPrompt && navigation.shows(.coaches)` (the second term since the review-fix pass of
  2026-12-07: no prompt in a build whose shell draws no Coaches tab), `logger`, the default sleep) and
  `bookingNotices: BookingNoticeOpener` (where
  a notice about a booking leads: `coach: myCoach`, `changes`, `navigation`, `logger`) and, since 2026-12-10,
  `cache: InMemoryCoachCache` (the coaches read this session by id, which a coach's page draws from: `logger`
  and the default limit) and `preloader: CoachPreloader` (what fills that cache ahead of a tap on a booking's
  card: `repository: repositories.coaches`, the same `cache`, `identity`, `changes`, `logger`); its last statement
  (2026-12-07) sets `navigation.lowersReviewSheet = { [reviewPrompt] in reviewPrompt.lower() }`, since the review
  is the shell's second sheet and a route that lowers the profile sheet lowers it too; `sessionObservers` is
  `[myBookings, myCoach, reviewPrompt, preloader, cache]` (`[myBookings, myCoach, reviewPrompt]` until
  2026-12-10, `[myBookings, myCoach]` until 2026-12-07); the fetch-ahead and the cache it fills are told of
  the session's end in one turn, so the order of those two decides nothing. What a screen takes, on
  `AppDependencies` (`lily/App/AppDependencies+Coaches.swift`):
  `coachRepository`, `myCoachRepository`, `bookingRepository` (the three boundaries), `coachChanges:
  ChangeTracker`, `myBookings: any BookingsStore`, `myCoach: any CoachProfileStore`, `bookingWriter: any
  BookingWriting` and, since 2026-12-07, `reviewPrompt: ReviewPrompt` (concrete: the shell binds its `presented`)
  and `bookingNotices: any BookingNoticeOpening`, and, since 2026-12-10, `coachCache: any CoachCache` and
  `coachPreloader: any CoachPreloading`; `makeCoachDependencies()` passes `navigation` and
  `listSnapshots`. Since slice Y2 (2026-12-06) the same file
  holds the coaches screens' factories: `makeCoachListViewModel(snapshots: any ListSnapshotStore =
  NoOpListSnapshotStore()) -> CoachListViewModel` (Find's list: `coachRepository`, `identity`, `locationService`,
  `coachChanges`, `errorCenter`, `logger`, a `currencyCode` closure over `currency`, `filterStore:
  coachFilterStore` and the snapshots; since 2026-12-10 also `cache: coachCache`, so every coach the list
  holds goes into the session's cache; called once, by `makeShellLists()`), `makeCoachPageViewModel(for:
  CoachDestination) -> CoachPageViewModel` (a coach's page: `conversations: makeConversationStarter()`,
  `recorder: interactionRecorder`, and `onChange: lists.coaches.replace`, so the coach the page just read goes
  back to Find's list; since slice Y5 of 2026-12-07 also `bookings: myBookings`, the caller's bookings behind
  `any BookingsStore`, where the page finds the session "Write a review" is for; since 2026-12-10 also `cache:
  coachCache`, which the page draws from while it has no copy of the coach of its own),
  `makeCoachReviewsViewModel(for: CoachReviewsDestination) -> CoachReviewsViewModel` (since slice Y5 it is also
  handed `identity`, by which the list tells the caller's own review from one they may report, and `changes:
  coachChanges`, the counter the list reads again on), and
  `static makeCoachFilterStore(startsFresh:defaults:logger:) -> any CoachFilterStore`
  (`UserDefaultsCoachFilterStore`, cleared on a fresh start like Explore's)
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachListViewModel`,
  `AppDependencies.makeCoachPageViewModel`, `AppDependencies.makeCoachReviewsViewModel`,
  `AppDependencies.makeCoachFilterStore`). Since slice Y3 (2026-12-07, booking and My sessions) the file also
  holds `makeCoachScheduleViewModel(for: CoachScheduleDestination) -> CoachScheduleViewModel` (the schedule page
  of `destination.coach`: `repository: coachRepository`, `writer: bookingWriter`, `bookings: myBookings`,
  `changes: coachChanges`, `errorCenter`, `logger`, the view model's default calendar and clock, and `onBooked:
  { [navigation] _ in navigation.showCoaches(.mySessions) }`, so a request that went through lands the caller on
  the Coaches tab's root with My sessions showing; one per call, built by the destination's closure) and
  `makeMySessionsViewModel() -> MySessionsViewModel` (`store: myBookings`, `writer: bookingWriter`, `logger`
  and, since 2026-12-10, `preloader: coachPreloader`, the fetch-ahead of the cards' coaches;
  one per call, and `MySessionsView` keeps the one it built). Both hand the view model the bookings store and
  the writer behind their protocols (`any BookingsStore`, `any BookingWriting`), never the concrete types
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachScheduleViewModel`,
  `AppDependencies.makeMySessionsViewModel`). Since slice Y4 (2026-12-07, the coach's side) the file also holds
  four factories, each one per call: `makeCoachProfileEditor() -> CoachProfileEditor` (the caller's coach profile
  as a draft, a new one for the wizard and the stored one for the editors behind the dashboard: `store: myCoach`,
  `names: profile`, `services: CoachProfileEditor.Services(location: locationService, geocoder: geocoder,
  currencyCode:)` with a closure over `currency`, so a price is typed in the user's currency, `errorCenter` and
  `logger`. The shape is of 2026-12-08: the three services were arguments of their own until then, and `names`
  and `errorCenter` are new, the `ProfileStore` behind `any DisplayNaming`, so the name a coach is listed under
  is the profile's, filled from it and written through its one rename, a failed rename reported by the editor);
  `makeCoachWizardModel() -> CoachWizardModel` (the become-a-coach flow: an editor of
  its own from `makeCoachProfileEditor()`, `logger`, and `onDone: { [navigation] _ in
  navigation.showCoaches(.coaching) }`, so with the coach stored the caller lands on the Coaches tab's root with
  Coaching showing; `CoachesView` makes one per presentation); `makeCoachingDashboardViewModel() ->
  CoachingDashboardViewModel` (the Coaching pane: `repository: bookingRepository`, `identity`, `writer:
  bookingWriter`, `store: myCoach`, `conversations: makeConversationStarter()`, `changes: coachChanges`,
  `errorCenter`, `logger` and, since the review-fix pass of 2026-12-07, `onConversation: { [navigation] in
  navigation.pushOnCoaches(ChatDestination(group: $0)) }`: the chat with whoever booked is pushed on the Coaches
  tab's path, because the pane is the stack's root and a landing must find the chat on the path; `CoachesView`
  keeps the one it built); and `makeCoachingScheduleViewModel() ->
  CoachingScheduleViewModel` (the coach's own schedule page: `repository: myCoachRepository`, `store: myCoach`,
  `changes: coachChanges`, `errorCenter`, `logger`, and `onOpenRequest: { [navigation] _ in
  navigation.showCoaches(.coaching) }`, so a tap on a requested half hour lands on the Coaching pane, where the
  requests stand first). The own coach reaches all four behind `any CoachProfileStore`, the booking writes
  behind `any BookingWriting`
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachProfileEditor`,
  `AppDependencies.makeCoachWizardModel`, `AppDependencies.makeCoachingDashboardViewModel`,
  `AppDependencies.makeCoachingScheduleViewModel`). Since slice Y5 (2026-12-07, reviews and notifications) the
  file also holds `makeCoachReviewViewModel(for: Booking) -> CoachReviewViewModel` (the review of one finished
  session, behind the prompt, "Rate" and "Write a review" alike: `booking`, `writer: bookingWriter`, `bookings:
  myBookings`, `logger`, the view model's default time format and clock; one per call, called by the content of
  the shell's review sheet in `MainTabView`, which is the one place a `CoachReviewSheet` is presented) and
  `wireBookingNotices()` (called once, by `finishWiring`: it sets `push.coordinator.bookingNotices =
  coaches.bookingNotices` and `groups.inbox.onLiveItem` to a closure that calls `recordChange()` on the
  coach-changes counter for an item with a `booking` payload and does nothing for any other; since 2026-12-08
  it also sets `profile.onRenamed` to a closure that holds `coaches.myCoach` alone and calls `markStale()`)
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachReviewViewModel`,
  `AppDependencies.wireBookingNotices`).
- `AttachmentDependencies` (`lily/App/AppDependencies+Chat.swift:AttachmentDependencies`): `cache: DiskAttachmentCache`,
  `loader: AttachmentLoader`, `uploader`, `preparer`. `PushDependencies` (`lily/App/AppDependencies+Push.swift:PushDependencies`):
  `registrar`, `devices`, `opener: EventOpener`, `coordinator: PushCoordinator` (the `TournamentOpener` is built in `init` for the coordinator alone).
  The coordinator's third opener, `bookingNotices`, is not an `init` parameter (2026-12-07): the coaches
  collaborators are built after the push ones, so `wireBookingNotices()` sets it.
- Static parsing and knobs: `apiBaseURL(from:logger:) -> URL`, `url(following:in:logger:) -> URL?`
  (`lily/App/AppDependencies+LaunchArguments.swift:AppDependencies.apiBaseURL`); `realtimeEndpoint(from:logger:) -> URL?`
  (`+Chat.swift`); `makeErrorCenter(arguments:logger:)`, `freezesAurora(arguments:logger:)` (`lily/App/AppDependencies+Knobs.swift`).
- Static store factories, each honouring `startsFresh`: `makeSessionStore` (`+Session.swift`, beside `startsFresh(arguments:logger:)`
  and the instance method `wireSessionExpiry(_ reporter: (any SessionExpiryReporter)?)`), `makeLanguageStore`
  (`+Localization.swift`), `makeCurrencyStore` (`+Currency.swift`), `makeEventFilterStore` (`+Events.swift`),
  `makeCoachFilterStore` (`+Coaches.swift`, 2026-12-06; `makeDefault` reaches both filter factories through
  `makeFilterStores`),
  `makeListSnapshotStore(arguments:startsFresh:directory:logger:)`; instance factories `makeShellSync()` (hands
  `ShellSync` the stores, `lists`, since 2026-12-01 `interestsPrompt` and, since 2026-12-06, `coaching:
  ShellSync.Coaching(bookings: myBookings, coach: myCoach)`) and
  `makeShellLists()` (`lily/App/AppDependencies+Shell.swift:AppDependencies.makeShellLists`; since 2026-12-06 it
  also hands `ShellLists` `coaches: makeCoachListViewModel(snapshots: listSnapshots)`, Find's list).
- View-model factories, one per screen: `makeEventListViewModel(scope:snapshots:)`, `makeLandingViewModel`, `makeEventDetailViewModel` (hands the detail
  `myGroups` and the group repository for its room seams, 2026-11-15), `makeEventLoaderViewModel(for:
  EventDestination)` (2026-11-15),
  `makeEditEventViewModel`, `makeCreateEventViewModel(onCreated:lockedGroup:)` (`+Events.swift`);
  `makeCreationWizardModel(seed:onCreatedEvent:onCreatedGroup:onCreatedTournament:)`
  (`lily/App/AppDependencies+Create.swift`, 2026-11-10; all three kinds since slice 3, 2026-11-11: builds
  `AppCreationWizardModel` — the file's typealias for
  `CreationWizardModel<CreateEventViewModel, CreateGroupViewModel, CreateTournamentViewModel>`, what call sites
  holding a model name — over `CreationWizardPolicy.opening(for:flags:hasEligibleGroups:)`
  (`.current` flags; the eligible-groups fact read once from `myGroups.eligibleForEvents`, so no walk ever
  follows a groups reload) and
  `CreationWizardFactories`, whose per-kind factories close over `makeCreateEventViewModel`,
  `makeCreateGroupViewModel` and `makeCreateTournamentViewModel` with the caller's created-callbacks and the seed's
  locked group — strong captures, the root outlives every wizard; call sites: Explore's `EventListView`, the group
  detail and, since 2026-11-14, `HomeView`'s per-segment create button); `makeDiscoverGroupsViewModel`,
  `makeGroupDetailViewModel`, `makeGroupLoaderViewModel`, `makeCreateGroupViewModel`, `makeEditGroupViewModel`, `makeMembersViewModel`,
  `makeInvitePeopleViewModel`, `makeTournamentInvitePeopleViewModel`, `makeEventInvitePeopleViewModel` (over
  `InviteTarget.event`, 2026-11-15), `makeReportViewModel` (`+Groups.swift`); `makeChatViewModel` (since
  2026-12-07 its `SystemRowLinks` also carries `coachChanges: coachChanges`, so a `booking_requested` row that
  arrives live in the chat on screen marks everything of coaches stale),
  `makeAttachmentComposer`, `makeChatHistoryClearer`, `preloadTopRooms()` (warms the Chats list's top rooms through
  `ChatCatchUp.preloadRooms` under `AppConfig.Chat.preloadedRoomCount` and `maxConcurrentCatchUps`, 2026-11-13),
  `myGroupsDidChange()`, `myGroupsDidLoad()` (`+Chat.swift`);
  `makeTournamentListViewModel(scope:snapshots:)`, `makeTournamentDetailViewModel`, `makeCreateTournamentViewModel`,
  `makeEditTournamentViewModel` (`+Tournaments.swift`; since 2026-11-29 every list the first builds — the two tab
  lists of `ShellLists`, Discover's and a group's segment alike — is handed
  `groups.tournamentPreloader`, and every detail the second builds `groups.tournamentDetails`, so all lists fill and
  all details read the one session cache); `makeInboxViewModel` (since 2026-12-07 it also passes
  `bookingNotices: bookingNotices`, where a booking notice's card leads), `makeUserProfileViewModel` (since
  2026-12-06 it
  passes `conversations: makeConversationStarter()` where it passed `myGroups`), `makeConversationStarter() -> any
  ConversationStarting` (`lily/App/AppDependencies+People.swift`, 2026-12-06: a `ConversationStarter` over
  `userRepository`, `myGroups`, `errorCenter` and `logger`, one per call, for a profile's "Message" and a coach's
  chat circle),
  `makeFeedbackViewModel`, `makeDisplayNameViewModel`, `makeAboutViewModel`, `makeInterestsViewModel` (2026-12-01:
  `InterestsViewModel` over `profile`, for the interests page and Profile's editor alike, one per presentation; its
  `onSaved` closure calls `recordChange()` on `eventChanges`, `groupChanges` and `tournamentChanges`),
  `makeDeleteAccountViewModel`,
  the group chat screens' four (`lily/App/AppDependencies+GroupChats.swift`, 2026-12-01):
  `makeNewGroupChatViewModel(onCreated:)` (over `groupChatRepository`, `groupRepository`, `identity` and
  `myGroups`; its `startRoom` is `chatHistory.startEmpty(groupID: chat.id, channelEpoch: chat.channelEpoch)`, so
  the room of a chat the create answered is cached empty and loaded; `onCreated` opens the chat, which is in Mine
  by then, on its empty state with no first page to wait for), `makeGroupChatInfoViewModel(for:context:)`
  (wraps `makeGroupDetailViewModel(for:context:)` and hands the realtime controller in as its `RoomEnding`),
  `makeAddGroupChatPeopleViewModel(for:onChange:)` and `makeRenameGroupChatViewModel(for:onChange:)`, and the
  invite link's two (2026-12-02): `makeGroupChatInviteLinkViewModel(for:)` (over `groupChatRepository` and
  `groups.pasteboard`) and `makeJoinGroupChatViewModel(for:onJoined:)` (over `groupChatRepository`, `identity` and
  `myGroups`, with `sessionController.restore()` as its session check; `onJoined` opens the chat, which is in Mine
  by then); `openingLaunchURL(from:) -> AppDependencies` hands `-open-url`'s value to `inviteLinks.receive(_:)`,
  `makeActivityViewModel` (2026-11-25, the history screen over the events and tournaments repositories),
  `makeNotificationsViewModel` (`+Push.swift`, 2026-11-26, over the registrar, `push.notificationPreferences` — one
  per-device mutes instance `PushDependencies` builds and hands the coordinator — and the coordinator as both
  `PushOptIn` and `PushSyncing`)
  (`+Inbox`, `+People`, `+Feedback`, `+Profile`; the last builds `DeleteAccountViewModel` over
  `meRepository` and `sessionController` as its `AccountDeletionSession`, 2026-11-07). The
  `+Groups`, `+Chat`, `+Push`, `+Inbox`, `+People`, `+GroupChats` (`groupChatRepository`, 2026-12-01) and `+Tournaments` extensions expose their stores and repositories as
  pass-throughs.
- `static func makeMock() -> AppDependencies` (`lily/App/AppDependencies+Mock.swift:AppDependencies.makeMock`):
  `Repositories.mock`, `MockAuthService(delay: .zero)` (its default `.succeed` behaviour; a failing or confirming mock is built through
  `makeDefault(arguments:)`), `MockLocationService()`, a `UserDefaults` suite named
  `AppConfig.Storage.previewSuitePrefix + UUID().uuidString`.

### Launch arguments honoured here

| Argument (`AppConfig.LaunchArguments`) | Effect | Read in |
|---|---|---|
| `-reset-session` | `startsFresh`: clears the session, language, currency, event-filter, coach-filter (2026-12-06) and list-snapshot stores | `makeDefault` |
| `-start-as-guest` | `store.save(.guest)` | `makeSessionStore` |
| `-app-language <code>` | `LanguageStore(launchChoice:)` | `makeLanguageStore` |
| `-mock-auth`, `-mock-auth-confirm`, `-mock-auth-fail` | `MockAuthService` with `.succeed`, `.requireConfirmation(code: AppConfig.Auth.mockConfirmationCode)`, `.fail(.network)` | `mockAuthBehavior(from:)` |
| `-mock-user-id <sub>` | the mock sign-in's user id (mock auth only) | `makeAuthService` |
| `-mock-location` | `MockLocationService` and `MockGeocodingService` (deterministic geocoding) | `makeLocationService`, `makeGeocoder` |
| `-mock-events` | `Repositories.mock` and `NoOpListSnapshotStore` | `makeRepositories`, `makeListSnapshotStore` |
| `-mock-events-fail`, `-mock-chat-replies`, `-mock-attachment-picker`, `-system-push`, `-mock-deleted-user`, `-mock-interests` | knobs of `Repositories.mock` (`-mock-interests`, 2026-12-01: the mock profile starts without an answer about interests, so the interests page is due after a registration; 2026-12-02: an account that signs in is not asked) | `makeRepositories` |
| `-mock-coach` | a knob of `Repositories.mock` (2026-12-06): the mock caller is a coach with two requests waiting and a confirmed session and, since 2026-12-08, an account that starts under a name of its own (`MockCoachOptions.callerName`); without `-mock-events` it does nothing | `MockCoachOptions.init(arguments:logger:)`, called by `makeRepositories` (read in `makeRepositories` itself until 2026-12-07) |
| `-mock-review-prompt` | a knob of `Repositories.mock` (2026-12-07, slice Y5): the review prompt is raised over the shell in a mock run, which otherwise raises none; without `-mock-events` it does nothing, since against the backend the prompt is always on | `MockCoachOptions.init(arguments:logger:)`, called by `makeRepositories` |
| `-api-base-url <url>` | replaces `AppConfig.API.baseURL` | `apiBaseURL(from:logger:)` |
| `-realtime-endpoint <url>` | `RemoteRealtimeEndpointProvider(override:)` | `realtimeEndpoint(from:logger:)` |
| `-hold-popups` | `ErrorCenter(autoDismissDelay: nil)` | `makeErrorCenter` |
| `-open-url <url>` | `inviteLinks.receive(url)`: a group chat invite link waits for its sheet; any other URL is ignored (2026-12-02) | `openingLaunchURL(from:)` |
| `-freeze-aurora` | `freezesAurora`, published as `\.auroraFrozen` | `freezesAurora(arguments:logger:)` |

## Invariants

- No `#if DEBUG` appears in this directory; launch arguments reach the root only through `makeDefault`'s default
  parameter `AppConfig.LaunchArguments.isHonored ? CommandLine.arguments : []`, so a release build composes from an
  empty list; `ProcessInfo` is never read (`lily/App/AppDependencies.swift:AppDependencies.makeDefault`).
- `-reset-session` is judged once as `startsFresh` and passed to the five store factories (the filters' one,
  `makeFilterStores`, builds Explore's and, since 2026-12-06, Find's); `init` given nil `language`
  or `currency` builds them without launch arguments (`makeLanguageStore(arguments: [], startsFresh: false, ...)`,
  `makeCurrencyStore(startsFresh: false, ...)`). `identity.session = sessionController` is set before
  `GroupDependencies` is built, since the stores read the caller for their starting snapshot
  (`lily/App/AppDependencies.swift:AppDependencies.init`, `lily/App/AppDependencies+Groups.swift:GroupDependencies.init`).
- `finishWiring` sets `navigation.selectedTab = AppNavigation.startTab(for: sessionController.state)` from the cached
  state, then registers observers in the order `groups.sessionObservers`, `coaches.sessionObservers` (2026-12-06:
  the caller's bookings and their own coach; since 2026-12-07, slice Y5, the review prompt after them, whose
  `sessionDidEnd()` takes the review sheet down; since 2026-12-10 the coaches' fetch-ahead and cache, which
  drop what is out and what is held), `navigation`, `inviteLinks`
  (2026-12-02), `push.coordinator`, the
  recorder, `profile`, `interestsPrompt` (2026-12-01), `lists`, `listSnapshots`: the loader drains its downloads before the cache sweeps, the
  recorder flushes before the session ends, the snapshots clear last (the interests prompt's pending flag goes with
  them: its own `sessionDidEnd()` writes nothing; so does what the review prompt asked about, kept there per
  user); then, since 2026-12-07, `wireBookingNotices()` (the lazy `coaches` exist by then: the observers' line
  built them); then `wireSessionExpiry(expiry)` sets the
  reporter's `onSessionExpired` to a closure that holds the controller weakly (the controller owns the service that
  fires it) (`lily/App/AppDependencies.swift:AppDependencies.finishWiring`,
  `lily/App/AppDependencies+Session.swift:AppDependencies.wireSessionExpiry`).
- The data layer is one set, all remote or all in-memory, so a mock run never posts a statistic or registers a
  device: `Repositories.mock` uses `NoOpInteractionRecorder()` and `MockPushRegistrar` unless `-system-push`
  (`lily/App/AppDependencies+Repositories.swift:Repositories.mock`); `-mock-events` forces `NoOpListSnapshotStore()`
  (`lily/App/AppDependencies+Shell.swift:AppDependencies.makeListSnapshotStore`); the mock group set shares one
  `MockGroupRepository`, `MockTournamentRepository`, `MockRealtimeTransport` and `MockAttachmentStore`, and production
  binds `AppSyncRealtimeTransport` over `URLSessionEventsSocket`, its tokens the same `AuthTokenProvider` the API
  client sends (`lily/App/AppDependencies+Groups.swift:GroupRepositories.mock`, `GroupRepositories.remote`);
  `Repositories.mock` builds the event and profile mocks first and hands them to `GroupRepositories.mock(identity:logger:events:profiles:...)`,
  whose `MockUserRepository` reads them for a profile's shared games and the caller's own bio; the group chat mock
  is handed the same `MockGroupRepository` and makes its chats there (2026-12-01,
  `lily/App/AppDependencies+GroupMocks.swift:GroupRepositories.mock`).
- One mock coaches world per mock run (2026-12-07, slice Y5): `Repositories.mock` builds the one
  `MockCoachRepository` before the group set, since the inbox, chat and moderation mocks answer from it, and the
  same instance stands behind the three coach boundaries (`CoachRepositories.mock(world:raisesReviewPrompt:)`).
  So what one screen writes the others show: a session asked for through the booking writer is a
  `booking_requested` row of the conversation with that coach when the chat mock next reads it, and a report of a
  review is judged against the reviews the world holds (`.reviewNotFound` for one that is gone). The inbox's
  booking notices are the exception: they are written once, from the world's coaches and bookings as it starts
  (`coaching.storedCoaches`, `coaching.storedBookings`, `coaching.now()`), so a booking made later in the run adds
  none. `GroupRepositories.mock` called without `coaching:` (its default `nil`) builds an inbox with no booking
  notice, a chat mock that adds no request row and a moderation mock that takes every review as there
  (`lily/App/AppDependencies+Repositories.swift:Repositories.mock`,
  `lily/App/AppDependencies+GroupMocks.swift:GroupRepositories.bookingNotices`,
  `lily/App/AppDependencies+Coaches.swift:CoachRepositories.mock`).
- The review prompt is raised by itself against the backend always and in a mock run only on request
  (2026-12-07): `CoachRepositories.raisesReviewPrompt` defaults to true and `remote(client:)` leaves it;
  `mock(world:raisesReviewPrompt:)` defaults it to false and `Repositories.mock` passes
  `MockCoachOptions.raisesReviewPrompt`, true only under `-mock-review-prompt`. So `makeMock()` and every mock
  launch without the argument meet no sheet over the shell, whatever the mock bookings hold; "Rate" and "Write a
  review" open the sheet either way (`ReviewPrompt.open` does not read the switch). `CoachDependencies.init`
  hands `ReviewPrompt(raisesPrompt:)` the value and `navigation.shows(.coaches)` together, so a build whose shell
  draws no Coaches tab raises none against the backend either, and is the one place that names the concrete
  `WindowPresentationProbe`; the prompt reads the caller's bookings behind `any BookingsStore`. The same `init`
  sets `navigation.lowersReviewSheet` to a closure that holds the prompt alone and calls `lower()`, so
  `AppNavigation.lowerShellSheets()` takes the review sheet down with the profile sheet (the session stays
  asked about); until it is set the hook is an empty closure, so a navigation built without the root lowers the
  profile sheet only. Under
  `-mock-events` the snapshot store is `NoOpListSnapshotStore()`, so a mock run keeps no list of what was asked
  about: what holds a second prompt back there is `heldBack` alone, which lasts the signed-in session
  (`ReviewPrompt.sessionDidEnd` empties it), not the launch
  (`lily/App/AppDependencies+Coaches.swift:CoachRepositories.raisesReviewPrompt`,
  `lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`).
- A notice about a booking reaches one opener whichever way it arrived (2026-12-07): `coaches.bookingNotices`,
  one `BookingNoticeOpener` over `myCoach`, the coach-changes counter and `navigation`, is what
  `makeInboxViewModel()` hands the inbox (`bookingNotices: bookingNotices`), what `wireBookingNotices()` sets on
  the push coordinator for a tapped notification, and what the request card of a conversation calls through
  `dependencies.bookingNotices` (`lily/Features/Chat/Views/ChatRowView.swift`); screens see it as `any
  BookingNoticeOpening`. The inbox store's `onLiveItem` closure captures the `ChangeTracker` alone, not the
  root, and bumps it only for an item whose `booking` is set, so a live invite or game reminder leaves the
  coaches lists as they are. `PushCoordinator.bookingNotices` is optional and set before `init` returns
  (`finishWiring`), so no tap is handled without it
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`,
  `lily/App/AppDependencies+Inbox.swift:AppDependencies.makeInboxViewModel`).
- A coach is listed under the account's name, and the root is where the two meet (2026-12-08). The coach
  profile editor is handed the `ProfileStore` as `any DisplayNaming`, never the profile repository, so the name
  has one writer and the profile, its snapshot and the editor agree. The other way, `wireBookingNotices()` sets
  `profile.onRenamed`: a rename that landed, on Profile or through the editor, calls `myCoach.markStale()`,
  which counts a change against the own-coach store's own counter when the caller is a coach and does nothing
  when they are none; it reads nothing and leaves the coach-changes counter the lists reload on as it is. The
  profile store calls it only while the caller who renamed is still the caller, so an answer that arrives
  after a sign-out marks nobody's coach stale
  (`lily/Features/Profile/State/ProfileStore.swift:ProfileStore.rename`). The closure captures the store, not
  the root. `ProfileStore.onRenamed` is `nil` until `finishWiring` ran, so a `ProfileStore` built outside the
  root tells nobody
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`,
  `AppDependencies.makeCoachProfileEditor`, `lily/Features/Coaches/State/MyCoachStore.swift:markStale`).
- The mock keeps the backend's rule about that name (2026-12-08): `Repositories.mock` builds the profile mock
  before the coaches world and hands it over, and the world refuses a save of the caller's coach with
  `.displayNameRequired` while the mock profile's name is the backend's default, and stores the coach under the
  profile's name otherwise. A plain mock caller therefore starts under the default and is asked for a name on
  the way to becoming a coach; under `-mock-coach` the profile mock starts under `MockCoachOptions.callerName`,
  the name the fixture coach of the caller carries, so that coach's edits save
  (`lily/App/AppDependencies+Repositories.swift:Repositories.mock`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:callerName`).
- Mock-auth precedence is `-mock-auth-fail`, `-mock-auth-confirm`, then `-mock-auth`; `-mock-user-id` counts only with
  mock auth; Cognito doubles as `AuthTokenProvider`, the mock yields `tokenProvider: nil`
  (`lily/App/AppDependencies+Repositories.swift:AppDependencies.makeAuthService`). A URL argument is honoured only when `URL(string:)`
  has a non-nil `scheme` and `host()` (`lily/App/AppDependencies+LaunchArguments.swift:AppDependencies.url(following:in:logger:)`).
- Only `scope == .upcoming` loads the persisted `EventFilter`; other scopes start from `.everything` with
  `NoOpEventFilterStore()` (`lily/App/AppDependencies+Events.swift:AppDependencies.makeEventListViewModel`). Explore's
  carousels are muted: `discover.reportsSearchFailures = false`, `exploreTournaments.reportsFailures = false`
  (`lily/App/AppDependencies+Shell.swift:AppDependencies.makeShellLists`).
- `AppRootView` builds the shell once under the landing, keyed by `navigation.shellGeneration`; the landing is keyed
  by `language.language`; one `sync.run`
  per `SyncKey` (`lily/App/AppRootView.swift:AppRootView.body`, `AppRootView.SyncKey`).
  The interests page (2026-12-01) is drawn in the same `ZStack`, over the shell, never
  presented: a cover on the root would compete with whatever sheet the sign-in was started from and UIKit drops the
  second presentation. It shows only while `showsShell && interestsPrompt.isDue`, so a sign-out takes it away with
  the session and so does an answer saved anywhere (`isDue` reads the profile store); the shell's tabs hold nothing
  under it (`MainTabView.showsContent`), as under the landing, since nothing is presented over the shell and it has
  to leave the accessibility tree by itself (`accessibilityHidden` on the shell left its bars' buttons reachable);
  its failures reach the root's `.errorPopup`, which draws above it; and when it goes, however it went, the root
  calls `sync.interestsDidSettle(active: scenePhase != .background)`
  (`lily/App/AppRootView.swift:AppRootView.showsInterests`, `AppRootView.body`).
  A user who just registered on the landing stays on it until their interests check has answered (2026-12-02: the
  prompt holds the landing for a new account only; an account that existed goes straight to the shell): the root's
  `showsShell` is the session's `showsShell` and not `interestsPrompt.holdsLanding`, so what follows the landing is
  the page or the shell, never the shell and then the page (the shell shown for the length of the read was long
  enough for Explore to raise the position alert, which then sat on the page). The landing stays mounted meanwhile
  and takes no touches and no assistive activation (`.allowsHitTesting(!session.state.isSignedIn)`,
  `.accessibilityHidden(session.state.isSignedIn)`); the prompt bounds the hold by
  `AppConfig.Interests.entryCheckDeadline`, and a guest who registers or signs in inside the shell is never held
  (`lily/App/AppRootView.swift:AppRootView.showsShell`,
  `lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt.sessionDidSignIn`).
  The landing covers the shell before a sign-out ends the session (2026-12-04). It is drawn while `showsLanding`,
  `!showsShell || navigation.isLeavingShell`, and the root's cross-fade is `.animation(.smooth(duration:
  DesignTokens.Duration.landingFade), value: showsLanding)` (0.6 s; keyed on `showsShell` with `Duration.slow`
  before). `MainTabView` is still handed `showsShell && !showsInterests`, so while `isLeavingShell` is set the
  shell keeps its content and the landing fades in over it as it stands; the session ends once it is covered
  (`AppNavigation.leaveShell()`, `docs/egm/lily/Core/Navigation/EGM.md`), and only then do the tabs empty and
  `shellGeneration` rebuild the shell, out of sight. Ended in view, the shell emptied in one frame under a landing
  that had only begun to fade in. Until the session has ended the covering landing takes no touches and no
  assistive activation, by the same two modifiers as above (the user is still signed in). So that those touches
  do not fall through to a shell that keeps its content and a valid token (a tab, the profile corner, the map
  panel's Join), `MainTabView` wears `.allowsHitTesting(!navigation.isLeavingShell)`: a shell on its way out
  keeps its content, not its touches
  (`lily/App/AppRootView.swift:AppRootView.showsLanding`, `AppRootView.body`).
  The root is the one place `motionProvider()` and `layoutModeProvider()` are applied; the layout provider sits inside
  the sheet modifier, the motion provider outside it (`lily/App/AppRootView.swift:AppRootView.body`).
- The root wears `inviteLinkSheets(dependencies:)` (2026-12-02) directly on its `ZStack`, under the locale, the
  frozen-aurora flag and the layout provider, so the sign-in and join sheets a group chat invite link asks for read
  all three; the modifier owns `.onOpenURL`, `.onContinueUserActivity(NSUserActivityTypeBrowsingWeb)` and both
  sheets, the root only mounts it. There is no custom URL scheme: any app could claim one and take the token
  (`lily/App/AppRootView.swift:AppRootView.body`,
  `lily/Features/GroupChats/Views/InviteLinkPresenter.swift:View.inviteLinkSheets(dependencies:)`).
- `makeDefault` ends in `.openingLaunchURL(from: arguments)`: a release build's argument list is empty, so the link
  can only arrive as a universal link there (`lily/App/AppDependencies+GroupChats.swift:AppDependencies.openingLaunchURL(from:)`).
- Every shell command is a no-op outside the shell and, since 2026-12-01, while the interests prompt covers it
  (`!dependencies.interestsPrompt.coversShell`: under the page, where a wizard asked for would pop up the moment
  it closes, and on the landing held for a registration's check) and, since 2026-12-04, while the shell is on its
  way out under the landing (`!navigation.isLeavingShell`: a shortcut is no more to reach it than a touch), and
  the group and tournament commands exist only under their
  feature flags (`lily/App/ShellCommands.swift:ShellCommands.inShell`); both notification-center callbacks are
  `nonisolated` and only a `PushTap` crosses to the main actor (`lily/App/LilyAppDelegate.swift:LilyAppDelegate`);
  one `AppDependencies` per process (`lily/App/LilyApp.swift:LilyApp`).

## Side Effects

- Process-wide: `UNUserNotificationCenter.current().delegate = self` and `LaunchAnimations.freeze()` at launch
  (`lily/App/LilyAppDelegate.swift:LilyAppDelegate.application(_:didFinishLaunchingWithOptions:)`);
  `LaunchAnimations.resumeAfterFirstFrame()` on the root's `onAppear` (`lily/App/AppRootView.swift:AppRootView.body`);
  `AppLocale.set` handed to `LanguageStore` moves the process-wide locale (`AppDependencies.makeDefault`).
- Push: token, failure and tap go to the singleton `PushEventRelay.shared` (`lily/App/LilyAppDelegate.swift`); no
  `registerForRemoteNotifications` call is in this directory.
- Scene phase: `.background` runs `Task { await dependencies.interactionRecorder.flush() }`; `.task` runs
  `sync.restore()` and, per `SyncKey`, `sync.run(active:user:)`; a change of `myGroups.groups` calls
  `realtime.syncRooms()` and a bump of `myGroups.loadVersion` (a load, never a local change) calls
  `unreadCenter.apply(groups:)`; `showsInterests` turning false spawns
  `Task { await sync.interestsDidSettle(active: scenePhase != .background) }`
  (Explore's loads and the notification permission offer the sync held back while the page was due, 2026-12-01;
  nothing starts in the background)
  (`lily/App/AppRootView.swift:AppRootView.body`, `lily/App/AppDependencies+Chat.swift`).
- Network clients: one `URLSessionAPIClient` (`lily/App/AppDependencies+Repositories.swift:Repositories.remote`);
  `URLSession(configuration: .default)`, `URLSessionAttachmentUploader`, `DeviceMediaPreparer`
  (`lily/App/AppDependencies+Groups.swift:GroupRepositories.remote`); the mock set registers
  `MockAttachmentURLProtocol.serve(_:)` (`GroupRepositories.mock`).
- Disk: `DiskAttachmentCache(logger:)` (`lily/App/AppDependencies+Chat.swift:AttachmentDependencies.init`);
  `FileListSnapshotStore(directory: FileListSnapshotStore.defaultDirectory, logger:)` under Caches, `clear()` when
  `startsFresh` (`lily/App/AppDependencies+Shell.swift:AppDependencies.makeListSnapshotStore`). Since 2026-12-07
  `CoachDependencies.init` hands that store to `ReviewPrompt` as well as to `MyCoachStore`: the prompt keeps the
  sessions it asked about there, per user, under `AppConfig.Lists.askedReviewsSnapshot`
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`).
- `UserDefaults`: `UserDefaultsSessionStore.clear()` when fresh and `save(.guest)` under `-start-as-guest`
  (`lily/App/AppDependencies+Session.swift:AppDependencies.makeSessionStore`); the language, currency and event-filter
  stores `clear()` when fresh (`+Localization.swift`, `+Currency.swift`, `+Events.swift`), as does the coach-filter
  store since 2026-12-06 (`+Coaches.swift`); `makeMock` creates a new suite per call.
- State: `finishWiring` sets `navigation.selectedTab`, registers observers on `sessionController` and sets the expiry
  reporter's hook, which spawns `Task { await controller?.endExpiredSession() }` over a weak controller when the pool
  refuses to refresh the token (`lily/App/AppDependencies+Session.swift`); since 2026-12-07 it also runs
  `wireBookingNotices()`, which writes `push.coordinator.bookingNotices`, `groups.inbox.onLiveItem` and, since
  2026-12-08, `profile.onRenamed`, after
  which every booking notice that arrives live in the inbox bumps the coach-changes `ChangeTracker`, so
  whatever reloads on that counter (the caller's bookings, Find, a coach's page and its reviews,
  the Coaching pane) is stale and reads again; the caller's own coach was among them until 2026-12-08 and is
  judged against a counter of its own since, which a rename of the profile bumps for a caller who is a coach
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`); building the lazy `coaches`
  on the observers' line writes `navigation.lowersReviewSheet` (`CoachDependencies.init`, 2026-12-07);
  `makeShellLists`
  mutates the new view models' failure-reporting flags; a saved interests choice bumps the event, group and
  tournament `ChangeTracker`s, so every list of the three reloads into the backend's new order
  (`lily/App/AppDependencies+Profile.swift:AppDependencies.makeInterestsViewModel`).
- Logging through `OSLogLogger()`: `.auth` for `-reset-session`, mock auth, the mock user id and guest mode;
  `.events`, `.chat`, `.push`, `.groups` and `.auth` for each mock knob (`AppDependencies.makeRepositories`; the
  `.auth` info line is `-mock-interests`' "Launch argument left the mock profile's interests unanswered", the
  `.coaches` one `-mock-coach`'s "Launch argument made the mock caller a coach", joined 2026-12-07 by
  `-mock-review-prompt`'s "Launch argument asked for the review prompt over the shell"; both `.coaches` lines
  are written by `MockCoachOptions.init(arguments:logger:)`, which `makeRepositories` calls for a mock run
  alone, `lily/App/AppDependencies+Coaches.swift:MockCoachOptions`); `.network` for a
  base-URL override or a malformed URL; `.chat` for a realtime-endpoint override; `.localization` for the language
  argument; `.ui` for `-hold-popups` and `-freeze-aurora` (`lily/App/AppDependencies+Knobs.swift`).

## Verification

- Run: `./scripts/ci.sh unit` (the suites for this directory are `lilyTests/App/AppDependencies*Tests.swift` and `lilyTests/App/PrivacyManifestTests.swift`, which pins `lily/PrivacyInfo.xcprivacy` from the bundle; the group chat wiring is `AppDependenciesGroupChatTests`: `mockEventsSelectTheMockRepositoryAndTheDefaultTheRemoteOne`, `aChatMadeInTheMockLivesInMineUntilItsOwnerDeletesIt`, `leavingTheFixtureChatTakesItOutOfMine`). The new chat's `startRoom` closure has no suite of its own under `lilyTests/App`; its two halves are pinned under `lilyTests/GroupChats`: when it is called by `NewGroupChatViewModelTests` (`submitCreatesTheChatPutsItInMineAndHandsItOn`, `aCreateAnsweredAfterAnUnknownOutcomeStartsNoEmptyRoom`), what `startEmpty` stores by `GroupChatRoomTests` (`aNewChatsRoomStartsEmptyAndLoaded`).
- Coaches (2026-12-06): `lilyTests/App/AppDependenciesCoachTests.swift`
  (`mockEventsSelectOneMockWorldAndTheDefaultTheRemoteRepositories`,
  `theMockCallerIsACoachOnlyWithTheLaunchArgument`, `theStoresAndTheWriterWorkOnOneWorld`,
  `theCoachesPeopleHaveProfilesAndConversations`, `signingOutClearsTheCoachStores` and, with slice Y2,
  `findsListIsTheShellsAndTheirPageFeedsIt` — Find's list is `lists.coaches`, a page built by the factory shows
  the first reviews and hands on to the list of all of them — and
  `findsFilterComesBackBetweenLaunchesAndAResetForgetsIt` — a stored filter is Find's on the next launch, a
  change is stored, `-reset-session` forgets it, and `makeMock` keeps a `NoOpCoachFilterStore`). With slice Y3
  (2026-12-07), in the same suite: `aRequestFromTheSchedulePageLandsOnMySessions`, the two factories over the
  mock world. A start chosen on a mock coach's grid (`makeCoachScheduleViewModel(for:)`) and asked for lands
  on the Coaches tab with the stack emptied and `coachesSegment` at `.mySessions`; the request waits in the
  agenda of `makeMySessionsViewModel()`; a schedule page opened again no longer offers the start; and withdrawing
  the request moves it among the called-off ones (`agenda.calledOff`, cancelled). With slice Y4 (2026-12-07), in
  the same suite:
  `becomingACoachLandsOnTheCoachingPane` (a draft filled in `makeCoachWizardModel()`'s editor and submitted over
  the mock is stored as the caller's coach, under the caller's id; the caller lands on the Coaches tab with the
  stack emptied and `coachesSegment` at `.coaching`, and no error is reported) and
  `theMockCoachsPaneListsTheRequestsAndAnApprovalMovesOne` (under `-mock-coach`,
  `makeCoachingDashboardViewModel()` lists the mock world's two requests and its agreed session, and an approval
  moves a request among the agreed ones). `makeCoachingScheduleViewModel()` and a stored coach's
  `makeCoachProfileEditor()` have no test under `lilyTests/App`: their view models are pinned under
  `lilyTests/Coaches` over `lilyTests/Support/CoachingHarness.swift`. With the first frame of a coach's page
  (2026-12-10), in the same suite: `theCoachCacheIsFilledByFindAndTheFetchAheadAndEmptiedWithTheSession`, the
  cache and the fetch-ahead as wired. After Find's load `coachCache` holds every listed coach (`cache:` of
  `makeCoachListViewModel`); a page of `makeCoachPageViewModel(for:)` made by id alone draws one of them
  (`cache:` there); with the booked coaches removed from the cache the page has none, and
  `makeMySessionsViewModel().preloadCoaches()` brings both back (`preloader:` there), the open page drawing
  its coach again; `coaches.sessionObservers` holds the preloader by identity; and a sign-out leaves the cache
  without any of the mock coaches. The preloader's own end of session is pinned in
  `lilyTests/Coaches/CoachPreloaderTests.swift`, not through the root.
- Reviews and booking notices (2026-12-07, slice Y5): `lilyTests/App/AppDependenciesCoachNoticeTests.swift`, on
  the mock world through the root. `theMockRaisesThePromptOnlyWhenAskedTo`: a plain mock run has a session to
  review and no prompt candidate, one launched with `-mock-review-prompt` has it, and `makeDefault(arguments: [])`
  keeps `coachRepositories.raisesReviewPrompt` true. `aReviewPostedThroughTheSheetShowsOnTheCoachsPage`:
  `reviewPrompt.open` presents the session, a review posted through `makeCoachReviewViewModel(for:)` moves the
  rating on the page of `makeCoachPageViewModel(for:)`, leaves it no `sessionToReview` and shows in the list of
  `makeCoachReviewsViewModel(for:)` after `refreshIfStale()`. `aReviewIsReportedThroughTheExistingFlow`: a
  report of a review the world holds is filed, one of a review that is gone reports `.reviewNotFound` (the
  moderation mock reading the coaches world). `theInboxNoticesOpenTheirPanes`: under `-mock-coach` the inbox
  holds the five booking kinds, and `makeInboxViewModel()`'s `openBooking(for:)` lands a coach's notice on
  Coaching and a booker's on My sessions, bumping the coach-changes counter.
  `aLiveBookingNoticeMarksTheCoachesListsStale`: `inbox.apply` of a booking notice bumps the counter by one, of
  a reminder by none (`wireBookingNotices()`'s closure).
  `aConversationCarriesTheRequestAndANotificationOpensItsPane`: the conversation with a coach carries the
  world's requests as rows in time order, a request made through `bookingWriter` joins it once, and
  `pushCoordinator.handleTap(.booking(id:role:))` lands on the Coaches tab's My sessions (the opener set on the
  coordinator). In `lilyTests/App/AppDependenciesInboxTests.swift`, `theInboxClearsOnSignOut` and
  `theMockInboxWorksThroughTheFactories` count nine items in a plain mock inbox (five fixtures and four booking
  notices), and the second pins the four notices as its oldest items, the event invite staying the newest.
  `MockCoachOptions`' two log lines and the order of `wireBookingNotices()`
  in `finishWiring` have no test of their own. The rules behind the wiring are pinned where they live:
  `lilyTests/Coaches/ReviewPromptTests.swift`, `lilyTests/Coaches/BookingNoticeTests.swift`,
  `lilyTests/Push/BookingPushTests.swift`, `lilyTests/Chat/BookingRequestRowTests.swift`. UI, over the same
  wiring: `lilyUITests/LilyCoachReviewTests.swift` (`-mock-review-prompt` raises the sheet after sign-in; under
  `-mock-coach` the request's inbox card and the conversation's request card both land on Coaching).
- A coach's name (2026-12-08): `lilyTests/Coaches/CoachNameTests.swift`, suite `MockCoachNameTests`, four of
  its five cases on the mock world through the root. `theMockCallerWhoIsACoachHasAName`: under `-mock-coach`
  the profile's `chosenName` is `Groups.Create.mockOwnerName`, and a stored coach's `makeCoachProfileEditor()`
  has no issue and saves an edit with no error reported. `theFlowNamesTheAccountAndListsTheCoachUnderIt`: a
  plain mock caller starts under the default name with an empty name field in `makeCoachWizardModel()`'s editor
  and no way past the about step; the name typed becomes the profile's, the coach is stored and listed under it
  and the flow lands on Coaching. `aNameTheBackendNoLongerHoldsIsAskedForAgain`: with the mock profile set back
  to the default behind the store, the flow's save is refused with `.displayNameRequired`, the flow stands on
  the about step, the caller is no coach, and the profile reads the default name.
  `aRenameOnProfileReachesTheOwnCoachStore`: under `-mock-coach` `profile.onRenamed` is set, a rename calls it
  once, and the coach-changes counter stays at zero.
  `theMockRefusesACoachForAnAccountUnderTheDefaultName` builds the world and the profile mock without the root:
  a save is refused for the default name and stored, and listed, under a chosen one.
  `MockCoachOptions.callerName` has no test by name, and none through the root holds that the own-coach store
  reads again after the rename: what `markStale()` does is pinned on the store,
  `MyCoachStoreFreshnessTests.aChangeMadeElsewhereToTheCallersCoachIsReadAtTheNextOccasion`
  (`lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`), and who is told of a rename on the profile store,
  `ProfileNameTests.aRenameThatLandedTellsItsListenerOnceAndNobodyForAPreviousCaller`
  (`lilyTests/Profile/ProfileNameTests.swift`). UI, over the same wiring:
  `LilyCoachingTests.testBecomingACoachLandsOnCoaching` (`lilyUITests/LilyCoachingTests.swift`) types the name
  on the about step of a plain mock run.
- The Coaches stack and the shell's two sheets (2026-12-07, the review-fix pass), through the root in
  `lilyTests/Navigation/AppNavigationCoachesTests.swift`: `theCoachingPanesChatIsPushedOnThePath` (the chat that
  `makeCoachingDashboardViewModel()`'s pane opens is one entry on `coachesPath`, and a notice's landing empties
  it) and `aReviewThatIsUpGoesDownForAScreenShownUnderIt` (a review opened through `reviewPrompt` is down after
  `navigation.openFromNotification`, the hook `CoachDependencies.init` sets). The `navigation.shows(.coaches)`
  term of `raisesPrompt:` has no test through the root; `lilyTests/Coaches/CoachesFlagTests.swift` pins what a
  navigation built without the tab does.
- Invite links (2026-12-02): `AppDependenciesInviteLinkTests` in `lilyTests/App/AppDependenciesGroupChatTests.swift`
  (`openURLKeepsAnInviteLinkAndIgnoresAnythingElse`, `theLinkWaitsThroughASignInAndGoesWithTheSession`,
  `aLinkToTheFixtureChatJoinsItAndOpensIt`, `theOwnersLinkSheetReadsAndResetsTheLink`); the root's two sheets are
  walked by `lilyUITests/LilyGroupChatTests+Invites.swift`.
