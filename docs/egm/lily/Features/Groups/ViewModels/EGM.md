# Groups ViewModels

Source: `lily/Features/Groups/ViewModels/`

## Overview

Eight `@Observable`, main-actor view models, one per screen or sheet of the Groups feature: creating and editing a
draft (`CreateGroupViewModel`, `EditGroupViewModel`, both `GroupDraftEditing`), browsing and searching public groups
with cursor paging, a debounce and a position head start (`DiscoverGroupsViewModel`), the group detail with join,
leave and delete (`GroupDetailViewModel`), a group loaded behind an event's badge (`GroupLoaderViewModel`), the roster
with role-gated admin actions (`MembersViewModel`), the invite sheet (`InvitePeopleViewModel`) and the report sheet
(`ReportViewModel`). They depend only on the protocols in [Interfaces](../Interfaces/EGM.md) and the stores in
[State](../State/EGM.md); writes go through `WriteGate`, `CreateFlow` or `LostRace.attemptTwice` (one `TRY_AGAIN`
repeat, cancellation silent), failures through the shared `ErrorCenter`, and membership
changes into `MyGroupsStore`, whose `add`/`replace`/`remove` bump the shared `ChangeTracker`. The screens that drive
them are in [Views](../Views/EGM.md).

## Interface

- `CreateGroupViewModel: GroupDraftEditing`: `draft`, `private(set) isSubmitting`, `private(set) createdGroup:
  SportGroup?`, `issues`, `canSubmit`, `isDone` (`createdGroup != nil`), `prepare() async`, `submit() async`, and
  `placeSuggestions(for:) async` (the geocoder's places biased to the draft's spot, else the position `prepare()`
  read — the wizard place page's seam; slice 3, 2026-11-11);
  `init(repository: any GroupRepository, identity: any IdentityProvider, store: MyGroupsStore,
  locationService: any LocationService, geocoder: any GeocodingService = MockGeocodingService(),
  errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration =
  AppConfig.API.tryAgainDelay, onCreated: @escaping @MainActor (SportGroup) -> Void)`; owns a private
  `CreateFlow<SportGroup>` [`lily/Features/Groups/ViewModels/CreateGroupViewModel.swift`:`CreateGroupViewModel.init`].
- `EditGroupViewModel: GroupDraftEditing`: `draft`, `private(set) isSubmitting`, `private(set) updatedGroup`, `issues`,
  `hasChanges`, `canSubmit`, `isDone`, `submit() async` (no `prepare` override); `init(group:, repository:, errorCenter:,
  logger:, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, onChange: @escaping @MainActor (SportGroup) ->
  Void)`; owns a private `WriteGate` [`lily/Features/Groups/ViewModels/EditGroupViewModel.swift`:`EditGroupViewModel.init`].
- `DiscoverGroupsViewModel`: settable `query`, `typeFilter: EventType?`, `reportsSearchFailures` (default true; the
  ten injected dependencies are private);
  `private(set)` `groups`, `isLoading`, `isLoadingMore`, `hasSearched`, `searchFailed`, `userLocation: Coordinate?`;
  `@ObservationIgnored` `nextCursor`, `searchedUserID`, `searchedChangesVersion`, `searchedPosition`,
  `searchedScope: GroupScope?`; computed
  `isInitialLoad`, `nothingMatched`, `canLoadMore`, `effectiveQuery: String?`, `browsePosition: Coordinate?`; methods
  `loadIfStale()`, `loadIfStaleNearTheUser()`, `loadUserLocation()`, `search()` (pull-to-refresh calls it too), `loadMore()`,
  `cancel()`, `clear()`, `distanceText(for:) -> String?`, `start(from shown: DiscoverGroupsViewModel)` (2026-11-30,
  a screen built on a push opening on what a plain browse already shows); `init(changes: ChangeTracker, repository:, identity:,
  locationService:, errorCenter:, recorder: any InteractionRecorder, logger:, sleep: @escaping Sleep = systemSleep,
  now:, snapshots: any ListSnapshotStore = NoOpListSnapshotStore())`
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.search`].
- `GroupDetailViewModel`: `private(set) group`, `let context: GroupDetailContext`, `private(set) isBusy`,
  `private(set) isGone`, `openedChat: SportGroup?` (settable: the view binds it and SwiftUI clears it on Back,
  2026-11-15); computed `access: GroupAccess`, `showsRoster`, `showsOpenChat`, `canReport`,
  `reportTarget`, `showsMenu`; methods `recordViewed()`, `openChat()`, `join()`, `leave()`, `delete()`,
  `accept(_ updated:)`, `refreshFromStore()`; `init(group:, context:, repository:, identity:, store: MyGroupsStore, errorCenter:, recorder:,
  logger:, tryAgainDelay:, now:)`; private `Intent { join, leave, delete }` and `Refetch { fresh, gone, unavailable }`,
  and a private `AppError` extension (`isGroupConflict`, `leavesOutcomeUnknown`, `needsGroupRefresh`)
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift`:`GroupDetailViewModel`].
- `GroupLoaderViewModel`: `enum State: Equatable { loading, loaded(SportGroup), notFound, failed }`; `let ref:
  EventGroupRef`, `private(set) state`; `loadIfNeeded()`, `load()`; `init(ref:, repository:, errorCenter:, logger:)`;
  and since 2026-12-10 `group: SportGroup?` (the payload of `.loaded`; the private `hasLoadedGroup` it replaced is
  gone) with `phase: LoadPhase` ([Changes](../../../Core/Changes/EGM.md)), the state without the group it carries
  (`.loading` is `.waiting`, `.loaded` `.arrived`, `.notFound` `.gone`, `.failed` `.failed`), which the screen's
  fades are keyed by
  [`lily/Features/Groups/ViewModels/GroupLoaderViewModel.swift`:`GroupLoaderViewModel.State`,
  `GroupLoaderViewModel.group`, `GroupLoaderViewModel.phase`].
