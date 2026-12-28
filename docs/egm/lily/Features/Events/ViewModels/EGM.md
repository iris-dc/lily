# Events ViewModels

Source: `lily/Features/Events/ViewModels/`

## Overview

Six `@Observable` main-actor classes own the Events screens' state. `EventListViewModel` drives every list and map
of events for one `EventScope` (`upcoming`, `joined`, `group`): it starts from the snapshot the list left on disk,
loads through `EventRepository` under `ContentFreshness` and `ChangeTracker` rules, gives the position a head start
before Explore's first load and applies the on-device `EventFilter`, which since 2026-12-10 it also says in words
(`filterLine`) and applies to the tournaments and groups Explore shows beside the games (`narrowed`); its filter
and freshness logic sit in the
`+Filter` and `+Freshness` extension files. `EventDetailViewModel` owns the event on screen, its `Participation`,
the join/leave write and the roster. `EventLoaderViewModel` fetches the event behind an id-and-name push and
`EventPeopleViewModel` the pushed "Who's in" list. `CreateEventViewModel` and `EditEventViewModel` own a draft
each and conform
to `EventDraftEditing` ([Interfaces](../Interfaces/EGM.md)) for the shared form. Models are described in
[Models](../Models/EGM.md).

## Interface

- `EventListViewModel` (`lily/Features/Events/ViewModels/EventListViewModel.swift`):
  `init(scope:repository:identity:locationService:changes:errorCenter:recorder:logger:now:sleep:
  initialFilter:filterStore:snapshots:)` (2026-11-26: the filter lost its price cap, so the currency closure left) with defaults `now = { .now }`, `sleep = systemSleep`,
  `initialFilter = EventFilter()`, `NoOpEventFilterStore()`, `NoOpListSnapshotStore()`. State: `private(set)`
  `events`, `filter`, `isLoading`, `userLocation`; observation-ignored `startedFromSnapshot`,
  `filterWhenPanelOpened`; `freshness: ContentFreshness`. Derived: `visibleEvents`. Methods:
  `updateFilter(_ change: (inout EventFilter) -> Void)`, `loadIfStale()`, `load()`, `loadIfStaleNearTheUser()`,
  `loadUserLocation()`, `refreshUserLocation()`, `replace(_:)`, `add(_:)`, `clear()`.
- `EventListViewModel+Filter.swift`: `isEverythingFilteredOut`, `awaitsAnswerForPosition`,
  `toggleType(_:)`, `toggleTime(_:)` (2026-11-26), `clearFilter()`, `showEverything()`, `distanceText(for:) -> String?`, `filterPanelOpened()`,
  `filterPanelClosed()`, `presentationChanged(to:)`; and since 2026-12-10 `resetFilter()` (back to the defaults
  from the line on the screen), `filterLine: String?` (the criteria in words while the filter narrows
  anything), `narrowed(_ tournaments: [Tournament]) -> [Tournament]` and `narrowed(_ groups: [SportGroup]) ->
  [SportGroup]` (what the filter's sports and radius leave of the tournaments and the groups Explore shows
  beside the games)
  (`lily/Features/Events/ViewModels/EventListViewModel+Filter.swift:EventListViewModel.resetFilter`,
  `EventListViewModel.filterLine`, `EventListViewModel.narrowed(_:)`).
