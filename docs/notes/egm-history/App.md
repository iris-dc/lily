> History, not a contract: the contract of `lily/App` as it stood on 2026-12-26, an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/App/EGM.md` (in parts, indexed there).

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
preview root `makeMock`, one
`make*ViewModel` factory per screen and, since 2026-12-11 (Phase 2), `receiveLink(_:)`, which hands a link the app
was opened with to the two link routers in turn (since 2026-12-18 once the launch's session check has settled,
through `openLink(_:)`; see that date at the end of each section). Since 2026-12-12 (Phase 3) four more extension files hold what
the page of a session's new time, the notes' sheet, a conversation's booking cards and the coach's side of the
Coaches tab take from the root (`+NewTime`, `+SessionNotes`, `+BookingSide`, `+CoachingPane`), and the booking
writer every screen is handed is a `CoachSideBookingWriter` over the one `BookingWriter`, so what a write answers
for the caller as a coach reaches the Coaching pane at once. Since 2026-12-12 (Phase 4, session packs) the
coaches have a fourth boundary (`CoachRepositories.packs`, the remote `RemotePackRepository` or the one mock
world), a helper struct `PackDependencies` holds the packs boundary, the caller's packs and the pack writes as
one more lazy stored property (`packs`), and three more extension files hold what the screens take: `+Packs`
(the struct and its pass-throughs), `+PlayerPacks` (the request sheet's model, the request ids the device
keeps, "My packs", My sessions' refresh) and `+PackNotices` (where a notice about a pack leads). The caller's
packs are one `MyPacksStore`, built by `CoachDependencies` so that the one `BookingWriter` moves a pack's count
with each session it writes, and held again by `PackDependencies` for the pack writer. Every literal read here
is declared in [Config](../Config/EGM.md).

Since 2026-12-15/16 (the improvements round; the owner: "When I book a session and press 'Done' it teleports me
to the 'My sessions' window instead of smoothly hiding the panel") the root also builds the two hosts of the
Coaches tab's request sheets, one for a session's request and one for "Get a pack"
(`AppDependencies+CoachRequest.swift`, new). `CoachDependencies` holds them, the navigation lowers them with
the shell's sheets, and each leads a request that went through on to My sessions: under its own sheet by the
landing that lowers nothing, or, with no sheet of its own up, by the landing every other route makes. The
schedule page's and the pack request's view models are handed their host in place of a closure that landed.

Since 2026-12-18 (the fix wave before `staging` was merged into `main`) the root also hands every screen whose
answer opens another the one check for it (`places`, `AppDependencies+Places.swift`, new), counts the app's
stays in the foreground for the screens that write on a copy (`stays`, told by `AppRootView`), keeps Home's
reads in a task of their own (`homeLoads`), and opens a link or a tapped notification only once the launch's
session check has settled.

Since 2026-12-19 the root also wires iskra Premium (`AppDependencies+Premium.swift`, new): the backend and the
App Store as one more pair of the data layer (`PremiumWiring`, with the scene a mock run starts in), the caller's
store, welcome offer and Home card built once (`PremiumDependencies`, the lazy `premium`), the offer's view model
and the three doors other screens take (`shellPremium`, `premiumDeletionNote`, `openPremiumFromProfile()`).
`AppRootView` draws the welcome offer over the shell after the interests page.

Since 2026-12-22 the root also wires photos (`AppDependencies+Photos.swift` and `AppDependencies+CoachPhotos.swift`,
new; the shared machinery is [`../Core/Media/EGM.md`](../Core/Media/EGM.md)): the bucket and the network, or the mock
world's one bucket in memory, as one more part of the data layer (`PhotoWiring`); the loader every photo is drawn
through with the way a picked one is prepared and sent (`PhotoDependencies`, the stored `photos`); the model of the
caller's photo page, the model of the caller's coach's photos, kept for the app's lifetime, and one more for the
become-a-coach flow; and whether the backend takes photos at all (`offersPhotos`). `AppRootView` puts the loader in
the environment.

Since 2026-12-23 the app as the unit tests' host stands empty. `lilyTests` runs inside `lily.app`, and until then
the host built the real root beside the suites: it restored the session, ran `ShellSync` and, with the local
scheme's `-api-base-url`, read three lists from production and sent it a device `DELETE` on every unit run. In a
process XCTest loaded a test bundle into (`AppConfig.TestHost.isHosting()`), `LilyApp` now builds no
`AppDependencies` and shows a clear view in its one window scene, which the hosted suites stand their own windows
in; the app a UI test or a person launches is untouched.

## Interface

- `LilyApp` (`lily/App/LilyApp.swift:LilyApp`): `@main struct LilyApp: App`; `@UIApplicationDelegateAdaptor(LilyAppDelegate.self)`;
  `private let dependencies = AppDependencies.makeDefault()`; body `WindowGroup { AppRootView(dependencies:).tint(Color.lilyAccent) }`
  with `.commands { ShellCommands(dependencies:) }`. Since 2026-12-23: `let dependencies: AppDependencies? =
  AppConfig.TestHost.isHosting() ? nil : AppDependencies.makeDefault()` (internal, so a hosted test can read it;
  superseded 2026-12-24: `= LilyApp.makeDependencies()`, which asks the test host in debug builds alone and
  sweeps the unsent files, the dated entry below);
  the body draws the root and attaches the commands only with a root, and without one the window holds
  `Color.clear.onAppear { LaunchAnimations.resumeAfterFirstFrame() }`.
- `LilyAppDelegate` (`lily/App/LilyAppDelegate.swift:LilyAppDelegate`): `didFinishLaunching` sets
  `UNUserNotificationCenter.current().delegate = self` and calls `LaunchAnimations.freeze()`; the token and failure
  callbacks forward to `PushEventRelay.shared.deliver(token:)` and `.fail(_:)`; the `nonisolated` notification-center
  methods answer `[.banner, .sound, .list]` and route `PushPayload.tap(from:)` to `PushEventRelay.shared.notificationTapped(_:)`
  (since 2026-12-07 the call leaves `tap(from:coaches:)`'s second parameter at its default,
  `AppConfig.FeatureFlags.coaches`, so a booking notification asks for nothing in a build without the feature).
- `AppRootView` (`lily/App/AppRootView.swift:AppRootView`): `init(dependencies:)` seeds `@State sync`;
  body is `MainTabView(dependencies:, showsContent: showsShell && !showsInterests)` (since 2026-12-19
  `showsShell && !showsEntryPage`: the interests page or the Premium welcome offer after it, the entry of that
  date at the end of this section; the terms sheet and its yield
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
  on its way out under the landing; since 2026-12-19 the second of these is the private `isCovered`, which is
  also true under the Premium welcome offer, `premium.welcome.isDue`, and under the shell's Premium cover,
  `navigation.premiumOffer != nil`).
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
  `groups: GroupRepositories`, `coaches: CoachRepositories` (2026-12-06), `devices`, `pushRegistrar`, `premium:
  PremiumWiring` (2026-12-19; `remote` binds it over the same client, `mock` takes one more parameter, `premium:
  MockPremiumScene? = nil`; the entry of that date at the end of this section).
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
  bookings: coaching)` shows a session request as a row of its conversation (since 2026-12-11, Phase 2, also
  what became of it: the `booking_update` rows and the invitation an approval carried), and `MockModerationRepository(logger:,
  reviews: coaching)` judges a report of a review against the world's reviews; since 2026-12-22 it is also
  handed `people: mocks.groups`, the group mock, against whose bucket and caller it judges a report of a profile
  photo), `MockRealtimeTransport`,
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
  Since 2026-12-12 (Phase 4) the boundaries are four: `packs: any PackRepository` is a fourth stored member,
  the remote set is built by `remote(client: any APIClient, logger: any Logging)` (it was `remote(client:)`;
  the logger is where `RemotePackRepository` says that the backend serves no packs yet), and `mock` binds the
  one world behind all four.
- `MockCoachOptions` (`lily/App/AppDependencies+Mock.swift:MockCoachOptions`, 2026-12-07, slice Y5): what a
  mock run asks of the coaches world. `var callerIsCoach = false`, `var raisesReviewPrompt = false`;
  `init(callerIsCoach:raisesReviewPrompt:)` with both defaulting to false, and `init(arguments: [String], logger:
  any Logging)`, which reads `AppConfig.LaunchArguments.mockCoach` and `mockReviewPrompt` and logs an info line
  under `.coaches` for each one present. `var callerName: String` (2026-12-08), the name the mock account starts
  under: `AppBranding.Groups.Create.mockOwnerName` for a caller who is a coach already, who has a name of their
  own as every coach on the backend does, and `AppConfig.DisplayName.backendDefault` for anyone else
  (`lily/App/AppDependencies+Mock.swift:MockCoachOptions.callerName`).
