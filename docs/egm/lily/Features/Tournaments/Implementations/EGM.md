# Tournaments: Implementations

Source: `lily/Features/Tournaments/Implementations/`

## Overview

The concrete types behind `TournamentRepository` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) and the shared
`InviteRepository` (`lily/Features/Groups/Interfaces/InviteRepository.swift`). `RemoteTournamentRepository` and
`RemoteTournamentInviteRepository` build `APIRequest`s on `AppConfig.API.Paths` and call
`client.send(request, failingWith:)`, remapping three backend codes (one on the tournament routes, two on the invite
routes). `MockTournamentRepository` (split over `+Entries`
and `+Matches`) and `MockTournamentInviteRepository` reproduce the backend's refusals in memory over five
`MockTournamentFixtures` tournaments (Kickers Cup, Tuesday Table Tennis, Padel Open, Moabit Badminton Open and, since
2026-11-29, Tempelhof Sevens; four before), store the caller as
`callerMarker` and swap in `identity.currentUserID` on the way out, and mirror every roster change into
`MockGroupRepository` rooms. Since 2026-11-29 the directory also holds the two types behind a detail's first frame
(`TournamentDetailCache` and `TournamentDetailPreloading`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md)):
`InMemoryTournamentDetailCache`, the session's bounded store of the details last seen, and
`TournamentDetailPreloader`, which fetches the caller's own open team tournaments ahead of the first open, each with
a no-op twin for a view model built without one. The classes carry no isolation annotation (main-actor under the app's
default); the fixtures enum is `nonisolated`. The directory holds no retry or read-back code: the one `TRY_AGAIN`
repeat and the refetch after an unknown outcome live in the view models' `WriteGate` and `CreateFlow`
([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `AppConfig.FeatureFlags.tournaments` is not referenced here.

## Interface

- `[lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository]`:
  `final class RemoteTournamentRepository: TournamentRepository`, `init(client: any APIClient)`; implements all
  sixteen protocol requirements (`addMember` 2026-11-29; seventeen until `makeCaptain` of the same day was removed
  2026-12-01), each as one `send(request, failingWith:)`. Private: `send(_:failingWith:)`,
  `static listRequest(for:near:)` (switches on `.group(id)`, `.upcoming`, `.mine`), `static scopeItems(for:)`
  (`scope` query item from `TournamentScope.wireName`, none when nil).
- `[lily/Features/Tournaments/Implementations/RemoteTournamentInviteRepository.swift:RemoteTournamentInviteRepository]`:
  `final class RemoteTournamentInviteRepository: InviteRepository`, `init(client: any APIClient)`;
  `candidates(groupID:)` and `invite(groupID:userID:)` bind the protocol's `groupID` label to a tournament id.
  `private extension AppError { var asTournamentInviteRefusal }` remaps `.alreadyEntered` to
  `.inviteeAlreadyEntered` and `.insufficientRole` to `.cannotInviteToTournament`.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository]`:
  `final class MockTournamentRepository: TournamentRepository`,
  `init(groups: MockGroupRepository, identity: any IdentityProvider, logger: any Logging,
  deletedFixtures: Bool = false, now: @escaping () -> Date = { .now })` (the flag maps every seeded detail through
  `MockTournamentFixtures.stampingDeletedPlayer`, 2026-11-07).
  State: `details: [String: TournamentDetail]` (seeded from `MockTournamentFixtures.make(now:)`), `entrySequence`,
  `invitedTournamentIDs`, `drafts: [String: TournamentDraft]`. Internal helpers shared with the extensions: `readable(_:)`, `requireCaller()`,
  `organized(_:)`, `store(_:)`, `resolved(_:)` (detail and tournament overloads), `isInRoom(_:)`, `static isOpen(_:)`
  (in registration or in progress), `openOrganizedCount`, `noteInvitee(of:)`, `invited(_:)`. Implements
  `tournaments(in:near:)`, `tournament(id:)`, `create(_:)`, `update(id:_:)`, `cancel(id:)` here.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Entries.swift:MockTournamentRepository.join(id:teamName:)]`:
  `join`, `joinTeam`, `addMember` (2026-11-29; `makeCaptain` of the same day removed 2026-12-01), `leave`,
  `removeEntry`; `openInRoomsCount`;
  private `requireManages(_:in:)`, `requireRoomSlot(_:)`, `requireEnterable`,
  `counting(_:entries:departed:)`, `enter(_:logging:)`, `depart(_:userIDs:logging:)`, `nextEntryID(in:)`.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Matches.swift:MockTournamentRepository.start(id:)]`:
  `start`, `report`, `confirm`, `dispute`, `walkover`, `schedule`; private `runningMatch`, `requireOrganizer`,
  `requireSideOrOrganizer`, `requireOpen`, `requireReportedByTheOtherSide`, `standsByCaller`, `repeatsResult`,
  `repeatsConfirm`, `repeatsWalkover`, `replayed`, `reportedBySide`, `settle(_:in:)`.
- `[lily/Features/Tournaments/Implementations/MockTournamentInviteRepository.swift:MockTournamentInviteRepository]`:
  `final class MockTournamentInviteRepository: InviteRepository`,
  `init(groups:tournaments:identity:logger:now:)`; an in-memory `MockInviteLedger` and a `MockInviteCandidatePool`;
  `candidates(groupID:)`, `invite(groupID:userID:)`; private `requireInviteRights(in:)`, `peopleIn(_:)`,
  `letBack(_:into:)` and `candidates(for:in:)` (the pool minus the tournament's people, built once per call by
  both public methods; for the organiser with the players they took out, `via: .tournament` and the
  tournament's name, by name among the rest).
- `[lily/Features/Tournaments/Implementations/InMemoryTournamentDetailCache.swift:InMemoryTournamentDetailCache]`
  (2026-11-29): `final class InMemoryTournamentDetailCache: TournamentDetailCache, SessionObserver`,
  `init(logger: any Logging, limit: Int = AppConfig.Tournaments.detailCacheLimit)`; `detail(id:)`, `store(_:)`,
  `remove(id:)`, `sessionDidEnd()`. Private state: `details: [String: TournamentDetail]` and `order: [String]`, the
  ids by recency of their last store, the oldest first. Same file: `final class NoOpTournamentDetailCache: TournamentDetailCache`,
  which answers `nil` and keeps nothing (the default of a `TournamentDetailViewModel` built without a cache:
  previews, tests).
- `[lily/Features/Tournaments/Implementations/TournamentDetailPreloader.swift:TournamentDetailPreloader]`
  (2026-11-29): `final class TournamentDetailPreloader: TournamentDetailPreloading, SessionObserver`,
  `init(repository: any TournamentRepository, cache: any TournamentDetailCache, identity: any IdentityProvider,
  logger: any Logging)`; `preload(_:)`, `sessionDidEnd()`. Private: `tasks: [String: Task<Void, Never>]` (the
  requests out, by tournament id), `needsDetail(_:)`, `fetch(_:for:)`. Same file: `final class
  NoOpTournamentDetailPreloader: TournamentDetailPreloading`, which fetches nothing (the default of a
  `TournamentListViewModel` built without a preloader).
- `[lily/Features/Tournaments/Implementations/MockTournamentFixtures.swift:MockTournamentFixtures]`:
  `nonisolated enum` with `kickersCupID`, `tableTennisID` (`ids` also lists `padelOpenID`, `badmintonOpenID` and
  `tempelhofSevensID`, declared in `+PadelOpen`, `+BadmintonOpen` and `+TempelhofSevens`; five ids in the order
  `make(now:)` returns them),
  `callerMarker = "mock-caller"`,
  `make(now:) -> [TournamentDetail]`, `kickersCup(now:organizerUserID:organizerName:)`,
  `deletedPlayer` ("Noor") and `stampingDeletedPlayer(_:)` (2026-11-07, `-mock-deleted-user`: in Tuesday Table Tennis
  the deleted player's member snapshot and their solo entry's name become the placeholder with the per-member
  `deleted: true` — the deletion job's stamps-pass shape; everything else untouched),
  `entryID(tournamentID:index:)`, `playerCount(of:)`, `coordinate(offset:)` (through `Coordinate.aroundMockCenter`,
  `lily/Core/Location/Models/Coordinate+MockOffset.swift`), the roster constants (`kickersTeams`,
  `tableTennisPlayers`) and the table-tennis script (`tableTennisResults`, `tableTennisReport`,
  `tableTennisDispute`, `tableTennisScheduledMatchID`, `tableTennisLocation`).
- `[lily/Features/Tournaments/Implementations/MockTournamentFixtures+PadelOpen.swift:MockTournamentFixtures.padelOpen(now:)]`:
  the `+PadelOpen` extension holds `padelOpenID`, `padelOpenPlayers` (Noor, Aiko, Sam, Tom), the private `padelOpenStartsInDays`
  (12) and `padelOpen(now:) -> TournamentDetail`.
- `[lily/Features/Tournaments/Implementations/MockTournamentFixtures+BadmintonOpen.swift:MockTournamentFixtures.badmintonOpen(now:)]`:
  the `+BadmintonOpen` extension (2026-11-15) holds `badmintonOpenID`, `badmintonOpenOrganizer` ("Ines") and
  `badmintonOpen(now:) -> TournamentDetail`, the no-entries fixture; its room starts with no chat rows and no
  `lastMessageId` (the round's review pass).
- `[lily/Features/Tournaments/Implementations/MockTournamentFixtures+TempelhofSevens.swift:MockTournamentFixtures.tempelhofSevens(now:)]`:
  the `+TempelhofSevens` extension (2026-11-29) holds `tempelhofSevensID` (`"mock-tournament-tempelhof-sevens"`),
  `tempelhofSevensOrganizer` ("Aiko"), `callerTeamName` ("Night Owls"), `callerTeammates` (Jonas, Dev, Ayşe, Sam, in
  joining order), `callerHandAddedTeammate` ("Kuba"), `sevensTeams` (Runway Rovers: Noor, Luca; Airfield Athletic:
  Ines, Tom; the captain first), the private day offsets and `tempelhofSevens(now:) -> TournamentDetail`; the private
  `callerTeam(seed:createdAt:)` builds the caller's entry. Entry ids take the code `TS` in `entryID(tournamentID:index:)`.
- `[lily/Features/Tournaments/Implementations/MockTournamentFixtures+Rooms.swift:MockTournamentFixtures.rooms(now:)]`:
  `rooms(now:) -> [SportGroup]`, `room(for:organizerName:memberCount:membership:lastMessageId:lastMessageAt:)`,
  `roster(for:now:) -> [GroupMember]`; private `callerMembership(in:)`.
- `[lily/Features/Tournaments/Implementations/MockTournamentFixtures.swift:MockTournamentFixtures.make(now:)]`: the
  five fixtures (four before 2026-11-29): Kickers Cup (football, single elimination, teams of 5, 4 of 8 entries,
  caller organises, hosted by
  the Kickers group, starts in 9 days, deadline in 7); Tuesday Table Tennis (round robin, `.inProgress`, 6 players
  including the caller, Marta organises, three results recorded, one report by Jonas, one dispute by Noor, match
  `r03p002` scheduled `AppConfig.Inbox.mockReminderLead` ahead); Padel Open (round robin, `.private`, Noor organises
  and plays, 4 of 8, starts in 12 days, no group); Moabit Badminton Open (badminton, single elimination, singles,
  0 of 8 — the no-entries empty state, reachable on any mock run — public, Ines organises, the caller not in it,
  starts in 11 days, deadline in 10, no group, its room empty; 2026-11-15); Tempelhof Sevens (football, round robin
  with draws allowed, public, teams of 7, 3 of 6 entries, in registration, Aiko organises and does not play, no
  group, created 5 days ago, starts in 13 days — the last of the five — deadline in 12, at "Tempelhofer Feld"; the
  caller captains the third-seeded "Night Owls", six of seven in: the caller, four teammates with accounts and
  "Kuba", stored `manual: true` under `manual#mock-kuba`, so add a player, remove and invite into the
  last seat are a tap away on a mock run; 2026-11-29 — make captain was among them until the hand-over's removal
  2026-12-01). Every date is `now` offset by a day or hour count times
  `TimeInterval.day`/`.hour` (`lily/Core/System/TimeInterval+Units.swift`).
