# Tournaments: ViewModels

Source: `lily/Features/Tournaments/ViewModels/`

## Overview

The four `@Observable final class` view models of the Tournaments feature, all without an isolation annotation and so
main-actor isolated under the app target's default. `TournamentListViewModel` drives every list (`.upcoming` for the
Explore carousel and Discover, `.mine` for Home, `.group(id)` for a group's segment) with snapshot seeding,
`ContentFreshness` rules, `ChangeTracker` bumps and a head start for the position; every answer it keeps is offered
to the detail preloader (2026-11-29). `TournamentDetailViewModel` (with
its `+Actions`, `+Entries`, `+Matches`, `+Standing` and `+Phase` files) owns the detail screen: it fetches by `destination.id`,
starts from the detail the session's `TournamentDetailCache` holds (2026-11-29) or else draws the
opener's preview until the fetch answers, derives permissions, and reads the detail back through `LostAnswer` after an
entry or match write whose outcome is unknown (entries also after the refusals a stale detail earns). `CreateTournamentViewModel` and `EditTournamentViewModel` are the `TournamentDraftEditing`
conformers ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) behind the draft sheets. Every dependency is a protocol
(`TournamentRepository`, `IdentityProvider`, `LocationService`, `ListSnapshotStore`, `Logging`, `PushOptIn`,
`GroupRepository`, `InteractionRecorder`, `TournamentDetailCache`, `TournamentDetailPreloading`) or a shared store
(`ChangeTracker`, `ErrorCenter`,
`MyGroupsStore`); the models they manipulate are in [`../Models/EGM.md`](../Models/EGM.md). None
of the nine files sends invites; the invite sheet is the shared one built by `AppDependencies`, and
`mayInvitePlayers(to:)` (2026-11-29) only gates the Your team card's invite button.

## Interface

- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.init]`:
  `init(scope: TournamentScope, repository: any TournamentRepository, identity: any IdentityProvider, locationService:
  any LocationService, changes: ChangeTracker, errorCenter: ErrorCenter, logger: any Logging, now: @escaping () -> Date =
  { .now }, sleep: @escaping Sleep = systemSleep, snapshots: any ListSnapshotStore = NoOpListSnapshotStore(),
  preloader: any TournamentDetailPreloading = NoOpTournamentDetailPreloader())` (`preloader` since 2026-11-29); seeds
  `tournaments` from `snapshots.load(...)` under `ListSnapshotKey(list: scope.snapshotList, userID:)`.
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.tournaments]`: state
  `scope`, `private(set) tournaments`, `private(set) isLoading`, `private(set) userLocation: Coordinate?`,
  `typeFilter: EventType?`, `reportsFailures` (false for the Explore carousel); computed `isInitialLoad`,
  `listState: ListState`, `loadFailed`, `visibleTournaments` (filtered by `typeFilter`); no `hasLoaded`, the screens
  judge by `isInitialLoad`, `listState` and `loadFailed`.
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.loadIfStale]`:
  `loadIfStale() async`, `load() async` (pull to refresh), `loadIfStaleNearTheUser() async` (position head start
  then `loadIfStale`), `loadUserLocation() async`, `replace(_ tournament:)`, `add(_ tournament:)`, `clear()`,
  `distanceText(for:) -> String?`; `start(from shown: TournamentListViewModel)` (2026-11-30), which a list built on
  a push calls once to open on what a list of the same scope already shows (Explore's carousel behind "See all").
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.init]`:
  `init(destination: TournamentDestination, repository:, groupRepository: any GroupRepository (since
  2026-12-18 `roomOpener: RoomChatOpener` in its place), myGroups:
  MyGroupsStore, identity:, changes: ChangeTracker, errorCenter: ErrorCenter,
  recorder: any InteractionRecorder, logger:, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, now: @escaping
  () -> Date = { .now }, pushOptIn: any PushOptIn = NoPushOptIn(), cache: any TournamentDetailCache =
  NoOpTournamentDetailCache(), onChange: @MainActor (Tournament) -> Void)` (`cache` since 2026-11-29); builds a
  `WriteGate(category: .tournaments, ..., isExpected: { $0.isTournamentRefusal })`.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.State]`:
  `enum State: Equatable { loading, previewing(Tournament), loaded(TournamentDetail), notFound, failed }`; state
  `destination`, `state` (a plain `var` since 2026-12-04, its setter the module's because `show(_:)` in the
  `+Standing` file writes it; `private(set)` before), `private(set)` `previewLoadFailed`, `isBusy`, `isGone`,
  `linkedMatchToShow: String?`,
  `openedRoom: SportGroup?` (plain `var`: the room whose chat the view pushes in place; SwiftUI clears it on Back,
  2026-11-15);
  computed `detail`, `preview`, `tournament`, `shownDetail`, `isPreviewing`, `name`.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Phase.swift:TournamentDetailViewModel.phase]`
  (2026-12-10, a file of its own so the main file stays under the length limit): `phase: LoadPhase`
  ([Changes](../../../Core/Changes/EGM.md)), what the detail and its entries list stand on without the
  tournament the state carries — `.loading` is `.waiting`, `.previewing` and `.loaded` are both `.arrived`,
  `.notFound` is `.gone` and `.failed` is `.failed`. Both screens' `arrivalFade(on:)` is keyed by it, so the
  fetch answering under the opener's copy is no new phase and the scroll view keeps its identity and its offset
  (`TournamentDetailPreviewTests.thePhaseMovesOnlyWhenTheScreenDrawsSomethingElse`).
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Standing.swift:TournamentDetailViewModel.permissions]`
  (2026-11-29, moved out of the main file unchanged so it keeps the loading alone): who the caller is to the
  tournament on screen (loaded, else the opener's copy) — `role: TournamentRole` (`.guest` while none is known),
  `participation: TournamentParticipation` (`.hidden` then), `permissions: TournamentPermissions` (with `chatEnabled:
  AppConfig.FeatureFlags.chat` and `context: destination.context`; `.none` then), `panelAction:
  TournamentPanelAction` (2026-12-04: what the Explore map's panel offers for this tournament,
  `TournamentPanelAction(tournament:userID: identity.currentUserID, now: now())`; `.none` while no tournament is
  known)
  [`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Standing.swift:TournamentDetailViewModel.panelAction`],
  `show(_ listed: Tournament)` (2026-12-04: takes the list's own newer copy of the tournament, for a surface that
  stays up over the list, the Explore map's panel; in this file because the main one was at SwiftLint's limits)
  [`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Standing.swift:TournamentDetailViewModel.show(_:)`],
  `reportTarget`, `winnerName`, `isSelf(_:)`.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.loadIfNeeded]`:
  `loadIfNeeded() async`, `@discardableResult load(reportingFailures: Bool = true, askedByReader: Bool = false)
  async -> Bool` (`false` only for a cancellation while still the current load; `askedByReader` is the pull and
  Try again, handed to the room's read, see [`EGM-Room.md`](EGM-Room.md)), `accept(_ detail:)`,
  `consumeLinkedMatch()`, and the shared write frame
  `@discardableResult perform(_ action: String, _ work: () async throws -> Void) async -> Bool` with its
  `perform(_ action: String, settling: (any Error) async -> Bool, _ work: () async throws -> Void) async -> Bool`
  overload and `performChat(_ action: String, _ work:) async` (2026-11-23: the same single-flight through `chatGate`,
  whose one expected refusal is `.tournamentChatUnavailable`, logged at warning — `isTournamentRefusal` feeds the
  entries refetch and stays untouched); `extension AppError { var isTournamentRefusal: Bool; var leavesTournamentWriteOutcomeUnknown: Bool }` is
  internal, the second shared by the `+Entries` and `+Matches` files; `repository`, `myGroups`, `identity`, `logger`
  and `pushOptIn` are internal `let`s for the `+Actions`, `+Entries` and `+Matches` files, `groupRepository`
  (`roomOpener` since 2026-12-18) for the
  `+Actions` file (`AppNavigation` left the dependencies 2026-11-15: the chat opens in place), and `now` joined the
  internal `let`s 2026-11-29 (`isRegistrationOpen` reads it in `+Entries`, `participation` and `permissions` in
  `+Standing`, which also reads `identity`); `errorCenter`, `cache` and `hasFreshAnswer` (both 2026-11-29),
  `onChange`, `recorder`, `gate`, `chatGate` and `changes` are private.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Actions.swift:TournamentDetailViewModel.openChat]`:
  `openChat() async` (guarded by `permissions.canOpenChat`, which is false `.fromChat`; runs through `performChat`,
  2026-11-23; the shared `RoomChatOpener` rethrows the room fetch's
  `.groupNotFound` — the room gone, or private and the caller not in it — as `.tournamentChatUnavailable`, so the
  popup names the tournament's chat, never a group; sets `openedRoom`),
  `cancel() async`: the actions shared by the menu and the in-body action row that write no entry and no match.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Entries.swift:TournamentDetailViewModel.join]`:
  `canJoin(_ entry:) -> Bool`, `mayInvitePlayers(to entry:) -> Bool` (2026-11-29), `join() async`,
  `@discardableResult createTeam(named:onEntered: () -> Void = {}) async -> Bool`,
  `joinTeam(_ entry:) async`, `leave() async`, `removeEntry(_ entry:) async`; the team management (2026-11-29):
  `myTeam: TournamentEntry?` (the caller's own team, `nil` on an individual tournament or before they entered),
  `isRegistrationOpen: Bool` (status and deadline against `now()`), `mayRemovePlayers(from entry:) -> Bool` and
  `mayManage(_ entry:) -> Bool` (two gates since the round's review pass, 2026-11-29),
  `@discardableResult addPlayer(named:to:onAdded: () -> Void = {}) async -> Bool` and
  `removePlayer(_ member:from entry:) async` (a teammate's removal
  through `repository.leave`; the caller's own exit stays `leave()`). The captaincy hand-over was removed
  2026-12-01 (the team's creator is its captain): `makeCaptain(_ member:in entry:) async` (2026-11-29) and its
  gate `mayMakeCaptain(_ member:in entry:) -> Bool` (earlier that day, for the row's "Make captain"; it had
  replaced `captainCandidates(in entry:) -> [EntryMember]` of 2026-11-30, the list behind the card's "Change
  captain" menu) are gone.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Matches.swift:TournamentDetailViewModel.report]`:
  `hasMatches`, `actions(for:) -> MatchActions`, `entryName(_:) -> String`, `start() async`, and the
  `@discardableResult ... async -> Bool` writes `report(_:scoreA:scoreB:)`, `confirm(_:)`, `dispute(_:)`,
  `walkover(_:winnerEntryID:)`, `schedule(_:_:)`.
- `[lily/Features/Tournaments/ViewModels/CreateTournamentViewModel.swift:CreateTournamentViewModel.init]`:
  `init(repository:, identity:, locationService:, geocoder: any GeocodingService = MockGeocodingService(),
  groups: MyGroupsStore, errorCenter: ErrorCenter, logger:, now: @escaping () -> Date =
  { .now }, pushOptIn:, lockedGroup: EventGroupRef? = nil, tryAgainDelay: Duration =
  AppConfig.API.tryAgainDelay, onCreated: @MainActor (TournamentDetail) -> Void)`; builds a `CreateFlow<TournamentDetail>` keyed on the draft's client id. State `draft`, `isSubmitting`,
  `created`, `eligibleGroups`, `belongsToGroups`, `hasLoadedGroups` (set by `prepare()`; the wizard's group page
  explains an empty list only after that) and `lockedGroup`, with `placeSuggestions(for:)` (the geocoder's places biased to
  the draft's spot, else the position `prepare()` read; slice 3, 2026-11-11); the `TournamentDraftEditing` members
  (`issues`, `canSubmit`, `isDone`, `earliestStart`, `proposedDeadline()`, `entriesRange`, `isLocked = false`,
  `allowsStructureChanges = true`, `showsGroupRow`, `explainsNoEligibleGroups`); `prepare() async`, `submit() async`.
- `[lily/Features/Tournaments/ViewModels/EditTournamentViewModel.swift:EditTournamentViewModel.init]`:
  `init(tournament: Tournament, repository:, errorCenter: ErrorCenter, logger:, tryAgainDelay:, now:, onChange: @MainActor
  (TournamentDetail) -> Void)`; `draft = TournamentDraft(editing:)`, `rules = .editing(entryCount:, isLocked:
  status != .registration)`, a `WriteGate` without `isExpected`. State `draft`, `isSubmitting`, `updated`; computed
  `hasChanges`, `canSubmit`, `isDone`, `isLocked = !rules.judgesSchedule`, `allowsStructureChanges = false`,
  `lockedGroup = original.group`, `showsGroupRow`; `submit() async`.
- **2026-12-23.** `CreateTournamentViewModel` and `EditTournamentViewModel` answer `latestStart`
  (`TournamentDraft.latestStart(now: now())`) and `deadlineRange` (`draft.deadlineRange(now:rules:)`, the
  creation rules for a create, the edit's own for an edit). `EditTournamentViewModel` builds its rules with
  `storedDeadline: tournament.registrationClosesAt`, so the tournament's own deadline is kept through an edit
  [`lily/Features/Tournaments/ViewModels/EditTournamentViewModel.swift:EditTournamentViewModel.init`].

- **2026-12-25** (review findings LE-01, XB-05, LE-03). `TournamentDetailViewModel.init` takes `stay: @escaping () ->
  Int = { 0 }`; `enteredCount: Int` (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Standing.swift:TournamentDetailViewModel.enteredCount`);
  `occasion: ReadStamp`, `loadIfNeeded() async` (moved, same signature), `acknowledgeNow()`
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Freshness.swift`); `acknowledged: ReadStamp?`
  replaces the acknowledged version; `AppError.isWorthAFreshDetail`, which stands with the other readings of a
  write's failure in the feature's models
  (`lily/Features/Tournaments/Models/AppError+TournamentWrites.swift:isWorthAFreshDetail`).
- **2026-12-26.**
  `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Matches.swift:TournamentDetailViewModel.correct]`:
  `@discardableResult func correct(_ match: TournamentMatch, _ correction: MatchCorrection) async -> Bool`.
  `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Entries.swift:TournamentDetailViewModel.addPlayer]`:
  `addPlayer(named:to:clientMemberID:onAdded:)`. `actions(for:)` passes the view model's `now()`.

- **2026-12-26, later (part 11, track t2).** `TournamentDetailViewModel.settleWhole(_:writing:landedWhen:)`: Start
  and Cancel through the gate with the entries' read-back, landed when the fresh status is `inProgress` /
  `cancelled` [`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Entries.swift:TournamentDetailViewModel.settleWhole`];
  `detailReadBack() async throws -> TournamentDetail`, the read every read-back makes, which routes
  `TOURNAMENT_NOT_FOUND` to `markGone()` (internal now) and rethrows
  [`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Actions.swift:TournamentDetailViewModel.detailReadBack`];
  `load` drops an answer or a 404 that lands after the caller changed
  [`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.load`].
  `EditTournamentViewModel` judges with `Rules.editing(..., storedStart:)`, so the stored start is kept wherever
  it lies, and its gate logs a tournament refusal or `CAPACITY_TOO_LOW` at warning; `CreateTournamentViewModel`'s
  flow logs `TOURNAMENT_LIMIT` at warning. New log lines: info "Tournament <id> is gone by the read after a
  write"; `LostAnswer`'s "Start for tournament <id> landed despite <error>; nothing to report" (and Cancel's).
  Pinned by `lilyTests/Tournaments/TournamentDetailWholeWriteTests.swift`, `TournamentDetailCallerTests.swift`,
  `TournamentDraftWindowTests.swift` (written, not run).

## Invariants

- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.init]`: a snapshot is
  a hint, never an answer: `freshness` stays `ContentFreshness.standard` after seeding, so the first `loadIfStale`
  still requests; `isInitialLoad` is `!startedFromSnapshot && !hasLoaded && !loadFailed`, false when any snapshot
  (even an empty one) was found.
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.start(from:)]`
  (2026-11-30): takes the shown list's `tournaments` and `userLocation` and sets `startedFromSnapshot`, only while
  this list `isInitialLoad` and the shown one has the same `scope`, is past its own initial load and has not
  failed; otherwise it changes nothing (a list with nothing to show, another scope's, or a list that already has an
  answer or a snapshot of its own). A hint for the first frame like a snapshot: `freshness` is untouched, so the
  first `loadIfStale` still requests, and nothing is saved to the snapshot store
  (`lilyTests/Tournaments/TournamentListViewModelTests.swift`, `aPushedListStartsFromWhatTheCarouselShows`).
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.keep]`: every list
  write goes through `keep(_:for:)`, which sets `tournaments` and saves the snapshot in one step; a load saves under
  the caller captured before the request, `replace`/`add` under the current caller; `clear()`, the guest `.mine`
  branch and `start(from:)` save nothing.
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.loadIfStale]`: a
  guest's `.mine` is answered empty with no request; otherwise one `switch` on
  `freshness.decision(now:version:userID:position: requestPosition)`: `.waitAfterFailure` (`AppConfig.Lists.retryAfterFailure`)
  and `.fresh` skip, `.stale(reason)` (never loaded, changed elsewhere, caller changed, older than
  `AppConfig.Lists.staleAfter`, or a position arrived or moved) loads.
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.load]`: single flight
  (`guard !isLoading`); the load generation is captured first and a `clear()` meanwhile disowns the answer without
  touching `isLoading`; after a successful answer a non-nil `stalenessReason` triggers a further `load()`, bounded
  because only a landing between request and answer makes a fresh answer stale;
  a signed-in caller's answer is dropped when `identity.currentUserID` changed in flight; cancellations are swallowed;
  other failures record a failure, log at error and reach `errorCenter` only when `reportsFailures` (since
  2026-12-18 not for a signed-in caller who signed out meanwhile: that failure is dropped, see that date
  below). Every answer
  that is kept — never a dropped or a failed one — is handed whole to `preloader.preload(_:)` right after `keep`
  (2026-11-29); what is fetched ahead is the preloader's rule
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)), and the call returns at once
  (`lilyTests/Tournaments/TournamentDetailCacheTests.swift`, `aListAnswerOffersItsTournamentsAndAGuestFetchesNothing`).
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.loadIfStaleNearTheUser]`:
  `HeadStart.give(AppConfig.Location.firstFixWait, ...)` lets `loadUserLocation` run up to 1.5 s before
  `loadIfStale`; only `.upcoming` sends the position, and a fix arriving later reloads once when no load is in flight.
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.belongs]`: scope
  membership mirrors the backend listing: `.upcoming` needs `isListed`, `.mine` needs organiser or entrant,
  `.group(id)` needs that group and not cancelled; `replace` updates, removes or inserts by start accordingly and
  `add` ignores a known id; both call `changes.recordChange()` then acknowledge the new version, so siblings reload
  and this list does not.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.initialState]`
  (2026-11-29; `.previewing(destination.preview)` or `.loading` before): the first frame is `.loaded(cached)` when
  `cache.detail(id: destination.id)` answers and its `tournament.lastChangedAt` is not older than the opener's copy
  (`>=`; no preview counts as `.distantPast`), so the whole screen draws at once with no preview phase; an older
  cached detail loses to the opener's copy (`.previewing`), and with neither the state is `.loading`. The same rule
  runs in `init` and again at the start of every `load()` that has no detail. The cache is a hint, never the truth:
  `acknowledgedVersion` starts `nil`, so `loadIfNeeded` still requests behind a cached first frame and the answer
  replaces it. The private `show(_ detail: TournamentDetail)` is the one place a fresh detail goes on screen (`load`
  with failures reported, `accept`):
  it sets `.loaded` and `hasFreshAnswer`, and stores the detail in the cache only for a signed-in caller — a guest's
  rosterless read is nobody's first frame (`lilyTests/Tournaments/TournamentDetailCacheTests.swift`).
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Standing.swift:TournamentDetailViewModel.show(_:)]`
  (2026-12-04), the internal `show(_ listed: Tournament)`: a copy of another tournament (`listed.id !=
  destination.id`) is ignored; while `.previewing` the preview becomes the copy; while `.loaded` the detail keeps
  its `entries`, `matches` and `standings` under the copy; `.loading`, `.notFound` and `.failed` are left alone.
  It never calls `onChange`, bumps no generation and writes no cache: the list is not told about a change that
  came from it (`lilyTests/Tournaments/TournamentPanelActionTests.swift`, `throughTheViewModel`).
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.load]`: every load,
  `accept` and `markGone` bumps
  `loadGeneration`, and an answer from an older generation is dropped. `loadIfNeeded` runs only when `!isGone` and
  (`detail == nil` or `acknowledgedVersion != changes.version`); it acknowledges the version before loading and
  restores the previous acknowledgement when `load()` answers `false` with the acknowledgement still its own, so a
  reload cancelled by a disappearance is asked again on return while a reported failure stays acknowledged.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.reportLoadFailure]`:
  a failed reload never blanks a loaded detail: with a preview `previewLoadFailed = true`, with nothing `state =
  .failed`, with a detail nothing changes; the error is reported in all three cases. `.tournamentNotFound` before
  the backend ever answered this screen is `.notFound`, the empty state; after a fresh answer (`hasFreshAnswer`, set
  by `show`) it also sets `isGone`, removes the room from `myGroups` and records a change;
  either way `markGone` removes the id from the cache (2026-11-29). A cached first frame is not a fresh answer: its
  first load's 404 is a stale opener's — the empty state, no dismissal, nothing told to the lists — and only a 404
  after the backend answered dismisses the screen as deleted (`detail != nil` decided this before 2026-11-29;
  `TournamentDetailCacheTests.aCachedFirstFramesNotFoundIsTheEmptyStateNotADeletion`).
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.accept]`: `accept`
  shows the detail (through `show`, so the cache follows every accepted answer), hands `detail.tournament` to
  `onChange` and acknowledges the tracker's version without recording a change; `noteRefreshFailure` (a failed refetch
  after a landed entry write) records a change and shows no popup.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.perform]`: one
  action at a time, signed-in only (`guard !isBusy, identity.currentUserID != nil`); the `WriteGate` repeats a
  `TRY_AGAIN` once after `AppConfig.API.tryAgainDelay`, stays quiet on cancellation, asks `settling` first (a landed
  write answers `true` with no popup), then logs refusals at warning and faults at error, and reports every other
  non-cancelled failure through the shared `ErrorCenter`.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:AppError.isTournamentRefusal]`: the expected
  refusals are `.tournamentNotFound`, `.registrationClosed`, `.tournamentFull`, `.alreadyEntered`, `.teamFull`,
  `.entryNotFound`, `.notOrganizer`, `.tournamentLocked`, `.notEnoughEntries`, `.notInMatch`, `.matchNotReady`,
  `.matchNotFound`, `.drawNotAllowed`, `.tournamentLimit`, `.tournamentMembershipLimit`, `.tryAgain`,
  `.termsRequired`; they are shown, never swallowed.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Entries.swift:TournamentDetailViewModel.settleEntry]`:
  entry writes answer an entry only, so `join`, `createTeam`, `joinTeam`, `leave`, `removeEntry` and the team
  management (`addPlayer`, `removePlayer`; 2026-11-29 — `makeCaptain` too until its removal 2026-12-01) refetch
  with `load(reportingFailures: false)` after an answer; a `.network` or `.tournamentActionFailed`
  (`leavesTournamentWriteOutcomeUnknown`), and every `isTournamentRefusal` except `.termsRequired` and `.tryAgain`, read the
  detail back through `LostAnswer<TournamentDetail>` (`repository.tournament(id:)` applied through `accept`); a lost
  answer whose fresh detail shows the intent (`hasEntered`, `!hasEntered`, the entry gone, the named player listed,
  the removed player out) counts as landed and reports
  nothing. `join`, `createTeam`, `joinTeam` and `leave` reload Mine when the write landed, because the backend moves
  the caller's room in the same transaction (the team-management writes move no room);
  `pushOptIn.offerReminders()` runs only after a landed enter, outside the gate; `createTeam` runs
  `onEntered` first, before the Mine reload and the offer, and answers whether the team exists, as `addPlayer` runs
  `onAdded` on a landed add and answers it. `leave` needs `myEntryId` and a caller, and drops the room from `myGroups` only for a
  non-organiser. `canJoin` needs `permissions.canJoinTeams`, a registered entry and a free seat; a full tournament is
  no bar. `mayInvitePlayers(to:)` is true only for the caller's own entry (`tournament.myEntryId == entry.id`) under
  `permissions.canInvite`, registered and not `isFull(teamSize:)` — the Your team card's "Invite players" gate,
  pinned by `TournamentDetailViewModelTests` (2026-11-29); `mayRemovePlayers(from:)` needs a registered entry, the
  tournament's status `.registration` and the caller its captain or the organiser — the deadline is no bar, as it
  is none to the backend's leave — and `mayManage(_:)` is that and `isRegistrationOpen`, the deadline included:
  add-by-name's window (the captaincy hand-over shared it until its removal 2026-12-01; one gate, `mayManage`, for
  adding, the hand-over and removal until the round's review pass, 2026-11-29; `TournamentTeamTests`,
  `removalOutlivesTheDeadlineWhileAddingDoesNot`, named `removalOutlivesTheDeadlineWhileAddingAndTheCaptaincyDoNot`
  before 2026-12-01).
  `mayMakeCaptain(_:in:)` (earlier on 2026-12-01: `mayManage(entry) && !member.isManual && member.deleted != true
  && !entry.isCaptain(member.userId)`, pinned by `theCaptaincyCanGoToARealTeammateOnly`; the same rule as the list
  `captainCandidates(in:)` of 2026-11-30, which it replaced, asked per member) was removed 2026-12-01 with the
  hand-over and its test: the view model moves no captaincy.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Matches.swift:TournamentDetailViewModel.writeMatch]`:
  only `.network` and `.tournamentActionFailed` (`leavesTournamentWriteOutcomeUnknown`, the same rule as the entry
  writes') leave a match write's outcome unknown and trigger `readBack`; a refusal propagates as the backend's word. `readBack` refetches the detail and asks `MatchWrite.landed(on:callerID:)`:
  a landed write returns the fresh detail and reports nothing; a write that did not land still accepts the fresh
  detail before the error goes on; a failed read leaves the screen untouched.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Matches.swift:TournamentDetailViewModel.schedule]`:
  `schedule` goes through `writeMatch` like every match write: the answered `TournamentMatch` takes its place in the
  loaded detail (`replacing(match:)`), and without a loaded detail the tournament is fetched back instead (a read
  that 404s or fails reports like every sibling write); the "scheduled" / "schedule cleared" info line is logged
  once after the write landed, directly or through the read-back.
  Every other match write and `start` replace the whole detail through `accept`.
- `[lily/Features/Tournaments/ViewModels/CreateTournamentViewModel.swift:CreateTournamentViewModel.submit]`:
  `canSubmit = !isSubmitting && issues.isEmpty` under `Rules.creation`; `isSubmitting` guards a second tap. The
  default start is `AppConfig.Tournaments.defaultStartOffset` ahead rounded to the next full hour; the position is
  proposed only while `draft.coordinate == nil` (re-checked after the await). `CreateFlow` repeats one `TRY_AGAIN`,
  treats `.network` and `.tournamentCreationFailed` as unknown, looks the draft's `clientId` up and counts the create
  as landed only when the caller organises it, and answers `.createIdReused` with `repository.update(id: clientId,
  draft)`; every kept failure is reported. `accept` compares the answered tournament's `format`, `teamSize`,
  `visibility` (only for a draft without a group, since `CreateTournamentPayload` leaves it out with a `groupId`) and
  `group?.id` with the draft and logs one warning per field that differs, because `UpdateTournamentPayload` carries none
  of them: the first tap's structure stands and the sheet still closes on the answer.
- `[lily/Features/Tournaments/ViewModels/EditTournamentViewModel.swift:EditTournamentViewModel.submit]`: `canSubmit =
  !isSubmitting && hasChanges && issues.isEmpty` with `hasChanges = draft != TournamentDraft(editing: original)`
  under `Rules.editing`; after the start the form is locked and structure never changes; the gate repeats one
  `TRY_AGAIN` and reports other failures.
- **2026-12-18, a failed read after a sign-out is told to nobody**
  [`lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel`]: after a failure that is no
  cancellation, a signed-in caller who is no longer the caller records no failure and reports nothing, with
  one debug line under `.cache`; a guest's failure is handled as before. The same rule and the same reason
  as the events list's (`docs/egm/lily/Features/Events/ViewModels/EGM.md`, same date): the list outlives the
  session and Home's reads are no longer cancelled with the screen.
- **2026-12-18, the room behind "Open chat" is for the caller who asked**
  [`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Actions.swift:TournamentDetailViewModel.openChat`]: the view
  model is handed its `RoomChatOpener` (`roomOpener`, an internal `let`) where it held `groupRepository` and
  built one. The opener carries the shell's place check and answers `nil` for a room fetched after the
  caller's session: nothing is placed in Mine and `openedRoom` stays `nil`
  [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.room(id:whenUnavailable:)`].