- `InvitePeopleViewModel`: `typealias Content = CandidateListContent` (the enum is in
  [Models](../Models/EGM.md), shared with a group chat's picker); `let target: InviteTarget`, `private(set)`
  `candidates`, `isLoading`, `loadFailed`, `closure: ErrorMessage?` (the words of a read the target itself
  refused), `sendingUserIDs: Set<String>` (what guards a second tap on a row), settable `query`; computed
  `visible`, `content`, `showsSearch`; `load()`, `invite(_:)`; `init(target:, repository: any InviteRepository,
  errorCenter:, logger:, tryAgainDelay:)`; owns a `WriteGate`
  [`lily/Features/Groups/ViewModels/InvitePeopleViewModel.swift`:`InvitePeopleViewModel.init`].
- `MembersViewModel`: `enum MemberAction: CaseIterable { makeAdmin, removeAdmin, remove, ban }` with `title`,
  `isDestructive`, `confirmation(for:) -> GroupConfirmation?`; `private(set)` `group`, `members`, `bans`, `isLoading`,
  `isBusy`; computed `access`, `showsBans`; `isSelf(_:)`, `update(group:)`, `actions(for:) -> [MemberAction]`,
  `load()`, `perform(_:on:)`, `unban(_:)`; `init(group:, repository:, identity:, errorCenter:, logger:, tryAgainDelay:,
  onChange: @escaping @MainActor (SportGroup) -> Void)`; owns a `WriteGate`
  [`lily/Features/Groups/ViewModels/MembersViewModel.swift`:`MembersViewModel.MemberAction`].
- `ReportViewModel`: `let target: ReportTarget`, `let title`, settable `reason: ReportReason?` and `comment`,
  `private(set) isSubmitting`, `isSubmitted`; computed `trimmedComment`, `canSubmit`; `submit()`; `init(target:,
  title:, repository: any ModerationRepository, errorCenter:, logger:)`
  [`lily/Features/Groups/ViewModels/ReportViewModel.swift`:`ReportViewModel.init`].
- Since 2026-12-25: `PendingInvitesViewModel` (`group`, `invites`, `hasLoaded`, `loadFailed`, `isBusy`, `content`:
  `loading | failed | empty | invites` with its `phase`; `load()`, `withdraw(_:)`)
  [`lily/Features/Groups/ViewModels/PendingInvitesViewModel.swift:PendingInvitesViewModel`].

- **2026-12-25** (review finding XA-02). `DiscoverGroupsViewModel`: `canLookFurther: Bool`, `foundNothingSoFar:
  Bool` (`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel+Paging.swift:DiscoverGroupsViewModel.canLookFurther`,
  `.foundNothingSoFar`), beside `ask(_:from:near:generation:)` and `noteEnd(of:)`, which the main file calls;
  `nextCursor` is observed now, since `nothingMatched` reads it, and it, `endedShort`, `repository`, `logger` and
  the read of `searchGeneration` are the module's for that file.
- Since 2026-12-26: `GroupDetailViewModel.init(..., rooms: any RoomEnding, ...)`; `refreshFromStore() -> Bool`
  (discardable); `refresh()`, `followStore()`, `readAgain(_:as:for:)`, `GroupRefetch`
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel+Refresh.swift:GroupDetailViewModel`]; `endRoomIfOut(wasMember:)`
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift:GroupDetailViewModel.endRoomIfOut`].

