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
`GroupDependencies`, `AttachmentDependencies`, `PushDependencies`, the preview root `makeMock` and one
`make*ViewModel` factory per screen. Every literal read here is declared in [Config](../Config/EGM.md).

## Interface

- `LilyApp` (`lily/App/LilyApp.swift:LilyApp`): `@main struct LilyApp: App`; `@UIApplicationDelegateAdaptor(LilyAppDelegate.self)`;
  `private let dependencies = AppDependencies.makeDefault()`; body `WindowGroup { AppRootView(dependencies:).tint(Color.lilyAccent) }`
  with `.commands { ShellCommands(dependencies:) }`.
- `LilyAppDelegate` (`lily/App/LilyAppDelegate.swift:LilyAppDelegate`): `didFinishLaunching` sets
  `UNUserNotificationCenter.current().delegate = self` and calls `LaunchAnimations.freeze()`; the token and failure
  callbacks forward to `PushEventRelay.shared.deliver(token:)` and `.fail(_:)`; the `nonisolated` notification-center
  methods answer `[.banner, .sound, .list]` and route `PushPayload.tap(from:)` to `PushEventRelay.shared.notificationTapped(_:)`.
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
  `eventFilterStore`, `eventChanges`, `listSnapshots: any ListSnapshotStore`), `logger`, `errorCenter`, `freezesAurora`, `language: LanguageStore`,
  `currency: CurrencyStore`, `groups: GroupDependencies`, `push: PushDependencies`, `navigation = AppNavigation()`,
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
- `init(logger:sessionStore:authService:tokenProvider:sessionExpiry:identity:eventRepository:profileRepository:feedbackRepository:interactionRecorder:locationService:geocoder:groupRepositories:pushRegistrar:deviceRepository:language:currency:eventFilterStore:listSnapshots:errorCenter:freezesAurora:defaults:)`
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
  `groups: GroupRepositories`, `devices`, `pushRegistrar`. `remote(baseURL:realtimeEndpoint:identity:tokenProvider:logger:)`
  binds the `Remote*` set over one `URLSessionAPIClient` plus `SystemPushRegistrar`;
  `mock(identity:logger:autoReplies:mockPicker:systemPush:eventsFailFirst:deletedUser:asksInterests:)` binds the `Mock*` set
  (`asksInterests`, 2026-12-01, builds `MockProfileRepository(asksInterests:)`: a mock profile that has never
  answered what it is into),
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
  `mock(identity:logger:events:profiles:autoReplies:mockPicker:deletedFixtures:)` (the Bools default to
  false; `deletedFixtures` adds the deleted-flagged chat, tournament and inbox fixtures, 2026-11-08)
  binds the `Mock*Repository` set (in `lily/App/AppDependencies+GroupMocks.swift` since 2026-11-15, split under the
  file-length limit; it also closes the `events.rooms = groups` loop, so the event mock's writes reach the rooms, and
  hands the inbox mock the event mock), `MockRealtimeTransport`, `FixedRealtimeEndpointProvider(url: AppConfig.Realtime.mockEndpoint)`,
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
- `AttachmentDependencies` (`lily/App/AppDependencies+Chat.swift:AttachmentDependencies`): `cache: DiskAttachmentCache`,
  `loader: AttachmentLoader`, `uploader`, `preparer`. `PushDependencies` (`lily/App/AppDependencies+Push.swift:PushDependencies`):
  `registrar`, `devices`, `opener: EventOpener`, `coordinator: PushCoordinator` (the `TournamentOpener` is built in `init` for the coordinator alone).
- Static parsing and knobs: `apiBaseURL(from:logger:) -> URL`, `url(following:in:logger:) -> URL?`
  (`lily/App/AppDependencies+LaunchArguments.swift:AppDependencies.apiBaseURL`); `realtimeEndpoint(from:logger:) -> URL?`
  (`+Chat.swift`); `makeErrorCenter(arguments:logger:)`, `freezesAurora(arguments:logger:)` (`lily/App/AppDependencies+Knobs.swift`).