- `EventListViewModel+Freshness.swift`: `isInitialLoad`, `listState: ListState`, `screenState: EventListScreenState`
  (`EventListScreenState.resolve` over `isInitialLoad`, `loadFailed`, `events`, `isEverythingFilteredOut` and
  `awaitsAnswerForPosition`: what Explore's screen shows, read by `EventListView+Content`), `loadFailed`, `hasLoaded`,
  `requestPosition: Coordinate?`, `positionReason: String?`, `stalenessReason: String?`. The
  stored `recorder` and `now` are internal for these extensions; `logger` is private (no extension reads it).
- `EventDetailViewModel` (`lily/Features/Events/ViewModels/EventDetailViewModel.swift`):
  `init(event:repository:identity:myGroups: MyGroupsStore, groupRepository: any GroupRepository,
  roomOpener: RoomChatOpener, context: = .standalone, errorCenter:recorder:logger:tryAgainDelay: =
  AppConfig.API.tryAgainDelay, now:pushOptIn: = NoPushOptIn(), onChange: @MainActor (SportEvent) -> Void)` (the
  room seams, 2026-11-15; `roomOpener` since 2026-12-18: the opener is handed in by the composition root
  with the shell's place check, where the view model built one itself; since 2026-12-19 also `joins: (any
  GameJoinNoting)? = nil`, after `pushOptIn:`, who is told of a landed join and of which game,
  `lily/Features/Premium/Interfaces/GameJoinNoting.swift`). State:
  `event`, `isBusy`, `participants`, `isLoadingParticipants`, `openedRoom: SportGroup?` (the chat the view pushes in
  place). Derived: `participation: Participation`, `permissions: EventPermissions` (chat behind
  `AppConfig.FeatureFlags.chat`), `panelAction: EventPanelAction` (2026-12-04, what the map's panel offers for
  this event), `canEdit`, `showsParticipants`,
  `hostProfile: UserProfileDestination?` (no such member: marked 2026-12-26, review finding LC-09; the People
  card's rows open a profile through `EventPeopleDestination`), `isSelf(_:)`. Methods: `loadParticipants()`, `recordViewed()`, `join()`,
  `leave()`, `openChat()`, `accept(_:)`, `show(_ listed: SportEvent)` (2026-12-04, the list's newer copy for a
  surface that stays up over the list).
- `EventLoaderViewModel` (`lily/Features/Events/ViewModels/EventLoaderViewModel.swift`, 2026-11-15): the group
  loader's ladder for an event pushed by id (`EventDestination`, an event room's info button):
  `init(destination:repository:errorCenter:logger:)`; `state` (`loading`, `loaded(SportEvent)`, `notFound`,
  `failed`), `destination`; `loadIfNeeded()`, `load()`. `.eventNotFound` is the gone state; a failed reload keeps a
  loaded event on screen and reports through the popup. Since 2026-12-10 two derived members for
  `LoaderScreen` ([Components](../../../Core/UI/Components/EGM.md)): `event: SportEvent?`, the event once the
  fetch answered with it, and `phase: LoadPhase`, the state without its event, which the screen's fades run on
  (`lily/Features/Events/ViewModels/EventLoaderViewModel.swift:EventLoaderViewModel.event`,
  `EventLoaderViewModel.phase`).
- `EventPeopleViewModel` (`lily/Features/Events/ViewModels/EventPeopleViewModel.swift:EventPeopleViewModel`,
  2026-11-27): owns the pushed "Who's in" list, the participants of one event, fetched on appear; its own view
  model, not the detail's, so the screen is pushed by value from any stack and shows the list of the event that
  was tapped. `init(event:repository:identity:errorCenter:logger:)`; `let event: SportEvent`; `private(set)`
  `participants: [EventParticipant]` and `hasLoaded: Bool` (at least one fetch answered). Derived: `hosting:
  [EventParticipant]`, `going: [EventParticipant]`, `isSelf(_:) -> Bool`. Method: `load()`. (`isLoading`, set
  while a fetch was out, was removed 2026-12-10 with the spinner it drew: the view reads `hasLoaded`.)
- `CreateEventViewModel` (`lily/Features/Events/ViewModels/CreateEventViewModel.swift`):
  `init(repository:identity:locationService:groups: MyGroupsStore, errorCenter:logger:now:
  currencyCode:pushOptIn:lockedGroup: EventGroupRef? = nil, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
  onCreated: @MainActor (SportEvent) -> Void)`. State:
  `draft`, `isSubmitting`, `createdEvent`, `eligibleGroups`, `belongsToGroups`, `hasLoadedGroups` (set once
  `prepare()` has read the groups store; it gates the "no eligible groups" footnote alone since 2026-12-10, the
  hosting-group page's placeholder is gone), `let lockedGroup`. Derived:
  `issues`, `canSubmit`, `isDone`, `earliestStart`, `capacityRange`, `showsGroupRow`, `explainsNoEligibleGroups`.
  Methods: `prepare()`, `submit()`. `extension CreateEventViewModel: EventDraftEditing {}`. Takes a
  `geocoder: any GeocodingService = MockGeocodingService()` behind a `PlaceResolver`: `submit()` first fills whichever
  half of the place is missing (a typed name is geocoded into the spot, so a "Gdansk" game lands near Gdansk; a bare
  pin is named after the spot, falling back to the coordinates as text, never blank; a typed name also overrides a
  spot the user never picked, the GPS proposal, so "Warsaw" lands in Warsaw, while a failed override keeps the
  proposal); `AppError.placeNotFound` (a name the geocoder cannot place while the draft has no spot at all), or
  `AppError.network` (the geocoder could not be asked), is reported to the `ErrorCenter` before anything is sent and
  the draft stays; a cancelled lookup reports nothing. `prepare()` keeps the position it read in the private
  `position`, the lookups' bias once the draft has no spot (`places.resolve(draft, near: position)`).
  `placeSuggestions(for:)` hands the form the geocoder's `suggestions(for:near:)`, biased to `draft.coordinate ??
  position` (both view models; `EventDraftEditing` requires it).
- `EditEventViewModel` (`lily/Features/Events/ViewModels/EditEventViewModel.swift`):
  `init(event:repository:geocoder:errorCenter:logger:tryAgainDelay:now:currencyCode:onChange:)`. State: `draft`,
  `isSubmitting`, `updatedEvent`; the private `originalDraft` is `EventDraft(editing: event, currencyCode:)` built
  once in `init`, and `draft` starts as its copy. Derived: `issues`, `hasChanges`, `canSubmit`, `isDone`,
  `earliestStart`, `capacityRange`, `lockedGroup` (the original's group), `showsGroupRow`. Method: `submit()`, which
  resolves the place through the same `PlaceResolver` inside its gate (an edit can clear the name), biased to the
  game's stored spot, so a failed geocode reaches the popup through the gate's report; `placeSuggestions(for:)` is
  biased to `draft.coordinate ?? original.location.coordinate`.
  `extension EditEventViewModel: EventDraftEditing {}`.
- `CreateEventViewModel.latestTime` and `EditEventViewModel.latestTime` are `EventDraft.latestTime(now: now())`,
  and their `earliestFinish` is `EventDraft.earliestFinish(now: now())`
  [`lily/Features/Events/ViewModels/CreateEventViewModel.swift:CreateEventViewModel.latestTime`,
  `lily/Features/Events/ViewModels/EditEventViewModel.swift:EditEventViewModel.latestTime`,
  `EditEventViewModel.earliestFinish`]; both view models' `issues` carry `.tooFarAhead` through the draft, so
  `canSubmit` is false past the window. `EditEventViewModel` judges its draft by
  `EventDraft.Rules.editing(participantCount:storedFinish:)` with the stored game's finish, so its `issues` carry
  `.endsTooFarBack` for a finish that is not the stored one and lies further back than the forms' window, and
  none for the stored finish of a game long begun
  [`lily/Features/Events/ViewModels/EditEventViewModel.swift:EditEventViewModel.issues`].
- Since 2026-12-25: `EventDetailViewModel.isGone`, `isGuest`, `followChanges()`, `readAgain(after:)`, `noteGone(by:)`;
  its `init` takes `changes: ChangeTracker`
  [`lily/Features/Events/ViewModels/EventDetailViewModel+Presence.swift:EventDetailViewModel`].
  `EventPeopleViewModel.isBusy`, `isGone`, `canRemove(_:)`, `remove(_:)`; its `init` takes `changes:` too, and
  `now: () -> Date = { .now }` after `tryAgainDelay`
  [`lily/Features/Events/ViewModels/EventPeopleViewModel.swift:EventPeopleViewModel`].
- `[lily/Features/Events/ViewModels/EventListViewModel+Paging.swift:OwnGamesPaging]`: `nonisolated
  struct OwnGamesPaging: Equatable, Sendable` (`nextCursor`, `pageOutFor: Int?`, `isLoadingMore` (derived),
  `owesNextPage`, `generation`, `ownWrites`, `startOver()`);
  `[lily/Features/Events/ViewModels/EventListViewModel+Paging.swift:EventListViewModel]`: `var hasMore: Bool`,
  `var totalCount: Int?`, `func loadMore() async`, `func loadMoreIfOwed() async`, `func noteOwnWrite(_:)`,
  `func startsAhead(_:) -> Bool`, `static func insertByStart(_:into:)`, `firstAnswer(near:)`, `settled(_:)`; the
  main file holds `var paging`.
  `[lily/Features/Events/ViewModels/EditEventViewModel.swift:EditEventViewModel.fixedStart]`: `var
  fixedStart: Date?`.

## Invariants

- Snapshot first (`EventListViewModel.init`): `events` starts from
  `snapshots.load([SportEvent].self, for: ListSnapshotKey(list: scope.snapshotList, userID:))`;
  `startedFromSnapshot = snapshot != nil`; `freshness` still reads "never loaded".
- `isInitialLoad = !startedFromSnapshot && !freshness.hasLoaded && !loadFailed` (`+Freshness`): a list that began
  from a snapshot, even an empty one, never shows the first load's empty wait (`ListState.loading`,
  `EventListScreenState.loading`: an invisible `LoadingSpace` since 2026-12-10, a spinner before).
- `keep(_:for:)` is the only writer of `events` that also saves its snapshot (`init` seeds `events` from the
  snapshot and `clear()` empties it without writing one): an answer is kept under the caller it was
  requested for, a local change (`replace`, `add`) under `identity.currentUserID`. In `performLoad` a signed-in
  caller's answer landing after they signed out is dropped; a guest's answer is kept. Since 2026-12-18 a
  signed-in caller's failure landing after they signed out is dropped too: see that date below.
- `load()`: dropped while `isLoading`; captures `loadGeneration` and, when `clear()` bumped it meanwhile, returns
  without touching `isLoading` or reloading; a success that left a `stalenessReason` (a change, sign-in or position
  landing mid-flight) reloads once at once.
- `loadIfStale()`: one `switch` on `freshness.decision(now:version:userID:position: requestPosition)`:
  `.waitAfterFailure` (`AppConfig.Lists.retryAfterFailure` = 10 s after a failure) and `.fresh` (within
  `AppConfig.Lists.staleAfter` = 60 s, same `changes.version`, same caller, same position) log and skip, `.stale(reason)`
  logs the reason and loads.
- Position: `requestPosition` is `userLocation` for `.upcoming` only. `loadIfStaleNearTheUser()` runs
  `HeadStart.give(AppConfig.Location.firstFixWait (1.5 s), sleep:, to: loadUserLocation, then: loadIfStale)` so
  the first answer is the one for the position. `loadUserLocation()` keeps the last fix on a miss and reloads when
  `positionReason != nil && !isLoading`; `refreshUserLocation()` first calls `locationService.forgetMissingFix()`.
- `awaitsAnswerForPosition = requestPosition != nil && !loadFailed && (!hasLoaded || positionReason != nil)`.
- `replace(_:)`: Explore updates the row in place and never takes a game it does not hold; `.joined` and `.group`
  re-insert by `startsAt` when `listsByStart` (`participates` and `startsAhead` / the same group id) or drop
  the row: Home's list holds the caller's games whose start is not past, the listing's own rule, so a change to
  a game that began takes it off the list and never puts it there. `add(_:)`: no-op
  for an id already held; Explore inserts an `isListed` game at index 0; start-order lists insert by start when
  `listsByStart`. Both then `changes.recordChange()` and `freshness.acknowledge(version:)`.
- `clear()`: `loadGeneration += 1`, `isLoading = false`, `events = []`, `startedFromSnapshot = false`,
  `freshness.reset()`; no snapshot is written.
- `updateFilter` is the one way views change `filter`, saving through `filterStore` every time;
  `filterPanelClosed()` records `.filterApplied` only when the filter differs from when the panel opened.
- The filter on the screen (2026-12-10). `filterLine` is `EventFilterLine(filter).text` while `filter.isActive`
  and `nil` otherwise, so the line speaks exactly while the button counts something
  ([Models](../Models/EGM.md)). `resetFilter()` is `clearFilter()` (the defaults, which still limit distance,
  saved through `filterStore` like every change) followed by one `.filterApplied` record (since 2026-12-13
  only while a filter is on: with none it returns at once, see that date at the end of this section): it is
  reached from the line on the screen (the section, since 2026-12-13) and not from the panel, so, like `showEverything()`, it reports itself, where a change
  made in the panel is reported when the panel closes. `narrowed(_:)` filters the list it is handed by
  `filter.matches(_:from: userLocation)` for a tournament or a group: the sports and the radius alone, judged
  from the same `userLocation` the games' distance is, so nothing is hidden by distance before the position is
  known. It holds nothing and loads nothing; the lists are their owners' (`ExploreTab` hands it Discover's
  groups and Explore's tournaments, `EventsMapView` the tournaments on the map)
  (`lily/Features/Events/ViewModels/EventListViewModel+Filter.swift:EventListViewModel.filterLine`,
  `EventListViewModel.resetFilter`, `EventListViewModel.narrowed(_:)`).
- Loader (`EventLoaderViewModel`): `phase` maps `state` case for case, `loading` to `.waiting`, `loaded` to
  `.arrived`, `notFound` to `.gone`, `failed` to `.failed`; `event` is the loaded event and `nil` in every other
  state. `load()` goes back to `.loading` only while no event is loaded, and a failed reload leaves a loaded
  event in place, so a reload of a loaded event stays `.arrived` while its request is out, when it answers and
  when it fails; only a reload that finds the event gone (`AppError.eventNotFound`) leaves it, for `.gone`. The
  screen's fade is keyed by the phase, so a detail on screen is not rebuilt by a read made again in place
  (2026-12-10)
  (`lily/Features/Events/ViewModels/EventLoaderViewModel.swift:EventLoaderViewModel.phase`,
  `EventLoaderViewModel.load`).
- People (`EventPeopleViewModel`): `hosting` is the listed participants with `isHost`; while there are none
  (before the list answers, or after a failed fetch) the event's own host stands in, one row built from
  `event.hostUserId` and `Tombstone.displayName(event.hostName, deleted: event.deleted)`, so the screen never
  hides who hosts; an event without a host id waits for the list. `going` is the listed participants who do
  not host. `load()` replaces `participants` and sets `hasLoaded` on an answer; a failure keeps the last list,
  leaves `hasLoaded` as it was, logs at warning and reaches the popup, and a cancellation is silent. `hasLoaded`
  never goes back to `false`, so the view's empty Going line is a fact, never a failure's silence, and the
  fade keyed by it runs once
  (`lily/Features/Events/ViewModels/EventPeopleViewModel.swift:EventPeopleViewModel.hosting`,
  `EventPeopleViewModel.load`).
- Detail write (`EventDetailViewModel.update`, `@discardableResult ... -> Bool`): one change at a time (`isBusy`,
  held exactly while the write settles); the write runs through
  `WriteGate.run(_:settling:_:)` with `what` = "<action> for event <id>" (one `TRY_AGAIN` repeated after
  `tryAgainDelay`, a cancellation silent, a refusal in `isParticipationRefusal` logged at warning (the 409s of
  `isParticipationConflict`: `.eventFull`, `.alreadyJoined`, `.notAParticipant`, `.hostCannotLeave`, `.tryAgain`,
  `.tryAgainLater`; the host's removal of the caller, `.eventRemoval(.removedByHost)`; and `.eventNotFound`, on
  which the screen closes), anything else at error, the failure
  reported unless the read-back found it landed); on success `apply` (→ `onChange`), log, `loadParticipants()`; it
  answers whether the change landed, and `join()` runs `pushOptIn.offerReminders()` after a landed update returned, so
  the offer never holds `isBusy` and a leave started during the prompt owns the flag to its own end.
- Detail read-back (`LostAnswer<SportEvent>`, `eventReadBack`): `.participationFailed` and `.network` leave the
  outcome unknown, every `isParticipationConflict` refusal is worth another look (the host's removal and a game
  that is gone leave nothing to read back); `repository.event(id:)` is applied
  before the popup and the roster reloads after every fresh event; an unknown outcome whose fresh event shows
  `participates == wantsToParticipate` reports nothing.
- Detail room seams (2026-11-15): a landed `join()` runs `syncRoomAfterJoin()` — `myGroups.reload()`, then the room
  fetched by the event's id is placed only when it answers with the membership and `event.participates` still holds
  (2026-11-23: a Leave that landed during the sync's awaits owns the room's exit), else a debug line and Mine's reload
  stands — before `pushOptIn.offerReminders()`; a landed `leave()` runs `myGroups.reload()` then, unless a Join
  landed meanwhile (`event.participates` re-checked, 2026-11-23), `myGroups.remove(id: event.id)`, so the room leaves
  Chats whatever the lagging by-user index still answers;
  `openChat()` needs `permissions.canOpenChat` and a free `isBusy` and runs, through its own `chatGate` (the
  two-argument `run`, no read-back; `.eventChatUnavailable` is its expected refusal, logged at warning, 2026-11-23),
  the shared `RoomChatOpener` (`lily/Features/Chat/Services/RoomChatOpener.swift`), which
  fetches `groupRepository.group(id: event.id)`, rethrows exactly the fetch's `.groupNotFound` as
  `.eventChatUnavailable` (the 404 means the backend holds no room, or a private room the caller is not in; group
  copy must not pop, and every other failure keeps its own) and places a member room into Mine only when Mine lacks it; the view model sets
  `openedRoom`, which the view pushes in place.
- `loadParticipants()` is a no-op for guests (`showsParticipants = identity.currentUserID != nil`);
  `recordViewed()` records once per instance; `canEdit = participation == .hosting`; `hostProfile` is `nil` for a
  guest, an unknown host, the caller themselves or a deleted host (`event.deleted == true` — a tombstone opens no
  profile, 2026-11-07). (The `hostProfile` clause describes a member the code no longer has: marked 2026-12-26.)
- The map's panel (2026-12-04): `panelAction` is `EventPanelAction(event:userID: identity.currentUserID, now:
  now())`, read from the same event, identity and clock as `participation`
  (`lily/Features/Events/ViewModels/EventDetailViewModel.swift:EventDetailViewModel.panelAction`). `show(_:)`
  replaces `event` with the list's copy only when the ids match, and never calls `onChange`: the change came from
  the list, so the list is not told about it; `accept(_:)` and every landed write still go through `apply`, which
  does call it. `show` does not look at `isBusy` and does not reload the roster
  (`lily/Features/Events/ViewModels/EventDetailViewModel.swift:EventDetailViewModel.show`).
- `canSubmit`: create `!isSubmitting && issues.isEmpty`; edit also `hasChanges`
  (`!draft.hasSameContent(as: originalDraft)`: equality but for the place bookkeeping `spotPickedOnMap` and
  `suggestedName`, which never reach the wire, so a suggestion picked and undone by hand leaves nothing to save; a
  Region change while the sheet is up reads an untouched draft as unchanged). `submit()` guards on it and drops a call
  in flight. The create's default start is `Calendar.current.nextFullHour(after: now() + defaultStartOffset)`, and its
  `CreateFlow` judges `.network` and `.eventCreationFailed` as the outcomes left unknown (an inline closure, like the
  group and tournament forms).
- Create runs through `CreateFlow<SportEvent>` keyed on `draft.clientId`: one `TRY_AGAIN` is repeated; after
  `.network` or `.eventCreationFailed` it looks the event up by that id and claims it when
  `hostUserId == identity.currentUserID`; after `.createIdReused` it sends the draft as `repository.update(id:
  clientId, draft)` and the answer is the created event; the update carries no group, so `accept(_:)` logs a
  warning when the answer's group differs from the draft's.
  The default start is `AppConfig.Events.Creation.defaultStartOffset` (24 h) ahead, rounded to the next full hour;
  `draft.group` is stamped with `lockedGroup`.
- `CreateEventViewModel.prepare()`: `eligibleGroups = groups.eligibleForEvents.map(\.ref)`, `belongsToGroups =
  !groups.communities.isEmpty`; the user's position is proposed as the spot only while `draft.coordinate == nil`,
  re-checked after the await.
- Edit uses `EventDraft.Rules.editing(participantCount:)`; the update runs through `WriteGate.run`, which repeats one
  `TRY_AGAIN`, keeps a cancelled sheet quiet and reports failures; the group cannot change.
- **2026-12-13, Reset with nothing on.** `resetFilter()` begins with `guard filter.isActive else { return }`:
  with no filter on there is nothing to reset or report. The section that carries Reset stays on screen while
  it fades and takes a second tap; before the guard that tap cleared the defaults again and recorded a second
  `.filterApplied` [`lily/Features/Events/ViewModels/EventListViewModel+Filter.swift:EventListViewModel.resetFilter`]. The
  filter's sheet session is still booked by `filterPanelOpened()` / `filterPanelClosed()`, now whoever opened
  the sheet: the toolbar's button or the section's words ([Views](../Views/EGM.md)).
- **2026-12-18, a failed read after a sign-out is told to nobody** (`EventListViewModel.performLoad`). After a
  failure that is no cancellation, `guard userID == nil || identity.currentUserID == userID`: a signed-in
  caller who is no longer the caller records no failure, raises no popup and logs one debug line under
  `.cache`. The list outlives the session, and Home's reads are no longer cancelled with the screen
  (`HomeLoads`, `docs/egm/lily/Features/Shell/Services/EGM.md`), so a read that failed after its caller
  signed out reported "no connection" on the landing and left the list marked failed for whoever came next.
  A guest's failure is still recorded and reported [`lily/Features/Events/ViewModels/EventListViewModel.swift:EventListViewModel.performLoad(near:)`].
- **2026-12-18, the room behind "Open chat" is for the caller who asked** (`EventDetailViewModel.openChat`).
  The view model no longer builds a `RoomChatOpener`; the one it is handed carries the place check, and
  `room(id:whenUnavailable:)` answers `nil` for a room fetched after the caller's session: nothing is placed
  in Mine, which is by then the next person's, and `openedRoom` stays `nil`. `groupRepository` stays for
  `syncRoomAfterJoin()` [`lily/Features/Events/ViewModels/EventDetailViewModel.swift:EventDetailViewModel.openChat()`,
  `lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.room(id:whenUnavailable:)`].
- **2026-12-19, a landed join is told once** (`EventDetailViewModel.join`). After `update` answered that the
  join landed, directly or by the read-back, and before the room sync and the reminder offer, the view model
  calls `joins?.noteJoinedGame(event.id)`: synchronously, once per landed join, with the game's id, never for a
  refusal, a failure or a leave. Without `joins` (the default) nothing is told. The
  composition root hands `premium.moments`, which counts the games towards Home's milestones
  ([Premium State](../../Premium/State/EGM.md)); what a join counts for is not this type's. Both callers of
  `join()` tell, the detail page and the map's panel, and a join again after a leave is told again under the
  same id, which is how the counter knows the game and counts it once
  [`lily/Features/Events/ViewModels/EventDetailViewModel.swift:EventDetailViewModel.join()`,
  `lily/App/AppDependencies+Events.swift:AppDependencies.makeEventDetailViewModel`].
- **2026-12-23, a create at the cap on upcoming events.** `CreateEventViewModel` hands its `CreateFlow`
  `isExpected: { $0 == .eventLimit }`
  [`lily/Features/Events/ViewModels/CreateEventViewModel.swift:CreateEventViewModel.init`]. A create answered
  `eventLimit` is reported to the popup, looks nothing up (the outcome is known), leaves `createdEvent` `nil`
  and the draft with its client id as typed, so the wizard stays open for another go, and `canSubmit` is true
  again once `isSubmitting` drops. An edit answered `eventLimit` reaches the popup through `EditEventViewModel`'s
  `WriteGate`, the form kept, like `capacityTooLow`.

- **2026-12-24, log levels.** `CreateEventViewModel`'s flow and `EditEventViewModel`'s gate name `.eventLimit`
  and every `.rateLimited` expected: their failure line is a warning, never an error
  [`lily/Features/Events/ViewModels/EditEventViewModel.swift:EditEventViewModel.init`,
  `lily/Features/Events/ViewModels/CreateEventViewModel.swift:CreateEventViewModel.init`].
  `isParticipationConflict` names `.tryAgainLater` beside `.tryAgain`; it and `isParticipationRefusal` stand in
  [`lily/Features/Events/Models/AppError+Participation.swift:AppError.isParticipationRefusal`].
  `EventPeopleViewModel`'s gate expects its removal refusals (`.eventRemoval`, `.notHost`, `.hostCannotLeave`,
  `.tryAgain`, `.tryAgainLater`) and `.eventNotFound`, which closes the page: each logs at warning
  [`lily/Features/Events/ViewModels/EventPeopleViewModel.swift:EventPeopleViewModel.init`].
- The detail follows the events tracker (2026-12-25). `followChanges()` runs for the tracker's version: the first
  version seen and every version the detail's own writes made (`acknowledgedVersion`) ask for nothing; any
  other reads the game again and, when it differs, the roster. A read that was cancelled leaves the version
  unacknowledged, so it is made again; a failed read is a warning and no popup.
- Gone. `AppError.eventNotFound` on any request of the detail (the game was cancelled, it is a private group's
  and the caller is out of the group, or it is withheld while its host is suspended and the caller is not in
  it) sets `isGone` once: the game's room leaves Mine, the tracker moves, the view dismisses. The read made for a change elsewhere shows no popup; a request
  the user asked for shows it as before. `EventPeopleViewModel.isGone` is the same for the roster page (its
  load's popup stands, the tracker tells the detail under it).
- `isGuest` (2026-12-25): the game's group is private and is not among Mine's communities, judged only once Mine has
  loaded (a member is never a guest on a first frame).
- The host's removal. `canRemove(_:)`: the caller hosts the game, the row is neither the host's nor
  the caller's, and `event.startsAt > now()`: the backend takes nobody out of a game that has begun. `remove(_:)`
  asks for the host and the person alone, so a row drawn before the start still sends and the refusal
  (`.eventRemoval(.gameBegan)`) says why; it is single flight, runs through `WriteGate` (one `TRY_AGAIN` repeated; refusals
  that are product states log at warning), drops the row and moves the tracker when it landed. `.network`,
  `.participationFailed` and the removal's refusals read the roster back first (`LostAnswer`): a list without
  the person means it landed and nothing is shown; otherwise the popup stands over a list that agrees.
- A paged scope's load reads the first page alone and replaces the list; `loadMore()` runs only with a
  cursor and no load in flight, appends by id (a repeat dropped, `.joined` rows by their start), follows empty pages
  that name a next one within `pageRequestsPerAsk` requests, drops an answer asked before a reload or under another
  user, and on a failure reports it and keeps the list and the cursor. An ask made while a load is out, or while
  a page asked for a list that was read again since is still out, is remembered (`paging.owesNextPage`, one
  debug line "The next page of scope <scope> waits for the read that is out") and made once by
  `loadMoreIfOwed()` when that load (`load()`'s end) or page settles: the row that asked is on screen already
  and gets no second `onAppear`. An ask made while this list's own page is out is that page's and is dropped.
  `totalCount` is `visibleEvents.count` once no cursor stands and `nil` while one does. A game the caller wrote
  within `ownWriteGrace` stands over an answer, a first page and a later one alike: one they are in that the
  answer lacks is put in while its start is not past (`startsAhead`: `startsAt >= now()`; the answer lacks a
  game that began on purpose), one they left is taken out. `noteOwnWrite(_:)` records such a write on a `.joined`
  list without changing its rows; the composition root calls it on Home's list for a write made on any
  screen. `clear()` starts
  the paging over. `EditEventViewModel`: `fixedStart` is the stored start once `original.startsAt <= now()`; `issues`,
  `hasChanges` and `submit()` judge and send the draft with that start; `.startsAtTooSoon` is dropped whenever the
  start is the stored one; `.overtaken(.eventBegan)` is an expected refusal (a warning).

## Side Effects

- Repository calls: `events(in:near:)`, `participants(eventId:)`, `join`, `leave`, `event(id:)` (refetch and
  `CreateFlow` lookup), `create(_:)`, `update(id:_:)`.
- Disk: `ListSnapshotStore.load` in `init` and `save` in `keep`; `EventFilterStore.save` on every filter change.
- `ChangeTracker.recordChange()` after `replace` and `add`; `ContentFreshness.recordSuccess` / `recordFailure` /
  `acknowledge` / `reset` bookkeeping.
- Location: `locationService.currentLocation()` (list and create), `forgetMissingFix()` on foregrounding.
- `ErrorCenter.report` on a failed load, a failed roster load, a participation failure not shown to have landed, and
  through `CreateFlow` and `WriteGate`.
- `InteractionRecorder.record`: `.filterApplied` (a panel session that changed the filter, `showEverything()`
  and, since 2026-12-10, `resetFilter()`), `.presentationChanged`, `.viewed`.
- Logging: `.events` (loads, join and leave outcomes, "Capacity reached", create, update, "stays in group" after a
  reused id), `.cache` (fresh, stale,
  retry and dropped-answer decisions, sibling invalidation), `.location` (fix available, changed, none; the place resolver's outcomes).
- Callbacks: `onChange(SportEvent)` (detail, edit), `onCreated(SportEvent)` (create);
  `pushOptIn.offerReminders()` after a join or a create.
- Sleep: `HeadStart` on the injected `Sleep` for at most `firstFixWait`; `LostRace` and `WriteGate` wait
  `tryAgainDelay` (400 ms) before their one retry.
- **2026-12-18.** `EventListViewModel` logs, at debug under `.cache`, `Events for scope <scope> failed for a
  caller who signed out; dropped`; nothing is recorded or reported for that failure
  [`lily/Features/Events/ViewModels/EventListViewModel.swift:EventListViewModel.performLoad(near:)`].
- **2026-12-19.** Callbacks: `joins?.noteJoinedGame(event.id)` after a landed join; in the app `PremiumMoments`,
  which writes the caller's record to the session's snapshots at every join it is told and may log a
  milestone under `.premium`. The view
  model itself logs nothing more
  [`lily/Features/Events/ViewModels/EventDetailViewModel.swift:EventDetailViewModel.join()`].
- **2026-12-23.** `Create failed for event <clientId>: eventLimit` is logged once at warning under `.events`
  (a refusal the screen expects); every other kept failure of a create stays one error line.
- 2026-12-25, log lines (category events): info "Event <id> read again after <occasion>: <count>", info "Event <id> is
  no longer there for the caller; closing its detail" / "... closing its list of people", warning "Could not
  read event <id> again after <occasion>: <error>", info "Removing <user> from event <id> succeeded: <count>".

## Verification

- Run: `./scripts/ci.sh unit` from the repository root (`lilyTests/Events/EventListViewModelTests.swift`,
  `EventListSnapshotTests.swift`, `EventListStalenessTests.swift`, `EventListPositionFirstTests.swift`,
  `EventListPositionStalenessTests.swift`, `EventListAddTests.swift`, `EventListChangeTests.swift`,
  `EventListFilteringTests.swift`, `EventDetailViewModelTests.swift`, `EventDetailCapacityTests.swift`,
  `EventDetailParticipantsTests.swift`, `EventDetailEditTests.swift`, `EventDetailPushOptInTests.swift`,
  `CreateEventViewModelTests.swift`, `CreateEventGroupTests.swift`, `CreateEventPushOptInTests.swift`,
  `EditEventViewModelTests.swift`, `EventDetailRoomTests.swift`, `EventLoaderViewModelTests.swift` (2026-11-15)).
  `panelAction` and `show` are pinned by `lilyTests/Events/EventPanelActionTests.swift` (`throughTheViewModel`,
  2026-12-04: the offer follows the event held, `show` hands nothing to `onChange`, and another event's copy is
  refused).
- The filter on the screen (2026-12-10): `lilyTests/Events/EventListNarrowingTests.swift`:
  `theChosenSportNarrowsTournamentsAndGroups`, `theRadiusNarrowsThemOnceThePositionIsKnown`,
  `theLineSpeaksOnlyWhileTheFilterNarrows` (`nil` at the defaults, "Football" with the sport chosen, `nil`
  again after `clearFilter()`) and `resetFromTheLineStoresTheDefaultsAndReportsItself` (a change in the panel
  records nothing until the panel closes; `resetFilter()` leaves the defaults in the view model and in the
  store and records one `.filterApplied`). On a simulator `lilyUITests/LilySmokeTests+Filter.swift`
  (`./scripts/ci.sh ui`) walks them: `testTheFilterLineSaysWhatIsOnAndResets`,
  `testTheFilterNarrowsGroupsAndTournamentsToo` and `testTheFilterSurvivesARelaunch`.
- The loader's phase (2026-12-10): `EventLoaderViewModelTests.thePhaseNamesEachState` (waiting with no event,
  gone, failed, arrived with the event) and `aReloadOfALoadedEventNeverLeavesTheArrivedPhase` (arrived while
  the reload's request is held, and after it).
- `EventPeopleViewModel`: `lilyTests/Events/EventPeopleViewModelTests.swift`
  (`aLoadSplitsHostingFromGoingAndMarksTheCallersRow`, `theEventsOwnHostStandsInUntilAFetchAnswers`,
  `aDeletedHostsFallbackRowWearsThePlaceholder`, `anEventWithoutAHostIdWaitsForTheList`).
- **2026-12-13.** `lilyTests/Events/EventListNarrowingTests.swift`: `resetWithNoFilterOnReportsNothing`.
- **2026-12-18.** `HomeLoadsTests.aReadThatFailsAfterItsCallerSignedOutIsToldToNobody`
  (`lilyTests/Shell/HomeLoadsTests.swift`: no popup, neither list marked failed, the debug line once per
  list, and the next caller reads for themselves); `AwaitedAnswerCallerTests.aRoomAnsweredAfterTheCallersSessionIsNotKept`
  and `aRoomAnsweredForTheCallerWhoAskedIsPlacedAndHandedBack` (`lilyTests/Navigation`) for the room opener
  the detail is handed; `lilyTests/Support/EventDetailHarness.swift` builds the detail with one.
  The merge gate of 2026-12-18.
- **2026-12-19.** The detail's harness hands the view model a `SpyGameJoinNoting`
  (`lilyTests/Support/EventDetailHarness.swift`, the spy in `lilyTests/Support/PremiumDoubles.swift`), and
  `EventDetailViewModelTests` pins the call in `join()`: `joinReplacesTheEventAndTellsTheList` (a landed join is
  told once, with the game's id) and `aRefusalStaysReportedEvenWhenTheCallerIsIn` (a refused join is told to
  nobody). What a join counts for is pinned with `PremiumMoments` (`lilyTests/Premium/PremiumMomentsTests.swift`).
  On a simulator `LilyPremiumTests.testTheTenthJoinedGameIsThankedOnHomeOnce` (`lilyUITests/LilyPremiumTests.swift`,
  `./scripts/ci.sh ui`, under `-mock-premium milestone`) joins a game from its detail and finds Home's card.
- **2026-12-23.** `lilyTests/Events/CreateEventOutcomeTests.theEventLimitReachesThePopupAndKeepsTheDraft`: the
  popup holds `.eventLimit`, no lookup is made, one warning line and no error line, the draft and its id are
  kept and the submit is live again. Passed in the hosted run of 5,789 tests the same day.
- **2026-12-23.** `EventDraftWindowTests.theCreateAndTheEditOfferTheSameLatestTime`.

- **2026-12-24.** `EditEventViewModelTests.theEventLimitOnAnEditReachesThePopupAsAWarning`,
  `aThrottledEditIsLoggedAsAWarning`; `CreateEventOutcomeTests.theHoursAllowanceReachesThePopupAsAWarningAndKeepsTheDraft`.
- 2026-12-25: `lilyTests/Events/EventDetailPresenceTests.swift`, `EventPeopleRemovalTests.swift`.
- `lilyTests/Events/EventListPagingTests.swift` (the pages, an ask that had to wait, the total),
  `EventListOwnWritesTests.swift` (what stands over a lagging answer, a first page and a later one, and a
  write told from another screen), `EditBegunEventTests.swift` (the kept start, and a new finish held to the
  window), `EventPeopleRemovalTests.swift` (no removal offered once the game began; the refusal's words);
  `lilyTests/App/AppDependenciesEventFactoryTests.swift` (a join and a create on any screen are noted by
  Home's list).

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `CreateEventViewModel` lost `belongsToGroups`, `showsGroupRow`, `explainsNoEligibleGroups` and its
  stored `errorCenter`; `EditEventViewModel` lost `showsGroupRow`. Neither `submit()` can fail on the place any
  more (`PlaceResolver.resolve` does not throw; `AppError.placeNotFound` is gone).
- Invariants: `issues` reads an observed counter that `submit()` moves when it finds the draft no longer passing,
  so a form whose start aged past the limit draws its hint and its button again
  [`lily/Features/Events/ViewModels/EditEventViewModel.swift:EditEventViewModel.issues`]. On
  `AppError.startMovesSpent` the edit puts the draft's start back to the stored one before the popup, so the next
  Save carries the other changes [`EditEventViewModel.swift:EditEventViewModel.submit`]. A join refused while the
  read-back shows the caller in still syncs the room into Mine, and a leave refused while it shows them out
  still reloads Mine and drops the room; the popup stays
  [`lily/Features/Events/ViewModels/EventDetailViewModel.swift:EventDetailViewModel.join`].
- Side Effects: debug "Update of event <id> held: the draft no longer passes (<n> issues)" and "Create held: ...";
  the start allowance logs at warning through the gate (`isExpected`).
- Verification: `lilyTests/Events/EditEventStartMovesTests.swift` (4), `EventDraftAgedStartTests.swift` (3),
  `EventDetailRoomTests.swift` (+3; written, not run).

### The follow-up after the merge, 2026-12-26 (part 11)

- `CreateEventViewModel` hands its `CreateFlow` the wire payload as the attempt's details
  (`details: CreateEventPayload(draft:)`), so a draft edited after an attempt nobody learned the outcome of is
  sent as an update [`lily/Features/Events/ViewModels/CreateEventViewModel.swift:CreateEventViewModel`].
  `CreateEventViewModel.init` and `EditEventViewModel.init` take `geocoder:` from their caller (no mock default).