## Invariants

- No `nonisolated` mark in the directory: every class is `@Observable final class` under the main-actor default, and
  the `onCreated`/`onChange` callbacks are `@MainActor`
  [`lily/Features/Groups/ViewModels/CreateGroupViewModel.swift`:`CreateGroupViewModel.onCreated`].
- Create: `canSubmit = !isSubmitting && draft.isValid`; the client-chosen `draft.clientId` goes with every attempt, and
  on `.network` or `.groupCreationFailed` the flow looks the group up under that id and counts it created only when
  `role == .owner` (`.groupNotFound` means it did not land); `prepare()` proposes the device position only while
  `draft.coordinate == nil`, re-checked after the await
  [`lily/Features/Groups/ViewModels/CreateGroupViewModel.swift`:`CreateGroupViewModel.prepare`].
- `CreateFlow` repeats one `TRY_AGAIN` on the create, and answers `.createIdReused` (the earlier create landed with other
  details) with `repository.update(id: clientId, draft)`, whose answer is the created group
  [`lily/Features/Groups/ViewModels/CreateGroupViewModel.swift`:`CreateGroupViewModel.submit`].
- Edit: `canSubmit = !isSubmitting && hasChanges && draft.isValid` with `hasChanges = draft != GroupDraft(editing:
  original)`; one `TRY_AGAIN` repeat after `AppConfig.API.tryAgainDelay` (400 ms); no refetch on an unknown outcome
  because repeating an update is harmless [`lily/Features/Groups/ViewModels/EditGroupViewModel.swift`:`EditGroupViewModel.submit`]
  [`lily/Config/AppConfig.swift`:`AppConfig.API.tryAgainDelay`].
- Discover search: a `query` change restarts the search after `AppConfig.Groups.searchDebounce` (300 ms), a
  `typeFilter` change at once, both cancelling the pending task; `effectiveQuery` is the trimmed query capped at
  `AppConfig.Groups.queryMaxLength` (40 UTF-16 units), `nil` when blank, with no minimum length
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.effectiveQuery`]
  [`lily/Config/AppConfig+Groups.swift`:`AppConfig.Groups.searchDebounce`].
- Discover position: `browsePosition = effectiveQuery == nil ? userLocation?.coarse : nil` (a name search is global);
  `loadIfStaleNearTheUser()` gives `loadUserLocation()` at most `AppConfig.Location.firstFixWait` (1.5 s) through
  `HeadStart.give` before `loadIfStale()`; after an answer, a `searchedPosition` that differs from `browsePosition`
  triggers one immediate re-search (never after a failure or cancellation)
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.loadIfStaleNearTheUser`]
  [`lily/Config/AppConfig.swift`:`AppConfig.Location.firstFixWait`].
