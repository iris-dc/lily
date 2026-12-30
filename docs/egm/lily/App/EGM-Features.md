# App: the features' collaborators and factories

Source: `lily/App/` (14 of its files). Part of the directory's contract; the index and the rules all parts share
are in [EGM.md](EGM.md).

What the composition root holds and builds for events, groups, chat, group chats, the inbox, people, tournaments,
the creation wizard, the profile, feedback, push, photos and Premium: the collaborators of the app's lifetime as
values, the accessors screens read them through, and one factory per view model.

A factory passes collaborators and the caller's closures; it must never keep a view model, send a request, or
choose between the backend and the mock (the data layer chose once, at launch).

## Interface

### Events (`lily/App/AppDependencies+Events.swift`)

- `lily/App/AppDependencies+Events.swift:FilterStores`: where Explore's and Find's filters are kept between
  launches; `lily/App/AppDependencies+Events.swift:makeFilterStores(startsFresh:defaults:logger:)` and
  `lily/App/AppDependencies+Events.swift:makeEventFilterStore(startsFresh:defaults:logger:)` build them.
- Factories: `lily/App/AppDependencies+Events.swift:makeEventListViewModel`,
  `lily/App/AppDependencies+Events.swift:makeLandingViewModel`,
  `lily/App/AppDependencies+Events.swift:makeEventDetailViewModel`,
  `lily/App/AppDependencies+Events.swift:makeEventPeopleViewModel`,
  `lily/App/AppDependencies+Events.swift:makeEventLoaderViewModel`,
  `lily/App/AppDependencies+Events.swift:makeEditEventViewModel`,
  `lily/App/AppDependencies+Events.swift:makeCreateEventViewModel`,
  `lily/App/AppDependencies+Events.swift:makeRoomChatOpener`.
- `lily/App/AppDependencies+Events.swift:wireGamesToMemberships()`: what leaving a room or a private group moves.
- The callbacks `makeEventDetailViewModel` and `makeCreateEventViewModel` hand on are wrapped: the caller's own
  `onChange` / `onCreated` runs, then `lists.homeEvents.noteOwnWrite(_:)` is told the game, so a join, a leave
  or a create made on any screen stands over Home's next answer for `AppConfig.Events.ownWriteGrace`
  (`lily/App/AppDependencies+Events.swift:tellingHome`).

### Groups, the inbox, people and moderation

- `lily/App/AppDependencies+Groups.swift:GroupRepositories`: the repositories and the realtime transport of the
  groups feature as one set (`groups`, `invites`, `inbox`, `me`, `moderation`, `chat`, `users`, `groupChats`,
  `tournaments`, `tournamentInvites`, `eventInvites`, `realtimeTransport`, `makeRealtimeEndpointProvider`,
  `attachmentUploader`, `mediaPreparer`, `unsentDirectory`, `attachmentSession`); `remote(...)` builds it over the
  app's one API client, `lily/App/AppDependencies+GroupMocks.swift:GroupRepositories` adds `mock(...)` in debug
  builds.