- **2026-12-26.**
  `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Corrections.swift:MockTournamentRepository.correct]`;
  `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Membership.swift:MockTournamentRepository]`:
  `isThere(_:)`, `withdrawFromTournaments(ofGroup:)`; `withdrawCaller(from:logging:)` in `+Entries`;
  `requireOrganizer(of:)` and `replayed(_:_:_:)` in `+Matches` are internal for the corrections file.
  `MockTournamentInviteRepository`'s init takes `events:`. `InMemoryTournamentDetailCache` and
  `NoOpTournamentDetailCache` implement `removePrivate(hostedIn:)`.

## Invariants

- `[lily/Features/Tournaments/Implementations/InMemoryTournamentDetailCache.swift:InMemoryTournamentDetailCache.store(_:)]`
  (2026-11-29): at most `limit` details (`AppConfig.Tournaments.detailCacheLimit`, 30, by default); a store replaces
  the id's detail and makes it the newest, then the least recently stored are dropped until the count fits, each
  eviction logged — a read does not refresh an id's place. `remove(id:)` drops one; `sessionDidEnd()` empties both
  the details and the order, so one account's rosters never open for the next. In memory only: nothing survives the
  process
  (`lilyTests/Tournaments/TournamentDetailCacheTests.swift`, `theCacheKeepsTheNewestWithinItsLimitAndSweepsWithTheSession`).