- `CoachDependencies` (`lily/App/AppDependencies+Coaches.swift:CoachDependencies`, 2026-12-06):
  `init(repositories:identity:navigation:errorCenter:logger:snapshots:)` (`navigation: AppNavigation` since
  2026-12-07) builds `changes = ChangeTracker()` (the coach-changes
  counter), `myBookings: MyBookingsStore`, `myCoach: MyCoachStore` (the one reader of `snapshots` until
  2026-12-07; the review prompt keeps what it asked about there too) and
  `bookingWriter: BookingWriter` over the same bookings store and counter (since 2026-12-12, Phase 3, the
  property is `bookingWriter: any BookingWriting`, a `CoachSideBookingWriter(writer:answers:identity:changes:)`
  over that `BookingWriter`, which `init` keeps in a local and nothing else holds, and over `coachAnswers:
  CoachAnswerLedger`, a new stored property built from `logger` alone: what the booking writes answered for the
  caller as a coach, which the Coaching pane shows at once; until then the concrete `BookingWriter` was stored
  and handed out) and, since 2026-12-07 (slice Y5),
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
  `[myBookings, myCoach, reviewPrompt, preloader, cache, coachAnswers]` (since 2026-12-15/16, the improvements
  round, with `requestSheet` and `packSheet` after `reviewPrompt`; without `coachAnswers` until
  2026-12-12, Phase 3; `[myBookings, myCoach, reviewPrompt]` until
  2026-12-10, `[myBookings, myCoach]` until 2026-12-07); the fetch-ahead and the cache it fills are told of
  the session's end in one turn, so the order of those two decides nothing. (Since 2026-12-12, Phase 4, the
  struct also builds and holds `myPacks: MyPacksStore` and hands it to its `BookingWriter` as `packs:`; the
  store is not in this list of observers, see the Phase 4 bullet at the end of this section.) What a screen
  takes, on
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
  coachCache`, which the page draws from while it has no copy of the coach of its own; and, 2026-12-11
  (Phase 2), `onConversation: { [navigation] in navigation.pushOnCoaches(ChatDestination(group: $0)) }`: the
  chat with the coach is a page on the Coaches tab's path, where until then the page's own view pushed it over
  the page, off the path),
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
  `changes: coachChanges`, `errorCenter`, since 2026-12-11 (Phase 2) `messaging: makeSessionMessenger()`, by
  which the page of a request that was sent writes to its coach ("Say hello"), `logger`, the view model's
  default calendar and clock, and (superseded 2026-12-15/16, the improvements round: the factory stands in
  `AppDependencies+CoachRequest.swift` and hands the model `sheet: requestSheet`, the tab's host, which leads
  on; see that round's items) `onBooked:
  { [navigation] _ in navigation.showCoaches(.mySessions) }`, so a request that went through lands the caller on
  the Coaches tab's root with My sessions showing; since 2026-12-11 (Phase 2) the view model calls it once the
  request's sheet, which turns into "Request sent", has closed, until then as soon as the request landed
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetClosed(holding:)` (gone by 2026-12-16: `requestSheetClosed()` takes no booking and stands for a sheet closed with the request unsent));
  one per call, built by the destination's closure) and
  `makeMySessionsViewModel() -> MySessionsViewModel` (`store: myBookings`, `writer: bookingWriter`, `logger`
  and, since 2026-12-10, `preloader: coachPreloader`, the fetch-ahead of the cards' coaches, and, since
  2026-12-11, `routes: MySessionsViewModel.Routes(messaging: makeSessionMessenger(), identity: identity,
  navigation: navigation)`, where the cards lead: the session's own page and the conversation with its coach,
  both pushed on the Coaches tab's path;
  one per call, and `MySessionsView` keeps the one it built). Both hand the view model the bookings store and
  the writer behind their protocols (`any BookingsStore`, `any BookingWriting`), never the concrete types
  (`lily/App/AppDependencies+CoachRequest.swift:AppDependencies.makeCoachScheduleViewModel`,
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
  Coaching showing, under the flow's end page, which stands until the caller leaves it (2026-12-11); since
  that date also `notifications: makeNotificationsViewModel()`, the permission the end page offers while it is
  not granted, and `onSchedule: { [navigation] in navigation.pushOnCoaches(CoachingDestination.schedule) }`,
  which opens the coach's schedule over the Coaching pane for a new coach who leaves the end that way
  (superseded 2026-12-18: the factory stands in `AppDependencies+CoachDoors.swift`, `onSchedule` is a landing,
  `showCoaches(.coaching, pushing:)`, and there is an `onCoaching` beside it; see that date); the
  Coaches tab's door makes one per presentation, through `makeCoachDoor()` below, which hands this factory on
  as `makeWizard`); `makeCoachingDashboardViewModel() ->
  CoachingDashboardViewModel` (the Coaching pane: `repository: bookingRepository`, `identity`, `writer:
  bookingWriter`, `store: myCoach`, `messaging: makeSessionMessenger()` (2026-12-11, in the place of
  `conversations: makeConversationStarter()`: the pane's chat circle opens the conversation as a session's
  card and page do), `changes: coachChanges`,
  `errorCenter`, `logger` and, since the review-fix pass of 2026-12-07, `onConversation: { [navigation] in
  navigation.pushOnCoaches(ChatDestination(group: $0)) }`: the chat with whoever booked is pushed on the Coaches
  tab's path, because the pane is the stack's root and a landing must find the chat on the path (since
  2026-12-13 the chat with whoever asked for a pack too: the request's card takes this view model for its chat
  circle, so the pane has this one messenger and its cards open one conversation at a time between them; the
  factory's arguments did not change); since
  2026-12-12 (Phase 3) also `answers: coaches.coachAnswers`, the ledger the screens' writer fills, so the pane
  draws what a write of another screen answered for the coach's side in place of its list's older copy;
  `CoachesView` keeps the one it built); and `makeCoachingScheduleViewModel() ->
  CoachingScheduleViewModel` (the coach's own schedule page: `repository: myCoachRepository`, `store: myCoach`,
  `changes: coachChanges`, `errorCenter`, `logger`, and `onOpenRequest: { [navigation] _ in
  navigation.showCoaches(.coaching) }`, so a tap on a requested half hour lands on the Coaching pane, where the
  requests stand first). The own coach reaches all four behind `any CoachProfileStore`, the booking writes
  behind `any BookingWriting`. Since 2026-12-12 (Phase 3) the last two of the four are declared in
  `lily/App/AppDependencies+CoachingPane.swift`, moved there unchanged but for `answers:`, beside the new
  `makeCoachPaneCounts(coaching: CoachingDashboardViewModel) -> CoachPaneCounts`
  (`CoachPaneCounts(bookings: myBookings, coaching: coaching)`: what waits on each pane of the Coaches root,
  for its title, read off the caller's bookings and the Coaching pane's own list; a value made per read by
  `CoachesView` over the pane model it keeps)
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachProfileEditor`,
  `AppDependencies.makeCoachWizardModel`,
  `lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingDashboardViewModel`,
  `AppDependencies.makeCoachingScheduleViewModel`, `AppDependencies.makeCoachPaneCounts`). Since slice Y5
  (2026-12-07, reviews and notifications) the
  file also holds `makeCoachReviewViewModel(for: Booking) -> CoachReviewViewModel` (the review of one finished
  session, behind the prompt, "Rate" and "Write a review" alike: `booking`, `writer: bookingWriter`, `bookings:
  myBookings`, `logger`, the view model's default time format and clock; one per call, called by the content of
  the shell's review sheet in `MainTabView`, which is the one place a `CoachReviewSheet` is presented) and
  `wireBookingNotices()` (called once, by `finishWiring`: it sets `push.coordinator.bookingNotices =
  coaches.bookingNotices` and `groups.inbox.onLiveItem` to a closure that calls `recordChange()` on the
  coach-changes counter for an item with a `booking` payload and does nothing for any other; since 2026-12-08
  it also sets `profile.onRenamed` to a closure that holds `coaches.myCoach` alone and calls `markStale()`;
  that description is short of the tree since 2026-12-12, Phase 4: it also sets `push.coordinator.packNotices =
  packNotices`, the pack opener, which is the same `BookingNoticeOpener`; the inbox closure records a change
  for an item with a `booking` or a `pack` payload; and it sets `groups.realtime.coachChanges` to the same
  counter, so a session's or a pack's row that arrives for a conversation that is not open makes the coaches'
  lists stale too)
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachReviewViewModel`,
  `AppDependencies.wireBookingNotices`). Since 2026-12-11 three more extension files hold what a session's own
  page, the ways into coaching and Home's card take from the root. `lily/App/AppDependencies+Sessions.swift`:
  `calendarEditor: some CalendarEditing` (a `SystemCalendarEditor(logger:)` per read: the system's calendar
  editor, which a session's page presents as a sheet for "Add to calendar", its one sheet until 2026-12-11
  (Phase 2), since when the page also presents the invitation's sheet and a confirmed session's card in a
  conversation raises the same editor (`lily/Features/Chat/Views/BookingRowView.swift`); the one place that
  names the concrete type), `makeSessionMessenger() -> any SessionMessaging` (a `SessionMessenger` over
  `makeConversationStarter()` and `logger`, one per call, so each screen has a messenger and a starter of its
  own, and one screen's start never drops another's; since 2026-12-11 (Phase 2) it is also handed `sender:
  makeRoomMessageSender()`, so the messenger opens the conversation with the other side of a booking and
  writes there), since the same date `makeRoomMessageSender() -> any RoomMessageSending` (a `RoomMessageSender`
  per call: `repository: chatRepository`, `cache: chatHistory`, `activity: myGroups`, `catchUp: groups.catchUp`,
  `realtime`, `errorCenter`, `logger` and the sender's default `tryAgainDelay`; what sends a message into a
  room for a screen that is not the room's chat, into the cache, the list and the subscriptions a chat's own
  sends reach; the one place that names the concrete type) and `makeSessionPageViewModel(for: SessionDestination) ->
  SessionPageViewModel` (a session's own page: `destination`, `starting: destination.preview ??
  myBookings.booking(id: destination.bookingID)`, so the page opens on the opener's copy of the booking, else
  on the caller's bookings, which hold what they booked, and a coach's session opened by its id alone waits
  for its read; `repository: bookingRepository`, `writer: bookingWriter`, `messaging: makeSessionMessenger()`,
  `identity`, `changes: coachChanges`, `errorCenter`, `logger`, the view model's default clock and, 2026-12-11
  (Phase 2), `onConversation: { [navigation] in navigation.pushOnCoaches(ChatDestination(group: $0)) }`: the
  conversation the page's message opens is a page on the Coaches tab's path, where until then the page's own
  view pushed it over the page, off the path; since 2026-12-12 (Phase 3) also `onNewTime: { [navigation] in
  navigation.pushOnCoaches($0) }`: the page of free starts for a new time is pushed on the same path, as the
  `NewTimeDestination` the page hands over, which carries the way back to this page for the booking as the
  page of starts leaves it; one per call,
  built by the destination's closure in `CoachDestinationsModifier`).
  `lily/App/AppDependencies+CoachDoors.swift`: `coachDoorHints: any CoachDoorHints` (a
  `SnapshotCoachDoorHints` over `listSnapshots` and `logger`, per read: whether a caller put Find's card away,
  kept per caller with the session's snapshots) and `makeCoachDoor() -> CoachDoor` (`identity`, `store:
  myCoach`, `navigation`, `hints: coachDoorHints`, `probe: WindowPresentationProbe()`, `logger`, the default
  sleep, and `makeWizard: makeCoachWizardModel`, so the door makes the flow once per presentation; `CoachesTab`
  keeps the one it built, above its stack's identity). `lily/App/AppDependencies+HomeNextSession.swift`:
  `makeHomeNextSessionViewModel() -> HomeNextSessionViewModel` (Home's card of the caller's next session:
  `store: myBookings`, `identity`, `messaging: makeSessionMessenger()`, `navigation`, `logger`; `HomeOverview`
  keeps the one it built)
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`,
  `AppDependencies.makeSessionMessenger`, `AppDependencies.makeRoomMessageSender`,
  `lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachDoor`,
  `lily/App/AppDependencies+HomeNextSession.swift:AppDependencies.makeHomeNextSessionViewModel`).
  Since 2026-12-11 (Phase 2) two more extension files hold what the invitation's sheet, a coach's share sheet
  and a coach's share link take from the root. `lily/App/AppDependencies+ApproveInvite.swift`:
  `makeApproveInviteViewModel(for booking: Booking, approval: @escaping (String?) async -> Bool) ->
  ApproveInviteViewModel` (the sheet a coach approves one request on: `booking`, `store: myCoach`, the own-coach
  store behind `any CoachProfileStore`, from which the sheet takes the usual text and where it saves one,
  `logger`, the view model's default locale and calendar, and `approval`, the write of the screen that raised
  the sheet, which answers whether the approval landed; one per presentation, built in the sheet's content by
  `CoachingDashboardView` over the pane's `approve(_:message:)` and by `SessionPageView` over the page's
  `approve(message:)`) (`lily/App/AppDependencies+ApproveInvite.swift:AppDependencies.makeApproveInviteViewModel`).
  `lily/App/AppDependencies+CoachShare.swift`: `coachLinks: any CoachLinkOpening` (a `CoachLinkRouter` over
  `navigation` and `logger`, made per read, the router keeping no state: where a coach's share link leads; the
  one place that names the concrete type; the chat's transcript hands it to `MessageLinkOpener(inviteLinks:
  coachLinks: logger:)` beside `inviteLinks`, so a coach's link tapped in a message opens that coach's page in
  the app, `lily/Features/Chat/Views/ChatTranscript.swift`), `coachSharing: CoachSharing` (per read, over
  `groups.pasteboard`, the pasteboard the invite link's sheet copies to, and `logger`: what makes a coach's
  share sheet; the root's `inviteLinkSheets(dependencies:)` hands one to the environment as `\.coachSharing`
  for the Coaching pane's chip, which holds no dependencies), `makeCoachShareViewModel(for coach: Coach) ->
  CoachShareViewModel?` (`coachSharing.makeViewModel(for:)`: the share sheet's model, `nil` for a coach whose
  page has no link to hand out, an account that is gone or an id no link carries; called by a coach page's
  share action) and `@discardableResult receiveLink(_ url: URL) -> Bool` (`inviteLinks.receive(url) ||
  coachLinks.receive(url)`: a link the app was opened with, as a universal link or by a debug launch's
  `-open-url`; answers whether either router took it; superseded 2026-12-18: `receiveLink(_ url: URL)` answers
  nothing and starts `openLink(_ url: URL) async -> Bool`, which joins the session check first)
  (`lily/App/AppDependencies+CoachShare.swift:AppDependencies.coachLinks`, `AppDependencies.coachSharing`,
  `AppDependencies.makeCoachShareViewModel`, `AppDependencies.receiveLink`).
  Since 2026-12-12 (Phase 3) three more extension files hold what a session's new time, its notes and a
  conversation's booking cards take from the root (a fourth, `+CoachingPane`, is above).
  `lily/App/AppDependencies+NewTime.swift`: `makeNewTimeViewModel(for destination: NewTimeDestination) ->
  NewTimeViewModel` (the page of the starts a booking could move to: `destination`, `bookings:
  bookingRepository`, from which the page reads the booking's own starts and, after a refusal, the booking;
  `writer: bookingWriter`, `changes: coachChanges`, `errorCenter`, `logger`, the view model's default clock
  and calendar, and `onLeave`, a closure that first hands the booking as the page leaves it to
  `destination.handOver` and then calls `navigation.popCoaches(from:)` with `navigation.coachesPath` as the
  factory read it when the model was made; one per call, built by the destination's closure in
  `CoachDestinationsModifier`, so for the entry on top of the Coaches path).
  `lily/App/AppDependencies+SessionNotes.swift`: `makeSessionNotesViewModel(for booking: Booking, onWritten:
  @escaping (SessionNotesWrite) -> Void) -> SessionNotesViewModel` (the sheet a coach writes, edits or removes
  a session's notes on: `booking`, whose notes the sheet opens on, `writer: bookingWriter`, `logger`, and
  `onWritten`, which hands what a write left of the notes to the section that raised the sheet; one per
  presentation, built in the sheet's content by `SessionNotesSection`).
  `lily/App/AppDependencies+BookingSide.swift`: `bookingSides: BookingSideReader` (a value made per read:
  `identity`, `bookings: myBookings`, `coach: myCoach`, `logger`: how a booking's row of a conversation places
  its reader, by the room's rows and then by the caller's own bookings and coach as the stores hold them;
  `BookingRowView` asks it for the side its tap opens the session on, `lily/Features/Chat/Views/BookingRowView.swift`)
  (`lily/App/AppDependencies+NewTime.swift:AppDependencies.makeNewTimeViewModel`,
  `lily/App/AppDependencies+SessionNotes.swift:AppDependencies.makeSessionNotesViewModel`,
  `lily/App/AppDependencies+BookingSide.swift:AppDependencies.bookingSides`).
- `AttachmentDependencies` (`lily/App/AppDependencies+Chat.swift:AttachmentDependencies`): `cache: DiskAttachmentCache`,
  `loader: AttachmentLoader`, `uploader`, `preparer`. `PushDependencies` (`lily/App/AppDependencies+Push.swift:PushDependencies`):
  `registrar`, `devices`, `opener: EventOpener`, `coordinator: PushCoordinator` (the `TournamentOpener` is built in `init` for the coordinator alone; since
  2026-12-26 over `GroupDependencies.tournamentDetails`, handed in as `tournamentDetails:`, so the detail it
  fetched is the pushed screen's first frame). `GroupDependencies` builds its `BlockListStore` through
  `makeBlocks(over:identity:logger:inbox:mine:)` (2026-12-26): a landed block drops that person's inbox cards and
  reloads Mine (`lily/App/AppDependencies+Groups.swift:GroupDependencies.makeBlocks`); the mock world hands its
  group repository the mock moderation's blocked set (`AppDependencies+GroupMocks.swift`).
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
  `ShellSync` the stores, `lists`, since 2026-12-01 `interestsPrompt`, since 2026-12-06 `coaching:
  ShellSync.Coaching(bookings: myBookings, coach: myCoach)` and, since 2026-12-19, `premium: shellPremium`) and
  `makeShellLists()` (`lily/App/AppDependencies+Shell.swift:AppDependencies.makeShellLists`; since 2026-12-06 it
  also hands `ShellLists` `coaches: makeCoachListViewModel(snapshots: listSnapshots)`, Find's list).
- View-model factories, one per screen: `makeEventListViewModel(scope:snapshots:)`, `makeLandingViewModel`, `makeEventDetailViewModel` (hands the detail
  `myGroups` and the group repository for its room seams, 2026-11-15, and, since 2026-12-19, `joins:
  premium.moments`, which counts a joined game once), `makeEventLoaderViewModel(for:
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
  arrives live in the chat on screen marks everything of coaches stale; since 2026-12-11, Phase 2, a
  `booking_update` row does too),
  `makeAttachmentComposer`, `makeChatHistoryClearer`, `preloadTopRooms()` (warms the Chats list's top rooms through
  `ChatCatchUp.preloadRooms` under `AppConfig.Chat.preloadedRoomCount` and `maxConcurrentCatchUps`, 2026-11-13),
  `myGroupsDidChange()`, `myGroupsDidLoad()` (`+Chat.swift`);
  `makeTournamentListViewModel(scope:snapshots:)`, `makeTournamentDetailViewModel`, `makeCreateTournamentViewModel`,
  `makeEditTournamentViewModel` (`+Tournaments.swift`; since 2026-11-29 every list the first builds — the two tab
  lists of `ShellLists`, Discover's and a group's segment alike — is handed
  `groups.tournamentPreloader`, and every detail the second builds `groups.tournamentDetails`, so all lists fill and
  all details read the one session cache); `makeInboxViewModel` (since 2026-12-07 it also passes
  `bookingNotices: bookingNotices`, where a booking notice's card leads, and since 2026-12-12, Phase 3,
  `identity: identity`, by which the inbox reads the caller's side of the booking off the two parties a notice
  names, never off its kind, since a new time is proposed and answered by either side:
  `lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openBooking`), `makeUserProfileViewModel` (since
  2026-12-06 it
  passes `conversations: makeConversationStarter()` where it passed `myGroups`), `makeConversationStarter() -> any
  ConversationStarting` (`lily/App/AppDependencies+People.swift`, 2026-12-06: a `ConversationStarter` over
  `userRepository`, `myGroups`, `errorCenter` and `logger`, one per call, for a profile's "Message" and a coach's
  chat circle, and, since 2026-12-11, under every `makeSessionMessenger()`; one per call matters since that
  date, because a starter drops a start asked for while another of its own is out, so two screens never share
  one),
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
  by then); `openingLaunchURL(from:) -> AppDependencies` hands `-open-url`'s value to `receiveLink(_:)` (to
  `inviteLinks.receive(_:)` alone until 2026-12-11, Phase 2),
  `makeActivityViewModel` (2026-11-25, the history screen over the events and tournaments repositories; since
  2026-12-13 `makeActivityViewModel(coaches:)`, which also hands it the finished coach sessions, see that date
  at the end of this section),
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
- Session packs (2026-12-12, Phase 4). `PackDependencies` (`lily/App/AppDependencies+Packs.swift:PackDependencies`):
  a struct with `repository: any PackRepository`, `myPacks: MyPacksStore` and `writer: any PackWriting`;
  `init(repository:myPacks:changes:identity:errorCenter:logger:)` keeps the two it is handed and builds
  `PackWriter(repository:store:changes:identity:errorCenter:logger:)` over them with the default repeat delay;
  `sessionObservers` is `[myPacks]`. `AppDependencies` gained `private(set) lazy var packs = makePackDependencies()`
  (`lily/App/AppDependencies.swift:AppDependencies.packs`; lazy like `coaches`, whose change counter it shares),
  and `makePackDependencies()` hands the struct `coachRepositories.packs`, `coaches.myPacks`, `coachChanges`,
  `identity`, `errorCenter` and `logger`
  (`lily/App/AppDependencies+Packs.swift:AppDependencies.makePackDependencies`). What a screen takes, in the
  same file: `packRepository: any PackRepository`, `myPacks: any PacksStore` and `packWriter: any PackWriting`.
  `CoachDependencies` (`lily/App/AppDependencies+Coaches.swift:CoachDependencies`) gained `myPacks:
  MyPacksStore`, built in its `init` as `MyPacksStore(repository: repositories.packs, identity:, changes:,
  errorCenter:, logger:)` and handed to the one `BookingWriter` as `packs:`; its cache and fetch-ahead are now
  built by the private static `makeFetchAhead(of:identity:changes:logger:)`, unchanged in what they are.
  `lily/App/AppDependencies+PlayerPacks.swift`: `packRequests: any PackRequestKeeping` (a
  `SnapshotPackRequestLedger(snapshots: listSnapshots, identity:, packs: myPacks, logger:)` per read: it holds
  nothing between calls); `makePackRequestViewModel(coach: Coach, offer: CoachOffer, pack: OfferPack) ->
  PackRequestViewModel` (`requests: packRequests`, `writer: packWriter`, `packs: myPacks`, `logger`, and
  `onDone: { [navigation] _ in navigation.showCoaches(.mySessions) }` (superseded 2026-12-15/16, the
  improvements round: `sheet: packSheet`, the tab's host for "Get a pack"); one per "Get a pack", made by
  `CoachPageView`); `refreshMySessions() async` (`MySessionsRefresh(bookings: myBookings, packs:
  myPacks).run()`, what the Coaches root's pull-to-refresh calls on My sessions); and `makeMyPacksViewModel()
  -> MyPacksViewModel` (`store: myPacks`, `writer: packWriter`, `changes: coachChanges`, `errorCenter`,
  `logger` and `routes: MyPacksViewModel.Routes(coaches: coachRepository, cache: coachCache, identity:,
  navigation:)`; `MySessionsView` keeps the one it made). `lily/App/AppDependencies+CoachingPane.swift`:
  `makeCoachingPacksViewModel() -> CoachingPacksViewModel` (`store: myPacks`, `writer: packWriter`, `logger`;
  `CoachesView` keeps the one it made) and `makeCoachingPaneReads(coaching: CoachingDashboardViewModel, packs:
  CoachingPacksViewModel) -> CoachingPaneReads` (`bookings: coaching`, `packs`, `ownCoach: myCoach`; a value per
  call), and `makeCoachPaneCounts(coaching:)` now hands the counts `packs: myPacks` as well.
  `lily/App/AppDependencies+PackNotices.swift`: `packNotices: any PackNoticeOpening`, which is
  `coaches.bookingNotices`, the one `BookingNoticeOpener`. Three older factories pass more:
  `makeCoachScheduleViewModel(for:)` hands the schedule `offerID: destination.offerID` and `packs: myPacks`,
  `makeInboxViewModel()` hands the inbox `packNotices: packNotices`, and the mock groups' inbox fixtures are
  written with `packs: coaching.storedPacks`
  (`lily/App/AppDependencies+GroupMocks.swift`, the private `bookingNotices(of:)`). `Repositories.remote`
  builds the coaches as `.remote(client: client, logger: logger)`. The types behind these are documented in
  [Coaches](../Features/Coaches/EGM.md) and [Inbox](../Features/Inbox/EGM.md).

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
| `-mock-events-fail`, `-mock-chat-replies`, `-mock-attachment-picker`, `-system-push`, `-mock-deleted-user`, `-mock-interests` | knobs of `Repositories.mock` (`-mock-interests`, 2026-12-01: the mock profile starts without an answer about interests, so the interests page is due after a registration; 2026-12-02: an account that signs in is not asked; `-mock-attachment-picker`, since 2026-12-22, also stands in for the library's pick of a photo: the profile's photo page and a coach's photos take a drawn picture, another one at every pick, and push no library page) | `makeRepositories` |
| `-mock-coach` | a knob of `Repositories.mock` (2026-12-06): the mock caller is a coach with two requests waiting and a confirmed session and, since 2026-12-08, an account that starts under a name of its own (`MockCoachOptions.callerName`); without `-mock-events` it does nothing | `MockCoachOptions.init(arguments:logger:)`, called by `makeRepositories` (read in `makeRepositories` itself until 2026-12-07) |
| `-mock-review-prompt` | a knob of `Repositories.mock` (2026-12-07, slice Y5): the review prompt is raised over the shell in a mock run, which otherwise raises none; without `-mock-events` it does nothing, since against the backend the prompt is always on | `MockCoachOptions.init(arguments:logger:)`, called by `makeRepositories` |
| `-mock-premium <scene>` | a knob of `Repositories.mock` (2026-12-19): the Premium scene a mock run starts in, `welcome` (a registration is followed by the welcome offer), `milestone` (the caller's next joined game is their tenth) or `lapsed` (the caller's free trial ended a day ago); without it, or with a name this build does not know, a mock run raises no offer by itself; without `-mock-events` it does nothing | `mockPremiumScene(from:)`, called by `makeRepositories` |
| `-api-base-url <url>` | replaces `AppConfig.API.baseURL` | `apiBaseURL(from:logger:)` |
| `-realtime-endpoint <url>` | `RemoteRealtimeEndpointProvider(override:)` | `realtimeEndpoint(from:logger:)` |
| `-hold-popups` | `ErrorCenter(autoDismissDelay: nil)` | `makeErrorCenter` |
| `-open-url <url>` | `receiveLink(url)`: a group chat invite link waits for its sheet (2026-12-02); since 2026-12-11 (Phase 2) a coach's share link shows that coach's page over Find on the Coaches tab; any other URL is ignored; since 2026-12-13 a link on `iskra.red` or on `api.iskra.red` is taken alike | `openingLaunchURL(from:)` |
| `-freeze-aurora` | `freezesAurora`, published as `\.auroraFrozen` | `freezesAurora(arguments:logger:)` |
- **2026-12-13, the owner's corrections after the coaches round on a phone.**
  - `private(set) lazy var sharePresenter: any SharePresenting` [`lily/App/AppDependencies.swift:AppDependencies.sharePresenter`]:
    `SharePresenter(stage: WindowShareStage(), logger: logger)`, what puts the system's share sheet up for
    every share control (`docs/egm/lily/Core/UI/Implementations/EGM.md`). `AppRootView` hands it down once,
    `.environment(\.sharePresenter, dependencies.sharePresenter)`, applied outside
    `inviteLinkSheets(dependencies:)` [`lily/App/AppRootView.swift:AppRootView.body`]. A coach page's bar item asks
    it directly (`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.share`).
  - `func makeActivityViewModel(coaches: Bool = AppConfig.FeatureFlags.coaches) -> ActivityViewModel`
    [`lily/App/AppDependencies+Profile.swift:AppDependencies.makeActivityViewModel(coaches:)`]: the events and
    tournaments repositories as before and, while `coaches`, `sessions: makeSessionHistoryReader()`; `nil`
    otherwise, and Activity reads and shows no session. `func makeSessionHistoryReader() -> any
    SessionHistoryReading` [`lily/App/AppDependencies+Profile.swift:AppDependencies.makeSessionHistoryReader()`]:
    `SessionHistoryReader(bookings: myBookings, coach: myCoach, repository: bookingRepository, opener:
    bookingNotices, logger:)`: the caller's bookings and own coach off their stores, the sessions they gave
    over the bookings boundary, and a row's way to the session's page, which is the one a notice about the
    booking takes.
  - `makeCoachingDashboardViewModel()` passes `onSession: { [navigation] in navigation.pushOnCoaches($0) }`
    beside `onConversation`: a card's own tap pushes its session's page on the Coaches path
    [`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingDashboardViewModel`].
    `makeCoachProfileEditor()` passes `geocoder: geocoder`, which names the coach's area for the coach's own
    eyes [`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachProfileEditor`].
  - The mock wiring hands the inbox mock the coaches world as well as its booking notices
    (`MockInboxRepository(... bookingNotices: bookingNotices(of: coaching), coaching: coaching)`), so the inbox
    files what the world earns the caller later (a request that lapsed, a withdrawal, a pack request taken
    back; `MockCoachingNotices`) [`lily/App/AppDependencies+GroupMocks.swift:GroupRepositories.makeDataMocks`,
    `GroupRepositories.mock`].
  - `receiveLink(_:)` and `openingLaunchURL(from:)` are unchanged: both routers ask `AssociatedLink`, which
    takes a link on either accepted host since this date (`docs/egm/lily/Core/Navigation/EGM.md`).
- **2026-12-15/16 (improvements), the request sheets' hosts.** `CoachDependencies` gained `requestSheet:
  SessionRequestSheetHost` and `packSheet: PackRequestSheetHost` [`lily/App/AppDependencies+Coaches.swift:CoachDependencies.requestSheet`,
  `CoachDependencies.packSheet`], built by `static func makeRequestSheets(over navigation: AppNavigation,
  logger: any Logging) -> (SessionRequestSheetHost, PackRequestSheetHost)`
  [`lily/App/AppDependencies+CoachRequest.swift:CoachDependencies.makeRequestSheets(over:logger:)`], which also sets `navigation.lowersRequestSheets`.
  `AppDependencies` reads them as `requestSheet` and `packSheet` [`lily/App/AppDependencies+CoachRequest.swift:AppDependencies.requestSheet`,
  `AppDependencies.packSheet`]. `makeCoachScheduleViewModel(for:)` moved to that file and passes `sheet:
  requestSheet` where it passed `onBooked:` [`lily/App/AppDependencies+CoachRequest.swift:AppDependencies.makeCoachScheduleViewModel(for:)`];
  `makePackRequestViewModel(coach:offer:pack:)` passes `sheet: packSheet` where it passed `onDone:`
  [`lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.makePackRequestViewModel(coach:offer:pack:)`]. `CoachDependencies.sessionObservers` is
  `[myBookings, myCoach, reviewPrompt, requestSheet, packSheet, preloader, cache, coachAnswers]`
  [`lily/App/AppDependencies+Coaches.swift:CoachDependencies.sessionObservers`]. The hosts, their protocols and the sheets they stand under are
  [Coaches State](../Features/Coaches/State/EGM.md), [Interfaces](../Features/Coaches/Interfaces/EGM.md) and
  [Views](../Features/Coaches/Views/EGM.md).
- **2026-12-18, the place check.** `var places: any PlaceKeeping` and `static func makePlaces(identity: any
  IdentityProvider, navigation: AppNavigation, logger: any Logging) -> any PlaceKeeping`
  [`lily/App/AppDependencies+Places.swift:AppDependencies.places`, `AppDependencies.makePlaces(identity:navigation:logger:)`]:
  a `ShellPlaceKeeper` (`docs/egm/lily/Core/Navigation/Implementations/EGM.md`). Handed as `places:` by
  `makeCoachPageViewModel`, `makeSessionPageViewModel`, `makeCoachingDashboardViewModel`,
  `makeHomeNextSessionViewModel`, `makeInboxViewModel`, `makeConversationStarter`, `makeRoomChatOpener`, and
  inside `MySessionsViewModel.Routes(messaging:places:navigation:)` and `MyPacksViewModel.Routes(coaches:cache:
  places:navigation:)`, where each took `identity:` before. Built through `makePlaces` where the root does not
  stand yet: `PushDependencies.init` (for `EventOpener` and `TournamentOpener`) and
  `CoachDependencies.makeNotices(of:changes:identity:over:logger:)` (for `BookingNoticeOpener`, which gained
  `places:`) [`lily/App/AppDependencies+Push.swift:PushDependencies.init`,
  `lily/App/AppDependencies+Coaches.swift:CoachDependencies.makeNotices(of:changes:identity:over:logger:)`].
- **2026-12-18, stays and words.** `let stays = AppStays()` [`lily/App/AppDependencies.swift:AppDependencies.stays`]
  (`docs/egm/lily/Core/Changes/EGM.md`), handed to `CoachDependencies.init(repositories:identity:navigation:
  stays:errorCenter:logger:snapshots:)` for `MyBookingsStore`; `var bookingWords: any BookingWordGating` (a
  `BookingWordGate(stays:errorCenter:logger:)` per read) [`lily/App/AppDependencies+Sessions.swift:AppDependencies.bookingWords`],
  handed as `words:` by `makeSessionPageViewModel`, `makeMySessionsViewModel` and
  `makeCoachingDashboardViewModel`. `AppRootView.body` wears `.countsStays(dependencies.stays)`
  [`lily/App/AppRootView.swift:AppRootView.body`].
- **2026-12-18, Home's reads.** `private(set) lazy var homeLoads = makeHomeLoads()` and `func makeHomeLoads() ->
  HomeLoads` (`session: sessionController`, `lists`, `myGroups`, `bookings: myBookings`)
  [`lily/App/AppDependencies.swift:AppDependencies.homeLoads`, `lily/App/AppDependencies+Shell.swift:AppDependencies.makeHomeLoads()`]
  (`docs/egm/lily/Features/Shell/Services/EGM.md`).
- **2026-12-18, links and taps.** `func receiveLink(_ url: URL)` (starts a task) and `@discardableResult func
  openLink(_ url: URL) async -> Bool` [`lily/App/AppDependencies+CoachShare.swift:AppDependencies.receiveLink(_:)`,
  `AppDependencies.openLink(_:)`]. `PushDependencies.init` gained `confirmSession: @escaping () async -> Void`
  after `identity:`, which `AppDependencies.init` gives as `{ [sessionController] in await
  sessionController.restore() }` and `PushCoordinator` takes under the same name
  [`lily/App/AppDependencies+Push.swift:PushDependencies.init`, `lily/App/AppDependencies.swift:AppDependencies.init`].
- **2026-12-18, smaller.** `func makeRoomChatOpener() -> RoomChatOpener` (`groupRepository`, `myGroups`,
  `places`), handed as `roomOpener:` by `makeEventDetailViewModel` (beside `groupRepository:`) and by
  `makeTournamentDetailViewModel` (in `groupRepository:`'s place)
  [`lily/App/AppDependencies+Events.swift:AppDependencies.makeRoomChatOpener()`]; `makeRoomMessageSender()` passes
  `unread: unreadCenter` [`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeRoomMessageSender()`];
  `makeCoachWizardModel()` moved to `AppDependencies+CoachDoors.swift` and passes `onCoaching: { [navigation]
  in navigation.showCoachesRootUnlessShown(.coaching) }` and `onSchedule: { [navigation] in
  navigation.showCoaches(.coaching, pushing: CoachingDestination.schedule) }`
  [`lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachWizardModel()`].
- **2026-12-19, iskra Premium** (`lily/App/AppDependencies+Premium.swift`, new; the feature is
  [Premium](../Features/Premium/EGM.md), the why `docs/notes/premium.md`).
  - `struct PremiumWiring` [`lily/App/AppDependencies+Premium.swift:PremiumWiring`]: `repository: any
    PremiumRepository`, `purchaser: any PremiumPurchasing`, `var offersWelcome = true` (whether a registration is
    followed by the welcome offer), `var startingGames = 0` (the joined games a caller without a record starts
    from). `static remote(client:logger:)` is `RemotePremiumRepository` with `StoreKitPremiumPurchaser`; `static
    mock(identity:logger:scene: MockPremiumScene? = nil)` is `MockPremiumRepository(startsLapsed: scene ==
    .lapsed)` with `MockPremiumPurchaser`, `offersWelcome: scene == .welcome` and `startingGames` one short of the
    first milestone under `.milestone` (9), else 0.
  - `enum MockPremiumScene: String` [`lily/App/AppDependencies+Premium.swift:MockPremiumScene`]: `welcome`,
    `milestone`, `lapsed`. `static func mockPremiumScene(from arguments: [String]) -> MockPremiumScene?`
    [`lily/App/AppDependencies+Repositories.swift:AppDependencies.mockPremiumScene(from:)`]: the value that
    follows `-mock-premium`; `nil` without the argument, without a value, or for a name this build does not know.
    `makeRepositories` hands it to `Repositories.mock(premium:)`.
  - `struct PremiumDependencies` [`lily/App/AppDependencies+Premium.swift:PremiumDependencies`]: `store:
    PremiumStore`, `welcome: PremiumWelcome`, `moments: PremiumMoments`; `sessionObservers` is `[store, welcome,
    moments]`.
  - `AppDependencies`: `let premiumWiring: PremiumWiring` and `private(set) lazy var premium =
    makePremiumDependencies()` [`lily/App/AppDependencies.swift:AppDependencies.premium`]; `init` takes `premium:
    PremiumWiring? = nil` after `deviceRepository:` (the mock pair when absent), and `makeDefault` and `makeMock`
    pass `repositories.premium`. `func makePremiumDependencies() -> PremiumDependencies`: one `PremiumStore` over
    the wiring's pair, `identity` and `logger`; `PremiumWelcome` and `PremiumMoments` over that store, `identity`,
    `listSnapshots` and `logger`, the first enabled by `AppConfig.FeatureFlags.premium &&
    premiumWiring.offersWelcome`, the second by the flag and started at `premiumWiring.startingGames`
    [`lily/App/AppDependencies+Premium.swift:AppDependencies.makePremiumDependencies()`].
  - `var shellPremium: ShellSync.Premium?`: `nil` in a build without Premium, else `ShellSync.Premium(store:
    premium.store, welcome: premium.welcome)`; `makeShellSync()` passes it
    [`lily/App/AppDependencies+Premium.swift:AppDependencies.shellPremium`].
  - `func makePaywallViewModel(for offer: PremiumOffer) -> PaywallViewModel` (`store: premium.store`,
    `errorCenter`, `logger`) [`lily/App/AppDependencies+Premium.swift:AppDependencies.makePaywallViewModel(for:)`].
  - `var premiumDeletionNote: (() async -> Void)?`: for a member, in a build with Premium, a closure that calls
    the private `managePremium()` (holding the root weakly); `nil` for anyone else. `SettingsScreen` hands it
    to `DeleteAccountScreen` [`lily/App/AppDependencies+Premium.swift:AppDependencies.premiumDeletionNote` (gone 2026-12-25: the delete page's view model is handed the Premium store by `AppDependencies+Profile.swift:AppDependencies.makeDeleteAccountViewModel` and warns and opens the store's page itself)].
  - `private func managePremium() async`: `try await premium.store.manage()`, the store's subscriptions page;
    what it throws goes to `errorCenter.report` [`lily/App/AppDependencies+Premium.swift:AppDependencies.managePremium()`].
  - `func openPremiumFromProfile() async`: Profile's card. A member gets `managePremium()`; anyone else `await
    navigation.offerPremium(.profile)` [`lily/App/AppDependencies+Premium.swift:AppDependencies.openPremiumFromProfile()`].
  - `func premiumOfferDidDismiss()`: the shell's cover has gone. It calls `navigation.premiumOfferDidDismiss()`
    and then `premium.welcome.dropIfMember()`; `MainTabView` hands it to the cover as `onDismiss`
    [`lily/App/AppDependencies+Premium.swift:AppDependencies.premiumOfferDidDismiss()`].
  - `AppRootView` [`lily/App/AppRootView.swift:AppRootView`]: private `showsWelcomeOffer` (`showsShell &&
    !showsInterests && dependencies.premium.welcome.isDue`), `showsEntryPage` (`showsInterests ||
    showsWelcomeOffer`) and `showProfileAfterWelcome()`. While `showsWelcomeOffer` the body draws
    `PaywallScreen(viewModel: dependencies.makePaywallViewModel(for: .welcome), language: language.language,
    onClose: dependencies.premium.welcome.settle, onSeeProfile: showProfileAfterWelcome)` over the shell, above
    the interests page's place and under the landing, with an opacity transition; `MainTabView` is handed
    `showsShell && !showsEntryPage`.
  - `makeEventDetailViewModel(for:context:onChange:)` passes `joins: premium.moments`
    [`lily/App/AppDependencies+Events.swift:AppDependencies.makeEventDetailViewModel`].
- **2026-12-22, photos** (`lily/App/AppDependencies+Photos.swift` and `AppDependencies+CoachPhotos.swift`, new;
  the decisions are in `docs/notes/photos.md`):
  - `struct PhotoWiring` [`lily/App/AppDependencies+Photos.swift:PhotoWiring`]: `fetcher: any PhotoFetching`,
    `uploader: any PhotoUploading`, `preparer: any PhotoPreparing`, `cacheDirectory: URL`,
    `standInPick: (() -> Data)?`; `static func device(logger: any Logging) -> PhotoWiring` and
    `static func mock(store: MockPhotoStore, mockPicker: Bool = false, logger: any Logging) -> PhotoWiring`.
  - `struct PhotoDependencies` [`lily/App/AppDependencies+Photos.swift:PhotoDependencies`]: `loader: any
    PhotoLoading`, `preparer: any PhotoPreparing`, `sender: PhotoSender`, `var standInPick: (() -> Data)?`;
    `init(wiring: PhotoWiring, logger: any Logging)` and
    `init(loader:preparer:sender:standInPick: = nil)` (what a test hands over).
  - `struct Repositories` has one more stored member, `photos: PhotoWiring`: `remote` binds `.device(logger:)`,
    `mock` binds `.mock(store:mockPicker:logger:)` over the one `MockPhotoStore` it makes
    [`lily/App/AppDependencies+Repositories.swift:Repositories.remote`, `Repositories.mock`].
    `GroupRepositories.mock` takes one more parameter, `photos: MockPhotoStore? = nil`, after `coaching:`
    [`lily/App/AppDependencies+GroupMocks.swift:GroupRepositories.mock`].
  - `AppDependencies`: `let photos: PhotoDependencies`; the designated `init` takes `photos: PhotoWiring? = nil`
    after `premium:` (the mock wiring over a store of its own when absent), and `makeDefault` and `makeMock` hand
    it `repositories.photos` [`lily/App/AppDependencies.swift:AppDependencies.photos`,
    `lily/App/AppDependencies+Mock.swift:AppDependencies.makeMock`].
  - `private(set) lazy var coachPhotos = makeCoachPhotosModel()`: the caller's coach's photos while they are
    managed, one model for the app's lifetime and one of the session observers `finishWiring` registers
    [`lily/App/AppDependencies.swift:AppDependencies.coachPhotos`, `AppDependencies.finishWiring(recorder:expiry:)`].
  - `profile.onPhotoChanged` is set beside `profile.onRenamed`, both to mark the own-coach store stale
    [`lily/App/AppDependencies+Coaches.swift`].
  - `var coachPhotoWriter: any CoachPhotoWriting` (the own-coach store) and
    `func makeCoachPhotosModel(defersAdding: Bool = false) -> CoachPhotosModel`
    [`lily/App/AppDependencies+CoachPhotos.swift:AppDependencies.coachPhotoWriter`,
    `AppDependencies.makeCoachPhotosModel(defersAdding:)`].
  - `func makeProfilePhotoModel() -> ProfilePhotoModel` and `var offersPhotos: Bool`
    [`lily/App/AppDependencies+Profile.swift:AppDependencies.makeProfilePhotoModel()`, `AppDependencies.offersPhotos`].
  - `makeCoachWizardModel` passes `photos: offersPhotos ? makeCoachPhotosModel(defersAdding: true) : nil`
    [`lily/App/AppDependencies+CoachDoors.swift`].
  - `AppRootView` writes `.environment(\.photoLoader, dependencies.photos.loader)` beside `\.sharePresenter`
    [`lily/App/AppRootView.swift:AppRootView.body`].

- **2026-12-24.** `AttachmentDependencies.unsentFiles: UnsentFiles` and `AppDependencies.unsentFiles`
  [`lily/App/AppDependencies+Chat.swift:AttachmentDependencies`]; `LilyApp.makeDependencies()` (private)
  [`lily/App/LilyApp.swift:LilyApp.makeDependencies`].

- **2026-12-24, the last polish.** `GroupRepositories.unsentDirectory: URL` [`lily/App/AppDependencies+Groups.swift:GroupRepositories`].
- Since 2026-12-25 (XE-15): `static func makeAuthService(arguments:store:language:defaults:logger:) -> AuthWiring`
  (`defaults` new, after `language`: they hold the install's note) and
  `static func makeInstallRecord(defaults: UserDefaults, logger: any Logging) -> UserDefaultsInstallRecord`,
  whose `isProtectedDataAvailable` asks `UIApplication.shared` when the note is read, never when the root is
  built [`lily/App/AppDependencies+Repositories.swift:AppDependencies.makeAuthService`,
  `lily/App/AppDependencies+Session.swift:AppDependencies.makeInstallRecord(defaults:logger:)`].
- Since 2026-12-25: `AppDependencies.wireGamesToMemberships()` [`lily/App/AppDependencies+Events.swift`],
  `pendingInviteRepository` and `makePendingInvitesViewModel(for:)`, `GroupRepositories.invites` typed
  `any InviteRepository & PendingInviteRepository` [`lily/App/AppDependencies+Groups.swift`]; the mock
  repositories take `hostedGame` [`lily/App/AppDependencies+Repositories.swift`].
- Since 2026-12-26: `AppDependencies.roomWatching: any RoomWatching`; `myGroupsDidLoad()` passes the open
  room's id to `UnreadCenter.apply(groups:openRoomID:)` [`lily/App/AppDependencies+Chat.swift:AppDependencies`];
  `makeGroupDetailViewModel` hands `realtime` as the detail's `RoomEnding`
  [`lily/App/AppDependencies+Groups.swift:AppDependencies.makeGroupDetailViewModel`].

- **2026-12-25** (step Y6b). `AppDependencies.cameraAccess: any CameraAccess` (lazy, `SystemCameraAccess`;
  `lily/App/AppDependencies.swift`), handed to every screen as `\.cameraAccess` by `AppRootView`.
  `premiumDeletionNote` is gone.
- **2026-12-26.** `[lily/App/AppDependencies+Repositories.swift:Repositories.mock]` takes `hostedGame: MockHostedGame?
  = nil` (was a `Bool`); `makeRepositories(arguments:...)` reads it with `MockHostedGame(arguments:)`
  (`-mock-hosted-game`, `-mock-begun-game`). `[lily/App/AppDependencies+GroupMocks.swift:DataMocks]` holds `invites:
  MockInviteRepository` and `groupChats: MockGroupChatRepository`; the four invite and group-chat mocks are built with
  the event mock (`events:`).

- **2026-12-26.** `AuthWiring.deviceSweeps: (any DeviceSweepDebts)?` (the Cognito service, `nil` with the mock);
  `AppDependencies.init` takes `deviceSweeps:` and hands it to `PushDependencies(sweeps:)`
  [`lily/App/AppDependencies+Repositories.swift:AuthWiring`, `lily/App/AppDependencies+Push.swift:PushDependencies`].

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
  drop what is out and what is held), `packs.sessionObservers` (2026-12-12, Phase 4: the caller's packs, told
  once, here and not through the coaches' list), `premium.sessionObservers` (2026-12-19: the Premium store, the
  welcome offer and Home's moments; the entry of that date below), `navigation`, `inviteLinks`
  (2026-12-02), `push.coordinator`, the
  recorder, `profile`, `interestsPrompt` (2026-12-01), `lists`, `listSnapshots`: the loader drains its downloads before the cache sweeps, the
  recorder flushes before the session ends, the snapshots clear last (the interests prompt's pending flag goes with
  them: its own `sessionDidEnd()` writes nothing; so does what the review prompt asked about, kept there per
  user); then, since 2026-12-07, `wireBookingNotices()` (the lazy `coaches` exist by then: the observers' line
  built them); then `wireSessionExpiry(expiry)` sets the
  reporter's `onSessionExpired` to a closure that holds the controller weakly (the controller owns the service that
  fires it; since 2026-12-25 it fires too when the pool holds no session for the user and when the backend
  refused a token the pool had just refreshed, `docs/egm/lily/Core/Auth/Implementations/EGM.md`)
  (`lily/App/AppDependencies.swift:AppDependencies.finishWiring`,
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
  same instance stands behind the three coach boundaries (four since 2026-12-12, Phase 4, with the packs;
  `CoachRepositories.mock(world:raisesReviewPrompt:)`).
  So what one screen writes the others show: a session asked for through the booking writer is a
  `booking_requested` row of the conversation with that coach when the chat mock next reads it (since
  2026-12-11, Phase 2, an approval, a decline or a cancellation in the world is a `booking_update` row there
  too, and the message an approval carried an ordinary one after it; since 2026-12-12, Phase 3, so are a new
  time that was proposed and what became of it, and the coach's notes, read off the same world's bookings and
  its `endedProposals`;
  `lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift:MockChatRepository.addBookingRows(to:)`),
  and a report of a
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
  draws no Coaches tab raises none against the backend either, and names the concrete
  `WindowPresentationProbe`, as `makeCoachDoor()` does for the door since 2026-12-11, the two places that do;
  the prompt reads the caller's bookings behind `any BookingsStore`. The same `init`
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
  `dependencies.bookingNotices` (`lily/Features/Chat/Views/ChatRowView.swift`; since 2026-12-11, Phase 2,
  `lily/Features/Chat/Views/BookingRowView.swift`, for every booking card of a conversation and with
  `tellingTheLists: false`, so the opener records no change for it); screens see it as `any
  BookingNoticeOpening`. The inbox store's `onLiveItem` closure captures the `ChangeTracker` alone, not the
  root, and bumps it only for an item whose `booking` is set, so a live invite or game reminder leaves the
  coaches lists as they are. `PushCoordinator.bookingNotices` is optional and set before `init` returns
  (`finishWiring`), so no tap is handled without it
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`,
  `lily/App/AppDependencies+Inbox.swift:AppDependencies.makeInboxViewModel`). Since 2026-12-11 the opener
  lands on the pane of the side the notice names with the session's own page the one page over it
  (`AppNavigation.showCoaches(_:pushing:)` with a `SessionDestination` that carries the id and the side alone),
  and that page is built by `makeSessionPageViewModel(for:)`
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open`).
- A session's page starts from what is already known, and every screen opens conversations through a messenger
  of its own (2026-12-11). `makeSessionPageViewModel(for:)` hands the page the opener's copy of the booking
  (`SessionDestination.preview`, set by a card that draws the booking), else the copy in the caller's bookings
  (`myBookings.booking(id:)`), which hold what the caller booked and nothing they coach: a booker's page
  reached by a notice draws at once when the store holds the booking, a coach's page reached by a notice waits
  for its read, and either way the page reads the booking behind what it drew. `makeSessionMessenger()` builds
  a new `SessionMessenger` over a new `ConversationStarter` on every call (My sessions, the Coaching pane, each
  session page and Home's card each call it once, and since 2026-12-11 (Phase 2) each schedule page), because
  both drop a start asked for while another is out:
  shared, one screen's tap would drop another's. Since 2026-12-11 (Phase 2) every messenger is also handed a
  `RoomMessageSender` of its own, which keeps nothing between sends: what a message written through it changes
  is what the root shares, the chat room cache, `myGroups` and the realtime controller, the same a chat's own
  send writes, and its failures reach the root's `errorCenter`. The door's hints live with the session's snapshots
  (`coachDoorHints` over `listSnapshots`), so "Not now" is each caller's own, goes with the session and on a
  fresh start, and under `-mock-events`, where the snapshot store is `NoOpListSnapshotStore()`, is kept for the
  life of the tab's `CoachDoor` alone, so no walk of the mock world finds another walk's answer. The calendar
  editor reaches a screen as `some CalendarEditing`; no screen names an EventKit type
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`,
  `AppDependencies.makeSessionMessenger`, `AppDependencies.calendarEditor`,
  `lily/App/AppDependencies+CoachDoors.swift:AppDependencies.coachDoorHints`).