- Static store factories, each honouring `startsFresh`: `makeSessionStore` (`+Session.swift`, beside `startsFresh(arguments:logger:)`
  and the instance method `wireSessionExpiry(_ reporter: (any SessionExpiryReporter)?)`), `makeLanguageStore`
  (`+Localization.swift`), `makeCurrencyStore` (`+Currency.swift`), `makeEventFilterStore` (`+Events.swift`),
  `makeListSnapshotStore(arguments:startsFresh:directory:logger:)`; instance factories `makeShellSync()` (hands
  `ShellSync` the stores, `lists` and, since 2026-12-01, `interestsPrompt`) and
  `makeShellLists()` (`lily/App/AppDependencies+Shell.swift:AppDependencies.makeShellLists`).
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
  `InviteTarget.event`, 2026-11-15), `makeReportViewModel` (`+Groups.swift`); `makeChatViewModel`,
  `makeAttachmentComposer`, `makeChatHistoryClearer`, `preloadTopRooms()` (warms the Chats list's top rooms through
  `ChatCatchUp.preloadRooms` under `AppConfig.Chat.preloadedRoomCount` and `maxConcurrentCatchUps`, 2026-11-13),
  `myGroupsDidChange()`, `myGroupsDidLoad()` (`+Chat.swift`);
  `makeTournamentListViewModel(scope:snapshots:)`, `makeTournamentDetailViewModel`, `makeCreateTournamentViewModel`,
  `makeEditTournamentViewModel` (`+Tournaments.swift`; since 2026-11-29 every list the first builds — the two tab
  lists of `ShellLists`, Discover's and a group's segment alike — is handed
  `groups.tournamentPreloader`, and every detail the second builds `groups.tournamentDetails`, so all lists fill and
  all details read the one session cache); `makeInboxViewModel`, `makeUserProfileViewModel`,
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
| `-reset-session` | `startsFresh`: clears the session, language, currency, event-filter and list-snapshot stores | `makeDefault` |
| `-start-as-guest` | `store.save(.guest)` | `makeSessionStore` |
| `-app-language <code>` | `LanguageStore(launchChoice:)` | `makeLanguageStore` |
| `-mock-auth`, `-mock-auth-confirm`, `-mock-auth-fail` | `MockAuthService` with `.succeed`, `.requireConfirmation(code: AppConfig.Auth.mockConfirmationCode)`, `.fail(.network)` | `mockAuthBehavior(from:)` |
| `-mock-user-id <sub>` | the mock sign-in's user id (mock auth only) | `makeAuthService` |
| `-mock-location` | `MockLocationService` and `MockGeocodingService` (deterministic geocoding) | `makeLocationService`, `makeGeocoder` |
| `-mock-events` | `Repositories.mock` and `NoOpListSnapshotStore` | `makeRepositories`, `makeListSnapshotStore` |
| `-mock-events-fail`, `-mock-chat-replies`, `-mock-attachment-picker`, `-system-push`, `-mock-deleted-user`, `-mock-interests` | knobs of `Repositories.mock` (`-mock-interests`, 2026-12-01: the mock profile starts without an answer about interests, so the interests page is due after a registration; 2026-12-02: an account that signs in is not asked) | `makeRepositories` |
| `-api-base-url <url>` | replaces `AppConfig.API.baseURL` | `apiBaseURL(from:logger:)` |
| `-realtime-endpoint <url>` | `RemoteRealtimeEndpointProvider(override:)` | `realtimeEndpoint(from:logger:)` |
| `-hold-popups` | `ErrorCenter(autoDismissDelay: nil)` | `makeErrorCenter` |
| `-open-url <url>` | `inviteLinks.receive(url)`: a group chat invite link waits for its sheet; any other URL is ignored (2026-12-02) | `openingLaunchURL(from:)` |
| `-freeze-aurora` | `freezesAurora`, published as `\.auroraFrozen` | `freezesAurora(arguments:logger:)` |

## Invariants

- No `#if DEBUG` appears in this directory; launch arguments reach the root only through `makeDefault`'s default
  parameter `AppConfig.LaunchArguments.isHonored ? CommandLine.arguments : []`, so a release build composes from an
  empty list; `ProcessInfo` is never read (`lily/App/AppDependencies.swift:AppDependencies.makeDefault`).