- `[lily/Features/Tournaments/Implementations/TournamentDetailPreloader.swift:TournamentDetailPreloader.preload(_:)]`
  (2026-11-29): a guest (`identity.currentUserID == nil`) fetches nothing. Of the offered tournaments only those
  `needsDetail` passes are wanted — the caller's own open team tournaments (`isTeam && hasEntered &&
  !status.isOver`: in registration or in progress, which the backend caps per user under the cache's size; a
  finished or cancelled one is cached when it is first opened, never fetched ahead) for which the cache holds
  nothing, or a copy whose `tournament.lastChangedAt` is older than the list's (`<`) — and only the first
  `AppConfig.Tournaments.detailPreloadLimit` (5) of them per call; an id whose request is still out is skipped, so
  no id is fetched twice at a time. Each request is one `repository.tournament(id:)`; its answer is stored only when
  the task was not cancelled, the caller is still the one captured at `preload` (an answer for a caller who signed
  out meanwhile is dropped) and the cache holds nothing newer by `lastChangedAt` (`>`: the detail screen may have
  stored a write's answer while this one was out; the older answer is dropped and logged). The id leaves `tasks`
  when its request ends, except a request the session's end cancelled, which leaves the table alone — it was
  emptied then, and the next session may hold the id already. A failure is logged and
  forgotten — no retry, no popup, nothing reported: the detail screen loads for itself when it opens.
  `sessionDidEnd()` cancels every request still out and forgets them; the cache sweeps itself
  (`TournamentDetailCacheTests.thePreloaderFetchesTheCallersTeamTournamentsOnce`,
  `thePreloaderSkipsFinishedTournamentsAndNeverOverwritesANewerDetail`,
  `aListAnswerOffersItsTournamentsAndAGuestFetchesNothing`).
- `[lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.send(_:failingWith:)]`:
  exactly one `client.send` per call; `AppError.membershipLimitReached` is rethrown as
  `AppError.tournamentMembershipLimit` on every tournament route; everything else propagates unchanged.
- `[lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.create(_:)]`:
  a draft without a coordinate fails before the network (`CreateTournamentPayload(draft:)` nil throws
  `.tournamentCreationFailed`; `UpdateTournamentPayload(draft:)` nil throws `.tournamentUpdateFailed`).
- `[lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.listRequest(for:near:)]`:
  the position goes out only for `.upcoming`; `.mine` sends `scope=mine` without it; `.group` uses the group route
  with no query. `leave` answers nil on an empty body (`OptionalBody<TournamentEntry>`), the entry having emptied.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.readable(_:)]`:
  read rule: an unknown id throws `.tournamentNotFound`; a non-public tournament is readable only when the caller is
  in its room (`isInRoom`), a member of the hosting group, or in `invitedTournamentIDs`; otherwise the same
  `.tournamentNotFound`. Reads stay anonymous; `requireCaller()` throws `.sessionExpired` on every write except
  `create`.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.organized(_:)]`:
  `update`, `cancel`, `removeEntry` and `start` check caller, then readability, then
  `tournament.isOrganized(by: MockTournamentFixtures.callerMarker)` (`.notOrganizer`); every organiser test in the mock
  (`openOrganizedCount`, `isInRoom`, `leave`, the match writes' `requireOrganizer(of:)` and `requireSideOrOrganizer`,
  the rooms' `callerMembership` and `roster`) is that one model rule over the marker.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.create(_:)]`:
  idempotent by `draft.clientId` (an existing id replays the stored tournament when the draft equals the stored one,
  `drafts`, and is `.createIdReused` when it differs; `update` stores the new draft); refusals in order: no coordinate or
  `maxEntries` below `AppConfig.Tournaments.minEntries(for:)` (`.tournamentCreationFailed`), a group that is unknown
  or neither public nor joined (`.groupNotFound`, `hostingGroup(for:)`), then the organiser's cap: `openOrganizedCount`
  (stored tournaments organised by `callerMarker` whose status `isOpen`) at `AppConfig.Tournaments.maxOrganizedOpen`
  refuses with `.tournamentLimit`, never a replay, which answered first; then `GroupAccess.canCreateEvents` false
  (`.insufficientRole`), the order Laurel judges them in (`groupFor`, `requireOrganizerSlot`, the role inside the
  write's transaction).
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.tournament(id:)]`:
  the read rule, then a caller with no user (`identity.currentUserID == nil`) gets the root alone (`entries`, `matches`
  and `standings` empty, `myEntryId` nil), as Laurel answers a guest; a signed-in caller gets the resolved detail.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.update(id:_:)]`:
  after registration, `startsAt`, `registrationClosesAt`, `resolvedAllowsDraws` and `maxEntries` must be unchanged
  (`.tournamentLocked`); then the format floor (`.tournamentUpdateFailed`); then `maxEntries >= entryCount`
  (`.capacityTooLow`). `cancel` refuses `.completed` (`.tournamentLocked`) and replays `.cancelled` unchanged.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.tournaments(in:near:)]`:
  `.upcoming` is `isListed && startsAt >= now()`, nearest first then by start (by start alone without a position);
  `.mine` ranks in-progress, then registration, then the rest (finished by last change descending, others by start);
  `.group` drops cancelled and sorts by start.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.resolved(_:)]`:
  stored rows hold `callerMarker` for the caller; every answer swaps it for `identity.currentUserID` and recomputes
  `myEntryId` from the roster (nil when signed out), so one fixture set serves any mock sign-in.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Entries.swift:MockTournamentRepository.join(id:teamName:)]`:
  refusal order: `.sessionExpired`, read rule, for a team a `TeamNameIssue` (`.tournamentActionFailed`; Laurel
  validates the body before counting rooms), the caller's cap (`requireRoomSlot`: a caller already in this room is
  let through; otherwise `openInRoomsCount`, the stored tournaments the caller is in whose status `isOpen`, at
  `AppConfig.Tournaments.maxPerUser` refuses with `.tournamentMembershipLimit`), `.registrationClosed`,
  `.alreadyEntered`, `.tournamentFull`. `joinTeam`: the
  caller's cap, `.entryNotFound`, `.alreadyEntered` (same entry), `.teamFull`, then the tournament's own refusals. `leave`: only the player, their captain or the organiser
  (`.insufficientRole`), only during registration (`.registrationClosed`), target must be in the entry
  (`.entryNotFound`). A hand-added leaver (`isManual`) has no room row: the entry shrinks, and nobody departs the
  room and `channelEpoch` stays (2026-11-29, as Laurel does;
  `lilyTests/Tournaments/MockTempelhofSevensTests.swift`, `aHandAddedPlayerIsNoRoomMember`).
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Entries.swift:MockTournamentRepository.addMember(id:entryID:name:)]`
  (2026-11-29): refusal order as the backend's transaction reads it: `.sessionExpired`, the read rule, a
  `TeamNameIssue` in the trimmed name (`.tournamentActionFailed`; Laurel validates the body first), `.entryNotFound`,
  `requireManages` (the entry's captain or the organiser by the marker, `.insufficientRole`), `.teamFull`, then
  `.registrationClosed` once registration is not open — `tournament.isRegistrationOpen(now: now())`, the status and
  the deadline (the status alone until the round's review pass later on 2026-11-29); the member is stored as
  `manual#mock-<n>` with `manual: true`, and no room moves — a hand-added player has no account. `makeCaptain`
  (2026-11-29: `.sessionExpired`, the read rule, `.entryNotFound`, `requireManages`, a target not in the entry or
  hand-added refused as `.entryNotFound`, a closed window as `.registrationClosed`, the entry stored through
  `transferringCaptain(to:)`) was removed 2026-12-01 with the captaincy hand-over: the mock moves a captaincy only
  on a captain's leave, through `TournamentEntry.removing(userID:)`, and `requireManages` serves `addMember` alone.
  `leave` keeps the status alone: a removal outlives the deadline until the tournament starts.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Entries.swift:MockTournamentRepository.counting(_:entries:departed:)]`:
  `channelEpoch` increments only when someone other than the organiser departs — a player with an account, never
  a hand-added one (`leave` passes `departed: false` for them, 2026-11-29); new entry ids are
  `entryID(tournamentID:, index: 100 + entrySequence)` and the new seed is the current maximum plus one.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Matches.swift:MockTournamentRepository.start(id:)]`:
  a start on `.inProgress` replays the detail; any other non-registration status is `.tournamentLocked`;
  `!canStart` is `.notEnoughEntries`.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Matches.swift:MockTournamentRepository.runningMatch(_:_:)]`:
  match writes check `.sessionExpired`, the read rule, `status != .inProgress` (`.matchNotReady`), the match id
  (`.matchNotFound`), then side-or-organiser (`.notInMatch`) for report, confirm and dispute, or organiser
  (`.notOrganizer`) for walkover and schedule.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Matches.swift:MockTournamentRepository.report(id:matchID:scoreA:scoreB:)]`:
  scores must sit in `AppConfig.Tournaments.scoreRange` before any lookup (`.tournamentActionFailed`); an equal
  score without `permitsDraws` is `.drawNotAllowed`; `!isReadyForResult` is `.matchNotReady`. The organiser records;
  a player answering the other side's identical reported score confirms instead of re-reporting.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository+Matches.swift:MockTournamentRepository.standsByCaller(_:as:)]`:
  a result, confirmation or walkover that already stands by the caller's hand answers the current detail with no
  write; a dispute is never a repeat. `confirm` and `dispute` need `.reported` by the other side (`.matchNotReady`);
  a walkover's winner must be in the match (`.tournamentActionFailed`); `schedule` refuses a decided match
  (`.matchNotReady`).