- A chat opened from a page of the Coaches stack is a page on the Coaches path (2026-12-11, Phase 2). The three
  factories whose screens open a conversation there, `makeCoachingDashboardViewModel()`,
  `makeSessionPageViewModel(for:)` and `makeCoachPageViewModel(for:)`, hand their view models the same
  `onConversation`, `navigation.pushOnCoaches(ChatDestination(group:))`, and a card of My sessions pushes its
  conversation there through its `routes`; the closures capture `navigation` alone, not the root. So the path
  says what covers a page. A landing on a page that stands alone over its pane shows it and pushes nothing; a
  landing on a page its own chat covers finds a path that moved on, so no landed page is recorded
  (`coachesLanded` is `nil`), and lands anew: the page alone over its pane, the chat gone. Until Phase 2 a
  session's page and a coach's page pushed the chat over themselves from their views, off the path, where the
  Coaching pane and My sessions' cards already pushed on it
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`,
  `lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel`,
  `lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingDashboardViewModel` (in
  `+Coaches.swift` until 2026-12-12),
  `lily/Core/Navigation/AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:pushing:)`).
- The page of a session's new time stands on the Coaches path and leads back by it (2026-12-12, Phase 3).
  `makeSessionPageViewModel(for:)` hands the page `onNewTime`, `navigation.pushOnCoaches(_:)` of the
  `NewTimeDestination` the page makes, so the page of starts is an entry on `coachesPath` over the session's
  page, as its conversation is, and a landing judges the stack by the path alone. `makeNewTimeViewModel(for:)`
  is called by that destination's closure, so while its page is the entry on top; it reads
  `navigation.coachesPath` once, then, as the path stands with that page on top, and keeps the copy. When the
  page leaves (a proposal that landed, or a refusal after which the booking can take no new time or is gone:
  [Coaches ViewModels](../Features/Coaches/ViewModels/EGM.md)), `onLeave` does two things in this order. It
  hands the booking as it then stands, or `nil` for one that is gone, to `destination.handOver`
  (`SessionHandOver.hand(_:)`), the way back to the session's page that the destination carries and that is
  no part of the destination's value, so the session's page shows what happened (the card of the proposed
  time, or the other side's) before any read of its own. Then it calls `navigation.popCoaches(from:)` with the
  kept path, which removes the top entry only while `coachesPath` still equals that path and it is not empty:
  a path's entries cannot be read back, so the path as it stood is how the page is known. A path that moved
  on meanwhile (the caller went back, a landing took the stack, another page was pushed over) is left as it
  is, and the session's page still takes the booking. A destination with no hand-over (a page of starts
  opened over no session's page) pops the same way and hands nothing. The closure captures `navigation` and
  the destination, not the root; the picker reads the starts and the booking from `bookingRepository`
  (`moveSlots`, never the public slots of `coachRepository`) and proposes through `bookingWriter`
  (`lily/App/AppDependencies+NewTime.swift:AppDependencies.makeNewTimeViewModel`,
  `lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`,
  `lily/Core/Navigation/AppNavigation+CoachesPop.swift:AppNavigation.popCoaches(from:)`,
  `lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver`).
- Every screen writes a booking through one writer, and what it answers for the coach's side is kept once
  (2026-12-12, Phase 3). `CoachDependencies.init` builds one `BookingWriter` and one `CoachAnswerLedger` and
  stores `CoachSideBookingWriter` over both, with the same `identity` and the coach-changes counter the
  writer records on; `bookingWriter`, the only way a factory reaches a writer, is that wrapper behind `any
  BookingWriting`. So My sessions, the schedule page, a session's page, the page of starts, the notes' sheet,
  the review sheet and the Coaching pane all write through it, and an answer in which the caller is the
  booking's coach is in the ledger whichever screen wrote: the caller's bookings take what they booked, and
  the ledger what they coach, which no store holds. `makeCoachingDashboardViewModel()` hands the pane that
  same ledger (`answers: coaches.coachAnswers`), the one place a factory reads it, so a new time answered or
  notes written on a session's page show on the pane behind without a read of its list. The ledger is one of
  `coaches.sessionObservers`, so the session's end empties it and the next caller starts with none. `makeMock()`
  and a bare `init` build the same wrapper, since the lazy `coaches` goes through `makeCoachDependencies()`
  either way (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`,
  `lily/App/AppDependencies+Coaches.swift:CoachDependencies.sessionObservers`,
  `lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingDashboardViewModel`; the writer,
  [Coaches Implementations](../Features/Coaches/Implementations/EGM.md); the ledger,
  [Coaches State](../Features/Coaches/State/EGM.md)).