- **2026-12-24.** `CreateTournamentViewModel`'s flow names every `.rateLimited` expected (a warning line;
  `.tournamentLimit` stays an error line). `isTournamentRefusal` names `.tryAgainLater` beside `.tryAgain`, and
  `entryReadBack` looks again after neither (`asksForAnotherTry`)
  [`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Entries.swift:TournamentDetailViewModel.entryReadBack`].

- **2026-12-25.** `enteredCount` is the count of the loaded roster's registered entries when a detail is loaded and
  `permissions.showsEntries`, else the root's `entryCount` (0 with no tournament).
- **2026-12-25.** `loadIfNeeded()` reads when the tournament is not gone and nothing is loaded or acknowledged, or the
  acknowledged stamp is stale against `occasion` (`ReadStamp.staleness`): a change, another stay, or the lists'
  TTL. It acknowledges the occasion before the read and takes that back only when the read was cancelled while
  still its own; a reported failure stays acknowledged. `load()` stamps the detail it shows with the occasion
  it was asked at; `accept` and a gone tournament acknowledge the occasion of that moment. One debug line per
  re-read names the reason ("Tournament <id> is read again: <reason>").
- **2026-12-25.** A match write that fails with `leavesTournamentWriteOutcomeUnknown` or `isWorthAFreshDetail` reads
  the detail back; only an unknown outcome can be judged as landed; after a refusal the fresh detail is
  accepted and the refusal thrown on (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Matches.swift:TournamentDetailViewModel.writeMatch`,
  `.readBack`). `isWorthAFreshDetail` is `isTournamentRefusal` bar `.termsRequired` and the try-again answers,
  and is the entry writes' `isWorthAnotherLook` too.
- **2026-12-26.** `confirm(_:)` sends the match's own score and answers `false` without a request for a match that has
  none. `AppError.isTournamentRefusal` includes `.overtaken(.reportChanged)` and `.overtaken(.laterMatchPlayed)`: both
  are read back before they are reported and logged at warning. After the read-back, a confirmation's
  `.overtaken(.reportChanged)` whose named score still stands on the match is thrown on as `.tryAgain`
  (`restated(_:for:)`), which the gate repeats once; with another score on the match it reaches the popup and is not
  repeated. `correct` is a match write like the others: its lost answer is read off the match
  (`MatchWrite.correction`). `addPlayer` landed, after a lost answer, when the team holds
  `EntryMember.manualID(forClientMemberID:)`; the namesake count is gone.

- **2026-12-26.** `.tournamentRemoval` is a tournament refusal: logged at warning and shown in the popup
  (`isTournamentRefusal`); a team's and a hand-added player's name are read through `String.asName`
  [`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:AppError.isTournamentRefusal`,
  `lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Entries.swift:TournamentDetailViewModel`].
- **2026-12-26 (part 11).** `AppError.termsRequired` is removed (Laurel retired the refusal): the sentences above that
  name it are superseded. `isTournamentRefusal` does not list it and `isWorthAFreshDetail` is
  `isTournamentRefusal && !asksForAnotherTry`
  [`lily/Features/Tournaments/Models/AppError+TournamentWrites.swift:isWorthAFreshDetail`].

## Side Effects

- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.performLoad]`:
  `repository.tournaments(in:near:)`; `snapshots.load` in `init` and `snapshots.save` on every answer, `replace` and
  `add`; `preloader.preload(_:)` on every kept answer (2026-11-29; the requests it starts are its own);
  `locationService.currentLocation()` per appearance; a `HeadStart` task group sleeping
  `AppConfig.Location.firstFixWait`; `changes.recordChange()` after own changes; `errorCenter.report` on failure
  when `reportsFailures`. Logs: `.tournaments` info on a load ("Loaded N tournaments for scope ...; with position:
  ..."), error on failure, debug on cancellation; `.cache` debug for every skip, reload and invalidation reason.
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.load]`:
  `repository.tournament(id:)`, also as the read-back after a lost or refused entry write (one per failure);
  `cache.detail(id:)` in `init` and at the start of a load with no detail, `cache.store(_:)` for every fresh detail
  shown to a signed-in caller and `cache.remove(id:)` on a 404 (2026-11-29; in memory), with one `.cache` debug line
  per opened screen, from the first `loadIfNeeded()` (`announceOpening()`; never from `init`, which a destination
  closure runs on every re-render): "Tournament <id> opens on its cached detail" or "Tournament <id> opens with no
  cached detail to show";
  `recorder.record(.tournamentViewed(...))` once per instance; `myGroups.remove(id:)`
  and `changes.recordChange()` when the tournament is gone; `onChange(detail.tournament)` from `accept`;
  `errorCenter.report` on a reported failure. Logs under `.tournaments`: info on a 404, error on a failed load,
  warning on a failed refetch after a write, and `LostAnswer`'s "<action> for tournament <id> outcome unknown",
  "Reading back after", "landed despite", "Could not read back after".
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Actions.swift:TournamentDetailViewModel.openChat]`:
  `RoomChatOpener.room(id:whenUnavailable:)` (`lily/Features/Chat/Services/RoomChatOpener.swift`), which calls
  `groupRepository.group(id:)` with `.groupNotFound` rethrown as `.tournamentChatUnavailable` and `myGroups.add(room)`
  when a member, then `openedRoom = room` — the view's
  `navigationDestination(item:)` pushes the chat on the detail's own stack, so Back returns here; no `AppNavigation`
  mutation since 2026-11-15; `cancel` calls `repository.cancel(id:)` and logs "Tournament ... cancelled".
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Entries.swift:TournamentDetailViewModel.enter]`:
  `repository.join`, `joinTeam`, `leave` (also for a teammate's removal), `removeEntry` and `addMember`
  (2026-11-29; `makeCaptain` of the same day removed 2026-12-01); `myGroups.reload()`;
  `pushOptIn.offerReminders()`; info
  logs "joined as entry", "left (entry ...)", "entry ... removed", "player added to entry ...", "... removed from
  entry ..." ("entry ... captaincy moved" left with `makeCaptain` 2026-12-01).
- `[lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Matches.swift:TournamentDetailViewModel.report]`:
  `repository.start`, `report`, `confirm`, `dispute`, `walkover`, `schedule`, plus one extra
  `repository.tournament(id:)` read-back after an unknown outcome; info logs per match ("Match ... of tournament
  ...: result/confirmed/disputed/walkover/scheduled/schedule cleared"), "Tournament ... completed" once, and a
  warning when the read-back fails.
- `[lily/Features/Tournaments/ViewModels/CreateTournamentViewModel.swift:CreateTournamentViewModel.submit]`:
  `repository.create(draft)` through `CreateFlow` with a `repository.tournament(id: clientId)` lookup after an unknown
  outcome and `repository.update(id: clientId, draft)` after `.createIdReused`; `locationService.currentLocation()`
  from `prepare`; `onCreated(detail)` then `pushOptIn.offerReminders()`;
  `errorCenter.report` (the flow's `report` closure) on a kept failure. Logs through `CreateFlow`
  (`lily/Core/Networking/CreateFlow.swift`):
  `.tournaments` info "Tournament created ...", error "Create failed ..."; the view model's own logs are `.location`
  debug on the proposed position and `.tournaments` warning "Tournament <id> keeps its <field>; the draft named
  another" per structure field a reused-id update could not carry (`noteStructureKept`).
- `[lily/Features/Tournaments/ViewModels/EditTournamentViewModel.swift:EditTournamentViewModel.submit]`:
  `repository.update(id:_:)` through the gate; `onChange(detail)`; info log "Tournament ... updated (...)".
- `[lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel.init]`: the injected
  `ListSnapshotStore` is the only disk access in the directory; no UserDefaults, timers or notifications.
- **2026-12-18.** `TournamentListViewModel` logs, at debug under `.cache`, `Tournaments for scope <scope>
  failed for a caller who signed out; dropped`
  [`lily/Features/Tournaments/ViewModels/TournamentListViewModel.swift:TournamentListViewModel`].
- **2026-12-26.** Log lines (info, `.tournaments`): "Match <id> of tournament <id>: result corrected"; "Correct result
  landed for match … despite …; nothing to report". A refused correction or changed report: "<action> for tournament
  <id> failed: …" at warning.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Tournaments`,
  `CreateTournamentOutcomeTests`, `TournamentTeamTests` and `TournamentDetailCacheTests` (both 2026-11-29)
  included; the last pins the cached first frame, the newer preview winning, the removal of a gone tournament, a
  cached first frame's 404 as the empty state, the guest's read left out, and the list's offer to the preloader
  through `TournamentHarness`'s `cache:` and `preloader:` parameters). Since 2026-11-30
  `TournamentListViewModelTests.aPushedListStartsFromWhatTheCarouselShows` pins `start(from:)`
  (`TournamentTeamTests.theCaptaincyCanGoToARealTeammateOnly`, which pinned the hand-over's rule from the same
  day, was removed 2026-12-01 with `mayMakeCaptain(_:in:)`; `theCaptaincyMovesAndARemovedPlayerLeavesTheRoster`
  became `aRemovedPlayerLeavesTheRoster`). Since 2026-12-04
  `TournamentPanelActionTests.throughTheViewModel` pins `panelAction` (a listed tournament offers `.join`, the
  list's entered copy `.entered`) and `show(_:)` (the sink hears nothing, another tournament's copy is not
  taken, a loaded detail keeps its entries).