- Discover states: `isInitialLoad = !hasSearched && groups.isEmpty && !searchFailed`; `nothingMatched = hasSearched &&
  groups.isEmpty && !isLoading`; `canLoadMore = nextCursor != nil && !isLoadingMore && !isLoading`; `isStale` is
  "never searched, or the caller, the `ChangeTracker` version, the browse position or the scope (query and type)
  changed" (no time threshold; `searchedScope` is stamped by an answer, so a search cancelled on the way out under a
  new query is run on the next appearance)
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.isInitialLoad`].
- Discover guards: `search()` bumps a `searchGeneration` and both the search and `loadMore` drop an answer of an older
  generation; cancellation never sets `searchFailed`; `loadMore` dedups by id and reuses the searched position and
  the searched scope (`searchedScope`, stamped by the answer the cursor came from, never what is typed now; without
  one it returns), while a change of query or type restarts the search and bumps the generation; `clear()` cancels, bumps the generation and resets the list and
  the searched marks but keeps `userLocation`, `query` and `typeFilter`
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.clear`].
- Discover snapshot: written only when the scope the page was fetched for was a plain browse (no query, no type;
  `isPlainBrowse(_ scope:)` judges the captured scope, never the field when the answer lands), keyed by
  `AppConfig.Lists.discoverGroupsSnapshot` (`"groups-discover"`) and the caller; a seeded snapshot leaves
  `hasSearched` false [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.snapshotKey`]
  [`lily/Config/AppConfig.swift`:`AppConfig.Lists.discoverGroupsSnapshot`].
- Discover start (2026-11-30): `start(from:)` takes the shown model's `groups` and `userLocation`, only while this
  one `isInitialLoad` and the shown one is a plain browse with something to show (`effectiveQuery == nil`,
  `typeFilter == nil`, `groups` not empty); otherwise it changes nothing (a narrowed or empty browse, or a screen
  that already holds groups or whose own search answered or failed). A hint for the first frame like the snapshot:
  `hasSearched` stays false and no searched mark or cursor is taken, so the first appearance still searches, and
  nothing is written to the snapshot store
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.start(from:)`].
- Detail writes: dropped while `isBusy` or for a guest; one `TRY_AGAIN` repeat through `LostRace.attemptTwice`; on a
  failure with `needsGroupRefresh` the group is refetched, and the failure is suppressed only when the outcome was
  unknown (`.groupActionFailed`, `.network`, or `.notAMember` on a leave) and the fresh group already shows the intent
  (joined, left or gone, deleted or gone) [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift`:`GroupDetailViewModel.landed`].
- Detail writes for a previous caller: the caller is read before the request, and an answer, a failure or a refetch
  landing after they signed out or changed is dropped (`isStillCaller`): nothing written to Mine, nothing refetched or
  shown, only the `.cache` debug line; a failure whose caller changes during its read-back has already logged its
  failure line before the second check drops it
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift`:`GroupDetailViewModel.update`,
  `GroupDetailViewModel.refetch`].
- A create answered for a previous caller is dropped before `store.add` and `onCreated`: no `createdGroup`, nothing
  in Mine, no navigation [`lily/Features/Groups/ViewModels/CreateGroupViewModel.swift`:`CreateGroupViewModel.submit`].