- The numbers in the panes' titles are read off what the root already holds (2026-12-12, Phase 3):
  `makeCoachPaneCounts(coaching:)` hands `CoachPaneCounts` the caller's bookings behind `any BookingsStore`
  and the Coaching pane's view model the caller of the factory keeps, and nothing that could ask the backend:
  no repository, no error center, no logger. So a title's count follows whatever keeps those two lists
  fresh and costs no request of its own; a pane whose list has not been read yet keeps its bare name. The value
  holds no state, and `CoachesView` makes one per read over the pane model it built
  (`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachPaneCounts`; the rule,
  [Coaches ViewModels](../Features/Coaches/ViewModels/EGM.md)).
- The notes' sheet writes through the booking writer and tells the section that raised it (2026-12-12,
  Phase 3): `makeSessionNotesViewModel(for:onWritten:)` hands the sheet the booking it opens on, `bookingWriter`
  and `logger`, and no repository, store or error center: a save and a removal are the writer's, which
  reports a refusal to the root's `errorCenter` and records the change every sibling screen reloads on, and
  the sheet's view mounts the popup itself. `onWritten` is the caller's: `SessionNotesSection` takes what a
  write left of the notes (`SessionNotesWrite`) and draws it before the session's page has read the booking
  again (`lily/App/AppDependencies+SessionNotes.swift:AppDependencies.makeSessionNotesViewModel`).
- A booking card of a conversation finds its reader's side without a request (2026-12-12, Phase 3):
  `bookingSides` is a `BookingSideReader` over `identity`, the caller's bookings and the own-coach store, the
  same two stores every coaches screen reads, behind their protocols. Where the room's rows do not say which
  side the caller is on, the reader asks those stores as they stand, and nothing of the backend. It is made
  per read and keeps nothing; `BookingRowView` hands its answer to `bookingNotices`, the one opener
  (`lily/App/AppDependencies+BookingSide.swift:AppDependencies.bookingSides`; the rule,
  [Chat Services](../Features/Chat/Services/EGM.md)).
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
  calls `sync.interestsDidSettle(active: scenePhase != .background)` (since 2026-12-19 when the last page drawn
  over the entry has gone, the interests page or the welcome offer after it: `showsEntryPage`, the entry of that
  date below)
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
  before). `MainTabView` is still handed `showsShell && !showsInterests` (`!showsEntryPage` since 2026-12-19),
  so while `isLeavingShell` is set the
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
  frozen-aurora flag and the layout provider (and, since 2026-12-13, under `\.sharePresenter`), so the sign-in and join sheets a group chat invite link asks for read
  all three; the modifier owns `.onOpenURL`, `.onContinueUserActivity(NSUserActivityTypeBrowsingWeb)` and both
  sheets, the root only mounts it. Since 2026-12-11 (Phase 2) both handlers hand the URL to
  `dependencies.receiveLink(_:)` (to `inviteLinks.receive(_:)` until then), and the same modifier puts the
  root's `coachSharing` into the environment, held in state for the life of the root so the environment below
  does not change with every pass of its body (`coachSharing(dependencies:)`): it is the one place over every
  screen that is given the root's dependencies. There is no custom URL scheme: any app could claim one and
  take the token
  (`lily/App/AppRootView.swift:AppRootView.body`,
  `lily/Features/GroupChats/Views/InviteLinkPresenter.swift:View.inviteLinkSheets(dependencies:)`,
  `lily/Features/Coaches/Views/CoachSharingEnvironment.swift:View.coachSharing(dependencies:)`).
- `makeDefault` ends in `.openingLaunchURL(from: arguments)`: a release build's argument list is empty, so the link
  can only arrive as a universal link there (`lily/App/AppDependencies+GroupChats.swift:AppDependencies.openingLaunchURL(from:)`).
- A link the app is opened with is offered to the group chat invite link router first and to the coach link
  router second (2026-12-11, Phase 2): `receiveLink(_:)` is `inviteLinks.receive(url) || coachLinks.receive(url)`
  (since 2026-12-18 that is `openLink(_:)`'s last line, after `await sessionController.restore()`; the order
  of the routers is unchanged),
  so the coach links are asked only about a URL the invite router did not keep, and the answer is `true` when
  either took it. The two kinds of link do not overlap (`/join` with the token in the fragment, `/coach/<id>`),
  so the order decides no link's fate: a coach's link leaves a waiting invite link and its sheet as they are,
  an invite link in a build without group chats is offered on and is no coach link, and any other URL moves
  nothing. All three ways in end there: `.onOpenURL` and `.onContinueUserActivity` on the root's
  `inviteLinkSheets(dependencies:)`, and `openingLaunchURL(from:)` for a debug launch's `-open-url`. A link
  tapped in a message does not pass through it: the system never hands an app its own universal link back, so
  the transcript's `MessageLinkOpener` is handed `inviteLinks` and `coachLinks` and asks them itself, in the
  same order, leaving any other address to the browser
  (`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener.takes(_:)`). `coachLinks` is a new
  `CoachLinkRouter` per read, which keeps no state: it acts on `navigation` at once and for anyone, a guest
  included, since a coach's page is a public read. The shell's sheets go down and the coach's page stands alone
  over Find on the Coaches tab (`navigation.showCoaches(.find, pushing: CoachDestination(id:))`), the same link
  received again showing that page and pushing nothing; the page reads the coach itself and says so when there
  is none. Nothing is presented for a coach's link, so one received under the landing changes `navigation`
  alone: the tab, the pane and the path are set while the shell's tabs hold nothing
  (`MainTabView.showsContent`), and the page is what the Coaches tab holds when the shell is shown. An invite link
  under the landing raises the sign-in sheet over it instead, since a join needs an account. In a build whose
  shell draws no Coaches tab the coach router takes no link and `receiveLink` answers `false` for it
  (`lily/App/AppDependencies+CoachShare.swift:AppDependencies.receiveLink`, `AppDependencies.coachLinks`,
  `lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter.receive(_:)`,
  `lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.receive(_:)`).
- The invitation's sheet reads and writes the usual text through the one own-coach store (2026-12-11, Phase 2):
  `makeApproveInviteViewModel(for:approval:)` hands the sheet `myCoach` behind `any CoachProfileStore`, never
  the own-coach repository, so the sheet opens on the usual text of the coach the store holds, with no request,
  and a usual text saved from one sheet is what the next one opens on once that save has landed
  (`lily/Features/Coaches/State/MyCoachStore+Invitation.swift:MyCoachStore.saveInvitation(_:)`). The approval
  itself is not the sheet's: `approval` is the write of the screen that raised it (the Coaching pane's or a
  session page's), so each screen answers a request by its own rules and the sheet is told only whether it
  landed. `coachSharing` and `makeCoachShareViewModel(for:)` copy to `groups.pasteboard`, the one
  `SystemPasteboard` the invite link's sheet copies to
  (`lily/App/AppDependencies+ApproveInvite.swift:AppDependencies.makeApproveInviteViewModel`,
  `lily/App/AppDependencies+CoachShare.swift:AppDependencies.coachSharing`).