- `[lily/Features/Tournaments/Implementations/MockTournamentInviteRepository.swift:MockTournamentInviteRepository.requireInviteRights(in:)]`:
  `.sessionExpired`, the read rule, not in the room (`.cannotInviteToTournament`), registration closed
  (`.registrationClosed`); inviting an entrant, the organiser or oneself is `.inviteeAlreadyEntered`; the
  tournament's own room is excluded from the candidate pool.
- `[lily/Features/Tournaments/Implementations/MockTournamentFixtures+Rooms.swift:MockTournamentFixtures.room(for:organizerName:memberCount:membership:lastMessageId:lastMessageAt:)]`:
  a room shares the tournament's id, has `maxMembers = maxEntries * teamSize + 1`, `kind: .tournament`, and members
  can neither create events nor invite; the caller owns the Kickers Cup room, is a member of the table-tennis room
  and has no membership in the Padel Open room, which is `.private` and unreadable until `noteInvitee(of:)` admits
  the caller, nor in the Badminton Open room, which is public, readable and empty — no rows, no `lastMessageId`
  (`MockChatFixtures.lastMessageID(for:)` answers nil for a row-less room; 2026-11-15); the caller is a member of
  the Tempelhof Sevens room through their entry (2026-11-29). A room's `memberCount` is `playerCount(of:)`: every
  player with an account once, plus the organiser when they do not play, and never a hand-added player;
  `roster(for:now:)` leaves hand-added players out the same way (both 2026-11-29: no account, no room row) — the
  Sevens room counts 10, nine players with accounts and Aiko (`MockTempelhofSevensTests`).