- `lily/App/AppDependencies+Groups.swift:GroupDependencies`: the collaborators of groups, chat, the inbox and
  moderation for the app's lifetime: `myGroups`, `me`, `inbox`, `blocks`, `chatHistory`, `outbox`,
  `unreadCenter`, `catchUp`, `realtime`, `attachments`, `pasteboard`, `heldInviteLinks` (the one
  `InviteLinkMemory`: the group chats' invite links the session was answered, which every link sheet reads),
  `groupChanges`, `tournamentChanges`, `tournamentDetails`, `tournamentPreloader`, and `sessionObservers`.
- Accessors: `groupRepository`, `inviteRepository`, `pendingInviteRepository`, `tournamentInviteRepository`,
  `eventInviteRepository`, `meRepository`, `moderationRepository`, `myGroups`, `me`, `blocks`, `groupChanges`
  (`lily/App/AppDependencies+Groups.swift:myGroups`); `inboxRepository`, `inbox`
  (`lily/App/AppDependencies+Inbox.swift:inbox`); `userRepository`
  (`lily/App/AppDependencies+People.swift:userRepository`).
- Factories: `lily/App/AppDependencies+Groups.swift:makeDiscoverGroupsViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeGroupDetailViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeGroupLoaderViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeCreateGroupViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeEditGroupViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeMembersViewModel`,
  `lily/App/AppDependencies+Groups.swift:makePendingInvitesViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeInvitePeopleViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeTournamentInvitePeopleViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeEventInvitePeopleViewModel`,
  `lily/App/AppDependencies+Groups.swift:makeReportViewModel`,
  `lily/App/AppDependencies+Inbox.swift:makeInboxViewModel`,
  `lily/App/AppDependencies+People.swift:makeConversationStarter`,
  `lily/App/AppDependencies+People.swift:makeUserProfileViewModel`.

### Chat and group chats

- `lily/App/AppDependencies+Chat.swift:AttachmentDependencies`: the cache, loader, uploader, preparer and unsent
  files of chat attachments as one value.
- Accessors: `chatRepository`, `chatHistory`, `outbox`, `unsentFiles`, `unreadCenter`, `realtime`,
  `roomWatching` (`lily/App/AppDependencies+Chat.swift:roomWatching`); `groupChatRepository`
  (`lily/App/AppDependencies+GroupChats.swift:groupChatRepository`).
- `lily/App/AppDependencies+Chat.swift:realtimeEndpoint(from:logger:)`: the `-realtime-endpoint` value.
- `lily/App/AppDependencies+Chat.swift:myGroupsDidChange()`, `lily/App/AppDependencies+Chat.swift:myGroupsDidLoad()`:
  what the root view calls when Mine changes or loads.
- `lily/App/AppDependencies+Chat.swift:preloadTopRooms()`: warms the Chats list's top rooms.
- Factories: `lily/App/AppDependencies+Chat.swift:makeChatViewModel`,
  `lily/App/AppDependencies+Chat.swift:makeAttachmentComposer`,
  `lily/App/AppDependencies+Chat.swift:makeChatHistoryClearer`,
  `lily/App/AppDependencies+GroupChats.swift:makeNewGroupChatViewModel`,
  `lily/App/AppDependencies+GroupChats.swift:makeGroupChatInfoViewModel`,
  `lily/App/AppDependencies+GroupChats.swift:makeAddGroupChatPeopleViewModel`,
  `lily/App/AppDependencies+GroupChats.swift:makeRenameGroupChatViewModel`,
  `lily/App/AppDependencies+GroupChats.swift:makeGroupChatInviteLinkViewModel`,
  `lily/App/AppDependencies+GroupChats.swift:makeJoinGroupChatViewModel`.
- `lily/App/AppDependencies+GroupChats.swift:openingLaunchURL(from:)`: `-open-url`, handed over as a universal
  link would be.

### Tournaments and the creation wizard

- Accessors: `tournamentRepository`, `tournamentChanges`
  (`lily/App/AppDependencies+Tournaments.swift:tournamentChanges`).
- Factories: `lily/App/AppDependencies+Tournaments.swift:makeTournamentListViewModel`,
  `lily/App/AppDependencies+Tournaments.swift:makeTournamentDetailViewModel`,
  `lily/App/AppDependencies+Tournaments.swift:makeCreateTournamentViewModel`,
  `lily/App/AppDependencies+Tournaments.swift:makeEditTournamentViewModel`.
- `lily/App/AppDependencies+Create.swift:AppCreationWizardModel`: the app's one wizard shape, an alias over the
  three create view models; `lily/App/AppDependencies+Create.swift:makeCreationWizardModel` builds it for an
  entry point's seed.

### The profile and feedback

- Factories: `lily/App/AppDependencies+Profile.swift:makeDisplayNameViewModel`,
  `lily/App/AppDependencies+Profile.swift:makeAboutViewModel`,
  `lily/App/AppDependencies+Profile.swift:makeInterestsViewModel`,
  `lily/App/AppDependencies+Profile.swift:makeProfilePhotoModel`,
  `lily/App/AppDependencies+Profile.swift:makeDeleteAccountViewModel`,
  `lily/App/AppDependencies+Profile.swift:makeActivityViewModel`,
  `lily/App/AppDependencies+Profile.swift:makeSessionHistoryReader`,
  `lily/App/AppDependencies+Feedback.swift:makeFeedbackViewModel`.
- `lily/App/AppDependencies+Profile.swift:offersPhotos`: whether the backend takes photos.

### Push, photos and Premium

- `lily/App/AppDependencies+Push.swift:PushDependencies`: the registrar, the device repository, the game opener
  shared with the inbox, the per-device mutes and the coordinator. Accessors `pushCoordinator`, `eventOpener`,
  `notificationPreferences`; factory `lily/App/AppDependencies+Push.swift:makeNotificationsViewModel`.
- `lily/App/AppDependencies+Photos.swift:PhotoWiring`: the data layer's side of photos (`fetcher`, `uploader`,
  `preparer`, `cacheDirectory`, `standInPick`): `device(logger:)` or, in a mock run, `mock(store:mockPicker:logger:)`.