- Every shell command is a no-op outside the shell and, since 2026-12-01, while the interests prompt covers it
  (`!dependencies.interestsPrompt.coversShell`: under the page, where a wizard asked for would pop up the moment
  it closes, and on the landing held for a registration's check) and, since 2026-12-04, while the shell is on its
  way out under the landing (`!navigation.isLeavingShell`: a shortcut is no more to reach it than a touch), and
  the group and tournament commands exist only under their
  feature flags (`lily/App/ShellCommands.swift:ShellCommands.inShell`); both notification-center callbacks are
  `nonisolated` and only a `PushTap` crosses to the main actor (`lily/App/LilyAppDelegate.swift:LilyAppDelegate`);
  one `AppDependencies` per process (`lily/App/LilyApp.swift:LilyApp`).
- The unit tests' host builds no root (2026-12-23). `LilyApp.dependencies` is `nil` exactly when
  `AppConfig.TestHost.isHosting()` (the environment holds `XCTestConfigurationFilePath`), judged once when the
  `App` value is made, in every build configuration (superseded 2026-12-24, the entry of that date below: in
  debug builds alone). Without a root there is no `AppRootView`, so no
  `sync.restore()`, no `ShellSync.run`, no API client, no Amplify and no `AppLocale.set` from the host (the
  process-wide locale stays at the system's until a suite builds a root of its own), and no shell command. The
  scene is still a `WindowGroup`, so `UIApplication.shared.connectedScenes` holds the `UIWindowScene` the hosted
  suites put their windows in. An app launched by a UI test, by Xcode's Run or by a person has no such variable
  and builds its root as before (`lily/App/LilyApp.swift:LilyApp`,
  `lily/Config/AppConfig+TestHost.swift:AppConfig.TestHost.isHosting(environment:)`).
- One store of the caller's packs, built for the booking writer and held twice (2026-12-12, Phase 4).
  `CoachDependencies.init` builds the one `MyPacksStore` over `repositories.packs` and the coach-changes
  counter and hands it to the one `BookingWriter` as `packs:`, so a booking write moves its pack's count in the
  store the screens read, with no read. `makePackDependencies()` hands that same instance, `coaches.myPacks`,
  to `PackDependencies`, whose `PackWriter` applies its answers to it, and `AppDependencies.myPacks` answers it
  behind `any PacksStore`: My sessions, a coach's page, the request sheet, the booking page, the Coaching pane
  and the panes' counts all read one store, and both writers write one. The packs share the coaches' counter
  (`coachChanges`), since a session booked from a pack or cancelled changes what the pack has left; there is
  no counter of packs. The store is a session observer once: `PackDependencies.sessionObservers` holds it and
  `CoachDependencies.sessionObservers` does not, so a session's end clears it one time. `packs` is lazy like
  `coaches` and first built by the observers' line of `finishWiring`, which builds `coaches` on the way
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`,
  `lily/App/AppDependencies+Packs.swift:AppDependencies.makePackDependencies`,
  `lily/App/AppDependencies.swift:AppDependencies.finishWiring`).
- A notice about a pack reaches the booking notices' opener (2026-12-12, Phase 4). `packNotices` is
  `coaches.bookingNotices` behind `any PackNoticeOpening`: the one opener that settles the pane for a booking's
  notice settles it for a pack's, whichever way it arrived. `makeInboxViewModel()` hands it to the inbox
  (`packNotices: packNotices`), `wireBookingNotices()` sets it on the push coordinator
  (`PushCoordinator.packNotices`, optional and set before `init` returns, like `bookingNotices`), and a pack's
  card in a conversation calls it through `dependencies.packNotices`
  (`lily/Features/Chat/Views/PackRowView.swift`). The inbox store's `onLiveItem` closure bumps the
  coach-changes counter for an item whose `booking` or `pack` is set and for no other. The same call hands the
  counter to the realtime controller (`groups.realtime.coachChanges`, optional and `nil` in a controller built
  outside the root), which records a change for a session's or a pack's row of a room that is not open
  ([Core/Realtime](../Core/Realtime/EGM.md)); the closure and the controller hold the `ChangeTracker`, not the
  root (`lily/App/AppDependencies+PackNotices.swift:AppDependencies.packNotices`,
  `lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`,
  `lily/App/AppDependencies+Inbox.swift:AppDependencies.makeInboxViewModel`).
- A pack request's id outlives its sheet and goes with the session (2026-12-12, Phase 4). `packRequests`
  makes a `SnapshotPackRequestLedger` over `listSnapshots`, the store the session's other per-caller device
  hints live in, on every read: the ledger holds nothing itself, so each sheet's model gets its own and all of
  them read one file per caller. `listSnapshots` is the last session observer, so the ids are swept with the
  session and on a fresh start, and a mock run, whose snapshot store keeps nothing, repeats no id
  (`lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.packRequests`). A request that went through
  lands the caller on My sessions at the tab's root once its sheet closed (`onDone`,
  `navigation.showCoaches(.mySessions)`; superseded 2026-12-15/16, the improvements round: the tab's host
  leads on under the sheet, see that round's items), where it waits under "My packs"
  (`lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.makePackRequestViewModel`).
- The Coaching pane's packs and its reads (2026-12-12, Phase 4). `makeCoachingPacksViewModel()` makes a model
  over the one store and the one pack writer; `CoachesView` keeps one for the pane and its refresh, and the
  model holds no list of its own, so another made over the same store shows the same packs.
  `makeCoachingPaneReads(coaching:packs:)` is a value over the two models the root view keeps and the own
  coach, made where it is needed: the pane's look and the Coaching side of pull-to-refresh ask for both lists
  together and tell a failed look once (the bookings' read tells its own failure, the packs are read quietly
  beside it and tell theirs only when the bookings answered; a refresh reads the own coach after both). My
  sessions' pull-to-refresh is `refreshMySessions()`, the bookings and then, when they answered, the booker's
  packs, so a connection that is not there earns one popup
  (`lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.refreshMySessions`).
  `makeCoachPaneCounts(coaching:)` hands the counts the packs store, so the Coaching title counts
  the pack requests that wait with the booking requests and the proposed times, still asking the backend
  nothing (`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingPacksViewModel`,
  `AppDependencies.makeCoachingPaneReads`, `AppDependencies.makeCoachPaneCounts`; the rules are in
  [Coaches ViewModels](../Features/Coaches/ViewModels/EGM.md)).
- The mock inbox reads its pack notices off the world (2026-12-12, Phase 4): the mock group set writes the
  inbox's notices from the coaches world's stored coaches, bookings and, now, packs as the world starts
  (`MockInboxFixtures.bookingNotices(coaches:bookings:packs:now:)`), and none without a world
  (`lily/App/AppDependencies+GroupMocks.swift`; the fixtures are in
  [Inbox Implementations](../Features/Inbox/Implementations/EGM.md)).
- **2026-12-13.** One share presenter for the app's lifetime: `sharePresenter` is a `lazy var`, so the value
  the root writes into the environment is the same object on every pass of its body, and no share control is
  re-created by a changed environment [`lily/App/AppDependencies.swift:AppDependencies.sharePresenter`]. The
  composition root is still the only place that names `SharePresenter` and `WindowShareStage`. Activity's
  sessions follow the `coaches` flag at the factory, not in the view model: without the feature no reader is
  made and nothing of coaches is read [`lily/App/AppDependencies+Profile.swift:AppDependencies.makeActivityViewModel(coaches:)`].
  A session row on Activity lands as a notice does: the reader's opener is the root's `bookingNotices`, so
  the profile sheet goes down and the session's page stands over the pane of the side the caller was on
  [`lily/App/AppDependencies+Profile.swift:AppDependencies.makeSessionHistoryReader()`].
- **2026-12-15/16 (improvements), one host per sheet, made once.** `CoachDependencies.init` builds the two
  hosts with `makeRequestSheets(over:logger:)` and keeps them for the root's lifetime, so there is one
  presentation of a session request's sheet and one of "Get a pack", above the Coaches stack
  (`CoachesTab` mounts both). Every schedule page's view model and every "Get a pack" model is handed the
  same host [`lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`, `lily/App/AppDependencies+CoachRequest.swift:CoachDependencies.makeRequestSheets(over:logger:)`].
- **2026-12-15/16 (improvements), where a request that went through leads.** Each host is given two closures
  over the navigation, held weakly. `leadsOnUnderSheet` is `withoutAnimation { navigation?.landOnCoaches(.mySessions,
  for: request) }`: the landing alone, in one frame, with every sheet left standing, the host's own above
  all. `leadsOn` is `navigation?.showCoaches(.mySessions, for: request)`: with no sheet of the host's up, the
  landing every other route makes, the shell's sheets yielding. Both carry the request, so My sessions is
  asked to show its card, once. When each is called is the host's rule, not the root's
  [`lily/App/AppDependencies+CoachRequest.swift:CoachDependencies.makeRequestSheet(over:logger:)`,
  `lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost`].
- **2026-12-15/16 (improvements), the sheets yield with the shell's.** `makeRequestSheets` sets
  `navigation.lowersRequestSheets` to a closure that holds the two hosts and calls `yield()` on each, as
  `CoachDependencies.init` sets `lowersReviewSheet` for the review. The navigation holds the hosts and they
  hold it weakly: neither keeps the other alive. Both hosts are session observers, so a session's end takes
  the sheet down and an answer that comes after it lands nobody
  [`lily/App/AppDependencies+CoachRequest.swift:CoachDependencies.makeRequestSheets(over:logger:)`, `lily/App/AppDependencies+Coaches.swift:CoachDependencies.sessionObservers`].
- **2026-12-18, one check, built in one place.** `places` and `makePlaces` both answer a `ShellPlaceKeeper`
  over the root's `identity`, `navigation` and `logger`; `places` makes one per read, which is sound because
  the keeper holds no state and reads the identity and the navigation at each call. A factory that hands a
  screen no keeper leaves it with `NoPlace` where the view model has that default, which opens nothing and
  logs a warning: fail closed. The seven Coaches sites, Home's next session, the inbox, the two openers, the
  conversation starter and the room opener are all handed the shell's
  [`lily/App/AppDependencies+Places.swift:AppDependencies.makePlaces(identity:navigation:logger:)`].
- **2026-12-18, a link is opened after the session check, once.** `receiveLink(_:)` is for a caller that
  cannot wait (`onOpenURL`, a continued browsing activity, `openingLaunchURL(from:)`): it starts
  `openLink(_:)` in a task of its own. `openLink` awaits `sessionController.restore()` and then asks the invite
  links and, if they did not keep it, the coach links. A link can open the app, and the first frame then
  stands on the cached session, which the check may yet end or replace: routed before it, the link was swept
  with a session the pool no longer had, or left under the tab a restored session starts on. After the check
  it is routed for whoever is signed in then, or under the landing for whoever comes in; with the check
  answered nothing is waited for (`restore()` verifies once per process)
  [`lily/App/AppDependencies+CoachShare.swift:AppDependencies.openLink(_:)`].
- **2026-12-18, a tapped notification joins the same check.** `PushCoordinator.handleTap(_:)` keeps the tap,
  awaits `confirmSession` and then opens what is pending; the root's closure is `sessionController.restore()`.
  The openers behind it then drop an answer whose caller left during the fetch (`places`)
  [`lily/App/AppDependencies.swift:AppDependencies.init`, `lily/Core/Push/PushCoordinator.swift:PushCoordinator.handleTap(_:)`].
- **2026-12-18, the stay is counted at the root.** `countsStays` stands on `AppRootView`, where the scene's
  phase is read for the app's whole life, and counts only `.background`. SwiftUI runs no `onChange` for a
  page under a pushed one or under a sheet, so a page that counted its own returns heard nothing while a
  chat stood over it; and while the scene is merely inactive (Control Centre, a system alert) the app keeps
  its realtime connection, so that is no stay [`lily/App/AppRootView.swift:AppRootView.body`,
  `lily/Core/Changes/AppStays.swift:AppStays`].
- **2026-12-18, Home's reads live as long as the app.** `homeLoads` is lazy and made once, so an occasion that
  follows another finds the reads the first one asked for and takes none of them down
  [`lily/App/AppDependencies+Shell.swift:AppDependencies.makeHomeLoads()`].
- **2026-12-18, the become-a-coach flow's exits lead where they say.** `onDone` still lands on Coaching when
  the coach is stored. `onCoaching` lands there again only if the tabs no longer show that pane's root (a
  link or a notice may have taken the tab under the flow since the submit); `onSchedule` always lands on
  Coaching with the schedule the one page over it, where it pushed on whatever stood on the tab
  [`lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachWizardModel()`].
- **2026-12-19, Premium's boundaries come as a pair.** `PremiumWiring` is the backend with the App Store or
  both in memory, chosen with the rest of the data layer: `-mock-events`, `makeMock()` and an `init` given no
  wiring get the mock pair, so a mock run never asks the App Store or Laurel about Premium
  [`lily/App/AppDependencies+Repositories.swift:Repositories.remote`, `Repositories.mock`,
  `lily/App/AppDependencies.swift:AppDependencies.init`] (`AppDependenciesPremiumTests.mockEventsSelectTheMockPairAndTheDefaultTheBackendWithTheAppStore`).
- **2026-12-19, a mock run raises no offer by itself.** Without a scene the mock wiring has `offersWelcome`
  false and `startingGames` 0 and its backend starts nobody lapsed, so no other walk meets the welcome offer or
  Home's card; `-mock-premium <scene>` asks for one. The remote wiring offers the welcome
  [`lily/App/AppDependencies+Premium.swift:PremiumWiring.mock(identity:logger:scene:)`]
  (`AppDependenciesPremiumTests.onlyTheWelcomeSceneOffersAMockRegistrationTheOffer`).
- **2026-12-19, one store, built once, and the flag's reach.** `premium` is lazy like `coaches` and first built
  by the observers' line of `finishWiring`, so the three holders exist from `init` on and hear every sign-in and
  the session's end; the welcome and the moments read the same `listSnapshots` the interests prompt reads, and
  their hints go when that store sweeps the session's snapshots. After the observers are registered
  `finishWiring` calls `premium.store.listen()` only while `AppConfig.FeatureFlags.premium` is on. With the flag
  off the holders are still built and registered, but the store does not listen, `shellPremium` is `nil` (the
  sync settles nothing and waits for no offer), the welcome and the moments are built disabled, and
  `premiumDeletionNote` is `nil`
  [`lily/App/AppDependencies.swift:AppDependencies.finishWiring`,
  `lily/App/AppDependencies+Premium.swift:AppDependencies.makePremiumDependencies()`, `AppDependencies.shellPremium`].
- **2026-12-19, the welcome offer follows the interests page.** It is drawn in the root's `ZStack` like that
  page, never presented, and only while `showsShell && !showsInterests && premium.welcome.isDue`, so the two
  follow each other with the shell never shown between them, and a sign-out takes it away with the session. The
  shell's tabs hold nothing under either (`MainTabView.showsContent` is `showsShell && !showsEntryPage`). What
  waited for the entry to clear starts when the last of the two has gone: `.onChange(of: showsEntryPage)` calls
  `sync.interestsDidSettle(active:)`, where `.onChange(of: showsInterests)` did, so the interests page giving
  way to the offer settles nothing yet. The page's failures draw in the root's `.errorPopup`, above it. The
  page's ways out (the bar's Close, the Close of a store with nothing to sell, Done and, since the merge review
  of 2026-12-20, the screen's own close when the offer meets a member the backend already knew,
  `PaywallViewModel.memberArrived()`) call `premium.welcome.settle()`; "See my profile" calls it and raises the profile sheet
  (`navigation.isProfilePresented = true`) over the shell that the going page uncovers
  [`lily/App/AppRootView.swift:AppRootView.showsWelcomeOffer`, `AppRootView.showsEntryPage`,
  `AppRootView.showProfileAfterWelcome()`].
- **2026-12-19, Profile's card leaves the sheet before the cover comes.** `openPremiumFromProfile()` asks
  `navigation.offerPremium(.profile)` for a caller who is no member: the offer is the shell's cover, and a
  cover raised under a sheet on its way down is refused, so the navigation lets the sheet go first. For a member
  it raises the store's own page over the sheet, which stays
  (`AppDependenciesPremiumTests.aMemberIsLedToTheStoresPageAndAnyoneElseToTheOffer`)
  [`lily/App/AppDependencies+Premium.swift:AppDependencies.openPremiumFromProfile()`,
  `lily/Core/Navigation/AppNavigation+Premium.swift:AppNavigation.offerPremium(_:)`].
- **2026-12-19, a store page that cannot open is said.** Both doors to the store's subscriptions page,
  Profile's card for a member and the delete page's note, go through `managePremium()`, which reports what
  `PremiumStore.manage()` throws (`.premium(.unavailable)` from the App Store's adapter) to the shared popup:
  never a tap that did nothing [`lily/App/AppDependencies+Premium.swift:AppDependencies.managePremium()`].
- **2026-12-19, the cover's going is the root's to hear.** `premiumOfferDidDismiss()` first lets the navigation
  raise the profile where "See my profile" asked for it, then asks the welcome to drop an offer kept for the
  next launch if the caller is a member by now: an account that registered inside the app is owed the welcome
  offer at its next launch, and one that subscribed under the cover meanwhile is owed none. It runs however the
  cover went, by its own buttons or lowered for a screen shown under it. The shell's run asks the welcome the
  same once it has read the caller's state (`ShellSync.offerPushThenSettlePremium()`), which also lowers an
  offer that is up for a member the backend knew, and leaves up the page of one who subscribed on it
  [`lily/App/AppDependencies+Premium.swift:AppDependencies.premiumOfferDidDismiss()`,
  `lily/Features/Premium/State/PremiumWelcome.swift:PremiumWelcome.dropIfMember()`].
- **2026-12-19, no shortcut under a Premium offer.** `ShellCommands.inShell(_:)` refuses while `isCovered`: the
  interests page or the landing held for its check, the welcome offer (`premium.welcome.isDue`) or the shell's
  cover (`navigation.premiumOffer != nil`). A create asked for there would pop its wizard up the moment the page
  closed [`lily/App/ShellCommands.swift:ShellCommands.inShell(_:)`, `ShellCommands.isCovered`].
- **2026-12-22, one bucket for the mock world.** `Repositories.mock` makes one `MockPhotoStore` and hands it to
  the events mock, the profile mock, the coaches world, the groups mock and the photo wiring, so the photo the
  caller sets through the profile mock is the one their row wears among a game's participants, in a roster and on
  their coach, and what the mock uploader put there is what a mock write publishes. The bucket is told the mock
  world's deleted account (`withoutPhoto = [MockChatFixtures.deletedUserID]`), which wears no portrait: a deleted
  account carries no photo. The remote set shares nothing of the kind: its photos are the backend's
  [`lily/App/AppDependencies+Repositories.swift:Repositories.mock`,
  `lily/App/AppDependencies+GroupMocks.swift:GroupRepositories.mock`].
- **2026-12-22, a profile photo's report in the mock world.** `GroupRepositories.mock` builds the moderation
  mock with `people: mocks.groups`, after the group mock was given the shared bucket, so a report of a profile
  photo is judged against the photos the run shows and the caller it runs as: the caller's own is refused, and
  a person who shows none is told as gone ([Groups Implementations](../Features/Groups/Implementations/EGM.md))
  [`lily/App/AppDependencies+GroupMocks.swift:GroupRepositories.mock`].
- **2026-12-22, where photos are kept.** `PhotoWiring.device` keeps downloaded photos under
  `DiskPhotoCache.defaultDirectory` (`Caches/Photos`), across launches and sessions. `PhotoWiring.mock` keeps them
  in a folder of its own under the temporary directory, named anew for each wiring
  (`AppConfig.Media.mockCacheDirectoryPrefix` and a new UUID), so the mock world's drawn
  photos never reach the device's cache; nothing removes the folder, which is the temporary directory's to
  clear. Both prepare through `ImagePhotoPreparer`; only the fetcher and the
  uploader differ [`lily/App/AppDependencies+Photos.swift:PhotoWiring.device(logger:)`, `PhotoWiring.mock(store:mockPicker:logger:)`].
- **2026-12-22, the stand-in pick.** `standInPick` is `nil` on the device wiring and in a mock run without
  `-mock-attachment-picker`. With the argument it answers a drawn portrait whose seed counts the picks, so photos
  picked one after the other can be told apart; the two photo models read it at the tap that would open the
  library [`lily/App/AppDependencies+Photos.swift:PhotoWiring.standInPicker()`].
- **2026-12-22, one loader, in the environment.** `photos` is built once in the designated `init`, and the root
  hands its loader to every view below it, sheets included, since the write stands above the modifiers that
  present them. A view outside the root (a preview) has no loader and draws the initials
  [`lily/App/AppDependencies.swift:AppDependencies.photos`, `lily/App/AppRootView.swift:AppRootView.body`].
- **2026-12-22, who is offered photos.** `offersPhotos` is `me.photosEnabled`: false until `GET /api/me` has
  answered for the caller and against a backend without the bucket, and with it there is no camera mark on the
  profile's circle, no Photos row on the coach profile editor and no photos step in the become-a-coach flow (the
  wizard model is handed no photos model). Drawing a photo someone has is not behind it
  [`lily/App/AppDependencies+Profile.swift:AppDependencies.offersPhotos`,
  `lily/App/AppDependencies+CoachDoors.swift`].
- **2026-12-22, two models for a coach's photos.** `coachPhotos` is one `CoachPhotosModel` for the app's lifetime
  over the own-coach store, so an upload goes on while its page is left and is seen when the page is opened
  again; the Coaches stack's photos page and the library and camera pages over it read the same one. The
  become-a-coach flow gets a model of its own that defers adding (`defersAdding: true`), since there is no coach
  to add to until the flow has stored one. Both write through `coachPhotoWriter`, which is the own-coach store
  [`lily/App/AppDependencies.swift:AppDependencies.coachPhotos`,
  `lily/App/AppDependencies+CoachPhotos.swift:AppDependencies.makeCoachPhotosModel(defersAdding:)`].
- **2026-12-22, what is on its way goes with the session.** `coachPhotos` outlives its page but not its caller:
  it is registered with the session's observers, so the pictures still uploading when a session ends are given up
  and never join the next caller's coach. The flow's model is not registered; the wizard model gives its
  pictures up when the flow is left
  [`lily/App/AppDependencies.swift:AppDependencies.finishWiring(recorder:expiry:)`,
  `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.sessionDidEnd()`].
- **2026-12-22, the account's photo and the coach's circle.** A coach's circle is their account's photo, so a
  photo the caller sets or removes marks the own-coach store stale, as a rename does, and the coach is read again
  when next shown [`lily/App/AppDependencies+Coaches.swift`,
  `lily/Features/Profile/State/ProfileStore.swift:ProfileStore.onPhotoChanged`].

- **2026-12-24, the test host is a debug build's (supersedes "in every build configuration").**
  `LilyApp.makeDependencies()` asks `AppConfig.TestHost.isHosting()` inside `#if DEBUG` alone; a release build
  always builds the root [`lily/App/LilyApp.swift:LilyApp.makeDependencies`]. The same function sweeps
  `unsentFiles` once the root is built ("launch"). `GroupDependencies.sessionObservers` lists
  `attachments.unsentFiles` right after `outbox`, so the outbox's uploads stop and its bubbles' files go before
  the folder is swept [`lily/App/AppDependencies+Groups.swift:GroupDependencies.sessionObservers`].

- **2026-12-24, the last polish.** The folder of unsent attachment files is the data layer's to name: `GroupRepositories.remote` names
  `UnsentFiles.defaultDirectory` and builds its preparer over it; `GroupRepositories.mock` names a folder of its
  own (`UnsentFiles.mockDirectory()`) and builds whichever preparer the run asks for over that;
  `AttachmentDependencies` builds `UnsentFiles` over `repositories.unsentDirectory`, so a root sweeps the folder
  its own preparer writes into and no other [`lily/App/AppDependencies+Groups.swift:GroupRepositories.remote`,
  `lily/App/AppDependencies+GroupMocks.swift:GroupRepositories.mock`,
  `lily/App/AppDependencies+Chat.swift:AttachmentDependencies`]. `GroupDependencies.init` sets
  `realtime.onRoomRemoved` to `outbox.discardAll(in:)` [`lily/App/AppDependencies+Groups.swift:GroupDependencies`].
- Since 2026-12-25 `GroupRepositories.remote(...)` hands the attachment loader `AttachmentLoader.makeSession()`
  (a default-configuration session before), so the root's downloads keep nothing in the shared URL cache
  [`lily/App/AppDependencies+Groups.swift:GroupRepositories.remote`]; pinned by
  `SessionsKeepNoResponsesTests.theRootDownloadsAttachmentsWithoutAURLCache`.
- Games follow memberships (2026-12-25). `finishWiring` hands Mine's `onLeft` to `wireGamesToMemberships()`: a game's
  room or a private community leaving Mine moves `eventChanges` once, so the lists of games reload and an open
  event detail reads its game again; a public group or a conversation leaving Mine moves nothing there. The
  event detail's and the roster page's view models are made with `eventChanges`
  [`lily/App/AppDependencies+Events.swift:AppDependencies.wireGamesToMemberships`].

- **2026-12-25** (review findings XB-05, LE-03, LA3-01). `makeTournamentDetailViewModel(for:onChange:)`,
  `makeCoachScheduleViewModel(for:)` and `makeNewTimeViewModel(for:)` hand their view models the app's stay
  (`stays.current`) (`lily/App/AppDependencies+Tournaments.swift`, `lily/App/AppDependencies+CoachRequest.swift`,
  `lily/App/AppDependencies+NewTime.swift`).

- **2026-12-25.** `makeDeleteAccountViewModel()` hands the flow `premium.store` as its subscription while
  `AppConfig.FeatureFlags.premium`, `nil` otherwise (`AppDependencies+Profile.swift`). `makeErrorCenter` gives
  the centre a `SystemScreenReader` with and without `-hold-popups` (`AppDependencies+Knobs.swift`).
- **2026-12-26.** `[lily/App/AppDependencies+Events.swift:AppDependencies.wireGamesToMemberships]`: when the caller
  leaves a private community, besides the games' cleanup the detail cache drops that group's private tournaments
  (`TournamentDetailCache.removePrivate(hostedIn:)`), their rooms leave Mine, and `tournamentChanges` records a
  change. The store is captured weakly in its own `onLeft`.

- **2026-12-26** (LD-03). `makeInboxViewModel()` hands the inbox the shared `BlockListStore` and a report factory titled
  "Report person"; `makeUserProfileViewModel(for:)` hands the profile the same block list and an `onBlocked`
  that drops that person's items from `InboxStore`; the mock world's inbox reads the moderation mock's block
  list [`lily/App/AppDependencies+Inbox.swift:AppDependencies.makeInboxViewModel()`,
  `lily/App/AppDependencies+People.swift:AppDependencies.makeUserProfileViewModel(for:)`,
  `lily/App/AppDependencies+GroupMocks.swift:GroupRepositories.mock`].

## Side Effects

- Process-wide: `UNUserNotificationCenter.current().delegate = self` and `LaunchAnimations.freeze()` at launch
  (`lily/App/LilyAppDelegate.swift:LilyAppDelegate.application(_:didFinishLaunchingWithOptions:)`);
  `LaunchAnimations.resumeAfterFirstFrame()` on the root's `onAppear` (`lily/App/AppRootView.swift:AppRootView.body`)
  and, in the unit tests' host, on the placeholder's (`lily/App/LilyApp.swift:LilyApp.body`, 2026-12-23), so a
  hosted suite's UIKit transitions animate as they did beside the root;
  `AppLocale.set` handed to `LanguageStore` moves the process-wide locale (`AppDependencies.makeDefault`).
- Push: token, failure and tap go to the singleton `PushEventRelay.shared` (`lily/App/LilyAppDelegate.swift`); no
  `registerForRemoteNotifications` call is in this directory.
- Scene phase: `.background` runs `Task { await dependencies.interactionRecorder.flush() }`; `.task` runs
  `sync.restore()` and, per `SyncKey`, `sync.run(active:user:)`; a change of `myGroups.groups` calls
  `realtime.syncRooms()` and a bump of `myGroups.loadVersion` (a load, never a local change) calls
  `unreadCenter.apply(groups:)`; `showsInterests` turning false (since 2026-12-19 `showsEntryPage`, the
  interests page or the Premium welcome offer after it) spawns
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
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`). Since 2026-12-11 the door's hints are
  kept there as well: `coachDoorHints` hands the store to `SnapshotCoachDoorHints`, which saves one small
  value per caller, a guest being one, under `AppConfig.Lists.coachDoorSnapshot` when the caller puts Find's
  card away (`lily/App/AppDependencies+CoachDoors.swift:AppDependencies.coachDoorHints`).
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
- A link the app is opened with (2026-12-11, Phase 2): `receiveLink(_:)` asks no network and writes nothing
  itself. Through `inviteLinks` an invite link becomes `inviteLinks.pending` and the shell's sheets go down;
  through `coachLinks` a coach's link calls `navigation.showCoaches(.find, pushing:)`, which lowers the shell's
  sheets, selects the Coaches tab and sets its pane and its path; the page that path names reads its coach
  when it is drawn (`makeCoachPageViewModel(for:)`). Log lines are the routers': under `.groups` the invite
  router's, which never carry a URL or a token (a debug line for a URL that is no invite link, a coach's link
  among them); under `.coaches` one info line of the coach router with the coach's id, "opened their page", or
  "switched off in this build" where the shell draws no Coaches tab; and for `-open-url` with a value that is
  no URL the `.network` warning of `url(following:in:logger:)`
  (`lily/App/AppDependencies+CoachShare.swift:AppDependencies.receiveLink`,
  `lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter.receive(_:)`).
- A message sent from outside a chat (2026-12-11, Phase 2): the `RoomMessageSender` under every
  `makeSessionMessenger()` is handed the root's `chatRepository`, `chatHistory`, `myGroups`, `groups.catchUp`,
  `realtime` and `errorCenter`, so a first line to a coach from "Request sent" is stored in the cached room,
  noted on Mine without a reload, follows a channel epoch newer than the one known, and reports a failure to
  the shared popup; what the sender does with them is in [Chat Services](../Features/Chat/Services/EGM.md)
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeRoomMessageSender`). The invitation's sheet
  writes through `myCoach` (the usual text) and through the `approval` closure of the screen that raised it;
  the share sheet's Copy writes the link to `groups.pasteboard`
  (`lily/App/AppDependencies+ApproveInvite.swift:AppDependencies.makeApproveInviteViewModel`,
  `lily/App/AppDependencies+CoachShare.swift:AppDependencies.makeCoachShareViewModel`).
- A page's chat (2026-12-11, Phase 2): `message()` on a session's page or a coach's page, once its
  conversation opened, appends one `ChatDestination` to `navigation.coachesPath` through the `onConversation`
  the root handed the view model; nothing is presented, and the path's change drops the record of a landed
  page (`coachesLanded`), as every push on that path does
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`,
  `lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel`).
- A session's new time (2026-12-12, Phase 3): `pickNewTime()` on a session's page appends one
  `NewTimeDestination` to `navigation.coachesPath` through the `onNewTime` the root handed the view model;
  nothing is presented, and the push drops the record of a landed page as every push on that path does. When
  the page of starts leaves, the `onLeave` the root handed it calls the destination's hand-over (the session's
  page takes the booking) and then `popCoaches(from:)`, which removes the last entry of `coachesPath` or
  nothing. The page's requests are the bookings boundary's: `moveSlots` for the starts (`GET
  /api/bookings/{id}/slots` against the backend), `booking(id:)` after a refusal, and the proposal through
  `bookingWriter`. The root logs nothing for any of it; the lines are the picker's and the writer's
  (`lily/App/AppDependencies+NewTime.swift:AppDependencies.makeNewTimeViewModel`,
  `lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`).
- What a booking write leaves behind (2026-12-12, Phase 3): every write a screen makes goes through the
  `CoachSideBookingWriter` in `coaches.bookingWriter`. Beside the writer's own effects (the request, the
  caller's bookings or the coach-changes counter, the popup, the log), an answer for a booking the caller
  coaches is kept in `coaches.coachAnswers`, in memory, one per booking, until the session ends: the ledger is
  registered with `sessionController` among `coaches.sessionObservers` and logs under `.cache` at debug when
  it keeps one and when it drops them. The notes' sheet (`makeSessionNotesViewModel(for:onWritten:)`) writes
  through the same writer and calls the section's `onWritten`. `makeCoachPaneCounts(coaching:)` and
  `bookingSides` read what is held and make no request; the side reader logs one debug line under `.coaches`,
  the booking's id and the side, when it settles a side the room's rows do not name
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`,
  `lily/App/AppDependencies+SessionNotes.swift:AppDependencies.makeSessionNotesViewModel`,
  `lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachPaneCounts`,
  `lily/App/AppDependencies+BookingSide.swift:AppDependencies.bookingSides`).