- **2026-12-23, the window.** `MockTournamentRepository.create` refuses a new draft whose start or deadline lies
  outside `InstantWindow.backend` around `now()` with `.tournamentCreationFailed`; `update`, while the
  tournament is in registration, the same with `.tournamentUpdateFailed`, a deadline sent back as stored (at the
  second) kept wherever it lies (narrowed 2026-12-24, the entry below: only one stored from 2020 to 2100); after the start nothing is asked of the times, which must repeat the stored
  ones (`.tournamentLocked` otherwise, as before)
  [`lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.hasTimesInWindow`].
  `schedule` refuses a new time outside the window with `.tournamentActionFailed` and keeps the match's own
  time sent back as stored; a clear sends none and passes
  [`lily/Features/Tournaments/Implementations/MockTournamentRepository+Matches.swift:MockTournamentRepository.schedule`].
  Each error is the route's fallback, what the backend's bare `VALIDATION_FAILED` becomes; a refused write
  stores nothing.

- **2026-12-24, the kept range and the order of a create (narrows the entries of 2026-12-23).**
  `MockTournamentRepository.create` judges the coordinate, the format's floor and the window before it looks
  for a replay, as Laurel's `TournamentRules.requireSchedule` runs before any read
  [`lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.create`].
  A deadline or a match time sent back as stored is kept only when the stored one lies from 2020 to 2100
  (`InstantWindow.isKept`), in `update` and in `schedule` alike.

- **2026-12-24, the last polish.** `MockTournamentRepository.create` and an open `update` refuse, with their route's fallback, a start that
  is not after now and a deadline that is not before the start, before they ask the window
  [`lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.hasTimesInWindow`].