- **2026-12-18.** `HomeLoadsTests.aReadThatFailsAfterItsCallerSignedOutIsToldToNobody`
  (`lilyTests/Shell/HomeLoadsTests.swift`) for the list's dropped failure;
  `AwaitedAnswerCallerTests.aRoomAnsweredAfterTheCallersSessionIsNotKept` (`lilyTests/Navigation`) for the
  room opener; `lilyTests/Support/TournamentHarness.swift` builds the detail with one.
  The merge gate of 2026-12-18.
- **2026-12-23.** `TournamentDraftWindowTests.theCreateFormOffersTheWindow` and
  `theEditFormKeepsTheTournamentsOwnDeadline`.

- **2026-12-24.** `CreateTournamentAllowanceTests`.

- **2026-12-25.** `TournamentDetailPreviewTests.thePeopleCardCountsTheRootWhereNoRosterCameWithTheDetail`;
  `TournamentDetailFreshnessTests`; `TournamentDetailReturnHostedTests`;
  `TournamentDetailLostAnswerTests.aRefusalAStaleDetailEarnedShowsTheFreshOneBeforeItIsReported`,
  `aRefusalNoDetailExplainsIsReportedWithoutAReadBack`, `aRefusalWhoseReadBackFailsIsReportedAsItWas`.