- Logging through `OSLogLogger()`: `.auth` for `-reset-session`, mock auth, the mock user id and guest mode;
  `.events`, `.chat`, `.push`, `.groups` and `.auth` for each mock knob (`AppDependencies.makeRepositories`; the
  `.auth` info line is `-mock-interests`' "Launch argument left the mock profile's interests unanswered", the
  `.coaches` one `-mock-coach`'s "Launch argument made the mock caller a coach", joined 2026-12-07 by
  `-mock-review-prompt`'s "Launch argument asked for the review prompt over the shell"; both `.coaches` lines
  are written by `MockCoachOptions.init(arguments:logger:)`, which `makeRepositories` calls for a mock run
  alone, `lily/App/AppDependencies+Mock.swift:MockCoachOptions`); `.network` for a
  base-URL override or a malformed URL; `.chat` for a realtime-endpoint override; `.localization` for the language
  argument; `.ui` for `-hold-popups` and `-freeze-aurora` (`lily/App/AppDependencies+Knobs.swift`).
- Session packs (2026-12-12, Phase 4). Building `packs` makes no request: the store reads when a screen asks
  it to (`ShellSync` reads no packs; the Coaches root reads the coach's side quietly, beside the coach's
  bookings, for a coach while another pane shows, through `dependencies.myPacks`). `wireBookingNotices()`
  writes two more properties of other objects, once,
  `push.coordinator.packNotices` and `groups.realtime.coachChanges`, and its inbox closure now bumps the
  coach-changes counter for a live pack notice as for a booking's. Each read of `packRequests` makes one
  `SnapshotPackRequestLedger`, which touches the disk only when its model asks (one snapshot file per caller,
  through `listSnapshots`; nothing in a mock run). `refreshMySessions()` costs `GET /api/me/bookings` and, when
  that answered, `GET /api/me/packs?role=booker`; the Coaching pane's refresh the coach's bookings and the
  coach's side of the packs together, then the own coach. The root logs nothing of its own for packs: the
  remote packs boundary is handed the root's `logger` for its one warning about a backend without packs
  (`lily/App/AppDependencies+Coaches.swift:CoachRepositories.remote`,
  `lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.refreshMySessions`,
  `lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices`).
- **2026-12-13.** Reading `sharePresenter` the first time makes the presenter and its stage; nothing is
  presented or logged until a share is asked for. `makeSessionHistoryReader()` makes a reader per call and
  reads nothing by itself [`lily/App/AppDependencies.swift:AppDependencies.sharePresenter`,
  `lily/App/AppDependencies+Profile.swift:AppDependencies.makeSessionHistoryReader()`].
- **2026-12-15/16 (improvements).** Building the lazy `coaches` now also writes
  `navigation.lowersRequestSheets`, beside `lowersReviewSheet`, and registers the two hosts with the session
  controller among `coaches.sessionObservers`. The hosts log under `.coaches`; the root's closures log
  nothing [`lily/App/AppDependencies+CoachRequest.swift:CoachDependencies.makeRequestSheets(over:logger:)`, `lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`].
- **2026-12-18.** `receiveLink(_:)` spawns one unstructured `Task` per link; `openLink(_:)` suspends on the
  session check. `AppRootView` writes `stays.current` through `appWentToBackground()` each time the scene
  reaches the background. Building `PushDependencies` and `CoachDependencies` each makes a keeper of its own
  over the same identity and navigation. The root's new closures log nothing
  [`lily/App/AppDependencies+CoachShare.swift:AppDependencies.receiveLink(_:)`, `lily/App/AppRootView.swift:AppRootView.body`].
- **2026-12-19, Premium.** Building the lazy `premium` makes the store and the two holders, which read the
  session's snapshots once each for a signed-in user (the welcome's pending flag, not read with the flag off; the
  moments' record; a mock run keeps neither). In a build with Premium `finishWiring` starts the store's one
  listening task on the App Store's updates, for the app's lifetime, and every active run of the sync ends with
  `PremiumStore.settle()`: one `GET /api/me/premium` a session (and again once the record on file ran out with
  no purchase owed) and a
  `POST /api/me/premium/apple` per purchase the record does not reflect. `PremiumWiring.mock` logs under
  `.premium`, at info, the scene a launch asked for; the root's other Premium code logs nothing.
  `premiumDeletionNote` and `openPremiumFromProfile()` may raise the store's subscriptions page, and report to
  `errorCenter` when it cannot open; the second otherwise lowers the profile sheet and raises the shell's cover.
  `premiumOfferDidDismiss()` may write `navigation.isProfilePresented` (the navigation's) and the welcome's
  pending snapshot, with one info line of the welcome's when it drops a kept offer. `AppRootView` builds a
  `PaywallViewModel` for the welcome offer while it is due, and `showProfileAfterWelcome()` writes
  `navigation.isProfilePresented`
  [`lily/App/AppDependencies.swift:AppDependencies.finishWiring`,
  `lily/App/AppDependencies+Premium.swift:PremiumWiring.mock(identity:logger:scene:)`,
  `lily/App/AppRootView.swift:AppRootView.showProfileAfterWelcome()`].
- **2026-12-22, photos.** Building `AppDependencies` makes the photo loader, its disk cache (no file is touched
  until a photo is stored or looked up) and, on the device wiring, two `URLSession`s: an ephemeral one for
  downloads and the photo uploader's own upload session. `finishWiring` reads `coachPhotos`, so the model is made
  with the root, after the lazy `coaches` it writes with. The root's photo code logs nothing; the lines are the
  loader's, the cache's, the uploader's and the models'
  [`lily/App/AppDependencies.swift:AppDependencies.init`, `lily/App/AppDependencies+Photos.swift:PhotoDependencies.init(wiring:logger:)`].

- **2026-12-24.** A launch outside the test host removes every file under `tmp/UnsentAttachments`.
- 2026-12-25: with `-mock-hosted-game` among the launch arguments (debug builds, the mock world) one info line,
  "Launch argument requested the game the caller hosts" [`lily/App/AppDependencies+Repositories.swift`].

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
  (since 2026-12-11, Phase 2, once the test's `finishRequest()` has closed the sheet that says the request was
  sent)
  on the Coaches tab with the stack emptied and `coachesSegment` at `.mySessions`; the request waits in the
  agenda of `makeMySessionsViewModel()`; a schedule page opened again no longer offers the start; and withdrawing
  the request moves it among the called-off ones (`agenda.calledOff`, cancelled). With slice Y4 (2026-12-07), in
  the same suite:
  `becomingACoachLandsOnTheCoachingPane` (a draft filled in `makeCoachWizardModel()`'s editor and submitted over
  the mock is stored as the caller's coach, under the caller's id; the caller lands on the Coaches tab with the
  stack emptied and `coachesSegment` at `.coaching`, and no error is reported) and
  `theMockCoachsPaneListsTheRequestsAndAnApprovalMovesOne` (under `-mock-coach`,
  `makeCoachingDashboardViewModel()` lists the mock world's two requests and its agreed session, and an approval
  moves a request among the agreed ones; since 2026-12-12, Phase 3, the agreed sessions are two, Mia's and
  Felix's, in that order). `makeCoachingScheduleViewModel()` and a stored coach's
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
  holds the five booking kinds (seven since 2026-12-12, Phase 3, with `bookingNotes` and
  `bookingTimeProposed`), and `makeInboxViewModel()`'s `openBooking(for:)` lands a coach's notice on
  Coaching and a booker's on My sessions, bumping the coach-changes counter (the tab and the pane are what it
  asserts; the session's page that stands over the pane since 2026-12-11 is pinned by
  `AppDependenciesSessionPageTests`, below).
  `aLiveBookingNoticeMarksTheCoachesListsStale`: `inbox.apply` of a booking notice bumps the counter by one, of
  a reminder by none (`wireBookingNotices()`'s closure).
  `aConversationCarriesTheRequestAndANotificationOpensItsPane`: the conversation with a coach carries the
  world's requests as rows in time order (since 2026-12-11, Phase 2, three rows there carry a booking: the
  finished session's request and its confirmation, and the request that waits, which is the last; nine since
  2026-12-12, Phase 3, which the test names as three confirmed sessions, the notes on one, a new time for
  another, and the request, still the last), a request
  made through `bookingWriter` joins it once, and
  `pushCoordinator.handleTap(.booking(id:role:))` lands on the Coaches tab's My sessions (the opener set on the
  coordinator). In `lilyTests/App/AppDependenciesInboxTests.swift`, `theInboxClearsOnSignOut` and
  `theMockInboxWorksThroughTheFactories` count nine items in a plain mock inbox (five fixtures and four booking
  notices), and the second pins the four notices as its oldest items, the event invite staying the newest
  (since 2026-12-12, Phase 3: eleven items, five fixtures and six booking notices, the six oldest being the
  reminder, the decline, the cancellation, the approval, the notes and the new time proposed, in that order).
  `MockCoachOptions`' two log lines and the order of `wireBookingNotices()`
  in `finishWiring` have no test of their own. The rules behind the wiring are pinned where they live:
  `lilyTests/Coaches/ReviewPromptTests.swift`, `lilyTests/Coaches/BookingNoticeTests.swift`,
  `lilyTests/Push/BookingPushTests.swift`, `lilyTests/Chat/BookingRequestRowTests.swift`. UI, over the same
  wiring: `lilyUITests/LilyCoachReviewTests.swift` (`-mock-review-prompt` raises the sheet after sign-in; under
  `-mock-coach` the request's inbox card and the conversation's request card both open the request's session
  page, with Approve and Decline on it, and Back leads to the Coaching pane:
  `testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest`, 2026-12-11; they landed
  on the pane alone before).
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
  `makeCoachingDashboardViewModel()`'s pane opens is one entry on `coachesPath`, and a notice's landing starts
  a new stack, `coachesStack` at 1, whose path holds one entry, the session's page; until 2026-12-11 the
  landing emptied the path) and `aReviewThatIsUpGoesDownForAScreenShownUnderIt` (a review opened through `reviewPrompt` is down after
  `navigation.openFromNotification`, the hook `CoachDependencies.init` sets). The `navigation.shows(.coaches)`
  term of `raisesPrompt:` has no test through the root; `lilyTests/Coaches/CoachesFlagTests.swift` pins what a
  navigation built without the tab does.