- **2026-12-26.** Remote: `confirm` posts `MatchResultPayload` and rethrows `.tryAgain` as
  `.overtaken(.reportChanged)`; `correct` puts `MatchCorrectionPayload` to `.../correction`; `addMember` posts
  `ManualMemberPayload(name:clientMemberId:)`; a tournament invite's `USER_NOT_FOUND` is `asInviteRefusal`. Mock:
  `confirm` refuses a score out of range (`.tournamentActionFailed`) first, answers a repeat only when the caller's
  confirmed score is the one named, and refuses a named score that is not the standing report
  (`.overtaken(.reportChanged)`, nothing written). `correct` refuses in Laurel's order: a score out of range, no
  caller, unreadable, `.notOrganizer`, a tournament that takes no corrections (`.matchNotReady`), `.matchNotFound`, a
  match without an entered result (`.matchNotReady`: a bye, a report, an open match), a walkover for nobody of the
  match (`.tournamentActionFailed`), `.drawNotAllowed`; the standing result answers the detail without a write;
  another winner with a next match that is not `pending` or `scheduled` is `.overtaken(.laterMatchPlayed)`; otherwise
  `TournamentDetail.correcting`. `addMember` stores the member as `EntryMember.manualID(forClientMemberID:)` and
  answers a team that holds it as it stands, before the team's room and the window are asked. A private tournament
  hosted in a group is there for the group's members and invited guests (`isThere`); the caller's leave of a private
  group cancels the open ones they organise, withdraws their entry while registration is open and shuts the rooms. A
  tournament invite refuses reach, then an entry, then registration, then the hosting group's ban (`.cannotInvite`;
  `.tournamentRemoval(.inviteeOut)` since the merge of the two tracks, same date: see below).

- **2026-12-26** (a removal said as one). `RemoteTournamentRepository.join` reads `403 BANNED` as
  `.tournamentRemoval(.byOrganizer)` and `joinTeam` as `.tournamentRemoval(.fromTeam)`; every other route keeps
  `.bannedFromGroup` [`lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.join(id:teamName:)`,
  `lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.joinTeam(id:entryID:)`].
  `RemoteTournamentInviteRepository.invite` reads `409 CANNOT_INVITE` as `.tournamentRemoval(.inviteeOut)`
  [`lily/Features/Tournaments/Implementations/RemoteTournamentInviteRepository.swift:RemoteTournamentInviteRepository.invite(groupID:userID:)`].