- `lily/App/AppDependencies+Photos.swift:PhotoDependencies`: what the screens need of photos: `loader`,
  `preparer`, `sender`, `standInPick`.
- `lily/App/AppDependencies+Premium.swift:PremiumWiring`: Premium's two boundaries as a pair (`repository`,
  `purchaser`, `offersWelcome`, `startingGames`): `remote(client:logger:)` or `mock(identity:logger:scene:)`.
- `lily/App/AppDependencies+Premium.swift:PremiumDependencies`: `store`, `welcome`, `moments`,
  `sessionObservers`.
- `lily/App/AppDependencies+Premium.swift:makePremiumDependencies()`,
  `lily/App/AppDependencies+Premium.swift:shellPremium`,
  `lily/App/AppDependencies+Premium.swift:makePaywallViewModel(for:)`,
  `lily/App/AppDependencies+Premium.swift:premiumOfferDidDismiss()`,
  `lily/App/AppDependencies+Premium.swift:openPremiumFromProfile()`.

## Invariants

### Events

- Only the `upcoming` scope loads and keeps the stored `EventFilter`; every other scope starts from `.everything`
  and stores nothing, so a list without a filter button never hides a game
  (`lily/App/AppDependencies+Events.swift:makeEventListViewModel`).
- A tab's list passes the app's snapshot store; a group's segment and a pushed list keep none (the default)
  (`lily/App/AppDependencies+Events.swift:makeEventListViewModel`,
  `lily/App/AppDependencies+Tournaments.swift:makeTournamentListViewModel`).
- When an event's room or a private community leaves Mine, the events tracker records a change; a private
  community also takes its cached private tournaments and their rooms with it and moves the tournaments tracker
  (`lily/App/AppDependencies+Events.swift:wireGamesToMemberships()`).

### Groups and chat

- `GroupDependencies` is built once; every screen reads the same `MyGroupsStore`, `InboxStore`, `BlockListStore`,
  chat history cache, outbox and realtime controller (`lily/App/AppDependencies+Groups.swift:GroupDependencies`).
- The groups' session observers are told in this order: Mine, me, the inbox, the blocks, the chat history, the
  catch-up, the outbox, the unsent files, the unread centre, the held invite links, the attachment loader,
  the attachment cache, the realtime controller, the tournament preloader, the tournament details. The loader ends its downloads before
  the cache sweeps; the outbox drops its files before their folder is swept
  (`lily/App/AppDependencies+Groups.swift:sessionObservers`).
- The realtime endpoint provider is built once `MeStore` exists, because the real one reads what `GET /api/me`
  named, or the debug `-realtime-endpoint` override (`lily/App/AppDependencies+Groups.swift:makeRealtimeEndpointProvider`).
- The folder of unsent attachment files is the data layer's to name: the device's for the remote set, one of its
  own for each mock world (`lily/App/AppDependencies+Groups.swift:unsentDirectory`).
- A change of Mine syncs the room subscriptions; a load of Mine merges the unread set, bar the room on screen
  (`lily/App/AppDependencies+Chat.swift:myGroupsDidChange()`, `lily/App/AppDependencies+Chat.swift:myGroupsDidLoad()`).
- The mock group set shares one group instance and one tournament instance between its mocks, one in-memory
  realtime bus and one attachment store (`lily/App/AppDependencies+GroupMocks.swift:GroupRepositories`).

### Links