- A session's own page, the ways into coaching and Home's card (2026-12-11), on the mock world through the
  root. `lilyTests/App/AppDependenciesSessionPageTests.swift`:
  `aConfirmedSessionOpensOnTheCallersBookingsAndIsCalledOffFromItsPage` (a page of
  `makeSessionPageViewModel(for:)` made by id alone holds the caller's confirmed session before it reads
  anything, `starting:` from the loaded `myBookings`; it offers the three actions and the session's cancel, which asks first, and
  once called off keeps the conversation alone, `myBookings` following without a read and no error reported;
  since 2026-12-12, Phase 3, the actions are four, New time the last, and the caller's next session after the
  cancel is the one Marta proposed a new time for);
  `aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage` (since 2026-12-11 (Phase 2) the page's
  message puts one entry on `coachesPath`, the conversation pushed on the tab's path by the factory's
  `onConversation`; `makeSessionMessenger()` offers the chat and opens
  the conversation `makeConversationStarter()` answers for that coach, and the request is withdrawn at the
  tap); `aCoachsNoticeOpensTheRequestsPageWhereItIsAnswered`
  (under `-mock-coach`, `bookingNotices.open(for: .coach, ...)` leaves the Coaches tab on Coaching with
  `coachesPath` equal to the one `SessionDestination`; the page made for it waits, since the caller's bookings
  hold no session they coach, then offers the two answers, and an approval takes the page); and
  `aBookingOfOtherPeopleIsGone` (a booking the caller is no party to ends in the gone phase with no popup). In
  `lilyTests/Navigation/AppNavigationCoachesTests.swift`:
  `theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach` (after `navigation.requestCoachWizard()`
  the door of `makeCoachDoor()`, recalled and settled, presents the flow with a model from
  `makeCoachWizardModel()` and Find offers the card; under `-mock-coach` it presents nothing, takes the ask and
  shows Coaching) and `theNewCoachsEndLeadsOnToTheScheduleOverTheCoachingPane` (a draft submitted through
  `makeCoachWizardModel()` stands on `.done` with Coaching under it and an empty `coachesPath`, and
  `finish(.schedule)` puts one entry on it, `onSchedule`). `makeHomeNextSessionViewModel()`, `calendarEditor`,
  `coachDoorHints` and the `notifications:` argument of `makeCoachWizardModel()` have no test through the root:
  the card's rules are pinned in `lilyTests/Coaches/HomeNextSessionViewModelTests.swift`, the hints in
  `CoachDoorHintsTests.swift`, the end's notifications row in `CoachWizardEndTests.swift`, each over fakes,
  and the system's editor is drawn by no test. UI, over the same wiring:
  `LilySmokeTests.testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage`
  (`lilyUITests/LilySmokeTests+NextSession.swift`),
  `LilyProfileTests.testTheCoachingRowOnProfileStartsTheCoachFlow` (`lilyUITests/LilyProfileTests+Coaching.swift`),
  `LilyCoachesTests.testNotNowPutsTheCardAwayForTheRowUnderTheList` and
  `testAGuestWhoSignsInAtTheDoorGoesStraightOnIntoTheFlow` (`lilyUITests/LilyCoachesTests.swift`), and the two
  walks of `lilyUITests/LilyCoachBookingTests+Session.swift`.