- **2026-12-26** (compiled, not run). `TournamentDetailCorrectionTests` (10); `TournamentDetailMatchesTests` and
  `TournamentTeamTests` (adapted).
- **2026-12-26**: `lilyTests/Tournaments/TournamentRemovalTests.swift`, `lilyTests/Validation/NameRuleTests.swift`
  (`aTeamOrAPlayerNamedByNothingToSeeIsTooShort`).
- 2026-12-26 (part 11): `TournamentDetailLostAnswerTests.aRefusalNoDetailExplainsIsReportedWithoutAReadBack` (over `.tryAgain` alone); the two terms cases removed.

### The follow-up after the merge, 2026-12-26 (part 11)

- `CreateTournamentViewModel` hands its `CreateFlow` the wire payload as the attempt's details
  (`details: CreateTournamentPayload(draft:)`) and takes `geocoder:` from its caller (no mock default)
  [`lily/Features/Tournaments/ViewModels/CreateTournamentViewModel.swift:CreateTournamentViewModel`].

### The room of a started tournament

Its contract is a part of its own, [`EGM-Room.md`](EGM-Room.md): where the caller stands to the chat of a
tournament past registration, a player's leave and return, the organiser's removal, the organiser's list of the
players they took out and letting one back (`TournamentDetailViewModel+Room.swift`,
`TournamentDetailViewModel+RoomRemovals.swift`).