- **2026-12-26.** The mock mirrors Laurel: the organiser's removal of a player or of a whole entry is remembered on
  the tournament (`removedFromTournament`) and answered first on `join` (`.byOrganizer`) and `joinTeam`
  (`.fromTeam`), before the caller's cap, the team's refusals and the window; a captain's removal is remembered
  on the entry (`removedFromEntry`) and bars that team alone; the organiser's own account, a hand-added player
  and one who leaves by themselves are never marked. A player's invite of somebody the organiser took out is
  `.tournamentRemoval(.inviteeOut)`; the organiser's own invite lifts the mark and logs one info line, and
  reaches a removed player whatever else the two share (the acquaintance rule is skipped for that pair alone,
  as Laurel skips it; anybody else's invite of a stranger stays `.overtaken(.personOutOfReach)`);
  `removedUserIDs(from:)` lists the marked players by id
  [`lily/Features/Tournaments/Implementations/MockTournamentRepository+Entries.swift:MockTournamentRepository.join(id:teamName:)`,
  `lily/Features/Tournaments/Implementations/MockTournamentRepository+Entries.swift:MockTournamentRepository.admitsInvite(of:into:)`,
  `lily/Features/Tournaments/Implementations/MockTournamentInviteRepository.swift:MockTournamentInviteRepository.invite(groupID:userID:)`].
- **2026-12-26** (the two tracks merged). `409 CANNOT_INVITE` on a tournament's invite is ONE refusal,
  `.tournamentRemoval(.inviteeOut)`, in the remote repository and in the mock: Laurel answers the code for somebody
  the private hosting group banned (`requireNotBanned`) and, after it, for a player's invite of somebody the
  organiser took out (`letBackOrRefuse`), and tells the two apart for nobody. The mock judges both in that order in
  one place, after reach, entry and registration; the organiser's invite lifts a removal, never a group's ban
  [`lily/Features/Tournaments/Implementations/MockTournamentRepository+Entries.swift:MockTournamentRepository.admitsInvite(of:into:)`,
  `lily/Features/Tournaments/Implementations/MockTournamentRepository+Membership.swift:MockTournamentRepository.isBannedByHostingGroup(_:of:)`].
  `asTournamentInviteRefusal` also hands `USER_NOT_FOUND` on to `asInviteRefusal` (`.overtaken(.personOutOfReach)`).
  `MockTournamentRepository.leave` marks a removal (`noteRemoval`) before `take` moves the roster; `addMember`
  names the hand-added player through `String.asName` under the add's own id.
- **2026-12-26.** A team's name, a hand-added player's name and a match's place are read through `String.asName` in
  the mock as in the drafts [`lily/Features/Tournaments/Implementations/MockTournamentRepository+Entries.swift:MockTournamentRepository.join(id:teamName:)`].

## Side Effects

- `RemoteTournamentRepository` routes (`AppConfig.API.Paths`, literal paths as read in `lily/Config`), each cited
  `[lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.<method>]`:

| Method | Request | Body | Answer | Fallback `AppError` |
| --- | --- | --- | --- | --- |
| `tournaments(in:near:)` | GET `/api/tournaments?scope=upcoming[&lat&lon]`, `?scope=mine`, or `/api/groups/{id}/tournaments` | none | `Page<Tournament>` | `.tournamentsUnavailable` |
| `tournament(id:)` | GET `/api/tournaments/{id}` | none | `TournamentDetail` | `.tournamentsUnavailable` |
| `create(_:)` | POST `/api/tournaments` | `CreateTournamentPayload` | `TournamentDetail` | `.tournamentCreationFailed` |
| `update(id:_:)` | PUT `/api/tournaments/{id}` | `UpdateTournamentPayload` | `TournamentDetail` | `.tournamentUpdateFailed` |
| `join(id:teamName:)` | POST `/api/tournaments/{id}/entries` | `CreateEntryPayload` | `TournamentEntry` | `.tournamentActionFailed` |
| `joinTeam(id:entryID:)` | POST `.../entries/{entryID}/members` | none | `TournamentEntry` | `.tournamentActionFailed` |
| `addMember(id:entryID:name:)` | POST `.../entries/{entryID}/members/manual` | `ManualMemberPayload` | `TournamentEntry` | `.tournamentActionFailed` |
| `leave(id:entryID:userID:)` | DELETE `.../entries/{entryID}/members/{userID}` | none | `OptionalBody<TournamentEntry>` | `.tournamentActionFailed` |
| `removeEntry(id:entryID:)` | DELETE `.../entries/{entryID}` | none | `NoContent` | `.tournamentActionFailed` |
| `start(id:)` | POST `/api/tournaments/{id}/start` | none | `TournamentDetail` | `.tournamentActionFailed` |
| `report(...)` | PUT `.../matches/{matchID}/result` | `MatchResultPayload` | `TournamentDetail` | `.tournamentActionFailed` |
| `confirm(...)` | POST `.../matches/{matchID}/confirm` | none | `TournamentDetail` | `.tournamentActionFailed` |
| `dispute(...)` | POST `.../matches/{matchID}/dispute` | none | `TournamentDetail` | `.tournamentActionFailed` |
| `walkover(...)` | POST `.../matches/{matchID}/walkover` | `WalkoverPayload` | `TournamentDetail` | `.tournamentActionFailed` |
| `schedule(...)` | PUT `.../matches/{matchID}/schedule` | `MatchSchedulePayload` | `TournamentMatch` | `.tournamentActionFailed` |
| `cancel(id:)` | POST `/api/tournaments/{id}/cancel` | none | `TournamentDetail` | `.tournamentActionFailed` |

- `makeCaptain(id:entryID:userID:)` (PUT `.../entries/{entryID}/captain` with `CaptainPayload`, answering a
  `TournamentEntry`; 2026-11-29) was removed 2026-12-01 with the captaincy hand-over: the app no longer calls that
  route.

- `[lily/Features/Tournaments/Implementations/RemoteTournamentInviteRepository.swift:RemoteTournamentInviteRepository.candidates(groupID:)]`:
  GET `/api/tournaments/{id}/invitees` (`Page<InviteCandidate>`) and POST `/api/tournaments/{id}/invites` with
  `SendInvitePayload(userId:)` (`SentInvite`); both fall back to `.inviteUnavailable`.
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.create(_:)]`:
  every mock write mutates `details` through `store(_:)` and mirrors the room: `groups.registerRoom` on create,
  `groups.syncRoom` after update, join, leave and removal, `groups.admitToRoom` on join, `groups.leaveRoom` per
  departing user (`addMember` moves no room member, 2026-11-29); `noteInvitee(of:)` mutates
  `invitedTournamentIDs`; `join` and `addMember` increment `entrySequence`; `create` and
  `update` write `drafts` (a repeated create with other details is `.createIdReused`).
- `[lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.tournaments(in:near:)]`:
  logging under `.tournaments`: reads at debug ("Mock tournaments served for scope ...", "Mock tournament ...
  served"), every write at info (created or replayed, updated, cancelled, joined, left, removed, added by hand,
  started, result,
  confirmed, dispute, walkover, scheduled or cleared, repeated writes, and "completed" when a result ends the
  tournament; the "captaincy ... moved" line left with `makeCaptain` 2026-12-01).
- `[lily/Features/Tournaments/Implementations/MockTournamentInviteRepository.swift:MockTournamentInviteRepository.invite(groupID:userID:)]`:
  records the invite in the in-memory `MockInviteLedger` (nothing reaches an inbox); the "Mock invite candidates
  served" debug line comes from `candidates(groupID:)` alone, an invite builds its list through the private helper
  without it.
- `[lily/Features/Tournaments/Implementations/TournamentDetailPreloader.swift:TournamentDetailPreloader.fetch(_:for:)]`
  (2026-11-29): one unstructured `Task` per wanted id (holding the preloader weakly), each one
  `repository.tournament(id:)` read and, on an answer still wanted, `cache.store(_:)`; `sessionDidEnd()` cancels them.
  Logging under `.cache` at debug, the tournament's id and no name: "Tournament <id> fetched ahead for its detail",
  "Tournament <id> fetched ahead is older than the cached detail; dropped" and, with the error, "Tournament <id>
  could not be fetched ahead: <error>". Cost: one detail request per open entered team tournament the cache lacks
  or holds stale, at most `detailPreloadLimit` per list answer, nothing for the rest.
  `InMemoryTournamentDetailCache` mutates its own two collections and logs under `.cache` at debug: "Tournament <id>
  left the detail cache (over <limit> kept)" per eviction and "Tournament detail cache cleared with the session (<n>
  details)" from `sessionDidEnd()`
  [`lily/Features/Tournaments/Implementations/InMemoryTournamentDetailCache.swift:InMemoryTournamentDetailCache.store(_:)`].
- `[lily/Features/Tournaments/Implementations/MockTournamentFixtures.swift:MockTournamentFixtures]`: pure
  construction; `+Rooms` reads `MockChatFixtures.lastMessageID(for:)` (nil for the empty badminton room) and
  `MockGroupFixtures` ids. The preloader's tasks are the directory's only `Task`s (none before 2026-11-29); no
  sleep, timer, UserDefaults or disk access anywhere in the directory.
- **2026-12-26.** Mock log lines (info, `.tournaments`): "Mock match <id> of <tournament> corrected: <status>, winner
  entry <id>", "Mock tournament <id> has another winner after a correction", "Mock <write> for match … repeated;
  answering the detail" (write `correction`), "Mock match … : the report is not the one the caller saw", "Tournament
  <id>: <member> was in entry <id> already; nobody added", "Mock tournament <id> cancelled: its organiser left group
  <id>".

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Tournaments`; the guest
  root in `MockTournamentRepositoryTests.aGuestReadsTheRootAlone`, the two caps in `MockTournamentRefusalsTests+Caps`;
  since 2026-11-29 the cache and the preloader in `TournamentDetailCacheTests`, the fifth fixture and the
  hand-added player's place outside the room in `MockTempelhofSevensTests`, and the five ids and the lists' orders
  with the Sevens last in `MockTournamentFixtureTests.thePadelOpenIsReachableByInviteAlone` and
  `MockTournamentRepositoryTests.listsFollowTheirScopes`).