- A request that was sent, the invitation, a coach's link and share sheet (2026-12-11, Phase 2), on the mock
  world through the root. `lilyTests/App/AppDependenciesRequestSentTests.swift`:
  `theSchedulePageIsGivenTheWayToWriteToItsCoach` (the view model of `makeCoachScheduleViewModel(for:)` holds
  a `messaging` that offers the chat for the caller's waiting request) and
  `aFirstMessageFromARequestThatWasSentStandsInTheConversationWithItsCoach` (a `RequestSentModel` over
  `makeSessionMessenger()` sends a ready line and then the field's text; the two stand, in that order, as the
  caller's last text rows of the conversation `makeConversationStarter()` answers for that coach, no error is
  reported, and `myGroups` lists the conversation with the second as its `lastMessageId` without a reload,
  the sender's `activity: myGroups`). `lilyTests/Coaches/CoachLinkRouterTests.swift`, its last four cases
  through the root: `aGuestIsShownTheCoachByTheLink` (`receiveLink` of a coach's link answers `true` for a
  guest and leaves the Coaches tab on Find with the coach's page the one entry of `coachesPath`; the page of
  `makeCoachPageViewModel(for:)` loads the coach with the meeting point and the share link, offers the sign-in
  where a booking would start, and nothing is reported), `aSignedInCallerIsShownTheCoachAndAnInviteLinkKeepsItsRouter`
  (an invite link through `receiveLink` waits in `inviteLinks` and leaves `coachesPath` empty; a coach's link
  after it opens the page and the invite link still waits), `aDebugLaunchOpensTheCoachsPage` (`-open-url` with
  a coach's link: a launch that starts signed out, so under the landing, stands on the Coaches tab with the
  page on the path and no invite link waiting) and `aLinkToNobodyOpensAPageThatFindsNoCoach` (the link is
  taken, the page ends gone and `.coachNotFound` is reported). The suite's first four cases pin the router by
  itself over an `AppNavigation`, with its two log lines by count and fragment. `AppDependenciesInviteLinkTests`
  (below) holds for an invite link, which arrives through `receiveLink` since that date;
  `lilyTests/Navigation/AssociatedLinkTests.swift` (`anHttpsURLOnTheAssociatedHostIsOneOfTheAppsLinks`,
  `anythingElseIsNoLinkOfTheApps`, `whatFollowsTheHostIsHandedOverAsWritten`,
  `aLinkIsSpelledOnTheAssociatedHostAndTakenBack`) pins what makes a URL one of the app's links, the ground
  both routers judge on. `lilyTests/Chat/MessageLinkOpenerTests.swift` pins the opener with the coach links
  the transcript hands it (`aCoachsShareLinkOpensTheirPageInTheApp`,
  `theCoachLinksLeaveEveryOtherLinkWhereItWent`, `aCoachLinkNobodyTakesGoesToTheBrowser`), built in the test,
  not through the root. `lilyTests/Coaches/CoachShareViewModelTests.swift`
  (`theRootMakesTheSheetForTheCallersOwnCoach`): under `-mock-coach`, `makeCoachShareViewModel(for:)` and
  `coachSharing.makeViewModel(for:)` make the sheet of the caller's own coach with the same link, the first
  with a drawn code. In `lilyTests/App/AppDependenciesCoachTests.swift`
  `aRequestFromTheSchedulePageLandsOnMySessions` passes "Request sent" before it lands, and in
  `lilyTests/App/AppDependenciesCoachNoticeTests.swift`
  `aConversationCarriesTheRequestAndANotificationOpensItsPane` counts the confirmation among the
  conversation's booking rows (both above). A page's chat on the Coaches path: through the root it is pinned
  for a session's page alone, by
  `AppDependenciesSessionPageTests.aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage` (above);
  the `onConversation` of `makeCoachPageViewModel(for:)` has no test through the root. The hand-over is pinned
  on the two view models, `lilyTests/Coaches/SessionPageWriteTests.swift`
  (`messageOpensTheConversationWithTheOtherSide`) and `lilyTests/Coaches/CoachPageViewModelTests.swift`
  (`theChatCircleOpensTheConversationWithTheCoach`), and what a landing then finds on the navigation by itself,
  `lilyTests/Navigation/AppNavigationCoachesTests.swift` (`aLandingOnThePageThatStandsShowsItAndPushesNothing`,
  `aLandingOnAPageCoveredByWhatItPushedLandsAnew`). `makeApproveInviteViewModel(for:approval:)` and
  `makeRoomMessageSender()` have no test by name through the root: the sheet's rules are pinned in
  `lilyTests/Coaches/ApproveInviteViewModelTests.swift` over fakes, and the sender is reached through
  `makeSessionMessenger()` in the request-sent test above. That a coach's page received under the landing is
  still the Coaches tab's once a guest or a sign-in enters is not pinned by a test. UI, over the same wiring
  (`./scripts/ci.sh ui`):
  `lilyUITests/LilyCoachesTests+Link.swift`
  (`testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind`: a launch with `-start-as-guest -open-url`
  and a mock coach's link opens that coach's page, with the meeting point under the place and the page's share
  action, and Back leads to Find and the other coaches); `lilyUITests/LilyCoachBookingTests+RequestSent.swift`
  (`testARequestSentSaysHelloAndTheMessagesStandInTheConversationWithTheCoach`,
  `testAHelloThatDoesNotGoShowsThePopupOnTheSheetAndKeepsItsWords`);
  `lilyUITests/LilyCoachingTests+ApproveInvite.swift` (`testTheCoachApprovesWithThePrefilledInvitation`,
  `testARequestIsApprovedWithoutAMessageFromItsPage`, `testATextOfTheCoachsOwnIsKeptForTheNextInvitation`);
  and `lilyUITests/LilyCoachingTests+Share.swift`
  (`testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode`,
  `testTheFlowTakesAMeetingPointAndItsEndOffersToShareThePage`).
- A session's new time, the notes, the coach's side and the panes' counts (2026-12-12, Phase 3), on the mock
  world through the root, under `./scripts/ci.sh unit`. `lilyTests/App/AppDependenciesNewTimeTests.swift`:
  `aNewTimeIsPickedOverTheSessionsPageAndTheProposalLeadsBackToIt` (the page's `pickNewTime()` leaves
  `coachesPath` equal to the session's entry with the `NewTimeDestination` over it, the factory's `onNewTime`;
  the picker of `makeNewTimeViewModel(for:)` proposes its first free start, after which the path is the
  session's entry alone and the session's page holds the card that waits for Aylin before it has read
  anything, the hand-over, with no second New time; `myBookings` holds the proposal, the page's own read
  confirms the card, and the withdrawal asks first and leaves the session where it was),
  `aProposalThatLandsAfterItsPageWasLeftPopsNothing` (the entry taken off the path before the proposal lands:
  the path stays the session's entry, and the page under it has the proposal all the same),
  `theCoachsProposedTimeIsAcceptedOnTheSessionsPageAndTheSessionMoves` (Marta's seeded proposal: Accept asks
  nothing, the page, its calendar draft and `myBookings` move to the proposed start),
  `theCoachsProposedTimeIsDeclinedAfterTheQuestion`,
  `theCoachProposesFromASessionsPageAndAnswersAClientsProposal` (under `-mock-coach`: a proposal for Mia's
  session from its page pops back to it and reads as waiting for Mia; Felix's seeded proposal is the coach's
  to answer and the accept moves his session) and `aPageIsPoppedOnlyWhileItStandsOnTop`
  (`popCoaches(from:)` on an `AppNavigation` by itself: nothing while another page stands over the one named,
  that page once it is on top, nothing for a path that no longer stands and nothing for an empty one).
  `lilyTests/App/AppDependenciesNewTimeMoveTests.swift`: `aSessionIsMovedByHalfAnHourOverItsOwnTime` (the
  start half an hour later reads taken in `coachRepository.slots` and free on the picker's grid, the start
  the session has not free: the picker reads the booking's own starts; the proposal lands),
  `aPausedCoachWhoseOfferIsGoneStillMovesASessionTheyHave` (the page still offers New time, the picker finds
  a free start and the proposal keeps the hour the session was booked for) and
  `aProposalThatMeetsTheOtherSidesLeadsBackToTheSessionsPageWithItsCard` (a proposal planted in the world
  while the caller picks: `.proposalExists` is reported, the picker has left, the path is the session's entry
  alone and her card stands on the session's page before any read). In
  `lilyTests/App/AppDependenciesCoachTests.swift`,
  `theMockWorldsNewTimesAreToAnswerAndCountedInThePanesTitles`: under `-mock-coach` the titles of
  `makeCoachPaneCounts(coaching:)` are the three bare names with nothing read, and "My sessions · 1" and
  "Coaching · 3" once `myBookings` and the pane's `preload()` have answered; Marta's proposal is the one
  thing to answer in `makeMySessionsViewModel()`'s agenda and Felix's stands beside the two requests in the
  pane's. In `lilyTests/App/AppDependenciesCoachNoticeTests.swift`,
  `theNoticesOfANewTimeAndOfTheNotesOpenTheirSessions`: under `-mock-coach` the inbox of
  `makeInboxViewModel()` holds two notices of a new time and one of notes; Felix's opens his session over
  Coaching, Marta's over My sessions, and the notes' notice leaves `coachesPath` on the noted session as its
  booker, the side read by the `identity` the factory passes. `lilyTests/Coaches/SessionNotesCompositionTests.swift`,
  the sheet of `makeSessionNotesViewModel(for:onWritten:)`:
  `theCoachWritesTheNotesOfAFinishedSessionAndItsPageReadsThem` (the save calls `onWritten` with the answer,
  no error, and the page of `makeSessionPageViewModel(for:)` reads the notes behind the change the writer
  recorded), `theCoachRemovesTheNotesAndTheInvitationStandsAgain`,
  `notesWrittenAgainAfterARemovalAreDrawnOverThePagesOlderCopies`,
  `thePersonWhoBookedReadsTheSeededNotesAndIsOfferedNoWayToWrite`,
  `aSaveTheBackendRefusesIsToldOnTheSharedPopupAndKeepsTheSheet` (`.bookingNotEnded` on the root's
  `errorCenter`) and `aRemovalTheBackendRefusesIsToldOnTheSharedPopupAndKeepsTheNotes` (`.notYourBooking`).
  Not pinned through the root: `bookingSides` (the reader is pinned over fakes in
  `lilyTests/Chat/BookingSideReaderTests.swift`); that `coaches.sessionObservers` holds the ledger and a
  sign-out empties it (`signingOutClearsTheCoachStores` asks the two stores alone; the ledger's own end is in
  `CoachSideAnswersTests.anAnswerIsNewerOnlyThanAListReadBeforeItsWrite`,
  `lilyTests/Coaches/CoachSideAnswersTests.swift`); and that the pane of `makeCoachingDashboardViewModel()`
  draws an answer a session's page wrote through `bookingWriter` (the same three objects are wired by hand
  in `lilyTests/Support/CoachingHarness.swift` and pinned by `CoachSideAnswersTests`). The picker's and the
  hand-over's own rules are in `lilyTests/Coaches/NewTimeViewModelTests.swift`, `NewTimeRefusalTests.swift`
  and `SessionPageHandOverTests.swift`, the counts' in `CoachPaneCountsTests.swift`, each over fakes. UI, over
  the same wiring (`./scripts/ci.sh ui`): `lilyUITests/LilyCoachBookingTests+NewTime.swift`
  (`testACoachsProposedTimeIsAcceptedOnTheSessionsPageWhichThenShowsIt`,
  `testACoachsProposedTimeIsDeclinedAfterAQuestionAndTheSessionKeepsItsTime`,
  `testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime`: the page of starts leaves for the session's page,
  which says at once that the new time waits), `lilyUITests/LilyCoachingTests+NewTime.swift`
  (`testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer`),
  `lilyUITests/LilyCoachBookingTests+ToAnswer.swift`
  (`testMySessionsOpensOnWhatIsToAnswerAndItsRowOpensTheSession`: the pane's title counts 1),
  `lilyUITests/LilyCoachingTests+Pane.swift` (`testThePaneReadsTopDownAndARequestOpensItsSession`: the title
  counts 3) and `LilyCoachingTests.testARequestIsApprovedAndAnotherDeclined` (the title counts down to 1),
  `lilyUITests/LilyCoachBookingTests+NewTimeTold.swift`
  (`testANewTimeProposedStandsInTheConversationAndItsCardOpensTheSession`,
  `testTheInboxTellsOfANewTimeAndItsNoticeOpensTheSession`), `lilyUITests/LilyCoachBookingTests+Notes.swift`
  (`testAFinishedSessionsPageShowsTheCoachsNotesAndHomework`) and `lilyUITests/LilyCoachingTests+Notes.swift`
  (`testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem`,
  `testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain`). The UI tests find a pane by a
  title that begins with its name (`lilyUITests/LilyUITestCase+CoachPanes.swift`), since the titles carry the
  counts. No UI test walks a proposal that lands after its page was left, or a refused proposal's popup over
  the page of starts.
- Invite links (2026-12-02): `AppDependenciesInviteLinkTests` in `lilyTests/App/AppDependenciesGroupChatTests.swift`
  (`openURLKeepsAnInviteLinkAndIgnoresAnythingElse`, `theLinkWaitsThroughASignInAndGoesWithTheSession`,
  `aLinkToTheFixtureChatJoinsItAndOpensIt`, `theOwnersLinkSheetReadsAndResetsTheLink`); the root's two sheets are
  walked by `lilyUITests/LilyGroupChatTests+Invites.swift`.
- Session packs (2026-12-12, Phase 4), under `./scripts/ci.sh unit`, four suites in `lilyTests/App/` on the
  mock world behind a real root. Nothing below was run after the review fixes of 2026-12-12 evening: the
  simulator service was lost system-wide (`docs/notes/build-test-and-simulator.md`, same date), the tree
  compiles for all three targets and lints, and the unit and UI numbers are owed after a reboot.
  `AppDependenciesPackTests` (`lilyTests/App/AppDependenciesPackTests.swift`):
  `mockEventsPutOneWorldBehindThePacksAndTheDefaultTheBackend` (the mock run's packs boundary is the coaches
  world and the default's the remote one), `aSessionBookedFromAPackIsOneFewerLeftInTheStore` (the booking
  writer and the screens' store are wired to one `MyPacksStore`),
  `aPackAskedForThroughTheWriterStandsInTheStoreAtOnce`, `theCoachAnswersARequestOnTheirSideOfTheStore`,
  `twoSessionsRacingForTheLastOneEndInOneBooking` and `signingOutClearsThePacks` (the store is among the
  session's observers). `AppDependenciesCoachPackTests`: `theMockCoachsPackRequestIsApprovedAndAPackClosed`
  (`makeCoachingPacksViewModel()`), `thePanesReadsAreOneLookOverBothListsAndTheOwnCoach`
  (`makeCoachingPaneReads(coaching:packs:)`), `aPackAddedInTheEditorIsSavedWithTheOffer` and
  `anOfferALivePackNamesIsNeitherRetimedNorRemovedAndThePopupSaysWhy`. `AppDependenciesPlayerPackTests`:
  `myPacksListsTheCallersPacksAndBooksFromTheApprovedOne` (`makeMyPacksViewModel()`),
  `theScheduleOpenedFromAPackTakesItsSessionsFromThePack` (`makeCoachScheduleViewModel(for:)` with the
  destination's offer and the packs), `aPackAskedForOnACoachsPageWaitsUnderMyPacks`
  (`makePackRequestViewModel(coach:offer:pack:)` and its landing on My sessions),
  `aRequestIsWithdrawnAfterTheQuestion`, `whatAPackHasLeftFollowsABookingAndACancelAtOnce` and
  `thePackRequestIdsLiveWithTheSessionsSnapshots` (`packRequests`). `AppDependenciesPackNoticeTests`:
  `theMockInboxTellsOfThePacksAndTheirNoticesLandOnTheirPanes`, `aLivePackNoticeMarksTheCoachesListsStale`
  (the inbox closure of `wireBookingNotices()`), `aConversationCarriesThePacksRowsAndATappedNotificationOpensItsPane`
  (`PushCoordinator.packNotices`), `theOpenerAndTheCounterAreTheCoachesOwn` (`packNotices` is the booking
  notices' opener, and the realtime controller holds the coach-changes counter) and
  `theMockInboxReadsItsPacksOffTheWorld`. The older `AppDependenciesCoachTests`, `AppDependenciesInboxTests`
  and `AppDependenciesNewTimeMoveTests` changed with the phase (the file list of the phase names them; what
  changed in them was not read for this entry). Not
  pinned through the root, as far as the suites' names say: `refreshMySessions()` (its rule is
  `MySessionsRefreshTests`, [Coaches Services](../Features/Coaches/Services/EGM.md)), that the store is told of
  the session's end once and not twice, and the logger handed to the remote packs boundary.
- As rendered (2026-12-12, Phase 4), `./scripts/ci.sh ui`, each a file of an existing class:
  `lilyUITests/LilyCoachesTests+Packs.swift` (`testAPlayerAsksForAPackOfTenAndItWaitsUnderMyPacks`),
  `lilyUITests/LilyCoachBookingTests+Packs.swift` (`testMyPacksShowsTheApprovedPackAndASessionBookedFromItSaysSo`,
  `testARequestForAPackIsWithdrawnAfterTheQuestion`), `lilyUITests/LilyCoachBookingTests+PackCards.swift`
  (`testAPackConfirmedStandsInTheConversationAndItsCardLandsOnMySessions`,
  `testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions`), `lilyUITests/LilyCoachingTests+Packs.swift`
  (`testTheCoachApprovesAPackRequestAndTheCountFollows`,
  `testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion`,
  `testTheCoachAddsAPackToAnOfferAndSeesItOnTheirPage`) and `lilyUITests/LilyCoachingTests+PackCards.swift`
  (`testThePacksCardInAClientsConversationLandsOnTheCoachingPane`,
  `testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane`). No UI test taps a pack's notification
  or pulls either pane to refresh.
- **2026-12-13.** `lilyTests/App/AppDependenciesSharingTests.swift`: `theRootKeepsOneSharePresenter`,
  `aPageAndItsSheetShareOneLinkUnderOneName`. `lilyTests/App/AppDependenciesActivityTests.swift` (over the mock
  world): `theMockCallersFinishedSessionsStandInActivityLatestFirst`, `theMockCoachAlsoSeesTheLessonsTheyGave`,
  `aBuildWithoutCoachesShowsNoSessions`, `aTakenSessionsRowShowsItsPageOverMySessionsAndLowersTheProfileSheet`,
  `aGivenSessionsRowShowsItsPageOverCoaching`. `lilyTests/Navigation/LinkHostsRoutingTests.swift`
  (`aDebugLaunchOpensALinkOfEitherHost(host:)`) for `-open-url` on either host. Changed with the round:
  `AppDependenciesCoachTests`, `AppDependenciesGroupChatTests` and `AppDependenciesSessionPageTests`. That the
  root writes `\.sharePresenter` into the environment is seen only through the UI walks that raise the
  system's share (`lilyUITests/LilyCoachesTests+Share.swift`, `LilyCoachingTests+SystemShare.swift`,
  `LilyIPadTests+Share.swift`).
- **2026-12-15/16 (improvements).** `lilyTests/App/AppDependenciesRequestSentTests.swift`, over the mock
  world: `aRequestFromTheSchedulePageLandsOnMySessions` (a start asked for raises the tab's one request
  sheet, and Done lands the caller on My sessions under it), `theCallerIsLedOnUnderASheetThatStays`,
  `aSwipeBeforeTheSheetStoodWholeLandsOnceItHasGone`, `aNoticeTappedWhileTheRequestsSheetStandsLowersIt`,
  beside `theSchedulePageIsGivenTheWayToWriteToItsCoach` and
  `aFirstMessageFromARequestThatWasSentStandsInTheConversationWithItsCoach`.
  `lilyTests/App/AppDependenciesPlayerPackTests.swift`: the "Get a pack" walk through the root now raises the
  request on `packSheet` and reads `coachesLandedFor == .pack(id:)`, and `aNoticeTappedWhileGetAPackStandsLowersIt`
  is new. `AppNavigationRequestSheetTests.theNavigationAndTheHostsOfItsSheetsGoAwayTogether`
  (`lilyTests/Navigation`) builds the hosts with `makeRequestSheets`. Not pinned through the root: that the
  two hosts are told of the session's end by the session controller (the hosts' own suites pin what they do
  then: `RequestSheetHostTests.theSheetGoesWithTheSession`, `PackSheetHostTests.theSheetGoesWithTheSession`).
- **2026-12-18.** `lilyTests/App/AppDependenciesOpenedLinkTests.swift` (the root over a held session check):
  `aCoachLinkOutlivesACachedSessionThePoolNoLongerHas`, `aCoachLinkIsRoutedAfterARestoredSessionTookItsStartTab`,
  `aCoachLinkIsRoutedOnceForAVerifiedSession`, `anInviteLinkOutlivesACachedSessionThePoolNoLongerHas`,
  `aLinkAfterTheCheckIsRoutedAtOnce`; nothing is routed while the check is out.
  `lilyTests/Push/PushTapAtLaunchTests.swift`: `aTapAtLaunchOpensNothingForASessionTheCheckEnds`,
  `aTapAtLaunchOpensAfterARestoredSessionTookItsStartTab`, `aTapAtLaunchOpensOnceForAVerifiedSession`,
  `aTapAfterTheCheckOpensAtOnceAndWaitsWhereNobodyIsSignedIn`. `lilyTests/Shell/HomeLoadsTests.swift` for
  `HomeLoads`; `lilyTests/Coaches/CoachWizardExitTests.swift` for the flow's exits through the root;
  `lilyTests/Navigation/AwaitedAnswerCallerTests.swift` and `lilyTests/Coaches/CoachesAwaitedPlaceTests.swift`
  for the screens the root hands its keeper; the hosted `SessionPageReturnHostedTests` and
  `CoachesRootReturnHostedTests` (`lilyTests/Coaches`, over `lilyTests/Support/CoachesRootHost.swift`) for the
  stay as the screens hear it. Changed with the wave: `AppDependenciesGroupChatTests` and
  `LinkHostsRoutingTests` (a debug launch's link is read once the check has answered).
  That `AppRootView` wears `countsStays` is pinned by `lilyTests/App/AppRootStaysHostedTests.swift`
  (`theRootCountsAStayWhenTheSceneReachesTheBackgroundAndNoneWhileItIsOnlyInactive`): the whole root on a
  window, on the mock world, under a scene phase the test overrides (`CoachesRootHost.Phase`); `.inactive`
  to `.background` counts one stay, `.inactive` to `.active` none, a return and a flicker after it none;
  it fails with the root's `.countsStays(dependencies.stays)` line removed
  [`lily/App/AppRootView.swift:AppRootView.body`].
  The merge gate of 2026-12-18.
- **2026-12-19, Premium.** `lilyTests/App/AppDependenciesPremiumTests.swift`:
  `mockEventsSelectTheMockPairAndTheDefaultTheBackendWithTheAppStore`,
  `aSignedInMockCallerBuysAPlanAndIsPremiumUntilTheSessionEnds` (the root's own store over the mock pair, and the
  store as a session observer), `theMockPremiumSceneIsReadFromItsArgument`,
  `onlyTheWelcomeSceneOffersAMockRegistrationTheOffer` (the plain mock run, `welcome`, `milestone` with nine
  games, and the remote wiring), `aMemberIsLedToTheStoresPageAndAnyoneElseToTheOffer` (`openPremiumFromProfile()`
  raises `.profile` for a caller who is no member and nothing for a member, and `premiumDeletionNote` is `nil`
  and then a closure), `premiumIsSwitchedOffInARelease`. The sync's side is
  `lilyTests/Shell/ShellSyncPremiumTests.swift`, over doubles and not through the root. On a simulator
  `lilyUITests/LilyPremiumTests.swift` (`./scripts/ci.sh ui`, the shard of `LilyCoachSetupTests`) walks the
  root's welcome offer (`testARegistrationIsFollowedByTheWelcomeOfferOnce` and
  `testSubscribingOnTheWelcomeOfferEndsWithItsWelcome`, a purchase there that stays for its welcome, whose "See
  my profile" closes the page and brings the profile up over the shell with the mark, both under `-mock-premium
  welcome`) and the other two scenes, and Profile's card for a caller who is no member
  (`testProfilesCardLeadsThroughTheOfferToAPurchaseAndTheMark`). Not pinned by a unit test: `shellPremium`, that
  `managePremium()` reports a store page that cannot open, the root's `premiumOfferDidDismiss()` (its two halves
  are `AppNavigationPremiumTests.seeMyProfileRaisesTheProfileOnceTheCoverHasGone` and
  `PremiumWelcomeTests.aSubscriptionMadeElsewhereDropsTheOfferKeptForTheNextLaunch`), `ShellCommands.isCovered`,
  that `finishWiring` starts `listen()` under the flag, that the welcome and the moments are session observers,
  and `AppRootView`'s `showsEntryPage`; no walk taps a member's card.
- **2026-12-22, photos.** No suite under `lilyTests/App` builds the root for photos: `PhotoWiring`,
  `PhotoDependencies.init(wiring:logger:)`, `offersPhotos`, `makeProfilePhotoModel()`,
  `makeCoachPhotosModel(defersAdding:)`, the stand-in pick, the environment write, `coachPhotos` standing among
  the session observers and `onPhotoChanged` marking the coach stale are not pinned by a unit test (the model's
  own end of a session is, in `CoachPhotosModelTests.whatIsOnItsWayGoesWithTheSession`, and the store's telling
  in `ProfilePhotoTests.aPhotoSetOrRemovedIsToldOnce`). What they wire is pinned over doubles (`lilyTests/Support/PhotoDoubles.swift`): the loader and the cache
  in `lilyTests/Media/PhotoCacheAndLoaderTests`, the profile's side in `lilyTests/Profile/ProfilePhotoTests` and
  `ProfilePhotoModelTests`, the coach's in `lilyTests/Coaches/CoachPhotoWritesTests` (with
  `MockCoachPhotoRulesTests`), `CoachPhotosModelTests` and `CoachWizardPhotosTests`, and that a mock reads
  the caller's photo off the bucket it is handed in `ProfilePhotoTests.theMockKeepsTheBackendsRules`,
  `MockCoachPhotoRulesTests.theWorldsCoachesWearDrawnPhotosAndTheCircleIsTheAccounts` and
  `lilyTests/Media/MockPhotoWorldTests` (a roster read off the bucket at the ask, and an id in `withoutPhoto`
  wearing none; that `Repositories.mock` hands every mock the same bucket, and names the deleted account to it,
  is not). The
  root's own wiring is walked on a simulator, on the mock set with `-mock-attachment-picker`:
  `lilyUITests/LilyProfileTests+Photo.swift` (the camera mark, the photo page, the stand-in pick framed and set),
  `lilyUITests/LilyCoachSetupTests+Photos.swift` (the app-lifetime model behind the editor's row, and the flow's
  own model, whose picture is the new coach's cover) and `lilyUITests/LilyCoachesTests+Photos.swift` (photos
  drawn through the loader in the environment). That nothing is offered against a backend without the bucket is
  seen in no test: every mock run answers `photosEnabled: true`. The moderation mock's `people` (the follow-up of
  the same day) is pinned since its review by
  `lilyTests/App/AppDependenciesPeopleTests.theMockProfilesFollowTheMockRostersAndConversationsReachMine`: on
  the root's mock set Marta's profile carries a photo and offers its report, the root's moderation repository
  takes that report, and a report of the caller's own photo throws `.reportFailed`, which a mock without
  `people` would take. The walk that sends a report through the root's set
  (`lilyUITests/LilyProfileTests+Photo.swift`, `testAnotherPersonsPhotoIsReportedFromTheirProfile`) would pass
  either way.
- The unit tests' host (2026-12-23): `lilyTests/App/LilyAppHostTests.swift`.
  `theTestHostBuildsNoCompositionRoot` asserts, in the process the unit tests run in, that
  `AppConfig.TestHost.isHosting()` holds for the process's own environment and that a `LilyApp` made there has no
  `dependencies`; it fails when the property goes back to an unconditional `makeDefault()`.
  `aProcessHostsTheTestsOnlyUnderXCTestsMark` pins the rule on given environments: the key present with any value,
  the key absent. That a process without the mark builds its root is every UI test's launch. After a unit run,
  `grep -c "API base URL overridden" build/results/unit-tests.log` prints 0 (`docs/notes/build-test-and-simulator.md`,
  same date). Not run when written: the simulator service was lost that morning. Run the same day after the
  reboot: both cases pass in the hosted run of 5,778 tests, the grep prints 0 and the host writes no app line
  before the first suite; `LilySmokeTests.testPrimaryActionReachesExploreFeed` passes on the app a UI test launches.

- **2026-12-24.** `LilyAppHostTests`; `UnsentFilesTests.theRootSweepsItAfterTheOutbox`; `./scripts/ci.sh release-build`.

- **2026-12-24, the last polish.** `UnsentFilesTests.aMockWorldSweepsAFolderOfItsOwn`, `.theDevicesDataLayerNamesTheDevicesFolder`,
  `.theRootSweepsItAfterTheOutbox`.
- 2026-12-25: `lilyTests/App/GamesFollowMembershipsTests.swift` (Mine's hook, the tracker, a private group's leave and
  the host's removal end to end through the mock composition root).


- **2026-12-25.** `AppDependenciesPremiumTests.aMemberIsLedToTheStoresPageAndAnyoneElseToTheOffer`,
  `ErrorPopupSpeechTests.theRootsCentreSpeaksToTheScreenReader`, `CameraAccessTests
  .theRootHandsTheSystemsCameraAccessToEveryScreen`.
- **2026-12-26** (compiled, not run). `TournamentsFollowMembershipsTests` (2); `GamesFollowMembershipsTests` unchanged.
- **2026-12-26**: `lilyTests/App/AppDependenciesPeopleTests.swift`
  (`aBlockMadeOnAProfileTakesThatPersonsInvitesOffTheInbox`).

- **2026-12-26** (compiled, not run). `AppDependencies.makeCoachFlowPhotosModel()` makes the become-a-coach
  flow's photos model and registers it with the session controller, so a session that ends under the flow
  takes its pictures along (`lily/App/AppDependencies+CoachPhotos.swift:makeCoachFlowPhotosModel`);
  `AppDependenciesCoachTests.aSessionThatEndsUnderTheFlowTakesItsPicturesAlong`.
- **2026-12-26, the low bucket (T3).** The mock world's wiring is built into debug builds alone (`#if DEBUG`): `Repositories.mock`,
  `GroupRepositories.mock` (the whole of `AppDependencies+GroupMocks.swift`), `CoachRepositories.mock`,
  `PremiumWiring.mock`, `PhotoWiring.mock`, `MockCoachOptions` (now in `AppDependencies+Mock.swift`),
  `MockPremiumScene`, `mockAuthBehavior(from:)`, `mockPremiumScene(from:)` and the mock branches of
  `makeAuthService`, `makeLocationService` and `makeRepositories` (`makeMockRepositories`). `makeMock()` stays
  in every configuration, because previews are compiled in Release too, and traps there (superseded 2026-12-26,
  the follow-up: the previews and `makeMock(defaults:)` are debug-only; see the entry below). `AppDependencies.init`
  takes `premium:` and `photos:` from its caller (no in-memory default). `packRepository` is gone (tests read
  `packs.repository`). `ShellCommands.isCovered` reads `navigation.holdsShellSheet`
  [`lily/App/AppDependencies+Mock.swift:AppDependencies.makeMock()`,
  `lily/App/AppDependencies+Repositories.swift:AppDependencies.makeRepositories(arguments:identity:tokenProvider:logger:)`,
  `lily/App/ShellCommands.swift:ShellCommands`]. Proof: the Release build of the app compiles.

### The follow-up after the merge, 2026-12-26 (part 11)

- `ShellCommands.probe` (`any PresentationProbing`, the window's by default): a command acts only when
  `ShellCommandGate.allows`, which now also refuses while anything is presented over the window, whichever
  screen presented it [`lily/App/ShellCommands.swift:ShellCommands.probe`]. Not seen on an iPad with a keyboard.
- `AppDependencies.makeMock(defaults:)` is built into debug builds alone, with the whole of
  `AppDependencies+Mock.swift`; it traps nowhere. A preview passes no store and gets a suite of its own; the
  tests go through `makePreviewDependencies()`, which hands it one removed with its last reference
  [`lily/App/AppDependencies+Mock.swift:AppDependencies.makeMock(defaults:)`]. Every `#Preview` of the app
  stands inside `#if DEBUG`, so no Release source names the mock world.
- `AppDependencies.init` takes `geocoder:` from its caller (no mock default); `makeGeocoder`'s mock branch is
  debug-only [`lily/App/AppDependencies+Repositories.swift:AppDependencies.makeGeocoder`].
- `GroupDependencies` hands `RemoteRealtimeEndpointProvider` the logger
  [`lily/App/AppDependencies+Groups.swift:RemoteRealtimeEndpointProvider`].
- Verification: the Release configuration compiles and links without the mock world (132 lines of `nm` naming
  "Mock" left in the binary, the fixtures the landing draws; 4,330 before); `ci.sh lint`'s
  `check_mock_world_is_debug_only`.

### The room of a started tournament, 2026-12-26 (part 11)

- `makeTournamentDetailViewModel(for:onChange:)` hands the view model the realtime session as its `RoomEnding`
  (`rooms: realtime`), as the group detail's gets it
  [`lily/App/AppDependencies+Tournaments.swift:AppDependencies.makeTournamentDetailViewModel(for:onChange:)`].