- The pinned bar's mount rule (2026-12-01): `showsActionBar` is `false` for `.inviteOnly`, `true` for `.guest`,
  `.canJoin` and `.full` (a join to ask for), and for `.member`, `.conversation`, `.room` and `.groupChat` (the last
  joined the arm 2026-12-01; its two `can*` terms are always false, and `GroupChatInfoView` mounts its own bar
  without reading this)
  `showsOpenChat || access.canInvite(in: group) || access.canCreateEvents(in: group)`, so a member reaching the
  detail from its chat with nothing to invite or create mounts no bar
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel+Bar.swift`:`GroupDetailViewModel.showsActionBar`;
  `lilyTests/Groups/GroupDetailBarTests.swift`:`theBarMountsOnlyWithAButtonToHold`].
- Detail gating: `showsRoster = access.canSeeMembers(in:)`; `showsOpenChat = access.canChat && context == .standalone
  && AppConfig.FeatureFlags.chat`; `canReport = access.canReport(in:)`; `showsMenu = access.canEdit ||
  access.canLeave || access.canDelete || canReport` — the menu shows while it has an item (2026-11-29, when Invite
  and Create tournament left it for the pinned bar; `access.canChat || canReport` before), its member, owner,
  public-reader, private-outsider and guest cases checked in
  `lilyTests/Groups/GroupDetailRefreshTests.swift` (`reportGroupOpensTheSheetForTheGroup`,
  `theMenuShowsForSignedInReadersOfAPublicGroupAndNeverForGuests`);
  `openChat()` acts only under `showsOpenChat`: it puts a group Mine does not yet hold into the store (so the Chats
  tab lists the room; one Mine holds is left alone, no change bump) and sets `openedChat` for the view to push —
  never a tab switch through `AppNavigation` (2026-11-15)
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift`:`GroupDetailViewModel.openChat`];
  `refreshFromStore()` replaces `group` only when the store's `(loadVersion, changesVersion)` moved and the store
  holds the group and it is not gone; `apply` writes to the store with `add` for a live membership or `replace` when
  the store holds the id; `recordViewed()` records once per instance
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift`:`GroupDetailViewModel.showsOpenChat`].
- Loader: `loadIfNeeded()` fetches only while `.loading`; `load()` keeps a loaded group on screen through a reload or
  a non-`groupNotFound` failure; `.groupNotFound` always gives `.notFound`; `phase` moves only when the case of
  `state` does, so a group reloaded in place is no new phase
  (`GroupLoaderViewModelTests.thePhaseAndTheGroupFollowTheState`; the reload is read while its request is held
  in `aReloadKeepsThePhaseAndTheGroupWhileItsRequestIsOut`)
  [`lily/Features/Groups/ViewModels/GroupLoaderViewModel.swift`:`GroupLoaderViewModel.load`,
  `GroupLoaderViewModel.phase`].
- Invite: `load()` is dropped while loading; `invite` is dropped for an unknown, already invited or in-flight
  candidate; `visible` is `candidates.matching(query)` (`localizedStandardContains`, no debounce) and `content` is
  `.closed(closure)` while a closure stands, else
  `CandidateListContent(hasLoaded:loadFailed:isEmpty:hasMatches:)`, as `PeoplePicker`'s is: `.failed`/`.loading`
  before the first answer, `.nobody` without candidates, `.noMatches` when the filter empties them, else `.people`
  [`lily/Features/Groups/ViewModels/InvitePeopleViewModel.swift`:`InvitePeopleViewModel.content`]
  [`lily/Features/Groups/Models/CandidateList.swift`:`CandidateListContent`].
- Invite, a read the target refused: a game that answers the read of its candidates with `.eventInviteLimit`
  (its cap, or a game withheld while its host is suspended, which answers a player so) or `.eventNotFound` (it
  is not there for the caller) takes no invites, which no retry and no connection changes. `load()` then empties
  `candidates`, keeps the refusal's copy in `closure`, logs one warning "No invites into <target>: <error>" under
  the target's category and reports nothing to `ErrorCenter`; a later read that answers clears the closure.
  Every other failure of the read sets `loadFailed`, logs at error and reaches the popup; the same two answers
  on a send are that invite's refusal and reach the popup through the gate
  (`InvitePeopleViewModelTests.aGameThatTakesNoInvitesSaysSoInPlaceOfTheList`,
  `aRefusedSendIntoAGameThatTakesNoMoreInvitesReachesThePopup`, `aGamesOtherRefusalsOfTheReadStayFailures`)
  [`lily/Features/Groups/ViewModels/InvitePeopleViewModel.swift`:`InvitePeopleViewModel.load`,
  `InvitePeopleViewModel.closure`].
- Members: `actions(for:)` is empty unless the caller is a member and the row is not the caller; `makeAdmin`/
  `removeAdmin` need `canChangeRoles` and a `.member`/`.admin` target; `remove` and `ban` follow `GroupAccess.canRemove`/
  `canBan`; `perform` re-checks the action is allowed; `load()` sends nothing unless `canSeeMembers`, and fetches bans
  only when `showsBans = access.canBan(.member)` (2026-12-01; `access.canEdit` before): the banned section is for
  those who can ban, so a group's owner and admins still load it, and a group chat's owner, who edits but keeps no
  bans, never asks the backend for a list it would refuse; a chat owner's `actions(for:)` on a member is `remove`
  alone, a chat member's nothing; one write at a time through `WriteGate`; `update(group:)` ignores another id
  [`lily/Features/Groups/ViewModels/MembersViewModel.swift`:`MembersViewModel.allows`,
  `MembersViewModel.showsBans`].
- Report: `canSubmit = reason != nil && !isSubmitting && trimmedComment.wireLength <= AppConfig.Moderation.commentMaxLength`
  (500); nothing is retried [`lily/Features/Groups/ViewModels/ReportViewModel.swift`:`ReportViewModel.canSubmit`]
  [`lily/Config/AppConfig+Moderation.swift`:`AppConfig.Moderation.commentMaxLength`].
- Report, a refusal the sheet expects (2026-12-22): a failed `submit()` is logged at warning when
  `PhotoFailure.isExpected(error)` names it (of the refusals it names, the one a report meets is `.photo(.gone)`,
  the reported photo taken down before the report arrived) or when it is `.overtaken(.personOutOfReach)` (a
  reported person the reporter shares no room and no game with), and at error otherwise; either way the error
  reaches the popup and the sheet stays unsubmitted, and a cancellation is silent
  [`lily/Features/Groups/ViewModels/ReportViewModel.swift`:`ReportViewModel.submit`]
  [`lily/Core/Errors/PhotoFailure.swift`:`PhotoFailure.isExpected(_:)`].

- **2026-12-24.** `GroupDetailViewModel`'s `isGroupConflict` names `.tryAgainLater` beside `.tryAgain`
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift:AppError.isGroupConflict`].
- Pending invites (2026-12-25). `load()` keeps the last list on a failure and reports it; a backend that does not
  serve the list shows nothing pending. `withdraw(_:)` is single flight and runs through `WriteGate`
  (`.insufficientRole`, `.groupNotFound` and `.notAMember` are expected refusals); the row leaves when the
  backend answered. After `.network` or `.inviteUnavailable` the list is read back before any popup
  (`LostAnswer`): a list without the invite means it went.