- `-reset-session` is judged once as `startsFresh` and passed to the five store factories; `init` given nil `language`
  or `currency` builds them without launch arguments (`makeLanguageStore(arguments: [], startsFresh: false, ...)`,
  `makeCurrencyStore(startsFresh: false, ...)`). `identity.session = sessionController` is set before
  `GroupDependencies` is built, since the stores read the caller for their starting snapshot
  (`lily/App/AppDependencies.swift:AppDependencies.init`, `lily/App/AppDependencies+Groups.swift:GroupDependencies.init`).
- `finishWiring` sets `navigation.selectedTab = AppNavigation.startTab(for: sessionController.state)` from the cached
  state, then registers observers in the order `groups.sessionObservers`, `navigation`, `inviteLinks`
  (2026-12-02), `push.coordinator`, the
  recorder, `profile`, `interestsPrompt` (2026-12-01), `lists`, `listSnapshots`: the loader drains its downloads before the cache sweeps, the
  recorder flushes before the session ends, the snapshots clear last (the interests prompt's pending flag goes with
  them: its own `sessionDidEnd()` writes nothing); then `wireSessionExpiry(expiry)` sets the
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
  `startsFresh` (`lily/App/AppDependencies+Shell.swift:AppDependencies.makeListSnapshotStore`).
- `UserDefaults`: `UserDefaultsSessionStore.clear()` when fresh and `save(.guest)` under `-start-as-guest`
  (`lily/App/AppDependencies+Session.swift:AppDependencies.makeSessionStore`); the language, currency and event-filter
  stores `clear()` when fresh (`+Localization.swift`, `+Currency.swift`, `+Events.swift`); `makeMock` creates a new suite per call.
- State: `finishWiring` sets `navigation.selectedTab`, registers observers on `sessionController` and sets the expiry
  reporter's hook, which spawns `Task { await controller?.endExpiredSession() }` over a weak controller when the pool
  refuses to refresh the token (`lily/App/AppDependencies+Session.swift`); `makeShellLists`
  mutates the new view models' failure-reporting flags; a saved interests choice bumps the event, group and
  tournament `ChangeTracker`s, so every list of the three reloads into the backend's new order
  (`lily/App/AppDependencies+Profile.swift:AppDependencies.makeInterestsViewModel`).
- Logging through `OSLogLogger()`: `.auth` for `-reset-session`, mock auth, the mock user id and guest mode;
  `.events`, `.chat`, `.push`, `.groups` and `.auth` for each mock knob (`AppDependencies.makeRepositories`; the
  `.auth` info line is `-mock-interests`' "Launch argument left the mock profile's interests unanswered"); `.network` for a
  base-URL override or a malformed URL; `.chat` for a realtime-endpoint override; `.localization` for the language
  argument; `.ui` for `-hold-popups` and `-freeze-aurora` (`lily/App/AppDependencies+Knobs.swift`).

## Verification

- Run: `./scripts/ci.sh unit` (the suites for this directory are `lilyTests/App/AppDependencies*Tests.swift` and `lilyTests/App/PrivacyManifestTests.swift`, which pins `lily/PrivacyInfo.xcprivacy` from the bundle; the group chat wiring is `AppDependenciesGroupChatTests`: `mockEventsSelectTheMockRepositoryAndTheDefaultTheRemoteOne`, `aChatMadeInTheMockLivesInMineUntilItsOwnerDeletesIt`, `leavingTheFixtureChatTakesItOutOfMine`). The new chat's `startRoom` closure has no suite of its own under `lilyTests/App`; its two halves are pinned under `lilyTests/GroupChats`: when it is called by `NewGroupChatViewModelTests` (`submitCreatesTheChatPutsItInMineAndHandsItOn`, `aCreateAnsweredAfterAnUnknownOutcomeStartsNoEmptyRoom`), what `startEmpty` stores by `GroupChatRoomTests` (`aNewChatsRoomStartsEmptyAndLoaded`).
- Invite links (2026-12-02): `AppDependenciesInviteLinkTests` in `lilyTests/App/AppDependenciesGroupChatTests.swift`
  (`openURLKeepsAnInviteLinkAndIgnoresAnythingElse`, `theLinkWaitsThroughASignInAndGoesWithTheSession`,
  `aLinkToTheFixtureChatJoinsItAndOpensIt`, `theOwnersLinkSheetReadsAndResetsTheLink`); the root's two sheets are
  walked by `lilyUITests/LilyGroupChatTests+Invites.swift`.
