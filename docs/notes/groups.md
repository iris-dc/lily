# Groups: data layer, view models, screens, games in groups

> The groups data layer, view models and screens, roles and invites, games in groups, tolerant kinds. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

- Groups (debug builds, behind `AppConfig.FeatureFlags.groups`; on in every configuration since 2026-11-13, marked 2026-12-26): your groups on Home (a conversation list: initials, name with a lock or globe, "34 members · Football · Active today"; a row opens the group's detail) above your games (superseded 2026-11-14: Home is segmented — Events | Tournaments | Groups — and your groups are its Groups segment, shown alone; see shell-and-navigation.md); groups are founded from the "+" on Explore (New group opens the create form: name, description, event type, public or private, what members may do; since 2026-11-14 also from Home's create button on the Groups segment, seeding the same wizard); on Explore a "Groups" carousel above the list (then an "Events" heading over the cards), two rows of tiles that scroll sideways, whose "See all" pushes Discover (public groups as cards, a search field that is always shown, an event-type dropdown, paging); and a group detail with the actions your role allows (Open chat, Invite, Create game, Join group, "Invite only", "Group is full"), Events, Tournaments and Members segments as the caller's access allows (Tournaments for anyone on a public group, guests included, and for the members of a private one; Members for members and for every signed-in caller of a public group; the picker shows once there is more than one), the roster with role badges, a context menu with Make admin / Remove / Ban only on the rows the caller may act on (a row without actions has no menu; a ban re-reads the group for its count), a Banned list with Unban, and a toolbar menu with Invite, Edit, Leave, Delete and, for members, admins and signed-in readers of a public group (never the owner or a guest), Report group, which opens the report sheet. Inviting is direct: the Invite sheet lists the people you share a group or a game with ("In Kreuzberg Kickers", "Played Sunset 5-a-side"), a name search narrows them, and one tap sends the invite, which the invitee answers from the inbox on their Chats tab (see [Chats and inbox](inbox-people-and-push.md#chats-and-inbox)); no codes, no links. A room on the Chats tab opens the group's chat: bubbles in the accent for your own messages and on the surface colour for everyone else's, grouped into runs with the sender's name and avatar on the first and the time under the last, day chips, a centred "Marta created Sunday 5-a-side" row that opens the game, a composer that grows to five lines with a counter near the limit, your message shown at once and marked "Not sent. Tap to retry." when it fails (Retry / Delete in its menu; a failed or still-sending bubble survives leaving the room and is there on the next open, until a sign-out), long-press for Reply, Copy and Delete, and on another member's message Report and Block (a block hides their rows at once; Report removed 2026-12-27: `chat.md`, that date), older pages loading as you scroll up without the list jumping, a first page that fails showing "Couldn't load messages" with Try again, an unread dot on the row and a badge on the Chats tab until you open the room, an info button that leads to the group, and a "more" menu whose "Clear chat" empties the room for you alone after a confirmation (other members keep their copy; a long press on the room's Chats row offers the same). Games live in groups too: the event form has a Group row (a menu of the groups you may create games in, preset and read-only when the form opens from a group's "Create game"), a group's Events segment lists its upcoming games, cards on Explore and in that segment carry the group as a badge, preview cards show it under the caption, and the event detail says "Hosted in <group>" (a link to the group when it is public; "Members only" under it when it is private). (superseded 2026-11-11: the "+" menu's New group item opens the creation wizard seeded — no kind page; the group pages carry the same fields. See the slice-3 entry and the third-round line below.)

### Groups

Groups are communities around a sport (or "Any type"): a chat room, a member list and the games hosted in the group. The feature ships in debug builds only until it is finished (superseded 2026-11-13: groups, chat and tournaments are on in every configuration, and a release build has every tab; marked 2026-12-26), behind `AppConfig.FeatureFlags.groups` (`Config/AppConfig+FeatureFlags.swift`; `FeatureFlags.chat` gates the Chats tab and the chat screens, and with `groups` on and `chat` off a group row opens the group instead of its chat). A release build has three tabs.