- A leave on the detail (2026-12-25): answered for a private community it sets `isGone` (the group is not there
  for somebody outside it, and every read from the screen would be refused); a public group's detail stays up
  as before [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift:GroupDetailViewModel.leave`]. Verified by
  `lilyTests/Groups/GroupDetailPrivateLeaveTests.swift`.

- **2026-12-25.** One ask of the list (`search()`, `loadMore()`) is at most `AppConfig.Groups.pageRequestsPerAsk`
  requests: the next page is asked for while a page shows nothing new and carries a cursor
  (`DiscoverGroupsViewModel+Paging.swift:DiscoverGroupsViewModel.ask`). A search publishes nothing until its ask
  ended; a newer search ends the follow-ups of an older one. `nothingMatched` needs `nextCursor == nil`.
  `canLookFurther` is true when the last ask ended with nothing new and a cursor, and no search is out;
  `clear()` forgets it. One info line when an ask ends so ("Discover looked through its pages for one ask").
- 2026-12-26. `refreshFromStore()` answers `true` only when Mine moved, does not hold the group, the copy says
  member and Mine has loaded and is not loading; `followStore()` then runs `refresh()`. `refresh()` reads the
  group unless the screen is gone: a fresh group is applied as an own write's answer, `GROUP_NOT_FOUND` is
  `markGone()`, a failure is a warning ("Could not refresh group <id> on a refresh") and changes nothing; an
  answer for another caller is dropped. After a leave or delete that settled, a lost answer's read-back and a
  refresh, a caller who was a member and is gone or no longer one has `rooms.endRoomLocally(group.id, ...)` run
  once per settle [`lily/Features/Groups/ViewModels/GroupDetailViewModel+Refresh.swift:GroupDetailViewModel.refresh`].
- **2026-12-26.** `[lily/Features/Groups/ViewModels/InvitePeopleViewModel.swift:InvitePeopleViewModel]`: an invite
  refused as `.overtaken(.personOutOfReach)` is an expected refusal (a warning), the row leaves the list and the
  candidates are read again quietly (`catchUp(without:)`; a failed re-read is a warning, no second popup).
  `[lily/Features/Groups/ViewModels/GroupDetailViewModel.swift:GroupDetailViewModel]`'s `apply` keeps the owner name
  it showed (`keepingOwnerName(of:)`).

## Side Effects

- Repository calls: `create(draft)` (and `group(id: clientId)` on an unknown outcome, `update(id: clientId, draft)`
  on a reused id), `update(id:_:)`, `groups(in:
  .discover(query:type:), cursor:, near:)`, `join`/`leave`/`delete(id:)` and `group(id:)` for a refetch,
  `group(id: ref.id)`, `candidates(groupID:)`, `invite(groupID:userID:)`, `members(id:)`, `bans(id:)`,
  `setRole(id:userID:_:)`, `remove(id:userID:)`, `unban(id:userID:)`, `report(_:)`
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift`:`GroupDetailViewModel.update`]
  [`lily/Features/Groups/ViewModels/MembersViewModel.swift`:`MembersViewModel.ban`].