- `-open-url` is read through the URL rule of the value flags and handed to `receiveLink(_:)`; a value that is
  no URL is ignored with a warning (`lily/App/AppDependencies+GroupChats.swift:openingLaunchURL(from:)`).
- The join sheet's model asks nothing before the pool has confirmed the cached user
  (`lily/App/AppDependencies+GroupChats.swift:makeJoinGroupChatViewModel`).

### The creation wizard

- The wizard meets concrete types here alone; the `onCreated` closures are the presenting screen's, and the
  eligible-groups fact is read once, when the model is made
  (`lily/App/AppDependencies+Create.swift:makeCreationWizardModel`).

### The profile

- The delete-account flow takes the Premium store as its subscription only under `AppConfig.FeatureFlags.premium`
  (`lily/App/AppDependencies+Profile.swift:makeDeleteAccountViewModel`).
- Activity reads the finished coach sessions only while the build has coaches
  (`lily/App/AppDependencies+Profile.swift:makeActivityViewModel`).
- `offersPhotos` is `me.photosEnabled` (`lily/App/AppDependencies+Profile.swift:offersPhotos`).

### Push, photos and Premium

- A tapped notification joins the session's check against the pool before it opens anything: the coordinator is
  handed `confirmSession` (`lily/App/AppDependencies.swift:AppDependencies`).
- The push openers are built over `makePlaces`, the same check every waiting screen is handed
  (`lily/App/AppDependencies+Push.swift:PushDependencies`).
- The mock world's photos never reach the device's cache: they live in a folder of their own named with
  `AppConfig.Media.mockCacheDirectoryPrefix` (`lily/App/AppDependencies+Photos.swift:PhotoWiring`).
- Premium's boundaries come as a pair; a mock run raises no offer by itself: its scene says which
  (`lily/App/AppDependencies+Premium.swift:PremiumWiring`).
- The welcome offer is enabled only under the Premium flag and where the wiring offers one; Home's moments only
  under the flag (`lily/App/AppDependencies+Premium.swift:makePremiumDependencies()`).
- The shell's sync is handed Premium only under the flag (`lily/App/AppDependencies+Premium.swift:shellPremium`).
- When the shell's cover has gone, the navigation is told first (the profile may follow), then the welcome is
  dropped for a caller who became a member (`lily/App/AppDependencies+Premium.swift:premiumOfferDidDismiss()`).
- Profile's card opens the store's subscriptions page for a member and the offer for anyone else, through
  `AppNavigation.offerPremium(.profile)` (`lily/App/AppDependencies+Premium.swift:openPremiumFromProfile()`).

## Side Effects

- `wireGamesToMemberships()` sets `MyGroupsStore.onLeft`, which records changes on the events and tournaments
  trackers and removes rooms from Mine.
- `myGroupsDidChange()` calls `RealtimeSessionController.syncRooms()`; `myGroupsDidLoad()` calls
  `UnreadCenter.apply`.
- `openingLaunchURL(from:)` starts the task that opens the link.
- `PushDependencies.init` reads the notification mutes from `UserDefaults`; `PhotoWiring` names folders under
  `Caches/`; `GroupRepositories.remote` builds the AppSync Events transport (it connects when the realtime
  controller starts it).
- Factories log nothing; the collaborators they build do.

## Verification

- `./scripts/ci.sh unit`, under `lilyTests/App/`: `AppDependenciesEventFactoryTests.swift`,
  `AppDependenciesRelevanceTests.swift` (Explore's filter restored and kept),
  `GamesFollowMembershipsTests.swift` and `TournamentsFollowMembershipsTests.swift`,
  `AppDependenciesChatTests.swift`, `AppDependenciesGroupChatTests.swift`, `AppDependenciesInboxTests.swift`,
  `AppDependenciesInviteTests.swift`, `AppDependenciesPeopleTests.swift`, `AppDependenciesTournamentTests.swift`,
  `AppDependenciesInterestsTests.swift`, `AppDependenciesActivityTests.swift`,
  `AppDependenciesFeedbackTests.swift`, `AppDependenciesPushTests.swift`, `AppDependenciesPremiumTests.swift`,
  `AppDependenciesSharingTests.swift`, `DeleteAccountSessionTests.swift`.
- The view models the factories build are covered by their features' suites; the factories by the suites above,
  each of which builds a root and asks it for the model.