- **2026-12-23, the window.** `lilyTests/Tournaments/MockTournamentWindowTests` (six cases);
  `MockTournamentReplayTests.aRepeatedCreateWithOtherDetailsIsIdReused` makes its draft against the mock's
  clock.

- **2026-12-24.** `MockTournamentWindowTests` (`anOpenEditDoesNotKeepADeadlineStoredOutsideTheKeptRange`,
  `theWindowIsJudgedBeforeAReplayIsAnswered`, `whatTheScheduleFormTakesTheMockStores`: 9 cases).

- **2026-12-24, the last polish.** `MockTournamentWindowTests.aStartNotAheadOfNowIsRefused`, `.aDeadlineNotBeforeTheStartIsRefused`.
- **2026-12-26** (compiled, not run). `MockTournamentCorrectionTests` (+`Refusals`, 12),
  `RemoteTournamentCorrectionTests` (4), `MockTournamentMembershipTests` (5), `MockTournamentInviteRepositoryTests`,
  `MockTournamentReplayTests` (a repeat that names another score).
- **2026-12-26**, under `./scripts/ci.sh unit`: `lilyTests/Tournaments/TournamentRemovalTests.swift` (9: the three wire
  readings, `aBanOnAnyOtherRouteStaysWhatItWas`, `whomTheOrganiserTookOutEntersNowhereInTheTournament`,
  `theOrganisersRemovalIsRememberedUntilTheirOwnInvite`, `aPlayersInviteOfSomebodyTheOrganiserTookOutIsRefused`,
  `aCaptainsRemovalClosesThatTeamAlone`, `aPlayerWhoLeavesByThemselvesMayComeBack`). Not called: Laurel.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `RemoteTournamentRepository.addMember` and `.leave` restate `AppError.insufficientRole` as
  `.tournamentRemoval(.notTheirTeam)` (`managingTeam`)
  [`lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.managingTeam`].
- Invariants (the mock, as Laurel): an open edit keeps the stored start wherever it lies (`InstantWindow.isKept`)
  and holds a moved one to the future and the window
  [`lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.update`];
  the invite candidates are answered whatever the registration window says, the invite itself is what it closes
  [`MockTournamentInviteRepository.swift:MockTournamentInviteRepository.candidates`]; seeds are an entry's place
  in registration order after every entry write, so a removal renumbers the ones behind it
  [`MockTournamentRepository+Entries.swift`]; managing a team that is not the caller's answers
  `.tournamentRemoval(.notTheirTeam)`.
- Side Effects: none new.
- Verification: `lilyTests/Tournaments/MockTournamentStoredStartTests.swift`, `MockTournamentSeedsTests.swift`,
  `MockTournamentInviteRepositoryTests.swift`, `TournamentRemovalTests.swift`,
  `lilyTests/Networking/URLSessionAPIClientPathTests.swift` (a hand-added player's id goes out as `manual%23...`;
  written, not run).

### The follow-up after the merge, 2026-12-26 (part 11)

- `MockTournamentInviteRepository.invite(groupID:userID:)` refuses a self-invite first, with
  `.inviteUnavailable`, as Laurel does (it answered "already entered")
  [`lily/Features/Tournaments/Implementations/MockTournamentInviteRepository.swift:MockTournamentInviteRepository.invite(groupID:userID:)`].
  Tests (unrun): `MockTournamentInviteRepositoryTests.theBackendsRefusals` (one case added).
- The `Mock*.swift` files of this directory are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one. What the landing's `IntroFixtures` draws stays in
  every build: of `MockTournamentFixtures` the Kickers Cup (`kickersCupID`, `callerMarker`, `kickersTeams`,
  `Result`, `entryID(tournamentID:index:)`, `kickersCup`, `coordinate(offset:)`) and the two other
  tournaments' id constants
  [`lily/Features/Tournaments/Implementations/MockTournamentFixtures.swift:MockTournamentFixtures.kickersCup`].

### The room of a started tournament

Its contract is a part of its own, [`EGM-Room.md`](EGM-Room.md): the five room requests of
`RemoteTournamentRepository` and the codes they restate, and the mock's markers, departures, returns, the
organiser's list of removals and the undo (`MockTournamentRepository+Room.swift`,
`MockTournamentRepository+RoomRemovals.swift`). `isInRoom(_ tournament:)` of the mock's main file is
`isOrganizerOrPlayer`
[`lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.isOrganizerOrPlayer`].