- Store writes: `store.add(group)` after a create and from `openChat()` when Mine misses the group (2026-11-15);
  `store.add`/`replace` after a detail action and `store.remove(id:)`
  when the group is gone (each bumps the `ChangeTracker`); the `onCreated`/`onChange` callbacks after a create, an
  edit, a remove or a ban [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift`:`GroupDetailViewModel.apply`].
- Location: `locationService.currentLocation()` from `CreateGroupViewModel.prepare()` (which also keeps the
  position as the suggestion bias) and `DiscoverGroupsViewModel.loadUserLocation()`;
  `geocoder.suggestions(for:near:)` from `CreateGroupViewModel.placeSuggestions(for:)` (2026-11-11) [`lily/Features/Groups/ViewModels/CreateGroupViewModel.swift`:`CreateGroupViewModel.prepare`].
- Statistics: `recorder.record(.groupSearchPerformed(hasQuery:resultCount:at:))` after a Discover answer and
  `recorder.record(.groupViewed(group, at:))` from `recordViewed()`
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.performSearch`].
- Disk: `snapshots.load` in `DiscoverGroupsViewModel.init`, `snapshots.save` after a plain-browse answer
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.init`].
- Errors: `errorCenter.report(error)` for kept failures of create, edit, detail, invite, members
  and report; `errorCenter.report` directly for Discover (the first page when `reportsSearchFailures`, a paging
  failure always) and the loader
  [`lily/Features/Groups/ViewModels/GroupLoaderViewModel.swift`:`GroupLoaderViewModel.load`].
- Spawned work: the debounced search `Task` (sleeping `searchDebounce`), `HeadStart.give`'s timer, and the
  `tryAgainDelay` sleep inside `WriteGate`/`LostRace.attemptTwice`
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift`:`DiscoverGroupsViewModel.restartSearch`].
- Logging, ids only: `.groups` info for a created, updated, joined, left or deleted group, a Discover answer, a sent
  invite, a role change, removal, ban or unban, a filed report; warning for a group conflict or a refresh that failed
  and, since 2026-12-22, for a report of a photo that is gone ("Report on <kind> <id> failed: <error>", the line
  a fault writes at error);
  error for other failures; `.location` debug for the proposed spot; `.cache` debug for a position that changed
  mid-search; invite and report lines go under the target's `logCategory`, among them the invite sheet's warning
  "No invites into <target>: <error>" for a read the target itself refused
  [`lily/Features/Groups/ViewModels/GroupDetailViewModel.swift`:`GroupDetailViewModel.logSuccess`].