- **Visibility.** A group is `public` (anyone finds it on Discover and joins with one tap) or `private` (reachable only through an invite; a non-member gets "group not found", never its existence). Visibility is chosen at creation and never changes.
- **Where it plays (2026-10-07).** A group may carry a place (`location`, the events' `{name, coordinate}` shape): the form's "Where" section asks for a name and the spot (proposed from the device's position, else set on the map), **required for a public group** (people nearby find it by where it plays), optional for a private one; an edit may change or clear it, and a public group from before places existed asks for one the first time it is edited. Discover without a search sends the user's position (`lat`/`lon`, two decimals, like Explore) and shows what the backend ranks around it, one page without a cursor; a name search is global, as it was. Tiles, cards and the detail show the place and the distance to it; the Explore carousel and the tournaments carousel ask for the position on appearance and load again once it arrives or moves, since the backend ranks both by it.
- **Roles.** The creator is the `owner` (exactly one; cannot leave, may delete the group and change roles), `admin`s edit the group, invite, create games, remove and ban members, and `member`s chat and join games. Per group, two switches say what members may do beyond that: "Create games" (`membersCanCreateEvents`) and "Invite people" (`membersCanInvite`), both on by default. A ban is a marker row, not a membership: a banned user cannot rejoin or be invited until an admin unbans them. `GroupAccess` (`Features/Groups/Models`) turns a group and the caller's id into what the screen may offer, the way `Participation` does for events. Since 2026-09-29 a **public** group's roster is readable by every signed-in user (`GroupAccess.canSeeMembers(in:)`; the Members segment shows, rows open profiles, no actions, no banned list), a private group's stays members-only.
- **Direct invites.** A member with invite rights (owners and admins always, members when "Invite people" is on) opens the Invite sheet from the group's detail and picks a person from **the people they share a group or a game with**: `GET /api/groups/{id}/invitees` answers them sorted by name, each with the first shared group or game as context ("In Kreuzberg Kickers", "Played Sunset 5-a-side") and `isInvited` while a pending invite into this group exists; the group's members and banned users are never among them. `POST /api/groups/{id}/invites` with `{"userId"}` sends the invite and answers it (`SentInvite`, whose id is the invitee's inbox item id); inviting someone who already holds a pending invite answers that invite again. The invitee finds it in the inbox on their Chats tab and taps Accept or Decline (see [Chats and inbox](inbox-people-and-push.md#chats-and-inbox)). Refusals with copy of their own: `ALREADY_MEMBER` ("They're already in this group"), `CANNOT_INVITE` (banned from the group), `USER_NOT_FOUND`, `NOT_A_MEMBER` and `FORBIDDEN`, the per-user rate limit; anything else is "Couldn't send the invite". Invites expire after seven days; there is no code, no link and no name search over every account, so nobody can enumerate users, and revoking a sent invite is a follow-up.
- **Games in groups.** A game may be hosted in a group: the event form's Group row offers the groups the caller may create games in (`MyGroupsStore.eligibleForEvents`) and is preset, read-only, when the form opens from a group's "Create game". A public group's games are on Explore like any other, with the group's name as a badge on the card and "Hosted in <group>" on the detail, which links to the group. A private group's games never reach Explore, on the device too: one you create in a private group shows on Home and under the group, not on the Explore list behind the form, and the mock feed hides the Padel Crew's game the same way. Their detail is served to members and participants only and says "Members only" under the group's name. Every group's upcoming games are listed under the Events segment of its detail.
- **Launch arguments.** `-mock-user-id <sub>` makes every mock sign-in yield that user so two simulators can act as two people (only together with `-mock-auth`; a Cognito user is whoever the pool says). `-mock-chat-replies` makes a fixture member answer every message sent in a mock room after 1.5 s (never passed by the UI tests); `-mock-attachment-picker` makes the composer's attach menu add the bundled fixtures at once instead of opening the system pickers, which run out of process and cannot be driven by XCUITest: "Photo library" adds `MockAttachmentPhoto`, "Camera" (shown without a camera then) the clip `MockAttachmentVideo`, "File" the document `MockAttachmentFile` (the mock run's uploads land in `MockAttachmentStore`, whose `mock://attachments/...` links `MockAttachmentURLProtocol` serves back to the loader); `-realtime-endpoint <url>` names the realtime API for a debug build against a deployed backend (otherwise `GET /api/me` names it, and a local Laurel gets none: chat catches up over REST on appear, after a send and, for the open room, on every return from the background). All are ignored by release builds like every other argument. `-system-push` keeps the system's permission prompt and APNs registration under `-mock-events` (the device registry stays in memory), so the prompt and an `xcrun simctl push <udid> iris.lily payload.json` banner can be seen on a simulator without a backend.
- **Terms.** `GET /api/me` says whether the account has accepted the current terms (`termsAccepted`, `acceptedTermsVersion`), and every content write of an account that has not answers `403 TERMS_REQUIRED`. A signed-in caller who owes them gets the terms sheet (`TermsSheet`, `Features/Moderation`, presented by the root over whatever is on screen) as soon as the account loads or a write is refused that way: "Before you join in", a short message, links to the terms, the privacy policy and support (`AppConfig.Moderation`), and "I agree" (`PUT /api/me/terms` with the version the app re-reads from `GET /api/me` at that moment, so a version bumped while the sheet was open is accepted rather than refused as stale) or "Sign out", the only way past it without agreeing; it cannot be swiped away, scrolls at large type sizes, and closes once the acceptance is recorded or the session ends. Guests are never asked. A refusal on an event write (join, create, edit) shows its popup but raises the sheet only on the next account load, because those view models report to `ErrorCenter` directly (a follow-up). (Removed 2026-11-08, owner decision: the app never prompts to accept terms — the gate, `TermsSheet` and `PUT /api/me/terms` went end to end; agreement is by use via the sign-up footnote, Laurel stamps the acceptance at account creation, the client decodes and ignores the two terms fields, and `TERMS_REQUIRED` stays only as a defensive error decode with its popup copy.)

- **Groups data layer.** `Features/Groups` follows the events layout. `SportGroup` decodes the backend's `Group` directly (named like `SportEvent` because `Group` is a SwiftUI view); `membership` is absent for non-members and banned users, so `role`/`isMember` never read a banned marker as a membership. `GroupAccess(group:userID:)` is the `Participation` analogue (`guest`, `canJoin`, `inviteOnly`, `member(role)`, `full`, `conversation`) with the permission helpers every screen switches on; the server stays the authority. `GroupDraft` validates name (3..60) and description (<= 500) in UTF-16 units against `AppConfig.Groups`, keeps a lower-case UUID `clientId` that the backend uses as the group id (a repeated create answers the same group), and `makeGroup(ownerName:now:)` is the one place a draft becomes a stored group (mock and test fake). Direct invites go through `InviteRepository`: `candidates(groupID:)` reads `GET /api/groups/{id}/invitees` (`{items}`, decoded as `Page<InviteCandidate>`) and `invite(groupID:userID:)` posts `{userId}` to `/api/groups/{id}/invites`, answered by a `SentInvite` whose id is the invitee's inbox item id; `InviteCandidate` carries `via`/`viaName` for the row's caption and `isInvited` for its button. `RemoteGroupRepository` needs the `IdentityProvider` because leaving is `DELETE .../members/<own id>`. Failures map through the shared `BackendErrorCode` table (every code of the backend's error list has a case; `GROUP_ID_TAKEN`/`GROUP_ID_REUSED` become `groupCreationFailed` so the create flow can refetch by client id; `GROUP_ID_REUSED` since 2026-11-01: `.createIdReused`, and `CreateFlow` updates the group with the latest details instead, see `auth-and-backend.md`); the fallbacks are `groupsUnavailable` for reads, `groupActionFailed` for writes, `groupCreationFailed` for creates, `inviteUnavailable` for both invite routes, `inboxUnavailable` for inbox reads and `inviteActionFailed` for accept and decline, `reportFailed` for reports. `MyGroupsStore` (app-lifetime, on `AppDependencies.myGroups`) is the one source of the caller's groups (`reload()`, `loadIfStale()` through `StoreLoader` over `AppConfig.Lists` and `AppDependencies.groupChanges`: a version that moved while the request was out is loaded once more, exactly once, the first answer applied so the screen never empties; `add`/`replace`/`remove`, a `replace` of a group not held inserting nothing; `eligibleForEvents`; `SportGroup.dropping(_:)` is the one "a member left" arithmetic the mocks and the fake share); `MeStore` (`AppDependencies.me`) holds `GET /api/me` (`Account`: operator flag, terms owed, realtime endpoint, attachments enabled) and accepts the terms (reloading the account first and sending the version it just read, so a version bumped meanwhile is accepted rather than refused as stale; `needsTerms` drives the terms sheet, see [Groups](#groups) — removed 2026-11-08 with the terms gate: `MeStore` only loads the account); both are `SessionObserver`s cleared on sign-out, run their request in a task of their own keyed by user (`SingleFlight.run(key:)`: a call for the same user joins the run in flight, one for another user waits it out and then runs its own, and a caller cancelled mid-load, like the shell's sync on a scene-phase change, does not lose it) and drop an answer that arrives for a previous caller. The mock mirrors the backend's route rules: a direct conversation or a tournament room refuses the group routes (edit, delete, bans, leave, join) with `.insufficientRole`, a member's own join is replayed before the visibility guard, and the host cannot leave their own game. Mocks: six fixture groups (Kreuzberg Kickers as member with an unread room, Tempelhof Runners as admin, Sunday Padel Crew as owner, Berlin Basketball to join, Spree Volley full, Climbing Buddies private and reachable only by accepting the mock inbox's invite from Noor), rosters of a few named members plus the caller as "You", invite candidates computed from those rosters and the mock games' hosts, `MockMeRepository` making the Apple tester an operator (and owing the terms under `-mock-terms-pending` until accepted once), `MockModerationRepository` keeping blocks in memory. `-mock-events` swaps every one of them along with the events ones.
- **Groups screens.** Every `NavigationStack` root (Home, Explore, Chats) applies `.groupDestinations(dependencies:)`, which registers `SportGroup` -> `GroupDetailView(.standalone)`, `GroupInfoDestination` -> the detail reached from a chat (`.fromChat`, "Open chat" hidden), `EventGroupRef` -> `GroupLoaderView` (one fetch, then the detail, which stays through a failed reload and on the way back from a pushed screen; "This group is no longer available" on a 404, a retry on anything else) and `ChatDestination` -> `ChatView`, so an event's "Hosted in" link works on every tab, plus `DiscoverGroupsDestination` -> `DiscoverGroupsView`; each stack registers `SportEvent` once (`HomeView`, `EventListView`, `ChatsView`). `HomeView` (`Features/Shell/Views`) reads `MyGroupsStore.communities` directly, owns a Mine `TournamentListViewModel` and a `.joined` `EventListViewModel`, runs the three loads concurrently (`async let`) and draws them as `HomeOverview` under `HomeOverviewState` (the pure spinner / empty / sections rule over a `HomeListSnapshot`): a "Your groups" `GroupRowList` above "Your tournaments" and a "Your games" `EventCardList`, one pull-to-refresh over all; creating lives under the "+" on Explore (superseded 2026-11-14: `HomeOverviewState` is deleted — the segmented Home shows one pane at a time through the shared `ListState`, pull-to-refresh reloads the visible segment, and Home's create button seeds the wizard; see shell-and-navigation.md); `HomeContent(for:)` decides whether a guest sees the sign-in prompt instead, and the loads run in one `.task(id:)` keyed by the caller and the events version, so a guest requests nothing and whoever signs in from Home is loaded at once. A launch lands a restored user on Home and everyone else on Explore (`AppNavigation.startTab(for:)`). `ExploreTab` owns the `DiscoverGroupsViewModel` (superseded 2026-10-30, see the dated entry of 2026-11-02: `ShellLists` owns it, `ExploreTab` reads `dependencies.lists.discover`) behind `GroupCarousel` (drawn through the shared `TileCarousel`) (two `LazyHGrid` rows of `GroupTile`s, nothing until Discover has answered (superseded 2026-10-30: the last run's snapshot shows from the first frame); it searches once per caller and again after a group changed anywhere, on Explore's pull-to-refresh too, and keeps a failure to the log because the events list reports its own), which `EventListView` takes as the header above its list, with an "Events" heading over the cards while the carousel shows; "See all" pushes `DiscoverGroupsView` (its own Discover view model, `.searchable` in the navigation bar drawer so the field is always shown, `TypeFilterButton` + `TypeFilterPanel`, `DiscoverGroupList` with paging), and Discover works for guests. A Home row calls `AppNavigation.open(group:)` (the detail, on the Home stack) and a Chats row `open(chat:)` (the room, on the Chats stack); a tile or a Discover card is a `NavigationLink(value: group)` to the detail (a join there shows on Home at once, and on the card after its next search). `GroupDetailView` shows the segments `GroupDetailSection.available(for:in:)` allows (Events always; Tournaments while the flag is on and the group is public or the caller is in it; Members per `GroupAccess.canSeeMembers`; the picker only for more than one, falling back to Events when the chosen one disappears), rebuilds its `MembersViewModel` when the caller's access changes (a sign-in on a public group's detail brings the roster), hands every change of the group to `MembersViewModel.update(group:)`, takes roster and edit changes through `GroupDetailViewModel.accept(_:)` (the one place a detail writes Mine), follows Mine through `GroupDetailViewModel.refreshFromStore()` whenever Mine reloaded or a sibling screen changed a group, and confirms leave, delete, remove and ban through one `confirmationDialog(item:)` over `GroupConfirmation`; `isGone` pops the screen. `InvitePeopleSheet` (the detail's Invite button and its menu) mounts its own popup and lists `InvitePeopleViewModel.visible` as `InviteCandidateRow`s under a `lilyField()` search field, with empty states for nobody to invite, no match and a failed load. `ShellSync` (`Features/Shell/Services`, driven by `AppRootView`'s one `.task(id:)` per scene phase and user, so a phase change cancels the run still going for the previous one) runs the per-user sync in order (the account, the realtime connection, Mine, the inbox, the block list, the push offer and registration), stopping at the first await after a cancellation; its `restore()` lands on the start tab and opens a notification tap kept while the session restored, and `AppNavigation.openFromNotification(_:)` is the one push for a tapped game or match (the Chats stack with the chat flag, Home without). `AvatarCircle` draws initials (or a glyph) in tinted glass at `avatarSmall`/`avatarMedium`/`avatarSize`; `String.initials` is the one initials rule (Profile and rosters share it).
- **Groups view models.** One view model per screen under `Features/Groups/ViewModels`, built by the factories in `AppDependencies+Groups.swift`. `DiscoverGroupsViewModel` (Mine has no view model: Home reads `MyGroupsStore.communities`) pages Discover (`query` debounced by `AppConfig.Groups.searchDebounce` over an injected `Sleep` and capped at `AppConfig.Groups.queryMaxLength` UTF-16 units through `String.prefix(wireLength:)`, since Laurel counts `String.length()`, `typeFilter` applied at once, `loadMore()` by cursor against the position the page was searched for, a newer search drops an older answer, a group change or a sign-in landing mid-search leaves the page stale for the next appearance, guests allowed; it records `group_search_performed` with `hasQuery` and `resultCount` only). `GroupDetailViewModel` follows the events detail: join/leave/delete with one `TRY_AGAIN` repeat (`LostRace.attemptTwice`, which the events detail uses too), refusals refetch the group and then show the popup, a `.network`/`.groupActionFailed` refetch that already shows the intent skips it (and `NOT_A_MEMBER` on a leave counts as done); an accepted or joined group goes into Mine through `MyGroupsStore.add`, a leave through `replace`, a delete through `remove`, whose change bump is what Home, the carousel and Discover reload on (no closure back to a list; `EditGroupViewModel` hands its saved group to the detail's `accept`, which writes Mine once per save); `isGone` tells the screen the caller can no longer see the group; `showsOpenChat` is false from the chat (`GroupDetailContext.fromChat`) and while `FeatureFlags.chat` is off. `CreateGroupViewModel` refetches by `draft.clientId` after an unknown outcome and accepts the group when `role == .owner`, through `CreateFlow` (`Core/Networking`), the one send, lookup and ownership path of the event, group and tournament forms (a lookup that finds nothing is the check's answer at debug while the popup shows the create's failure). The plain writes of the members, invite, profile and edit view models and of the tournament detail go through `WriteGate` (`Core/Networking`, built once per view model): one `TRY_AGAIN` repeat via `LostRace.attemptTwice`, which logs the retry line itself, a cancellation kept quiet, the failure logged (warning for a refusal the screen expects, error otherwise) and reported, and a Bool back; the detail view models that refetch-and-settle keep their own catch. `MembersViewModel.actions(for:)` decides the row menu from `GroupAccess` and never offers the caller's own row (a row with no actions gets no menu at all); remove and ban ask first (`MemberAction.isDestructive`, `Action.confirmation(for:)` -> `GroupConfirmation`); a ban reads the group back for its count and epoch, since the backend answers the member alone (a failed read-back is a warning, and the count catches up on the next Mine load); admins also load the banned list. `InvitePeopleViewModel` loads the candidates once per sheet, narrows them with `localizedStandardContains` as the query changes (`content` says whether the sheet shows the spinner (removed 2026-12-10: the sheet waits bare and its answer fades in), the failed state, "Nobody to invite yet", "Nobody found" or the rows), sends one invite per row at a time (a second tap while one is out is dropped, a `TRY_AGAIN` is repeated once) and flips the row to "Invited" in place; `.alreadyMember` and `.cannotInvite` reach the popup with copy of their own. `InboxViewModel` (`Features/Inbox/ViewModels`) answers an invite from the inbox: Accept adds the group to Mine and opens its chat through `AppNavigation.open(chat:)`, Decline flips the card, a verdict on the invite reloads the inbox after the popup (logged at warning, a product state), an acceptance naming neither group nor tournament (contract drift) warns and reloads Mine, and a reminder that opened its game logs `Reminder <id> opened game <eventId>`; its `isInitialLoad` is "no page answered yet", so the spinner (a wait that draws nothing since 2026-12-10) precedes "Nothing here yet". `ReportViewModel` serves a group, a tournament or a message (`ReportTarget`), judging the trimmed comment. Every failure, the chat's included, goes through `GroupErrorReporter`: the shared popup plus `MeStore.noteTermsRequired()` on `.termsRequired` (the reporter removed 2026-11-08 with the terms gate: straight to the shared `ErrorCenter`) (corrected 2026-11-02, deep-review finding L012: every write failure; Discover's search in `DiscoverGroupsViewModel` and `GroupLoaderViewModel`'s one fetch report to `ErrorCenter` directly, and have since the 2026-10-17 split, since a read has no terms to re-raise). Log lines under `.groups` and `.inbox` carry ids only, never names or query text.

## Dated notes

- **Groups data layer (2026-09-25, slice S2 of the groups plan; no screens yet).** `Features/Groups/{Models,Interfaces,Implementations,State}`. The group model is `SportGroup`, not `Group`: `Group` is a SwiftUI view and would shadow it in every view file (`AppRootView`, `ProviderButton` use `Group { }`); the `GET /api/me` model is `Account`, because SwiftLint's `type_name` minimum is three characters. Wire structs keep the backend's key names (`userId`, `groupId`, `lastMessageId`), Swift API parameters use `userID`/`groupID`, like `SportEvent.hostUserId` next to `IdentityProvider.currentUserID`. **Every `extension AppConfig/AppBranding/DesignTokens/AccessibilityIdentifiers/ErrorMessageMapper/String` in its own file must be `nonisolated extension`**: under default main-actor isolation a plain extension of a `nonisolated enum` makes its members main-actor isolated, and the S1 files compiled with "main actor-isolated static property can not be referenced from a nonisolated context" warnings that the gate does not fail on; check `grep "/lily/.*: warning:" build/results/build.log` after a build. The staleness rules of `EventListViewModel` moved into `ContentFreshness` (`Core/Changes`; `recordSuccess`/`recordFailure`/`acknowledge(version:)`/`reset`, `isWaitingToRetry`, `stalenessReason`), which `MyGroupsStore` holds too; the view model keeps only the position reason. `APIRequest.put` takes an optional body (`PUT /api/blocks/{userId}` has none). `BackendErrorCode` is `CaseIterable` and maps through three private per-domain switches (`cyclomatic_complexity` counts switch cases: at most nine plus `default` per function; computed properties are not checked), `ErrorMessageMapper.unknownMessage` is internal so `ErrorMessageMapper+Groups.swift` can fall back to it. `GroupDependencies` now takes `GroupRepositories` (the four repositories) and builds `MyGroupsStore` and `MeStore`; `AppDependencies.init` gained the `groupRepositories:` parameter and `Repositories.remote/.mock` fill it (the invite mock shares the group mock instance, because redeeming admits into its groups). `MockGroupRepository.admit(id:)`/`peek(id:)` exist for the invite mock only. `AppRootView` drives `me.loadIfNeeded()`, `realtime.setDesired` and `myGroups.loadIfStale()` from one `.task(id: SyncKey(phase:userID:))` (see the chat core note in `chat.md`). `MeStore.load` failures are logged, not shown (a refused write raises the terms sheet through `noteTermsRequired()` — removed 2026-11-08 with the terms gate); `MyGroupsStore.reload` failures reach the popup like the events lists. Tests: `lilyTests/Groups/*`, `ContentFreshnessTests`, the `BackendErrorCodeTests` suite in `ErrorHandlingTests.swift`, the group cases in `AppDependenciesTests`; doubles `FakeGroupRepository`, `FakeInviteRepository`, `FakeMeRepository`, `FakeModerationRepository` in `lilyTests/Support/GroupDoubles.swift`, fixtures and the contract JSON (`ContractSamples.group/...`) in `GroupFixtures.swift`.
- **Groups view models (2026-09-25).** `Features/Groups/ViewModels`, factories in `App/AppDependencies+Groups.swift` (`GroupDependencies` also holds `pasteboard`; its `errorReporter` went with the terms gate, 2026-11-08). `GroupListViewModel(scope: GroupListScope)` (removed 2026-10-14: `DiscoverGroupsViewModel` pages Discover, Home reads `MyGroupsStore.communities`): `.mine` reads `MyGroupsStore.groups` (never its own copy), `.discover` pages itself; the Discover state that the `+Discover` extension sets (`discovered`, `isLoadingDiscover`, `isLoadingMore`, `hasSearched`, `nextCursor`, `searchGeneration`, `searchTask`) is internal, not `private(set)`, for the same reason as `EventListViewModel`'s; `query`/`typeFilter` use `didSet` to restart the search (debounced / immediate) over an injected `Sleep` (`Core/Concurrency/Sleep.swift`, `systemSleep` in production, `HeldSleep` in tests; `RemoteInteractionRecorder`, `MockChatRepository` and `MockAuthService` take the same alias, so no unit test decides which of two calls wins by sleeping on a clock). `LostRace.attemptTwice(delay:onRetry:_:)` (renamed `attemptTwice(delay:sleep:logger:category:retrying:_:)` 2026-10-14) (`Core/Networking`) is the one `TRY_AGAIN` repeat, used by `EventDetailViewModel`, `GroupDetailViewModel` and `InvitePreviewViewModel`. `GroupDetailViewModel` takes `MyGroupsStore` and an `onChange` closure (the Discover list's `replace`) (the `onChange` closure removed 2026-10-11); its `isGone` flag means "the caller cannot see this group any more" (deleted, or left a private group whose refetch answered 404). `GroupErrorReporter.report` is what every groups view model and `ChatViewModel` call instead of `ErrorCenter.report`, so a `.termsRequired` also raises the terms sheet (removed 2026-11-08 with the terms gate: every view model calls `ErrorCenter.report` directly). `AppNavigation.open(chat:)` pushes `ChatDestination` (`Features/Chat/Models`) while `FeatureFlags.chat` is on and the group otherwise. `InvitePreviewViewModel.join()` is a no-op for guests (`needsSignIn`): the sheet presents sign-in and calls `join()` again. `JoinWithCodeViewModel` takes a `makePreview` closure so the code path is one `InvitePreviewViewModel` either way. `InviteViewModel` revokes what it supersedes (an option change, a late answer to a create the options moved past, decided by a `generation` counter like Discover's `search()`; `isCreating` is UI only) and, in `close()` from the sheet's `.onDisappear`, an invite that was never shared or copied (`close()` drops the invite after the revoke, so a second `onDisappear` sends nothing; a create that the `.task(id: options)` restart cancelled may still land on Laurel and is never revoked, an accepted residual: it expires on its own); `ShareLink` has no "was sent" callback, so `recordShared()` (the tap on Share link, or Copy code) is what marks an invite shared; the `simultaneousGesture(TapGesture())` on the `ShareLink` was seen firing on the simulator (2026-09-26: share, dismiss, Done left the invite alone; Done alone revoked it; a chip change after sharing revoked only the superseded one). The iOS 26 share sheet is a `Popover` (`ActivityListView`) over a `PopoverDismissRegion` with no Close button, so a UI test dismisses it with a tap above the popover. `RemoteInviteRepository.preview` falls back to `.inviteUnavailable` (retryable, popup), never to `.inviteInvalid` (the `INVITE_INVALID` verdict, shown inline without retry). Tests: one `GroupHarness` (`lilyTests/Support/GroupViewModelDoubles.swift`: fakes, store, reporter with a terms counter, `SpyPasteboard`, `GroupSink` for the closures); `FakeGroupRepository.transientErrors` / `FakeInviteRepository.transientRedeemErrors` script a `.tryAgain` that a repeat gets past, and `holdsRequests` now also holds `create` and `join`.
- **Groups screens (2026-09-25, slice S3b).** `Features/Groups/Views`, `Features/Shell/{GroupsTab,GroupsContent}`, `Core/Navigation/DeepLinkCenter`, `Core/UI/Components/{AvatarCircle,UnreadDot,EventTypeChips}`. `.groupDestinations(dependencies:onGroupChange:)` goes on **every** stack root (`EventListView`, `GuestMyEventsView`, `GroupsRootView`); it registers `SportGroup`, `GroupInfoDestination` (the `.fromChat` detail; `ChatView`'s info button pushes it), `EventGroupRef` and `ChatDestination` (`ChatView`; a placeholder stood there until S5b). The Groups root registers the stack's only `SportEvent` destination (`eventChanges.recordChange()` on change). `.searchable` cannot be switched off, so `GroupsRootView` wraps it in a private `searchable(_:text:prompt:)` that applies it on Discover only; the swap re-creates the content view, which is fine because the view models are `@State` on the root. The invite preview sheet is mounted on `AppRootView` only (`.sheet(item:)` over a `Binding` that answers `nil` while the session is `.loading`; a pending invite on `.signedOut` calls `continueAsGuest()` first). `-mock-user-id` is read only together with a mock auth flag (`MockAuthService(userIDOverride:)`, `MockUsers.user(withID:)`; Cognito users are whoever the pool says). `GroupDetailViewModel.accept(_:)` is how the roster's removals and the edit sheet's saves reach the detail, Mine and the list behind. The roster's caller row shows "You" once (the mock names the caller "You" already). Still placeholders: "Create game" on the detail (disabled until the event form takes `lockedGroup:`), the Events segment (an empty state until `EventScope.group`), "Report group" in the menu (disabled until moderation). Tests: `DeepLinkCenterTests`, `GroupsContentTests`, `InitialsTests`, the `-mock-user-id`/`-open-invite` cases in `AppDependenciesTests`, `acceptingASiblingsChange...` in `GroupDetailViewModelTests`, `loadFailedFollowsTheStoreForMineOnly` in `GroupListViewModelTests`.
- **Events in groups (2026-09-25, slice S4; completes M1).** `EventScope.group(id:)` reads `AppConfig.API.Paths.groupEvents(id:)` with no query (the `scope`/`lat`/`lon` query is for `.upcoming`/`.joined` only; `RemoteEventRepository.listRequest` is the one switch), starts from `.everything` (anything but `.upcoming` does), and `EventListViewModel.add` takes a game into a group list only when `event.group?.id` matches, by start time (`insertByStart`, shared with `.joined`). `SportEvent.group` / `EventDraft.group` are `EventGroupRef?` (the ref, so no lookup for the badge); `CreateEventPayload.groupId` is the id alone. `CreateEventViewModel(groups: MyGroupsStore, lockedGroup:)`: `prepare()` snapshots `eligibleForEvents` into `eligibleGroups` and `belongsToGroups` (no request), `showsGroupRow` (any group at all; `explainsNoEligibleGroups` makes the row a read-only "No group" with `Create.noEligibleGroups` in the footer when none lets the caller host, 2026-09-28), and the log line gains ` in group <id>` (ids only). The create sheet's signature is unchanged; the lock travels in the view model (`makeCreateEventViewModel(onCreated:lockedGroup:)`), `EventDraftForm.groupRow` is a `Picker` (menu) or a `LabeledContent`, both `create-group`. `GroupDetailView` owns the group's `EventListViewModel` (`GroupEventsSegment` draws it; `EventCardList(horizontalPadding: 0)` because the detail pads at `Spacing.xl`) and re-runs `loadIfStale()` with `.task(id: dependencies.eventChanges.version)`; the Groups stack's single `SportEvent` destination (in `GroupsRootView`) bumps `eventChanges` on change, which is how that segment learns of a join made on the pushed detail. Rendering lessons, all from screenshots: a `GroupBadge` capped at 140pt and `layoutPriority(-1)` next to the relative-time caption rendered "Kre…" at the default size, so `EventCard.header` is a `ViewThatFits` (one row while everything fits whole, else `FlowLayout` chips with the badge uncapped and the time underneath); an uncapped chip in `FlowLayout` ran past the card at AX5, so `FlowLayout.size(of:fitting:)` (removed 2026-10-14: `FlowArrangement.proposedWidth(ideal:lineWidth:)`) proposes the line width to any subview wider than the line; the group name in `EventPreviewCard`'s trailing slot squeezed the landing deck's title to "Sunset 5-a-…", so the group is always a caption line and the card becomes a column (`AnyLayout`) at `dynamicTypeSize.isAccessibilitySize` with `Layout.accessibilityPreviewLines`; a `Label` with an icon made "Create game" wrap beside "Invite", so it stays text-only. The mock feed carries two grouped fixtures (Sunset 5-a-side in Kreuzberg Kickers, public; Padel after work in Sunday Padel Crew, private). Since 2026-10-02 the device repeats the backend's listing rule as `SportEvent.isListed` (`EventGroupRef.isPrivate`): `MockEventRepository` keeps the padel game off `.upcoming` like a real Explore (it is reached through Home -> Sunday Padel Crew -> Events, where its "Members only" detail is; the mock's full game is "Pickup at the Cage", 8/8, since then), and `EventListViewModel.add` skips an unlisted game on `.upcoming`, so a game created in a private group from Explore's "+" shows on Home and under its group, not on Explore (until then it sat first on Explore until the next reload). Laurel needed nothing: a private group's event has no `pk`, so the by-start index never lists it, and reads, participants, joins and the group's own list are gated on membership (tests in `DynamoEventServiceTest`); rose's `pk-startsAt-index` is that sparse index. The client records no `event_created` statistic (server-side kind). Tests: `CreateEventGroupTests` over `CreateEventHarness` (`lilyTests/Support`, moved out of `CreateEventViewModelTests` for the 300-line file limit), `EventListGroupAddTests`, `AppDependenciesEventFactoryTests` (the `AppDependenciesTests` body is at the 200-line limit; new cases go in sibling files), the group cases in `RemoteEventRepositoryTests`, `MockEventRepositoryCreateTests`, `MockEventRepositoryTests`, `EventDraftTests`, `CreateEventPayloadTests`, `SportEventCodingTests` (`ContractSamples.groupedEvent`), `MockGroupRepositoryTests.refNamesTheGroup...`. UI: `LilyGroupsTests` (nine M1 cases; `LilyUITestCase` gained `relaunch(appendingArguments:)` (an `appending:` overload clashed with the ObjC selector), `openGroupsTab()` (now `openHomeTab()`), `labelled(_:)`, `scrollUntilHittable(_:)`); Discover's search field hides under the large title until a `swipeDown()`. Notes for anyone touching these: `EventCardList` is the bare `LazyVStack` of cards, `EventListView` the screen around it (scroll, refresh, empty states, map, "+"); `MyGroupsStore` is the one Mine source (the form's picker, the invite flow and the Groups tab all read it); `AppNavigation` is how anything outside the Groups tab selects it and pushes (`open(group:)`, `open(chat:)`); `.groupDestinations(dependencies:)` goes on every stack root and each stack registers exactly one `SportEvent` destination; `-mock-user-id <sub>` (with a mock auth flag) makes two simulators two users; `SessionObserver` is the hook every per-user store registers through `GroupDependencies.sessionObservers`; `ChangeTracker` (`eventChanges`, `groupChanges`) is what makes a sibling list reload; the type-body split files are `Config/*+Groups|Chat|Realtime|Moderation|FeatureFlags.swift` and `App/AppDependencies+Groups.swift`.
- **Tolerant kinds (2026-10-04, slice L0 of the tournaments plan).** `MessageKind`, `GroupKind` and `InboxItemKind` share `WireNamedKind` (and `EventType`, `SkillLevel`, `AttachmentKind` since 2026-10-11; the six tournament and invite enums joined on 2026-11-01, see tournaments.md and inbox-people-and-push.md) (`Core/Networking/Models`: `init(wireName:)` + `wireName`, and the single-string `Codable` comes from the protocol extension, so the synthesized encoder never runs; since 2026-11-01 a conformer declares `known` and `wireName` and the lookup, `isUnknown` and the coding are the protocol's defaults) and each ends in `case unknown(String)`: a value from a newer backend decodes by name and re-encodes as it came, never failing the whole message, group or page. An unknown message kind `isSystem`, and `ChatTimeline.isShown` drops the row (no day chip for it alone, the run around it unbroken), so the transcript shows nothing rather than a wrong line and `SystemMessageRow` only ever sees `.eventCreated`. An unknown group kind is `!isDirect && !isCommunity` (`SportGroup.isCommunity` = `kind == .group` is what `communities` and the mocks' "community" filters read): the room stays in `groups` (Chats row, unread, realtime subscription), draws as a plain group row (no `counterpart`), opens `GroupDetailView` from the chat's info button, and `GroupAccess.init` answers `.room` for a member (checked after `.conversation` and before the role: `isMember`/`canChat`/`canSeeMembers` true, every other power false; `GroupActionRow` groups it with `.member`/`.conversation`), while a non-member falls through to the normal rules. The plan's L1 `tournamentRoom` has exactly `.room`'s powers. Tests: `MessageKindTests`, the unknown-kind cases in `GroupModelsTests`, `GroupAccessTests` (matrix rows and `roomsOfferChatAndTheRosterOnly`) and `MyGroupsStoreTests`; `SportGroup.fixture(kind:)`.
- **Writes answered for a previous caller are dropped, and the account and block-list loads are keyed by user (2026-11-01, deep-review findings L077 and L075).** `GroupDetailViewModel.update` reads the caller before the request and re-checks it with `isStillCaller` after the answer, after a failure (before the refetch and before the popup) and after the refetch, so a join, leave or delete answered after a sign-out or a switch writes nothing into Mine or its snapshot and shows nothing; `refetch` fetches, guards, then writes. `CreateGroupViewModel` gained the `IdentityProvider` and drops a create answered for a previous caller before `store.add` and `onCreated`. `MeStore.reload()` and `BlockListStore.reload()` pass `key: userID` to `SingleFlight.run`, as `StoreLoader` and `ProfileStore` do, so a user signing in within the previous user's stalled request gets a request of their own; `MeStore.acceptTerms` drops an acceptance answered after a sign-out. Tests: `GroupDetailCallerTests` (three), `CreateGroupViewModelTests.aCreateAnswerForAPreviousCallerIsDropped`, `MeStoreTests` and `BlockListStoreTests.aReloadForANewUserWaitsOutThePreviousUsersRun`, `MeStoreTermsTests.anAcceptanceForAPreviousCallerIsDropped`. Left for their slices: `InboxViewModel.accept`, `UserProfileViewModel.message`, `TournamentDetailViewModel.openChat` and `EventListViewModel.replace`, plus `MembersViewModel`/`EditGroupViewModel` handing a sibling's answer to `GroupDetailViewModel.accept`.
- **Pre-commit review of the 2026-11-01 patches (2026-11-01).** `MeStore.acceptTerms` drops a refusal answered after a sign-out as it already dropped an acceptance (`isStillCaller`, debug "Terms acceptance failure for a previous caller dropped"): before, the error log and the popup fired with no caller check, so a refusal landing after the sign-out showed on the landing; test `MeStoreTermsTests.aRefusalForAPreviousCallerIsDropped`. `MockGroupRepository.create` refuses a `clientId` naming the owner's deleted group with `.groupCreationFailed`, Laurel's `GROUP_ID_TAKEN` (the tombstone keeps the id); before, the mock found the tombstone and replayed it when the draft matched; test `MockGroupRepositoryTests.aCreateUnderADeletedGroupsIdIsRefused` (in the refusal file).
- **"Hosted in <group>" is a `ChevronLink` (2026-11-01, deep-review finding L553).** `HostedInLine`'s linkable branch drew its label in the accent (2.92:1 on the event detail); it is a `ChevronLink` now (`Core/UI/Components`: secondary label, `.caption2` chevron as the cue; 6.45:1 measured), matching the host link above it, which `OwnerTitleBlock` now draws through the same component. The Invite people and Report sheets' Done and Cancel go through `lilyToolbarTextButton()`. The rule is in `design-and-ui.md` the same day.
- **Discover's staleness includes the scope (2026-11-01, deep-review finding L076).** `isStale` compared the caller, the changes version and the position only, so a search cancelled on the way out under a new query or type (the debounce pending, or the request in flight) left the old page and the next appearance's `loadIfStale()` found nothing stale; and `loadMore` sent the current `requestScope` with the previous scope's cursor. `performSearch` reads `let scope = requestScope` next to the caller and the version, sends it and stamps `searchedScope` on success; `isStale` adds `searchedScope != requestScope`; `clear()` resets it; `loadMore` pages with the stamped scope (`guard let scope = searchedScope`), so a cursor never travels with another prefix (no 400, no mixed page) and the pending search's generation bump still drops a late page. Cost: one extra request in the cancelled-on-the-way-out case Discover used to miss. Tests `DiscoverGroupsViewModelTests.aSearchCancelledUnderANewQueryLeavesTheNextAppearanceToSearchForIt` and `pagingAfterAQueryChangeSendsTheScopeTheCursorCameFrom`.
- **A search answering after the field was cleared is no snapshot (2026-11-02, wave-2 pre-commit review).** `DiscoverGroupsViewModel.performSearch` judged the plain browse from `effectiveQuery` and `typeFilter` at answer time, so a page fetched for "berl" whose answer landed after the query was cleared was saved as the carousel's snapshot. `isPlainBrowse(_ scope:)` now judges the `scope` the request was made with (`.discover(query: nil, type: nil)`). Test: `DiscoverGroupsSnapshotTests.aSearchAnsweringAfterTheQueryWasClearedIsNoSnapshot` (the suite takes a `HeldSleep` so the typing debounce never fires on its own).
- **`ShellLists` owns Discover (2026-11-02, deep-review finding L012, recording the 2026-10-30/31 move).** The Reference above said `ExploreTab` owned the `DiscoverGroupsViewModel` and the carousel showed nothing until Discover answered; since 2026-10-30 `ShellLists` (`AppDependencies.lists`, built by `makeShellLists()` in `AppDependencies+Shell.swift` with the `listSnapshots` store) owns it for the app's lifetime and `ExploreTab` reads `dependencies.lists.discover`; the last run's snapshot seeds the carousel's first frame, `ShellLists.sessionDidEnd` clears it with the session, and `loadIfStaleNearTheUser()` is the appearance load. The evidence and the reasons are in `shell-and-navigation.md` (2026-10-30 and 2026-10-31); the two Reference fragments carry markers now.
- **Two tolerant group enums, one strict (2026-11-02, the three enums wave 2 left "not yet judged").** `InviteCandidateSource` joins `WireNamedKind` (`group`, `event`, `unknown(String)`): it is a caption's provenance in a listing (`{items: [InviteCandidate]}` on the group and tournament invitee routes), a third shared thing (a tournament roster, a conversation) is the natural additive growth, and before this one such candidate failed the whole invite sheet; `InviteCandidate.caption` shows the `viaName` alone for an unknown source, no new string (`RemoteInviteRepositoryTests.aCandidateOfAnUnseenSourceDecodesAndCaptionsTheName`). `MembershipChange.Kind` joins too (`joined`, `left`, `removed`, `roleChanged` as `role_changed`, `unknown(String)`): Laurel's `RealtimeEvent.Change` is one-directional ("never read back"), the envelope already tolerated unknown event types but a known type with an unknown `change` failed the payload, and the existing not-ending branch of `applyMembershipChange` (note the epoch, bump `groupChanges`, reconcile) is the right reaction to a kind this build does not know: Mine refetches and the room stays; the routing's log lines read `wireName` (`GroupModelsTests.aMembershipChangeOfAnUnseenKindDecodesAndKeepsTheMembership`, `RealtimeMembershipChangeRoutingTests.anUnseenMembershipChangeKindRefreshesMineAndKeepsTheRoom`). `MemberRole` stays strict on purpose, like `GroupVisibility`: a permission ladder on both sides (Laurel's `atLeast` compares ordinals and its transaction conditions read the role; lily's `GroupAccess` and `isAdmin` decide what the screens offer), the app also writes it (`RoleChangePayload`) and Laurel's `WireNames.parse` refuses an unknown name with a 400, so a new rung is a wire-version change on both sides and an unknown value would have to be guessed as one side (`GroupModelsTests.memberRoleAndVisibilityStayStrict`). Nothing on disk decodes either tolerant type (candidates and realtime events are never cached), so no stored data is at risk.
- **Wave 4 of the 2026-10-31 deep review, simplify (2026-11-02; findings L215 to L227, L235).** Dead code and duplication cut with nothing changed on the wire, on screen or in the logs. `ModerationRepository.unblock(userID:)` is gone from the protocol, `RemoteModerationRepository`, `MockModerationRepository` and the test fake: nothing called it (Laurel keeps `DELETE /api/blocks/{userId}` with no lily caller, like event delete since 2026-10-14). **Follow-up for the owner:** the `.blockLimitReached` popup still says "Unblock someone first." while the app has no blocked-people screen (plan-v2 M7, never built): a screen, or new copy in seven languages. `ReportTarget.user(id:)` and `Kind.user` removed: the app never filed a user report (the producers are the message, group and tournament screens); Laurel's `ReportTargetType.USER` stays, and a profile "Report user" would add both back with its screen; `ReportTarget.groupID` and `ReportPayload.groupId` stay optional (the wire field is optional on Laurel's `ReportRequest`). `MyGroupsStore.place(_:in:)` (remove by id, insert where `mineOrder` puts it) is the one Mine placement for `add`, `applyMine` and `noteMessage`, which no longer carry an index. `MeStore.isOperator` removed (tests read `account?.isOperator`; the mock's Apple tester still answers an operator account, mirroring the backend's operators group; lily has no operator UI). `MockGroupRepository.roster(of:)` is the one roster read (`others(in:)` gone); `MockInviteCandidatePool.candidates(excludingGroup: String)` (both callers pass an id); `MockInviteLedger.isInvited` reads `existing(for:into:)`. `TimeInterval.hour` and `.day` (`Core/System/TimeInterval+Units.swift`, pinned by `TimeIntervalUnitsTests`) replace the per-fixture `secondsPerHour`/`secondsPerDay` pairs of the group, tournament, event and chat mocks (the test-private copies are a later sweep; the `mockLinkTTL` and `DaySeparator` preview spellings followed at integration the same day). `GroupDetailView.shownSection` is the one segment resolution for `segment` and `refresh()` (the b571877 drift of one without the other cannot recur); it keeps the `members != nil` test rather than `sections.contains(.members)` because `members` is rebuilt a frame after `sections` changes. `GroupRow.now` removed: the fixtures' relative dates keep the previews stable and `SportGroup.isActive(on:)` stays the tested rule (`SportGroupCaptionTests`). `DiscoverGroupsViewModel.refresh()` removed; Explore's carousel refresh and Discover's pull-to-refresh call `search()` as the event and tournament lists call `load()`; its ten dependencies are `private` (no extension or test read them). `ReportSheet`'s inline popup comment, doubled by its doc, cut. `TermsSheet` reads the three legal URLs from `AppConfig.Moderation` itself (`Links`), so `TermsViewModel` lost its three forwards. Pins: `MyGroupsStoreTests`, `MyGroupsStoreOrderTests`, `MockInviteRepositoryTests`, `MockTournamentInviteRepositoryTests`, `MockGroupRepositoryTests`, `MockUserRepositoryTests`, `MeStoreTests`, `RemoteModerationRepositoryTests` (GET and PUT stay pinned), `MockMeAndModerationRepositoryTests`, `ReportViewModelTests`, `DiscoverGroupsViewModelTests`, `TermsViewModelTests`; UI: `LilyGroupsTests`, `LilyRosterTests`, `LilyDiscoverTests`, `LilySignInTests` (the terms flow).
- **The terms gate is removed (2026-11-08, owner decision; mechanics in `auth-and-backend.md`).** `MeStore` slimmed to the account load (`needsTerms`, `termsOutdated`, `acceptTerms`, `noteTermsRequired` and its `errorCenter` gone; "Account loaded" lost its terms suffix), `GroupErrorReporter` deleted with its `Features/Groups/Services` folder (its one purpose was raising the sheet; every view model and opener now takes the shared `ErrorCenter`, whose `report(_:)` has the same shape), `MeRepository.acceptTerms`/`TermsAcceptance`/`TermsAcceptancePayload`/`Paths.meTerms` gone, `MockMeRepository` always stamps the terms accepted as Laurel does at creation, and `-mock-terms-pending` retired. `Account` keeps decoding `termsVersion`/`acceptedTermsVersion` and ignores them. Tests: every "raises the terms sheet" pin became a popup pin; `MeStoreTermsTests`, `AppDependenciesTermsTests`, `TermsViewModelTests` and the mock's terms tests were deleted with the machinery.
- **`GroupDraftForm`'s section contents are standalone views (2026-11-10, creation-wizard slice 1).** `GroupVisibilityChoice` (the segmented public/private picker; `title:` and `identifier:` parameters with the group form's defaults, so the tournament form reuses it under its own title and `tournamentVisibility` — added by the slice review, which found the tournament form carrying a token-for-token copy) and `GroupPermissionToggles` (the two member-permission toggles) extracted for the wizard's pages; the form recomposes them with zero visual change, headers and footers staying in the form.
- **Creating a group walks the wizard (2026-11-11, creation-wizard slice 3).** `CreateGroupSheet` is deleted; the "+"
  (or ⌘⇧N) opens the creation wizard whose group flow is six one-idea pages — Name / Description / Type
  (auto-advancing choice cards, "Any type" first) / Visibility (auto-advancing cards; its caption carries the
  public-place rule) / Place / Permissions with the create button. Visibility deliberately precedes Place, a recorded
  supersession of the one-page coupling pin: the place issues stay conditional on the choice exactly as
  `GroupDraft.issues` computes them, and the partition is pinned in `lilyTests/Create/CreationStepsGroupTests.swift`
  (`GroupDraft.Issue` is `CaseIterable` for it). The wizard's place page gains the event form's geocoder suggestions:
  `GroupDraft` carries the shared place bookkeeping (`PlacePickingDraft` — `spotPickedOnMap`, `suggestedName`,
  `placeSuggestionQuery`, `apply(_:)`, `pickSpot(_:)`; the editing init starts spot-picked), and
  `CreateGroupViewModel` gains a `GeocodingService` and `placeSuggestions(for:)` biased to the draft's spot, else the
  prepared position (`GroupDraftEditing` requires it; the edit path keeps the default empty answer and the edit form
  keeps `GroupDraftForm` unchanged). `GroupDetailView`'s create-game and create-tournament affordances open the wizard
  seeded with the kind and the group locked (the kind page never shows), presented like Explore's — a full-screen
  cover on compact, a `lilyFormSheet()` otherwise, the model owned above both presenters
  (`GroupDetailView+Create.swift`) so a width-class change re-hosts the flow.
- **Review sweep after slice 3 (2026-11-11).** The wizard's group Place and Permissions steps carry captions ("A
  public group names the place it plays at; a private one may leave it out." and "What members may do — organisers
  can always do both.", all seven languages). `GroupDraftForm` lost its create-only visibility section and
  `allowsVisibilityChoice` (the edit sheet was the only caller and always passed false): `GroupVisibilityChoice` and
  the `create-group-visibility` identifier are deleted — the wizard's visibility page owns the create pick as cards.
- **The "+" menu returned, the kind page went (2026-11-11, the third design round).** New group on the menu opens
  the wizard seeded with the kind, so the flow starts on its Name step. The round's full record is in `events.md`
  and `design-and-ui.md`.
- **In-group tournament redirect (2026-11-12, the merge review).** Creating a tournament from a group's detail now
  lands on the created tournament's detail, mirroring the event closure and Explore's wiring: `tournaments.add`
  then `navigation.open(tournament: $0.tournament.destination)` (`GroupDetailView+Create.swift`). No UI walk covers
  in-group tournament creation (the Explore walk `testCreatingATournamentFromExploreShowsItOnHome` pins the
  landing there); `LilyGroupsTests` exercises the group screen's create wiring.
- **A group's place must be chosen too (2026-11-12, round-5 item 14).** The shared rule lands in `GroupDraft`: a
  typed name alone raises `placeNotChosen` whatever the visibility (the private-optional rule still means a private
  group may provide no place at all), a tapped suggestion or a set spot satisfies it, and only a chosen place can
  still be `coordinateMissing`. The optional detail line (`create-group-location-detail`) joins `location.name` as
  ", detail" on the wire. The full record is in `events.md` (2026-11-12).
- **A detail under an empty name on a private group is dropped, accepted (2026-11-12, round-5 fix pass).** A detail
  line typed under an empty name goes out with the whole location: a private group may submit no location at all,
  and the detail never stands alone (`composedLocationName`).
- **Back from a group's chat returns to the detail (2026-11-15).** "Open chat" on a group's detail used to call
  `navigation.open(chat:)`, which switched to the Chats tab, so Back landed on the Chats root. It now mirrors the
  2026-11-05 profile rule: `GroupDetailViewModel.openChat()` sets `openedChat` and the detail pushes `ChatView`
  through `.navigationDestination(item:)` on its own stack — no tab switch, Back returns to the group. A member
  detail reached outside Mine (Discover) enters Mine first, so the Chats tab lists the room; a group Mine already
  holds is left alone (no change bump). `showsOpenChat` still hides the button from the chat itself (no cycle), and
  a room deleted while open is covered by `ChatView`'s `isGone` dismissal. The first UI run caught the tab bar
  staying hidden on the detail after Back: `ChatView.hidesTabBarOnCompact()` registers in the stack root's
  `TabBarHiding` by the bound path's count, and an item push never moves the path, so the root never pruned the
  hide. The pushed chat therefore gets `\.tabBarHiding` nil and sets the bar's visibility itself, so the bar
  returns with the screen (the profile's chat push carries the same latent gap on a bound-path stack: Explore,
  where its UI walk runs, has no registry). Pinned by the `openChat` cases in
  `GroupDetailViewModelTests` and by `LilyGroupsTests.testOpenChatFromGroupDetailComesBackToTheDetail` (opens the
  room from Home's Groups segment, comes Back to the detail, and the Chats tab still lists the room). The three
  chat pushes (group, tournament, profile) share `chatDestination(item:dependencies:)`
  (`lily/Features/Chat/Views/ChatDestinations.swift`, the round's review pass); follow-up (closed 2026-11-19,
  below): teach the `TabBarHiding` registry to prune on screen disappear (or count item pushes), so pushed chats
  stop needing the nil override.
- 2026-11-15 — **Event rooms are groups** (the event-chats slice): `GroupKind.event` joins the known kinds, and an
  event's room is a `SportGroup` under the event's id (`isEventRoom`). The Chats caption reads "Event · N players"
  (`AppBranding.Events.roomCaption`, the tournament pattern; the calendar glyph is the avatar mark), access is `.room`
  like a tournament's (members may poll, pins stay the admins'), `MyGroupsStore.communities` leaves event rooms out,
  and `MockGroupRepository.requireGroupRoute` refuses the group-only routes for them (leave, update, delete, bans and
  the group join — the participation writes own the membership). The mock fixtures ship a room per event
  (`MockEventFixtures+Rooms`, every fourth joined; the sunset five-a-side carries the one scripted thread, read, 5 h
  back in Mine, so the unread pins — Kickers and Marta — stand), Mine grew 6 → 9 rooms, and the order, role and unread
  pins in `MockGroupRepositoryTests` moved with it on purpose. Event rooms never enter the invite candidate pool; the
  mock event repository mirrors join, leave, create and edit into the rooms through `MockGroupRepository+Events`.
- **The bar hides in a chat pushed in place; the 2026-11-15 follow-up is closed (2026-11-19, on the owner's
  "opening an event's chat from the event detail shows the tab bar").** The nil `\.tabBarHiding` override opted the
  pushed chat out of the registry, and on a stack whose root carries `animatesTabBar(depth:)` (Home, Chats) the
  root's own `toolbarVisibility` outweighs the screen's, so the chat's self-set hide never took: the bar stayed
  visible in every chat opened in place from a group, tournament, event or profile detail on those stacks. The item
  binding is the pop signal: `chatDestination(item:dependencies:)` lost the override, hands the pushed chat a token
  of its own (`\.tabBarHideToken`, which `hidesTabBarOnCompact()` registers under instead of its per-view one) and
  releases it when the binding clears — SwiftUI nils a `navigationDestination(item:)` binding on the pop alone,
  never on a tab switch, never under a cover, so `TabBarHiding.release(_:)` needs no guard. A first cut released
  from `onDisappear` guarded by the stack's recorded depth and was replaced the same day: a tab switch also fires
  `onDisappear` with the depth unchanged, freeing a still-valid hide (the bar flickered over the open chat on every
  tab return — the trap that already broke the 2026-10-18 first cut, see `shell-and-navigation.md`), and the covered
  screen's survival hung on the prune running before `onDisappear`, an ordering SwiftUI does not contract. A path
  pop stays the prune's (by depth), and a release after one is a no-op; all four in-place pushes hide the bar and
  Back restores it (on Explore, still registry-less, the self-set fallback stands unchanged). Pinned by the release
  cases in `TabBarHidingTests` and the bar asserts in
  `LilyGroupsTests.testOpenChatFromGroupDetailComesBackToTheDetail`; walked green with
  `LilyGroupsTests.testTabSwitchKeepsTheBarHiddenOverTheChatOpenedInPlace` (⌘2 away and back: the bar stays away
  over the open chat and only Back restores it), `LilyChatTests.testChatsTabShowsInboxRowAndRooms` (the path-keyed
  pop) and `testAProfileOpenedFromARoomKeepsTheTabBarHidden` (the cover, popped back to the Chats root where the bar
  returns). Rendered evidence — the event detail's chat without the bar, the bar back after Back — under
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-19/item1-tabbar/`.
- 2026-11-27 — Group detail redesigned (the dated entry in `design-and-ui.md`): centered header ("Public · N members" caption), a place card, the People card (Organised by + Members with the first three initials) whose rows push `GroupMembersView`, which owns the remove/ban dialog (leave/delete stay with the detail); `GroupDetailSection` lost `.members`. The roster loads with the detail now — the card's stack needs names — not with a segment, and reloads on pull-to-refresh. The bar carries invite and create-event icons with Open chat (members) or Join (outsiders; guests through the sign-in sheet) as the primary; `GroupHeader` and `GroupActionRow` are gone.
- 2026-11-28 — The People card is one row (`design-and-ui.md`, same date): "Organised by <owner>" over the member count, the roster's first circles beside it (the owner leads); Join acts without the spinner.
- 2026-12-01 — **Group chats are groups of kind `group_chat`** (on the owner's "add an ability to create group
  chats … with 3-50 members"; the contract with Laurel is `groups-plan/group-chats-plan.md`). A group chat is a
  private, named room on the Chats tab only: `GroupKind.groupChat`, `SportGroup.isGroupChat`, the caption
  "Group chat · N members" with the bubbles as its mark and no lock after the name (it is always private), never in
  `communities` (Home, the event and tournament pickers), Discover or a profile's groups in common. It starts with 3
  to 50 people (`AppConfig.GroupChats.memberRange`: the creator picks 2 to 49) who are **added directly, no invite to
  answer**, picked from the caller's invite candidates (the people they share a group, a room or a game with; no
  account search). Roles are the owner (the creator) and members, nothing between: `GroupAccess.groupChat(role)`
  gives the owner rename, removal and delete, a member leave, both adding people (`canAddPeople`), polls and the
  roster; invites, bans, role changes and hosted games are off (`canInvite`, `canBan`, `canChangeRoles`,
  `canCreateEvents` answer false for it), so `MembersViewModel.showsBans` now reads `canBan(.member)` rather than
  `canEdit` — a chat's owner edits but loads no banned list, which the backend would refuse. The owner cannot leave
  (the group rule); deleting is their way out.
  **Data.** `Features/GroupChats`: `GroupChatRepository` (create, candidates, add, rename; `/api/group-chats…`,
  `AppConfig+GroupChats`), remote and mock; leaving, removing a member and deleting stay on `GroupRepository`, which
  the backend opens to this kind. The create is idempotent by `clientChatId` through `CreateFlow`: a lost answer is
  read back under the id. A chat the create itself answers was made from the draft; one found another way (`GROUP_ID_REUSED`,
  or the lookup after an unknown outcome while an earlier such attempt asked for something else) may be an earlier
  attempt's and is **aligned** to what the sheet now says (`NewGroupChatViewModel.aligned`, one `WriteGate` run:
  rename, remove who an earlier attempt picked and the draft dropped, then add who is missing; people another
  member put in stay, and a failed aligning leaves the chat listed in Mine as it stands), so the chat that opens is
  the one on screen;
  `GROUP_ID_TAKEN` reads as the chat's own creation failure. `USER_NOT_FOUND` reloads the people and lets go of the
  picks the fresh list no longer names. Adding people has the same care: an unknown outcome reads the roster back
  (`LostAnswer`: every picked person in it means it landed), and `GROUP_FULL` or `USER_NOT_FOUND` refetches the chat,
  lowers the picker's limit to the free places and reloads the candidates (`catchUp`). Refusals Laurel words for
  groups are restated for a chat in one place (`AppError.inAGroupChat(fallback:)`: `groupFull` → `groupChatFull`
  "This chat is full", a group's creation failure or `insufficientRole` → the call's own fallback). New refusal
  `GROUP_CHAT_LIMIT` (`AppError.groupChatLimit`: 100 chats **owned**; chats other people put the caller into do
  not count, or one account could lock another out of creating) and the fallbacks `groupChatCreationFailed`,
  `groupChatUpdateFailed`, `groupChatPeopleUnavailable`; their copy rides `peopleMessage`'s chain
  (`ErrorMessageMapper+GroupChats`), because one more branch in `ErrorMessageMapper.message(for:)` broke the
  complexity limit.
  **Screens.** The Chats roots (compact and split) carry a compose button (`newChatComposer`, signed-in callers
  only) opening `NewGroupChatSheet` ("New chat"): the name, one status line (`NewGroupChatViewModel.Status`: a typed
  name's issue, then "Pick at least 2 people", then the missing name, then "N picked", and the 50 cap once the
  picker is full) and `PeoplePickList`, a searchable multi-select over `PeoplePicker` (picks in order, a limit that
  can drop, picks a reload no longer names let go; a picked row carries the selected trait). The created chat
  enters Mine and opens on the Chats stack. The chat's info button pushes `GroupChatInfoView` (through
  `GroupDestinations`, like every other kind's detail): header, the roster (`MembersList`, the owner's rows offering
  Remove), a pinned bar whose primary is Add people (Open chat when the screen was not reached from the chat), and
  the menu with Rename (a half-height sheet, the field focused), Report, Leave and Delete ("Delete this chat for
  everyone?"). `GroupChatInfoViewModel` wraps the group detail's view model for the reads, the leave and the delete.
  **The chat under the info screen** (two faults the first review found, both invisible to a walk that only looked
  at the list). A covered chat's task is cancelled, so a `group_deleted` delivered to it is lost and its re-appear
  reloaded a room that was gone: "Group not found" over the Chats list. Now `RoomEnding.endRoomLocally` (the
  realtime controller) records the id (`locallyEndedRoomIDs`, pruned when Mine names the room again, cleared with
  the session), tells an open chat as the room's own `group_deleted` would and drops the room from Mine, the cache
  and the subscriptions; `ChatViewModel.appear()` starts with `resumeFromMine()`, which closes the chat when the
  room ended locally (`hasEndedLocally`) and otherwise adopts Mine's copy when its name, count or epoch moved since
  the chat last looked (`RoomStanding`), so a rename, an add or a removal made on the info screen is in the chat's
  bar on Back. The invite sheet and the picker share `CandidateListView` and `CandidateListContent` (the search
  field and the five states) and `[InviteCandidate].matching(_:)`, extracted from `InvitePeopleSheet` and
  `InvitePeopleViewModel`.
  **Mock.** `MockGroupChatRepository` works on the group mock's rooms in Laurel's order (validation; then a held id
  is judged at once: a replay is the same name and the same set of people, anything else `GROUP_ID_REUSED`, another
  room `GROUP_ID_TAKEN`; then the cap on owned chats; then the people; on the member routes a non-member is refused
  before the kind is looked at);
  `MockGroupRepository.requireGroupRoute` refuses a chat on the group-only routes, `requireGroupOrChatRoute` lets it
  through for leave and delete, and a member's re-join is forbidden; the fixtures gain "Friday padel"
  (`mock-chat-friday`, Noor's, with Tom, Ines and the caller, read, 96 h quiet, under Sunday Padel Crew in Mine)
  with a scripted thread voiced by its four people (`MockChatFixtures+GroupChats`), so Mine grew 10 → 11 rooms and
  the order, role and count pins in `MockGroupRepositoryTests`, `MockGroupRepositoryRefusalTests` and
  `AppDependenciesTests` moved with it on purpose; a chat made in the run starts with an empty thread.
  **Tests.** `lilyTests/GroupChats/*` (models and access, the remote and mock repositories, the picker, the three
  sheets' view models incl. the aligned create and the add's read-back, the info view model, the room rules,
  `endRoomLocally` and the resume), `AppDependenciesGroupChatTests`, the `GROUP_CHAT_LIMIT` rows in
  `BackendErrorCodeTests`; UI: `LilyGroupChatTests` in shard 3 (create and find on Chats and not on Home; the owner
  adds, renames, goes Back to a chat that follows, removes and deletes; a member leaves; the last two run with
  `-hold-popups` and assert no "Group not found"). On an iPad: `LilyIPadTests.testANewChatFromTheSplitListOpensInTheDetailColumn`. New catalog keys in the seven languages; a native read is owed
  with the other recent keys. A sheet's title sits between two capsules and holds about 14 characters: the add sheet
  and the rename sheet have role keys ("Add people (title)", "Rename (title)") so French, Portuguese, Russian and
  Ukrainian can say it shorter there than on a button (four truncated titles in the second capture round,
  `/tmp/gc-shots-2`). Seen in that round and left, all shared and older than this feature: a medium-detent sheet
  with the keyboard up rides to full height and shows the presenter's bar buttons at its top corners (the rename
  sheet, like `TeamNameSheet`), the roster's "You" row loses its name to the Owner chip at the largest text size,
  Chats rows and people rows keep one-line captions there, and the confirm capsule's label is dark on the accent.
  Open: system rows ("X added Y"), an ownership hand-over when the owner wants to
  leave, direct-conversation counterparts as a candidate source, `PeoplePicker` and `InvitePeopleViewModel` still
  hold the same load-and-search state twice.
- 2026-12-02 — **Group chat invite links** (on the owner's "let's add an invite to the chat. So that anyone can join
  by link invite"; the contract with Laurel is `groups-plan/group-chat-invite-links-plan.md`, rose needs nothing).
  A chat has at most one link (superseded 2026-12-29: every ask makes a link and a chat holds twenty; see that
  date), `https://api.iskra.red/join#<token>` (written on `iskra.red` since 2026-12-13,
  both hosts opened; see that date): 128 random bits as 22 base64url characters in
  the **fragment**, which no browser sends, so the token reaches no server log, proxy or referrer. Any member reads
  and shares it, the owner resets it (the old link is dead at once, also for people who were removed, which the
  confirmation says), anyone signed in who holds it joins while the chat has room, and nothing joins on a tap of a
  link alone: the app shows the chat and asks.
  **The token is a secret.** It travels in request bodies only (`GroupChatInviteTokenPayload`; never a path or a
  query, which `URLSessionAPIClient` logs), `GroupChatInviteLink` and the payload print `<redacted>` in its place,
  no accessibility identifier or presentation identity carries it (`InviteLinkRouter.Pending.id` is a count), and no
  log line names a link: the view models and the mock log chat and user ids, the router logs that a link came.
  `InviteLinkSecrecyTests` fails when a line does: it drives the remote repository through the real
  `URLSessionAPIClient` over a stub backend (answers, refusals whose message quotes the token, bodies that do not
  decode) and both view models over the mock and the fake, and searches every logged line. Checked by mutation: the
  token interpolated into `JoinGroupChatViewModel`'s join line and the link into the link sheet's reset line turned
  `theJoinSheetLogsChatIdsAndNeverTheToken` and `theLinkSheetLogsTheChatAndNeverItsLink` red.
  **Data.** `GroupChatRepository` gains `inviteLink(chatID:)`, `resetInviteLink(chatID:)` (both `POST`, no body,
  answering `{url}`), `previewInvite(token:)` (`{chatId, name, memberCount, maxMembers, isMember}`) and `join(token:)`
  (a `Group`; someone already in gets the chat as it is). New code `INVITE_LINK_NOT_FOUND`
  (`AppError.inviteLinkNotFound`, "This invite link no longer works": unknown, reset and deleted are one answer) and
  one fallback, `inviteLinkUnavailable`, for all four routes; through `inAGroupChat(fallback:)` a join's `GROUP_FULL`
  reads "This chat is full" and a member's reset (`FORBIDDEN`) the fallback. `GroupChatInviteLink` parses a URL into
  its token and accepts one shape only: https, the host `AppConfig.InviteLinks.host` (the associated domain;
  `AppConfig.AssociatedLinks.host` since 2026-12-11, see the entry of that date), no port
  or credentials, the path `/join` and the fragment, with the host, the path and the fragment each compared as
  written, before any decoding (`GroupChatInviteLinkTests` rejects 31 near misses: another host, http, a token carried
  in the query alone, a wrong length, an extra path, a percent-encoded spelling of the host, the path or the token). A
  query is let through and never read (see the review fixes).
  **Sharing.** The info screen's pinned bar (now `GroupChatInfoView+Bar`) carries a link icon beside Add people
  (beside Open chat when the screen was not reached from the chat; alone as the primary once the chat is full),
  opening `GroupChatInviteLinkSheet` ("Invite link"): the link in full in a card (wrapping wherever the line ends
  through `String.breakingAnywhere`, never truncated or hyphenated inside its token, and not selectable since Copy and
  Share carry the link itself), "Anyone with the link can join this chat.", a prominent `ShareLink` (the app's `ShareButton` since 2026-12-13), a glass Copy that
  reads "Copied" with a checkmark for two seconds instead of raising a popup, and for the owner "Reset link" behind
  the centered alert "Reset the invite link?". `GroupChatInviteLinkViewModel` reads the link once through a
  `WriteGate` (the read makes the link when the chat has none, so `TRY_AGAIN` is repeated), and a reset whose answer
  was lost reads the link back before any popup (`LostAnswer`: another link means it landed) (superseded
  2026-12-29: a link asked for is always another one, so the reset is repeated instead; see that date).
  **Joining.** The root wears `inviteLinkSheets(dependencies:)` (`InviteLinkPresenter`): `.onOpenURL` and
  `.onContinueUserActivity(NSUserActivityTypeBrowsingWeb)` hand the URL to `InviteLinkRouter` (`Core/Navigation`),
  which keeps a parsed link as pending, ignores anything else, takes the profile sheet down and drops the link with
  the session. From its state the root presents two sheets on one view: the existing `SignInSheet` while a link waits
  and nobody is signed in (guest or signed out), and `JoinGroupChatSheet` once someone is. They are two `.sheet`
  modifiers with two bindings on purpose: the sign-in sheet dismisses itself when a user appears, and with one
  `sheet(item:)` that dismissal could not be told from the user closing the join sheet; here the sign-in binding's
  setter reads the session at that moment (closed by a sign-in, the link stays; closed by hand, it is dropped) and the
  join binding's setter drops the link. Another link replaces the waiting one under a new presentation id, which the
  sheet's content is keyed on; the same link handed over again keeps its sheet, because the system may deliver one
  universal link both to `onOpenURL` and as the user activity. The join sheet (half height, full at the accessibility
  sizes) shows the bubbles, the name and "Group chat · N members" over "Join chat"; "Open chat" for someone already in
  (from Mine, with no request, see the review fixes); the chip "This chat is full" with the button off over "A chat
  holds at most 50 people"; "This invite link no longer works" with Close for a dead link, as a state, never a popup.
  `JoinGroupChatViewModel` joins the session check before asking anything, repeats one `TRY_AGAIN`, reads the preview
  back after a lost answer (a preview that says member leaves the sheet on Open chat), catches up after `GROUP_FULL`,
  turns dead when the link was reset between the preview and the tap, and drops an answer for a previous caller; the
  joined chat goes into Mine (`MyGroupsStore.add`) and opens through `AppNavigation.open(chat:)`. A sheet a screen
  already has up keeps its place: SwiftUI presents the root's once that one closes (not walked here: a universal link
  cannot be delivered to a simulator before the association file is live). (superseded 2026-12-03: walked with a
  late delivery, the root's sheet comes up at once and the other presentation is taken down; see that date.)
  **Opening.** Universal links only, and no custom URL scheme, since any app can claim one and take the token.
  `com.apple.developer.associated-domains` = `applinks:api.iskra.red` (and `applinks:iskra.red` before it since
  2026-12-13) is in `lily.entitlements` alone, the file
  Release signs with (it already carries `aps-environment` and waits for the paid account).
  `lily.debug.entitlements` stays empty, as it has been since 2026-10-17: Debug and Staging phone builds are signed
  with a personal team, which cannot provision a capability (the first draft of this change put the key there too
  and would have stopped both from installing; corrected the same day). So a link opens the app only in a build
  signed with the paid team, and only once Laurel serves `/.well-known/apple-app-site-association`; a Debug or
  Staging phone build opens the link in Safari, on Laurel's static page. The step is listed with the push steps
  (`inbox-people-and-push.md`, "Pending: Apple Developer account", step 7). For tests, the debug-only launch
  argument `-open-url <url>` hands a link over the same way (`AppDependencies.openingLaunchURL`).
  **Mock.** `MockGroupChatRepository+InviteLinks` mirrors Laurel: one token per chat, issued the first time a
  member asks (16 random bytes, base64url), a reset issues another and the old one answers
  `inviteLinkNotFound`, as does a deleted chat's and an unknown one; a malformed token is the route's failure (the
  400); a join by a member answers the chat as it is, a full chat refuses, anyone else gets a `member` row read up
  to the latest line; someone who left comes back by the link. Three fixed tokens: "Friday padel"
  (`MockFridayPadelInvite1`, the caller is in it), and two chats the caller is **not** in, which carry no
  membership and so appear in no list (Mine stays at 14 rooms): "Morning runners" (`mock-chat-runners`, Aiko's,
  3 members, `MockMorningRunnersLink`) and the full "City league" (`mock-chat-league`, 50 of 50,
  `MockFullChatInviteLink`). `-open-url https://api.iskra.red/join#MockMorningRunnersLink` walks the join
  (the walks use `https://iskra.red/join#…` since 2026-12-13; the former host has a walk of its own).
  **Tests.** Unit: `GroupChatInviteLinkTests`, `RemoteGroupChatInviteLinkTests`, `MockGroupChatInviteLinkTests`,
  `GroupChatInviteLinkViewModelTests`, `JoinGroupChatViewModelTests`, `InviteLinkSecrecyTests`,
  `InviteLinkRouterTests`, `AppDependenciesInviteLinkTests`; `BackendErrorCodeTests` counts 64 cases (Laurel's 71
  are these less the retired `TERMS_REQUIRED` plus the eight without a case). UI, in `LilyGroupChatTests+Invites`
  (shard 3): the owner copies and resets the link and a member sees no reset; a signed-in launch with `-open-url`
  shows the sheet, joins, opens the chat and finds it on Chats with 4 members; a guest signs in first and the sheet
  follows; closing that sign-in drops the link; a dead link says so. A signed-in launch is made by signing in and
  relaunching without `-reset-session`, since the mock session is stored like a real one. Eleven catalog keys in
  the seven languages (a native read is owed with the other recent keys); the sheet's title has a role key
  ("Invite link (title)") so it stays under the 14 characters between the two capsules ("Приглашение",
  "Invitation", "Convite"). Rendered evidence: `/tmp/gc-invite-shots` (the info screen's bar for an owner and a
  member, the link sheet loaded, copied and with the reset alert, the join sheet ready, for a member, full and
  dead, the sheets in Russian and French and at the largest text size).
  **Review fixes (the same day).** (1) The entitlement left `lily.debug.entitlements` (see Opening). (2) "Open
  chat" sent the join, a gated and rate-limited write, for someone already in the chat, and a failed one was read
  back as landed, because the preview said member before and after: no popup, no navigation, on every tap. Now a
  member whose Mine holds the chat is handed it with no request; when Mine does not hold it yet the join's
  idempotent call fetches it, and its failure reaches the popup, since the read-back is told the caller was a
  member before (`landed(_:wasMember:despite:)` answers "cannot tell"). (3) The join sheet's Close and the link
  sheet's Done are disabled while their write is out, like the swipe, so the test that pinned a join cancelled by
  its own sheet went (`theSheetIsHeldForAsLongAsAJoinIsOut` pins the flag instead; a cancelled preview is still
  quiet, since Close stays on while it loads). (4) A link with a query is still an invite: the association file's
  `/join` matches whatever query follows, so `…/join?utm=x#<token>` reaches the app, and refusing it left the tap
  doing nothing; the query is never read, and a token carried in the query alone is no link. (5) The host is
  compared as written (`URLComponents.encodedHost`), so `api%2Eiskra.red` is refused like the path's and the
  token's encoded spellings. (6) `InviteLinkRouter` ignores a link while the groups or the chat flag is off
  (`takesLinks`, defaulting to both flags, tested like the other flag gates by passing the value). (7) The join
  sheet keeps its view model in state, so another link while it was up kept showing, and joining, the first
  link's chat; the root now keys the sheet's content on the pending id (`.id(pending.id)`), and
  `AppDependenciesInviteLinkTests.aSecondLinkIsPreviewedInPlaceOfTheFirst` walks the two links to the second
  chat's preview. The pasteboard is left as it is on purpose: an invite link is meant to be pasted elsewhere,
  also on another device.
  Open: the join is not announced in the chat (no system rows yet), nothing on the device says a link was reset
  while its sheet is open elsewhere, and a link received while another sheet is up waits for that sheet to close
  (superseded 2026-12-03: it does not wait, it takes that sheet's place).
- 2026-12-03 — **Invite links, the review before `main`** (`/code-review` at high over `main..staging`, two
  important findings and four nits; the owner asked for all of `staging` on `main`).
  **A chat is never pushed over itself.** A member who taps the link of the chat they are reading gets the join
  sheet with "Open chat", and `AppNavigation.open(chat:)` appended unconditionally: a second screen of the same
  room went on the Chats stack, Back landed on the same chat, and the two screens shared one open room, which the
  covered one's `cancel()` closes. Reproduced before the fix and gone after it with a throwaway UI probe (the link
  delivered 15 s after launch by a temporary flag, onto the open "Friday padel": one Back left "still the chat"
  before, the Chats root after). `AppNavigation` now remembers the chats it pushed, each with the path as it stood
  with the chat on top (`pushedChats`; a `NavigationPath` cannot be read back, but it is `Equatable`): a chat whose
  path is the current one is the stack's top and is shown, not pushed; entries longer than the stack go as it
  shortens (`chatPath`'s `didSet`). Tests: `AppNavigationChatStackTests` (seven cases: the top, another chat, Back, a
  screen over it, a screen in its place, a top swapped at the same depth, a sign-out). The first draft kept the depth alone; the review of the fixes
  noted a top swapped at equal depth would pass for the chat, hence the path.
  **Two screens of one room stay possible, and are now safe.** The same review found the path is not every chat:
  `chatDestination(item:)` pushes a room in place from a group's, an event's, a tournament's, a profile's and a
  chat's info screen, on any stack, without moving the path. A link to a chat open that way still puts a second
  screen of the room on Chats. The harm was never the second screen but the close: `closeRoom` went by group id, so
  the screen that left closed the room under the one on screen when its `cancel()` came second. Every screen of the
  open room now holds it: `ChatViewModel.openRoomHold` goes to `setOpenRoom(_:heldBy:)`, `closeRoom(_:heldBy:)`
  lets go for that screen alone, and the room closes when the last holder leaves
  (`ChatViewModelRoomSwitchTests.aSecondScreenOfTheSameRoomKeepsItOpenWhenTheFirstLeaves`,
  `theRoomStaysOpenWhileEitherOfItsTwoScreensIsUp`); `adoptEpoch` re-registers only for a holder. The first draft
  kept one holder, the last to open; a second review pointed at a second screen that leaves under a first that never
  disappeared (a chat pushed in the profile sheet over the same chat in the iPad's split detail), hence the set.
  Not walked on a simulator: the order of the two screens' appear and disappear across a tab switch.
  **A link that arrives under another presentation, walked.** The review doubted the sentence above ("presents the
  root's once that one closes") and feared a link whose sheet never shows and whose repeats are then swallowed. The
  same probe, with the compose sheet up and with the creation wizard's full-screen cover up (iOS 26.5 simulator):
  the join sheet came up at once both times, so nothing is swallowed; after it closed, the compose sheet and the
  wizard were gone, and each opened again from its button, so no presentation state is left stuck. So the root's
  sheet takes the place of what a screen has up, and a wizard's draft goes with it.
  Left as it is: a warm link needs the paid team's build and the association file, the reader left the app to tap
  it, and keeping the other presentation would need the root to know every sheet below it. `InviteLinkPresenter`'s
  and `InviteLinkRouter.receive`'s comments say what happens now. The evidence is a delayed `receive`, not a real universal link.
  **Open (nits not taken):** a link that opens the app into a cached session the pool then refuses is dropped with
  the session (`InviteLinkRouter.sessionDidEnd`), so the landing shows no sign-in sheet for it and the link must be
  tapped again after signing in; keeping it needs the observers to be told why a session ended, and the choreography
  (the shell leaving, the "Session expired" popup, the sign-in sheet) cannot be walked on a simulator without a mock
  for a refused refresh. The UI walk's `XCTAssertFalse(join.exists)` right after the tap became a
  `waitForNonExistence` (the rule in `AGENTS.md`).
- 2026-12-10 — **No spinner on the group screens, and Explore's filter narrows the Groups carousel** (the
  owner's reports 7 and 5; the spinner's rule, `LoadingSpace`, `arrivalFade(on:)`, `LoadPhase` and
  `LoaderScreen` are in `design-and-ui.md`, the filter in `events.md`, same date; this entry is the groups'
  part).
  **A group reached by a reference** (a game's "Hosted in" card). `GroupLoaderView` is a `LoaderScreen`: the
  reference's name titles the screen at once, where the waiting, the gone and the failed screens had no title
  at all, and the detail fades in under a waiting screen that fades away. `GroupLoaderViewModel` gained
  `group` and `phase`; a reload keeps the group, as before, so the detail stays mounted while its request is
  out. Tests: `GroupLoaderViewModelTests.thePhaseAndTheGroupFollowTheState`,
  `aReloadKeepsThePhaseAndTheGroupWhileItsRequestIsOut` (read while the fetch is held); UI
  `LilyGroupsTests.testTheHostedInCardOpensTheGroupsDetail` (new, in `LilyGroupsTests+HostedIn.swift`: Sunset
  5-a-side's card pushes Kreuzberg Kickers under its name, a member's bar comes with the detail, Back returns
  to the game).
  **Lists and sheets.** `ListSegment` (a detail's Events and Tournaments segments) keeps room before the first
  answer and fades in what the answer brings. `MembersList` does the same for the first roster
  (`awaitsRoster`); its load's task stays outside the swap, which would restart it. `CandidateListView` (the
  invite sheet and a group chat's people picker) fades on `CandidateListContent.phase`, which is one phase for
  every answer (nobody, no matches, people): a typed name that turns the rows into "Nobody found" and back
  swaps nothing, so the search field keeps its focus (`CandidateListContentTests`, three). Discover waits
  bare before its first answer, and the "loading more" row under the cards is gone: the next page lands under
  the last card with no mark (`isLoadingMore` still keeps one request out at a time). A group chat's join
  sheet and invite link sheet are bare while the link is read, since a link names nothing of the chat, and
  fade their content in on `JoinGroupChatViewModel.State.phase` and `GroupChatInviteLinkViewModel.phase`; a
  preview read again (a chat that filled up) and a reset link are no new phase, so only the changed words
  change (`JoinGroupChatViewModelTests.thePhaseNamesTheStateWithoutTheChatItCarries`,
  `GroupChatInviteLinkViewModelTests.thePhaseNamesWhatTheSheetShowsNotTheLink`).
  **The wizard's hosting-group page** (`EventGroupPage`, `TournamentGroupPage`) lost its placeholder, a "Group"
  row with a spinner until `hasLoadedGroups`. It never showed: `prepare()` reads the groups from the store
  without a request as the wizard opens, and the step is never the first. `hasLoadedGroups` still decides when
  an empty list is explained.
  **Explore's filter narrows the Groups carousel.** To "there is no way to filter by groups" the owner's
  answer was that the filter narrows the groups too, with no criterion of their own. The two a group shares
  with a game apply: the sports and the radius (`EventFilter.matches(_: SportGroup, from:)` in
  `Features/Events/Models/EventFilter+Explore.swift`; `EventListViewModel.narrowed`, `ExploreTab.shownGroups`).
  A group of any sport passes every choice of sport and one that named no place is never out of reach.
  `GroupCarousel` takes the narrowed groups (its view model still tells each tile its distance), a single
  group left takes one row instead of two, and with none left the carousel goes with its "See all". The
  Discover screen behind "See all" keeps its own type filter and is not narrowed by Explore's. Tests:
  `EventFilterExploreTests` (`aChosenSportHidesGroupsOfAnotherAndKeepsGroupsOfAnySport`,
  `aGroupThatNamedNoPlaceIsNeverOutOfReach`, `aGamesOwnCriteriaHideNothingBesideTheGames`),
  `EventListNarrowingTests`; UI `LilySmokeTests.testTheFilterNarrowsGroupsAndTournamentsToo`
  (`LilySmokeTests+Filter.swift`: with football chosen the football group stays in the carousel and the
  running group goes). Capture: `02-explore-filtered.png` under
  `~/.claude/projects/<project>/reviews/2026-12-10-corrections/shots/` (Football on, Kreuzberg
  Kickers alone under Groups). It was taken before the one-row rule and shows why: the second row's room
  stands empty under the one tile. The one row itself has no capture yet.
  **Not seen.** The fades of this entry are not among those captures; the review read the code
  (`review/r5-groups.md` there). A group renamed since the reference was written changes the loader's title
  once, at the answer.
- 2026-12-11 — **The invite link shares its ground with a coach's share link** (the second phase of the coaches
  round, which gave a coach's page a link of its own; `coaches.md` and `shell-and-navigation.md`, same date).
  Nothing about the invite link changed for its user; four parts it had to itself are now shared.
  **What makes a URL one of the app's** is `Core/Navigation/AssociatedLink` (`parts(of:)`: https, the associated
  host in whatever letter case, no port, no credentials, the host read as written; `url(path:fragment:)` spells
  one). `GroupChatInviteLink.init?(url:)` asks it and then judges its own part, the path `/join` and the token
  in the fragment; `url(carrying:)` spells its link through it. The constants moved with the rule:
  `AppConfig.AssociatedLinks` (`AppConfig+AssociatedLinks.swift`) holds `scheme`, `host` and `copiedDuration`,
  and `AppConfig.InviteLinks` keeps what is the invite link's alone, `path`, `tokenPattern` and `redacted`.
  **A whole match** is `String.matchesWhole(_:)` (`Core/Validation/String+WholeMatch.swift`), which `isToken(_:)`
  now calls: the match must cover the whole text, since `$` alone lets a trailing line break through.
  **"Copied" for a moment** is `MomentaryFlag` (`Core/Concurrency`): raised, it comes down by itself after its
  time, and an earlier raise's timer does not lower a flag a later raise holds up.
  `GroupChatInviteLinkViewModel.justCopied` reads one, where the view model counted its copies itself.
  **The card** is `LinkShareCard` (`Core/UI/Components`): the link in full, the line about it, Share as the call
  to action and Copy as its quiet sibling. `GroupChatInviteLinkSheet` hands it its texts and its identifiers
  (`invite-link-value`, `-share`, `-copy` as before) and keeps the owner's "Reset link" under it.
  **The root.** `InviteLinkPresenter` hands every URL the app is opened with to
  `AppDependencies.receiveLink(_:)`, which asks the invite link router first, and `inviteLinkSheets(dependencies:)`
  also hands down what makes a coach's share sheet (`coachSharing(dependencies:)`), being the one place over
  every screen that is given the root's dependencies.
  Tests: `AssociatedLinkTests`, `WholeMatchTests`, `MomentaryFlagTests`; `GroupChatInviteLinkTests` and
  `GroupChatInviteLinkViewModelTests` read the host and the moment from `AppConfig.AssociatedLinks` and are
  otherwise as they were. The invite link's UI walks were not changed by this.
- 2026-12-13 — **Invite links are written on `iskra.red`; both hosts are opened; the group form folds its
  sports** (corrections after the coaches round on a phone; the owner on the share link: it "leads to the API
  it's very wrong, it should lead to the coach profile, or if app it not installed then to the app store of
  the app, and if it's other device then website iskra.red". Decided with them: every link the app writes
  moves to `iskra.red`, the backend's site host, and no custom URL scheme is added. The link rule itself is in
  `shell-and-navigation.md`, the backend's side in `auth-and-backend.md`, same date). Nothing is committed by
  this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  **The shape is unchanged, the host is not.** A chat's link is `https://iskra.red/join#<token>`
  (`AppConfig.AssociatedLinks.host`), where it was `https://api.iskra.red/join#<token>`; the token, the
  fragment, the secrecy rules and the join flow are as they were. `GroupChatInviteLink.init?(url:)` still asks
  `AssociatedLink.parts(of:)`, which now takes a URL on either accepted host (`acceptedHosts`: `iskra.red` and
  the former host `api.iskra.red`), so a link already in someone's hands keeps opening the join sheet. Only
  the token is kept, so one token is one link whichever host it came on: the same token handed over on the
  other host keeps the sheet that stands (`LinkHostsRoutingTests.theSameTokenOnTheOtherHostKeepsTheSheetThatStands`,
  `anInviteLinkOnEitherHostWaitsForItsJoinSheet`; `GroupChatInviteLinkTests.theAppSpellsALinkOnTheSitesHostAndOneTokenIsOneLink`,
  `theLinksAreWrittenOnTheSiteAndTheAPIsHostIsStillOpened`).
  **`handedOut`: the backend still spells invite links on the former host.** Laurel's
  `POST /api/group-chats/{chatId}/invite-link` and its `/reset` answer `{"url":"https://api.iskra.red/join#…"}`
  this round (its base URL for invite links moves only once every installed app opens the site's host).
  `GroupChatInviteLink.handedOut(_:)` re-spells an answered invite link on `AppConfig.AssociatedLinks.host`
  with the same token and leaves anything that is no invite link as it came; `RemoteGroupChatRepository`
  passes both answers through it, so the sheet shows, copies and shares the `iskra.red` spelling and a link
  that does not open the app lands on the site's page, not on the API. A backend that already answers on the
  site's host is handed out as it came (`RemoteGroupChatInviteLinkTests.aLinkAnsweredOnTheFormerHostIsHandedOutOnTheSites`,
  `GroupChatInviteLinkTests.thePreviewAndTheLinkDecodeLaurelsSamples`). The contract samples say which is
  which: `ContractSamples.groupChatInviteLink` is Laurel's byte for byte, on the API's host;
  `groupChatInviteLinkOnTheSite` is the named variant for a backend whose base URL has moved. The mock answers
  on the site's host (`url(carrying:)`; `LinkHostsRoutingTests.theMocksHandOutLinksOnTheSitesHost`).
  **What a phone does with a link, per build.** The entitlement Release signs with lists both domains
  (`applinks:iskra.red`, `applinks:api.iskra.red` in `lily.entitlements`); `lily.debug.entitlements` stays
  empty. So: a Release build signed with Associated Domains opens the app on a link of either host, once the
  host serves `/.well-known/apple-app-site-association` (iOS reads that file when a build is installed: a
  build installed before `iskra.red` answers keeps opening Safari until the system reads it again). A Debug or
  Staging build on a personal team opens Safari, now on the site's page for the link (`iskra.red/join`), and
  never the app; this is the owner's phone today, and the owner chose to wait for the paid account
  rather than add a custom scheme. A build of `6674ffa` or older takes `api.iskra.red` alone: an `iskra.red`
  link, as a universal link or tapped in a chat message, opens the browser there. Tests hand a link over with
  `-open-url` on either host.
  **Sharing.** The sheet's Share is the app's `ShareButton` now (`LinkShareCard` takes a `ShareRequest`), where
  it was a `ShareLink`; `GroupChatInviteLinkViewModel.shareRequest` is the link with the name the log gives
  it, "the invite link of group chat <id>", never the link (`InviteLinkShareRequestTests`:
  `theSheetSharesTheLinkItHolds`, `sharingTheLinkLogsTheChatAndNeverTheLink`; `InviteLinkSecrecyTests` still
  searches every logged line).
  **The group form folds its sports.** `GroupDraftForm`'s type was every sport at once as a flow of chips;
  with the type bubbles (`design-and-ui.md`, same date) that list would be about ten rows of circles in a form. It is
  a `FoldedTypePicker` now (`.oneOrAny`: "Any type", the head of three, the choice, a search and "See all"),
  as the event's edit form folds its type; the picker draws its own caption so the fold stays one `Form` row.
  New identifiers: `create-group-type-any`, `create-group-type-search`, `create-group-type-expand`,
  `create-group-type-<wire name>`. The creation flow's group type step is the page-sized picker
  (`GroupTypePage`).
  **Walks.** `LilyGroupChatTests.testAnInviteLinkOnTheFormerHostOpensTheJoinSheet` (new, `-open-url` on
  `api.iskra.red`); the walks of `LilyGroupChatTests+Invites` and `LilyChatTests+Links` now use `iskra.red`.
  The invite sheet's Share is asserted to exist and is not tapped by a walk.
  **Left.** Laurel keeps answering invite links on `api.iskra.red`, and the legal pages' URLs stay there too.
  No walk opens the folded picker on the group form.
- 2026-12-14 — **The group form's and Discover's type bubbles after the judges looked** (judge 3; the look and
  the reasons are in `design-and-ui.md`, same date). Nothing is committed by this entry.
  Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  The group form's folded picker draws its bubbles four across on a phone, like every form
  (`DesignTokens.Layout.typeBubbleFormColumns`), and keeps the chosen sport in sight while a search is typed,
  after the matches. Discover's type panel (`TypeFilterButton`, groups and tournaments): `DiscoverGroupsView`
  and `DiscoverTournamentsView` read their bottom safe area and hand it to the button as `footInset`, and the
  panel ends a gap above the tab bar (`DropdownPanelRoom`), where it ran under it; an unchosen bubble on the
  panel's glass has the rim and fill a form's bubble has, from the first frame (`\.standsOnGlass`); the glyphs
  are the size they are on the interests page (`presentedFromToolbar()`); Done stands under the title at the
  accessibility sizes. The panel as a whole is `filter-panel`.
  `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport` asserts that the panel ends above the tab bar,
  scrolls to its last sports and opens again on the chosen one; `DropdownPanelRoomTests`. Still no walk opens the
  folded picker on the group form.
- 2026-12-15 — **Discover's panel and the group's type search after the last wave** (`LAST-FIX-BRIEF.md` L1,
  L2, L5, L6; the look and the reasons are in `design-and-ui.md`, same date). Nothing is committed by this
  entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  Discover's type panel (groups and tournaments): the title row with Done is the panel's bar
  (`DropdownPanel`, a `safeAreaBar` over the scroll view), so the sports scrolling under it dissolve there,
  where they were cut in a line. The late 4 pt step seen after the panel opened was the opening spring's
  settle on a display that had stopped updating, in three films before a simulator reboot and in none after:
  no app change (`shots/films3/discover-panel/README.txt` in the round's folder). The group form's folded
  picker and the wizard's group type step search by the type pickers' one rule (`EventTypeChipSubset`): in a
  list unfolded by "See all" a sport chosen since stays in sight under a search, the wizard's step keeps its
  chosen sport after the matches, and "Any type" leads the list while anything answers the query, its own
  title included (`EventTypeChipSubsetTests.theAnyEntryStandsWhileAnythingAnswersTheQuery`,
  `aListDrawnWholeIsSearchedByTheSameRule`). No walk searches the group's type step or opens the folded
  picker on the group form; `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport` still walks the
  panel.
- **Leaving a private group says what goes with it; a group's pending invites (2026-12-25, part 2 of the
  2026-12-22 review's fixes, step Y3; Laurel's XC-02 and JC-03 + XC-05).**
  - **The leave.** Laurel now takes a person who leaves a private group out of its upcoming games and cancels
    the ones they host there. The leave's centered alert carries a message for a private community alone
    (`GroupConfirmation.message(in:)`): "You'll leave its events, and the events you host in it will be
    cancelled." ("events", the app's word since the rename of 2026-09-30, where the backend's line said
    "games"). A public group's alert is as it was. What the departure does to the games on screen:
    `events.md`, same date.
  - **A private group's detail closes behind the leaver.** It used to stay up in its invite-only state. The
    leave now moves the events tracker (above), so the detail's list of the group's games read again at once,
    and the backend refuses that read, like every other read from the screen, with `404 GROUP_NOT_FOUND`: the
    leaver would have been told the group does not exist a moment after leaving it. `GroupDetailViewModel` sets
    `isGone` on a leave answered for a private community (what a lost answer's refetch already did:
    `leavingAPrivateGroupThatAnswersNotFoundOnRefetchIsGone`); a public group's detail stays and offers Join.
    The first run of the walk caught it. A member removed or banned while the detail is up still reads the
    backend's "not found" in the popup of that list's reload. The mock lists a private group's games for its
    members alone, as the backend does (`MockEventRepository`, scope `group`).
  - **Pending invites.** `GET /api/groups/{groupId}/invites` and `DELETE
    /api/groups/{groupId}/invites/{userId}`, for the owner and admins. A new seam,
    `PendingInviteRepository` (`pendingInvites(groupID:)`, `withdrawInvite(groupID:userID:)`), beside
    `InviteRepository` and implemented by the same two types (`RemoteInviteRepository`, `MockInviteRepository`),
    so the event and tournament invite repositories, which share `InviteRepository`, did not grow routes they
    do not have. The list is read with `sendIfServed`: a backend from before the route answers a bare `404`,
    which reads as nothing pending (and a warning in the log), never as a missing group.
  - **The page.** "Pending invites" (`group-pending-invites`) in the group's "more" menu, for
    `GroupAccess.canManageInvites` (owner and admins), pushes `PendingInvitesView` on the tab's stack (an item
    push, like the menu's other pages): `LoadingSpace` while the list is awaited, "No pending invites" with its
    line when there are none, a retry state when the load failed, else one row a person
    (`ConversationRow`: the invitee's initials and name, then "Invited by Noor" and "Until 1 Jan 2027" on a line
    each, the sender left out once their account is gone; on one line beside the button the first picture cut
    the date short in both languages, so the row takes `captions`) with a glass "Withdraw", which asks first in
    a centered alert ("Withdraw the
    invite for Marta?"). The withdrawal runs through `WriteGate`; an answer that was lost is read back before
    any popup (`LostAnswer`: a list without the invite means it went).
  - **The mock.** `MockInviteLedger.pending(into:now:)` and `withdraw(_:from:)`: what was sent in this run and
    has not lapsed, newest first; anyone below an admin is refused (`requireInviteManagement`).
  - **Tests.** `PendingInvitesTests` (12: the contract's shape, the caption, both routes, the absent route, the
    view model's load, failure, withdrawal, refusal and read-back), `MockPendingInvitesTests` (3),
    `GroupConfirmationTests` (the message for a private community alone), `GroupDetailPrivateLeaveTests` (3);
    the walks
    `LilyGroupsTests.testAnOwnerSeesAndWithdrawsAPendingInvite` (`LilyGroupsTests+PendingInvites.swift`) and
    `LilyRosterTests.testLeavingAPrivateGroupSaysWhatGoesWithItAndClosesItsDetail`.

## 2026-12-25: Discover follows a cursor past pages that show nothing (review finding XA-02)

- **What was wrong.** Without a position Laurel answers Discover with one DynamoDB query whose type filter runs
  after its limit (`GroupDiscovery.discoverQuery`), so a page may come back short or empty and still carry
  `nextCursor`. `DiscoverGroupsViewModel` asked for the next page only when the last card appeared: an empty
  first page read "Nothing found" with a cursor in hand, and a later page that added nothing left no new last
  card, so paging stopped for good. It needs more than 50 public groups, so production does not meet it yet.
- **The rule now.** A page is the list's end only when it carries no cursor. One ask of the list (a search, the
  last card appearing) is up to `AppConfig.Groups.pageRequestsPerAsk` requests (4: the page asked for and three
  more, as Laurel spends on a cell around a position): the next page is asked for while a page shows nothing
  new and carries a cursor (`ask(_:from:near:generation:)`, in `DiscoverGroupsViewModel+Paging.swift`, where the
  view model's main file stood at its length limit). The pages in between are never drawn: a search
  replaces the list with the first page that has groups, so a filter change does not blank the screen while
  it looks. A newer search ends the old one's follow-ups. `nothingMatched` is true at the list's end alone
  (`nextCursor`, observed now, since the screen's state reads it).
- **Short of the end with nothing new.** When an ask spent its requests and a cursor remains, nothing on screen
  would ask again, so the screen offers it: `canLookFurther`. With no group to show, the empty state keeps its
  words and gains a button "Keep looking"; under a list that shows groups the same words stand as a text
  button below the last card (`groups-look-further`). Both call `loadMore()`, one more ask. One new catalog
  key, "Keep looking", in seven languages, machine-written (`localization.md`).
- **Not walked, not seen in the app.** The mock's Discover answers every match as one page with no cursor, so
  no UI walk reaches either state; the two were rendered once in a hosted window for the look (the log of step
  Y6a in the review folder names the picture). The complete fix is Laurel's: page the filtered query until it
  holds `limit` matches or a budget is spent, or index public groups by type; an empty page with a cursor
  stays legal either way, and the app now reads it right.
- **Tests.** `DiscoverGroupsPagingTests` (nine; eight red with the follow-up and the end rule taken out).
  `FakeGroupRepository.pagesByCursor` scripts a list of several pages; one older test whose fake answered the
  same page for every cursor names its second page now (`pagingAfterAQueryChangeSendsTheScopeTheCursorCameFrom`).

## 2026-12-26: the detail reads its group again, and ends the room once the caller is out (review findings LD-02, LD-09; LD-01 holds)

- **LD-01 holds.** A leave of a private community sets `isGone` (`GroupDetailViewModel.update`, 2026-12-25);
  `GroupDetailPrivateLeaveTests` and the walk `LilyRosterTests.testLeavingAPrivateGroupSaysWhatGoesWithItAndClosesItsDetail`
  pin it and passed again on this tree.
- **The group is read again (LD-02).** The only sources of the detail's group were the pushed value, its own
  writes and Mine. `GroupDetailViewModel.refresh()` (`+Refresh.swift`) reads `repository.group(id:)`: the pull
  runs it before the segment's reload, so a count, a freed seat ("Group is full") and the caller's standing are
  no older than the pull; `followStore()` (the view's task on Mine's versions) runs it when Mine moved, the copy
  says member and a loaded Mine no longer holds the group, which is what a removal, a ban or a delete under the
  open detail looks like from here. A group answered `GROUP_NOT_FOUND` closes the screen; a read that fails
  changes nothing and stays a warning. `GroupChatInfoViewModel.followStore()` is the same for a group chat.
- **The room ends where the caller is found out (LD-09).** On the Chats tab a group's detail is reached through
  its chat's info button, so the chat lies under the screen where a member leaves and an owner deletes; it heard
  nothing meanwhile, asked the backend for its room on the way back and showed the refusal. The rule the group
  chat's info screen had alone is the detail's now: whenever the caller is out of a group they were in (a leave or
  delete that settled, a lost answer seen to have landed, a read that found them removed),
  `RoomEnding.endRoomLocally` runs and the chat closes through `closesAsEndedLocally`. `GroupChatInfoViewModel`
  keeps only "this screen closes".
- **Tests.** `GroupDetailReadAgainTests` (8); `GroupChatInfoViewModelTests` unchanged in what they assert (the
  record of ended rooms is `GroupHarness.rooms`); the walk `LilyGroupsTests.testLeavingFromTheChatsInfoShowsNoRefusal`
  (`-hold-popups`). Not walked: a removal by somebody else under the open detail (one actor in the mock).

## 2026-12-26: somebody out of reach, a leave that takes the tournaments along, a deleted group's owner name (step Y8: the app's half of Laurel's L4 and L8)

Not run on a simulator (the service was lost during the step); the tests compile, the runs are owed.

- **`404 USER_NOT_FOUND` on an invite is "out of reach".** Laurel answers it on the five invite and group-chat
  routes for anybody the caller shares no group, room or game with, and tells that apart from a deleted account
  for nobody. The invite repositories restate it (`AppError.asInviteRefusal`) as
  `AppError.overtaken(.personOutOfReach)`: "You can't reach this person / You no longer share a group, a
  tournament, a chat or an event with them, or their account is gone." `InvitePeopleViewModel` takes the row out
  and reloads the candidates quietly; the group-chat sheets align the same way.
- **The mocks know who the caller knows** (`MockInviteCandidatePool.knows(_:)`): a shared roster, or a game of
  the caller's (`MockEventRepository.gamesOfCaller()`); the refusal orders are Laurel's, and somebody the group
  banned is `409 CANNOT_INVITE` on a tournament hosted in it.
- **Leaving a private group** also leaves its tournaments and cancels the open ones the caller organises
  (`tournaments.md`, same date). `MockGroupRepository.onPrivateDeparture` is a list of hooks now: the games' and
  the tournaments'.
- **A group's delete answers `ownerName: ""`.** It decodes; the detail that is closing keeps the name it showed
  (`SportGroup.keepingOwnerName(of:)`), so "Organised by" never reads empty for the frames of the dismissal.
- **Tests (compiled, not run).** `InviteReachTests`, `MockInviteRepositoryTests` (two new cases),
  `DeletedGroupOwnerNameTests`; the walk in `LilyRosterTests` reads the new leave sentence.

## 2026-12-26, later: Mine leaves old games' rooms out, a block takes the conversation along, and the low bucket of LD (part 11, track t2)

- **Rooms of games over 30 days (the app's half of Laurel's part 9).** Mine no longer lists the room of a game
  that started more than 30 days ago. Audit (read, not run): a Mine answer that lacks a held room removes its
  row, its unread dot and its subscription and nothing else; no path reads the absence as "left" (`onLeft` is
  not called, the room's cache and unsent bubbles stay, a pushed chat keeps its copy) except
  `ChatsSplitView.selectionIsAvailable`, which empties the iPad's detail column: left for the chat track.
  `MockGroupRepository` mirrors the rule (`AppConfig.Groups.mineGameRoomsWindow`, `gameStarts`), so the mock
  world's Chats lists thirteen rooms, not fourteen.
- **A block (LD-04).** `BlockListStore.onBlocked`, wired in `GroupDependencies`, drops the blocked person's inbox
  cards and reloads Mine; the mock's Mine leaves out a direct room with somebody blocked, as Laurel's does.
- **Discover (LD-06, LD-07).** A position change re-searches only the scope that was searched; the statistics
  line takes the type from `GroupScope.typeName`.
- **A roster action while another is out (LD-12)** is answered with the `TRY_AGAIN` popup and a warning line,
  not dropped in silence.
- **Mine's snapshot (LD-13).** A chat line defers the write by `AppConfig.Lists.snapshotQuiet` (2 s) of quiet, so
  a burst writes once; every other change writes at once and cancels the pending write.
- **Left.** LD-05 (a store-side grace changes what every reload after a local add answers; the other fix is in
  `Core/Realtime`) (that one done 2026-12-26, the follow-up below), LD-14, LD-15, LD-18, and the parts of LD-20 and LD-21 that move three screens' dialogs or a
  contract type.
- **Tests (written, not run).** `MockEventRoomsTests` (+2), `BlockListStoreTests` (+1),
  `AppDependenciesPeopleTests.aBlockTakesTheConversationOffChats`, `DiscoverGroupsMidSearchTests` (+1),
  `MembersViewModelTests` (+1), `MyGroupsStoreSnapshotTests` (2 reworked).

- **The follow-up after the merge (2026-12-26, part 11; compiled, not run).**
  - `Account.isOperator` is read with `decodeIfPresent` (LD-08): no screen reads it, so a backend that stops
    sending it still answers an account. `AccountCodingTests.anAccountWithoutTheIgnoredFieldsDecodes`.
  - The echo of a join Mine already shows asks for no reload (LD-05, the routing's guard): a
    `membership_changed(joined)` for a room Mine holds as the caller's notes the epoch and reconciles the
    subscriptions, and no longer marks Mine stale, so an index that lags behind the join cannot take the room
    off the list again. The store-side grace stays left. `RealtimeConversationRoutingTests` (+2).
  - `MyGroupsStore.unlisted`, `heldRooms`, `heldRoom(id:)`: see `chat.md`, this date.
  - The mocks' refusals (XA-04, XB-13): a removal of a banned row is `.memberBanned` for whoever may remove,
    a ban of somebody banned answers the row, and a self-invite is the route's fallback before any read, in
    the group, tournament and event invite mocks alike (Laurel's `Invitees.requireNotSelf` opens every create).
  - Group chats: the sheet's expected refusals (`GROUP_CHAT_LIMIT`, a person out of reach) log at warning
    (LB2-19); the two invite link view models share `AppError.leavesInviteLinkOutcomeUnknown` and the two
    sheets one failed state (LB2-15 (3), (4)). A copied invite link is on the clipboard for ten minutes and for
    this device alone (XE-11: `Pasteboard.copy(secret:for:)`; the pasting was not tried on a device).

- **A backend from before the pending invites answers the list 405, which reads as "not served" (2026-12-27, the
  final review's Y-CHAT-04 and X-02).** `GET /api/groups/{id}/invites` on a Laurel without the route is not a
  404: the path is there for the send (`POST`), so Spring answers `405 METHOD_NOT_ALLOWED`, which the app
  mapped to `.inviteUnavailable` (a popup and the failed state for every admin during a roll-out).
  `APIError.saysTheRouteIsMissing` now takes a 405 beside the bare 404 (`AppConfig.API.methodNotAllowedStatus`),
  so `sendIfServed` answers `nil` and the sheet shows its empty state. Only reads go through `sendIfServed`
  (the pending invites, the packs' list, the Premium state): a write answered 405 stays a failure
  (`PendingInvitesTests.aBackendWithoutTheRouteServesNothing`).

## 2026-12-29: a group chat's invite links are made per ask, and the session keeps the one it was answered

Carried over from the parked encryption work, whose review found the token stored readable; nothing of
encryption comes with it. Built to the wire as `groups-plan/e2ee-review/fix-laurel-chat.md` names it ("Wire
changes" and "Refinement"), then held against Laurel's report of this round once it stood
(`groups-plan/admin-read/laurel-carry.md`, "Wire changes (what the app must follow)"): the ask's `409
TRY_AGAIN` and `429 RATE_LIMITED` with `Retry-After`, the `404 INVITE_LINK_NOT_FOUND` of an ended link at the
preview and the join, the cap of twenty with the asker's own oldest first, and the reset's `200 {url}` as the
only link that joins. Nothing in the app or the mock differed; four tests were added for what no test held
(below).

**What changed at the backend.** Laurel keeps no readable token any more, only the digests of a chat's live
links, so it has no link it could answer twice: every `POST …/invite-link` makes a new one. A chat holds
twenty (`invite-links.max-per-chat`); one more ask ends the asker's own oldest, or the chat's oldest when the
asker holds none, so nobody ends other members' links by asking. A reset ends them all and answers the only
one that joins from then on. The ask has a rate bucket of its own and may answer `429`, and an ask or a reset
that loses a race for the chat's list is `409 TRY_AGAIN`. No route, field or code changed.

**What followed in the app.**

- **The sheet asks once a session.** A sheet that asked at every opening would spend one of the chat's twenty
  each time and hand the person a different link at every look. `InviteLinkMemory` (`InviteLinkKeeping`, one
  for the app's lifetime, `GroupDependencies.heldInviteLinks`, among the session's observers) keeps the link
  each chat's sheet was answered, in memory alone: a link lets its holder in and is written nowhere.
  `GroupChatInviteLinkViewModel` starts from it (the link is on the first frame of a sheet that opens again)
  and asks only when none is held. The memory is emptied when the session ends and when a sign-in or the
  launch's restore begins one. After a reset it holds the reset's answer, the only link that joins.
- **A held link is asked about once an opening.** A session is the process's lifetime, days on a phone, and
  the backend ends links without a word to whoever holds them (the owner's reset on another device, the
  chat's cap), and a member has no reset to get out of a dead one. So a sheet that opens on a held link shows
  it at once and its first `load()` asks the preview whether it still joins
  (`GroupChatRepository.previewInvite(token:)`, the read the join sheet uses: it makes no link and spends none
  of the chat's twenty). Only `inviteLinkNotFound` drops the link: it leaves the screen and the memory, and
  the same `load()` asks for another, which is kept. Any other answer keeps it; so does a check that could
  not be made (offline, the preview's allowance used up, an answer without a known code) and one cut short by
  the sheet going away, and none of them shows or warns of anything: the link may well join. A later `load()`
  (the content appearing again, the retry) does not ask, and neither does a sheet that was just answered its
  link. A reset that lands while the check is out is left alone (the check drops only the link it asked
  about). The cost: one preview a sheet opening that finds a held link; between the check and its answer the
  held link is on screen with Share and Copy, so a dead one can be shared for that long.
- **A reset whose answer was lost** used to read the link back and compare it with the old one. A link asked
  for is now always another one, so that proves nothing: the reset is made once more (two resets leave one
  live link, as one does; the repeat has its own `TRY_AGAIN` repeat), and its answer is the link. When the
  repeat gives no answer or is refused, nothing says whether the link held still joins: it is dropped from
  the screen and from the session, the first failure reaches the popup, and the sheet stands on its retry,
  whose ask is answered a link that joins whichever way the resets went (superseded 2026-12-29, after the
  review: the retry makes the reset again, see the entry of that name). A refused reset (the allowance, a
  suspended account, a chat that is gone) keeps the link as before.
- **The ask's allowance** reaches the app as `.rateLimited` like any `429`, with the wait its `Retry-After`
  names (a few seconds: ten asks a minute, five at once), and is said by the shared popup in its rate-limit
  words; the sheet stands on its retry. The log takes it at warning, as the refusal any write can meet. A
  refused ask still costs one of the allowance, and the retry is not held back for the wait: the popup says
  to try again in a few seconds.
- **A lost race** (`409 TRY_AGAIN`, the chat's links written at the same moment) is repeated once by the
  sheet's gate, for the ask and for the reset alike, as every write of the app is (`WriteGate`,
  `LostRace.attemptTwice`); the repeat's answer is the link shown and kept. Lost twice, the ask leaves the
  retry and the reset leaves the link on screen, each under the popup.
- **The mock** makes a token per ask, keeps a chat's live links oldest first with who asked for each
  (`MockInviteLink`), makes room at the cap (`AppConfig.InviteLinks.maxLivePerChat`) by ending the asker's
  own, oldest first, and the chat's oldest only for what those do not cover, and a reset leaves the one it
  answers. The fixture chats start with the link their owner asked for, which goes on joining, so a launch
  opened with one (`-open-url`) walks the join as before. The mock keeps no allowance for asks: nothing in a
  mock run can reach one now that the sheet asks once a session.
- **Nothing takes two answers for one link any more.** Changed with it: the mock's suite, the link sheet's
  suite (now with `+Kept` and `+HeldLink`), `LinkHostsRoutingTests.theMocksHandOutLinksOnTheSitesHost`,
  `AppDependenciesGroupChatTests` and the UI walk `testTheOwnerResetsTheInviteLinkAndAMemberOnlySharesIt` (a
  member reads a link made for the ask, not the fixture's).
- **The words stay** (superseded 2026-12-29, after the review: the sentence was replaced, see the entry of
  that name). "The current link stops working, also for people who were removed from the chat." is
  still true of the link on screen; that a reset ends every other link of the chat too is not said. New copy
  is the owner's call, and so is a way for a member to ask for a new link.

Tests (type-checked, **not run** on this date: the Mac's simulator service was lost; they ran green on the
parked branch over the same view model and mock, but for the four added after Laurel's report:
`anAskThatLosesTheRaceTwiceLeavesTheRetry`, `aLostRaceOnTheResetIsRepeatedOnce`,
`aResetThatLosesTheRaceTwiceKeepsTheLinkUnderThePopup`, the allowance's popup with a named wait, and in
the mock's suite a reset that ends another member's link too): `GroupChatInviteLinkViewModelTests` with `+Kept` and
`+HeldLink`, `InviteLinkSheetOverMockTests`, `MockGroupChatInviteLinkTests`,
`RemoteGroupChatInviteLinkTests.anAskOverItsAllowanceOrInARaceIsNotTheRoutesFailure`,
`AppDependenciesGroupChatTests`, `LinkHostsRoutingTests`; the hand-over tests of `auth-and-backend.md`, this
date, look for a held link after the session changed hands.

## 2026-12-29, after the review: a reset that went unanswered is owed, and the question says what a reset ends (review findings RA-01 and RA-04 of `review-lily.md`)

- **What was wrong (RA-01).** When a reset and its one repeat both failed, the sheet dropped the link and
  stood on "Try again", which asked for a link. An ask ends no link. The commonest way there is a reset tapped
  with no connection: neither request left the phone, every old link still joined, and the retry showed a link
  the sheet had never shown, with nothing to say the reset had not happened. The reset is the only revocation
  a chat has.
- **The rule now.** A reset the owner asked for whose answer and repeat both went unanswered is **owed**
  (`InviteLinkKeeping.owesReset`, kept with the links in `InviteLinkMemory`, so for the session and not on
  disk). While it is owed the sheet shows no link as the chat's, in the sheet that asked and in one opened
  later, which stands on its retry from the first frame and asks and writes nothing by opening. The retry
  (`GroupChatInviteLinkViewModel.retry`) makes the reset again, through the gate; its answer is the one link
  that joins from then on and ends the debt. A failure of that reset reaches the popup and leaves the retry
  with the reset still owed (a lost connection, the allowance, a lost race). The backend's word that this
  person resets nothing in the chat (`.groupNotFound`, `.notAMember`, `.insufficientRole`) ends the debt, and
  the retry then asks, as a member's does; so does a sheet opened by somebody who is no longer the owner. The
  session's end drops the debt with the links.
- **Why the opening does not reset by itself.** The owner confirmed the reset once, was told it failed, and
  may open the sheet much later: a write made by opening a sheet would end every member's link at a moment
  nobody chose. The retry is a tap.
- **The question (RA-04).** "The current link stops working, also for people who were removed from the chat."
  was whole while a chat had one link. A reset now ends every link of the chat, whoever asked for it, so the
  sentence is "Every link to this chat stops working, also for people who were removed from it." (80
  characters for 79), a new key in the seven languages, the old one removed; the six translations are
  machine-written and **owed a native read** (`localization.md`, this date). (Superseded 2026-12-30: the
  sentence is "Every link to this chat stops working.", short enough for the system's alert to show whole at
  the largest type size; `design-and-ui.md` and `localization.md`, that date.)
- **Evidence.** `GroupChatInviteLinkViewModelTests+OwedReset` (the retry resets and asks for no link; a reset
  that fails again stays owed; a sheet opened again stands on its retry and its opening asks and writes
  nothing; a refusal for good ends the debt, from the repeat or from a later retry; the debt is the owner's and
  the session's), `InviteLinkSheetOverMockTests.aResetTappedOfflineIsMadeByTheRetry` over the mock backend
  behind a connection that can be gone (`UnsteadyGroupChats`): offline, the reset and its repeat never leave,
  both earlier links still join and the mock holds two; back online the retry leaves it one link, the one on
  screen, and the owner's and a member's earlier links are dead, in the same sheet and in one opened again.
  The UI walk `LilyGroupChatTests/testTheOwnerResetsTheInviteLinkAndAMemberOnlySharesIt` reads the new
  sentence in the alert.