- 2026-12-25, log lines (category groups): debug "Loaded <n> pending invites of group <id>", warning "The backend does
  not list the invites of group <id> yet", error "Loading the pending invites of group <id> failed: <error>",
  info "Withdrawing the invite of <user> into group <id> succeeded".

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Groups`, for
  example `CreateGroupViewModelTests`, `EditGroupViewModelTests`, `DiscoverGroupsViewModelTests`,
  `DiscoverGroupsMidSearchTests`, `DiscoverGroupsStalenessTests`, `DiscoverGroupsSnapshotTests`,
  `GroupDetailViewModelTests`, `GroupDetailCallerTests`, `GroupDetailRefreshTests`, `GroupLoaderViewModelTests`, `InvitePeopleViewModelTests`,
  `MembersViewModelTests`, `MembersViewModelGroupTests`, `ReportViewModelTests`).
  `DiscoverGroupsSnapshotTests.aPushedScreenStartsFromWhatTheCarouselShows` pins `start(from:)`.
  `lilyTests/GroupChats/GroupChatRoomTests` pins the roster's group chat rules
  (`theOwnersRosterOffersRemovalsAloneAndLoadsNoBans`, `aMembersRosterOffersNothing`, `aGroupsAdminLoadsTheBans`).
- The report's expected refusal (2026-12-22): `lilyTests/Media/PhotoReportTests.swift`,
  `PhotoReportTests.aGonePhotoReachesThePopupAndLogsAtWarning` (a report of an avatar that fails with
  `.photo(.gone)` is not submitted, reaches the popup, and writes one warning that mentions `avatar` and the
  user id, and no error line).
- 2026-12-25: `lilyTests/Groups/PendingInvitesTests.swift`.
- **2026-12-25.** `DiscoverGroupsPagingTests` (`lilyTests/Groups/DiscoverGroupsPagingTests.swift`), over
  `FakeGroupRepository.pagesByCursor`.
- 2026-12-26: `lilyTests/Groups/GroupDetailReadAgainTests.swift`.
- **2026-12-26** (compiled, not run). `InviteReachTests`; `DeletedGroupOwnerNameTests`.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `InvitePeopleViewModel.isSending(_:)` is removed (`sendingUserIDs` is what the tests read).
- Invariants: `DiscoverGroupsViewModel` re-searches after a position change only when the answered search was for
  the scope now shown, and reports the scope's type through `GroupScope.typeName`
  [`lily/Features/Groups/ViewModels/DiscoverGroupsViewModel.swift:DiscoverGroupsViewModel`]. `MembersViewModel.act`
  tapped while another roster write is out reports `AppError.tryAgain` instead of dropping the tap
  [`lily/Features/Groups/ViewModels/MembersViewModel.swift:MembersViewModel.act`].
- Side Effects: warning "<action> in group <id> held: another roster write is still out".
- Verification: `lilyTests/Groups/DiscoverGroupsMidSearchTests.swift` (+1), `MembersViewModelTests.swift` (+1),
  `InvitePeopleViewModelTests.swift` (written, not run).

### The follow-up after the merge, 2026-12-26 (part 11)

- `CreateGroupViewModel` hands its `CreateFlow` the wire payload as the attempt's details
  (`details: CreateGroupPayload(draft:)`) and takes `geocoder:` from its caller (no mock default)
  [`lily/Features/Groups/ViewModels/CreateGroupViewModel.swift:CreateGroupViewModel`].
