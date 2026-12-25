# Tournaments: Models

Source: `lily/Features/Tournaments/Models/`

## Overview

The pure value types of the Tournaments feature: the wire-shaped records Laurel sends (`Tournament`, `TournamentDetail`,
`TournamentEntry`, `TournamentMatch`, `MatchSchedule`, `TournamentStanding`, `TournamentChange`), the string-backed
status enums, the `Encodable` request bodies, the organiser's `TournamentDraft` with its on-device validation, and the
decision logic layered over them: who may do what (`TournamentRole`, `TournamentParticipation`,
`TournamentPanelAction`, `TournamentPermissions`, `MatchActions`), whether a lost write already stands
(`MatchWrite`), round-robin ranking
(`RoundRobinStandings`), bracket geometry (`BracketLayout`) and the pairing generator the mock uses
(`TournamentSchedule`). Every type is `nonisolated` and `Sendable`; the wire records' mutable fields are `private(set)`
and change only through copy-returning functions, while the three drafts (`TournamentDraft`, `MatchScoreDraft`,
`MatchScheduleDraft`) and `TournamentSchedule.Pairing` expose plain `var`s for the form bindings and the generator;
nothing here performs I/O or touches shared state. Limits come from
`AppConfig.Tournaments` (`lily/Config/AppConfig+Tournaments.swift`) and `AppConfig.Events`, copy from
`AppBranding.Tournaments`. Consumers: [`../ViewModels/EGM.md`](../ViewModels/EGM.md),
[`../Views/EGM.md`](../Views/EGM.md), [`../Implementations/EGM.md`](../Implementations/EGM.md).

## Interface

- `[lily/Features/Tournaments/Models/Tournament.swift:Tournament]`: `Identifiable, Hashable, Codable, Sendable`.
  Immutable `id`, `type: EventType`, `format`, `visibility: GroupVisibility`, `teamSize`, `organizerName`,
  `deleted: Bool?` (the organizer's account was deleted — the deletion contract's tombstone, mapped by `Tombstone`;
  absent unless true), `group: EventGroupRef?`, `createdAt`; `private(set)` `name`, `description?`, `status`, `maxEntries`, `entryCount`,
  `allowsDraws`, `startsAt`, `registrationClosesAt?`, `location: EventLocation`, `organizerUserId`, `channelEpoch`,
  `myEntryId?`, `winnerEntryId?`, `startedAt?`, `completedAt?`, `updatedAt?`. Computed `isTeam`, `isPublic`,
  `hasEntered`, `lastChangedAt: Date` (2026-11-29), `isFull`, `isListed`, `fillRatio`, `isNearlyFull`, `canStart`,
  `permitsDraws`, `entriesText`, `destination`; `isOrganized(by:)`, `isRegistrationOpen(now:)`, `distance(from:)`;
  copy-returning
  `updatingEntries(...)`, `replacingOrganizer(...)`, `updating(with:at:)`, `starting(at:)`, `completing(...)`,
  `cancelling(at:)`.
- `[lily/Features/Tournaments/Models/Tournament.swift:TournamentScope]`: `enum { upcoming, mine, group(id:) }` with
  `wireName: String?` and `snapshotList`. `TournamentDestination(id, name, matchID?, preview: Tournament?, context:
  GroupDetailContext = .standalone)` (the chat's info button and a room's tournament note pass `.fromChat`,
  2026-11-23) and the empty marker `DiscoverTournamentsDestination` are the feature's navigation values.
- `[lily/Features/Tournaments/Models/TournamentDetail.swift:TournamentDetail]`: `tournament`, `entries`, `matches`,
  `standings` (all `private(set)`); `registeredEntries`, `entry(id:)`, `match(id:)`, `entryName(_:)`, `isMine(_:)`,
  `entry(containing:)`, `opponent(in:of:)`; copy-returning `replacing(...)` variants, `starting(at:)`,
  `settling(_:at:)`.
- `[lily/Features/Tournaments/Models/TournamentDetailSection.swift:TournamentDetailSection]`: `enum { results,
  matches }` (`entries` left 2026-11-27: the People card's row pushes the full list, `TournamentPeopleView`),
  `title(for:)`, `symbolName`.
  `[lily/Features/Tournaments/Models/TournamentChange.swift:TournamentChange]`: `(tournamentId, status, entryCount,
  channelEpoch, updatedAt?)`, the room channel's `tournament_changed` payload.
- `[lily/Features/Tournaments/Models/TournamentEntry.swift:TournamentEntry]`: `(id, tournamentId, name,
  captainUserId, members: [EntryMember(userId, displayName, deleted: Bool?, manual: Bool?)] (the per-member deletion
  tombstone and the hand-added flag — a player the captain named with no account behind the `manual#<ulid>` id,
  read as `isManual`; both absent unless true, the latter 2026-11-29), seed, status: EntryStatus, createdAt)`;
  `memberCount`, `isRegistered`, `isFull(teamSize:)`, `contains(userID:)`, `isCaptain(_:)`; copy-returning
  `adding(_:)`, `removing(userID:)`, `replacingUser(_:with:)` (`transferringCaptain(to:)` of 2026-11-29 removed
  2026-12-01 with the captaincy hand-over).
- `[lily/Features/Tournaments/Models/TournamentFormat.swift:TournamentFormat]`: five `WireNamedKind` enums, each
  with `known`, `wireName` and a `case unknown(String)` (no `CaseIterable`): `TournamentFormat` (`single_elimination`,
  `round_robin`; `displayName`, `entriesRange`, `minimumEntriesToStart`, `drawsBracket`), `TournamentStatus`
  (`registration`, `in_progress`, `completed`, `cancelled`; `displayName`, `isOver`), `EntryStatus` (`registered`,
  `withdrawn`), `MatchStatus` (`pending`, `scheduled`, `reported`, `confirmed`, `walkover`, `bye`; `isDecided`,
  `isOpen`), `MatchSlot` (`a`, `b`).
- `[lily/Features/Tournaments/Models/TournamentMatch.swift:TournamentMatch]`: immutable `id`, `tournamentId`, `round`,
  `position`, `nextMatchId?`, `nextSlot?`; `private(set)` sides, `status`, scores, `winnerEntryId`, `isDisputed`,
  `scheduledAt`, `location`, reporter and confirmer stamps. `hasBothSides`, `isDecided`, `isOpenDispute`,
  `isReadyForResult`, `hasSchedule`, `outcome(for:) -> MatchOutcome { won, lost, drew, undecided }`,
  `contains(entryID:)`; copy-returning `placing`, `reporting`, `recording`, `confirming`, `disputing`, `walkover`,
  `scheduling`, `replacingUser`. Same file: `MatchSchedule(scheduledAt?, location?)` with `isEmpty` and
  `proposal(for:in:now:calendar:)`; `TournamentStanding` (rank, played, won, drawn, lost, scored, conceded, points).
- `[lily/Features/Tournaments/Models/TournamentDraft.swift:TournamentDraft]`: `Equatable, Sendable,
  PlacePickingDraft`, not Codable:
  `clientId`, `name`, `description`, `type`, `format`, `teamSize`, `maxEntries`, `allowsDraws: Bool?`, `startsAt`,
  `registrationClosesAt?`, `locationName`, `locationDetail` (2026-11-12), `coordinate?`, `group?`, `visibility`, and the shared place bookkeeping
  `spotPickedOnMap`/`suggestedName` with `placeSuggestionQuery`, `apply(_:)` and `pickSpot(_:)` through
  `PlacePickingDraft` (`lily/Features/Events/Models/PlacePickingDraft.swift`; slice 3 of the creation-wizard plan,
  2026-11-11); `init(startsAt:clientId:)`,
  `init(editing:)` (starts spot-picked); nested `Rules` and `Issue` (`CaseIterable`, twelve cases since
  `placeNotChosen`, round 5 2026-11-12); `issues(now:rules:)` (the one validity rule: empty means
  it can go, the view models judge `issues.isEmpty`, there is no `isValid`),
  `select(format:)`, `earliestStart(now:rules:)`, `proposedDeadline(before:now:)`, `makeTournament(...)`;
  `EventType.allowsDrawsByDefault`.
- `[lily/Features/Tournaments/Models/TournamentPayloads.swift:CreateTournamentPayload]`: `Encodable`-only bodies
  `CreateTournamentPayload` and `UpdateTournamentPayload` (failable `init?(draft:)`), `CreateEntryPayload(name?)`,
  `MatchResultPayload(scoreA, scoreB)`, `WalkoverPayload(winnerEntryId)`, `MatchSchedulePayload(init(schedule:))`,
  and the team-management body `ManualMemberPayload(name)` (2026-11-29; `CaptainPayload(userId)` of the same day
  removed 2026-12-01).
- `[lily/Features/Tournaments/Models/TournamentParticipation.swift:TournamentRole]`: `enum { guest, organizer,
  entrant(entryID:), outsider }` from `(tournament, userID)`; `TournamentParticipation { hidden, join, createTeam,
  leave, entered, registrationClosed, full }` from `(tournament, userID, now)`, with `offersAction: Bool`
  (2026-11-30).
- `[lily/Features/Tournaments/Models/TournamentPanelAction.swift:TournamentPanelAction]` (2026-12-04): `nonisolated
  enum`, `Equatable`; `{ join, signIn, team, entered, full, closed, none }`; `init(tournament: Tournament, userID:
  String?, now: Date = .now)`; `var drawn: TournamentPanelAction` (2026-12-04, later). What the main control of
  the Explore map's panel offers for the tournament it shows
  ([`../Views/EGM.md`](../Views/EGM.md), `TournamentMapPanelPage`): `TournamentParticipation` folded for a panel
  with no sheets of its own; `drawn` is the control as it is drawn.
- `[lily/Features/Tournaments/Models/TournamentPermissions.swift:TournamentPermissions]`: `canEdit`, `canCancel`,
  `canRemoveEntries`, `canOpenChat`, `canInvite`, `canReport`, `showsEntries`, `showsStart`, `canStart`,
  `canJoinTeams`, `startBlockedReason?`, `showsMenu`, `static none`;
  `init(tournament:userID:now:chatEnabled:)`. (`showsActionRow` — the pinned bar's chat and invite since
  2026-11-27, the in-body row of 2026-11-15 — removed 2026-12-01: the bar's mount rule is `DetailBarPrimary`.)
  (`organizerProfile` removed 2026-11-28: the pushed entries list's
  organiser `PersonRow` owns the profile link and its self/tombstone refusals.)
- `[lily/Features/Tournaments/Models/MatchActions.swift:MatchActions]`: `canReport`, `canConfirm`, `canDispute`,
  `canRecord`, `canWalkover`, `canSchedule`, `awaitsOtherSide`; `none`, `isEmpty`, `takesScore`;
  `init(detail:match:userID:)`.
- `[lily/Features/Tournaments/Models/MatchScoreDraft.swift:MatchScoreDraft]`: two score strings, `parsed`,
  `isDisallowedDraw(permitsDraws:)`, `canSubmit(permitsDraws:)`.
  `[lily/Features/Tournaments/Models/MatchScheduleDraft.swift:MatchScheduleDraft]`: `scheduledAt`, `locationName`,
  `coordinate?`, `earliest`; `isValid`, `location(venue:)`, `schedule(venue:)`.
- `[lily/Features/Tournaments/Models/MatchWrite.swift:MatchWrite]`: `enum { result(scoreA:scoreB:), confirmation,
  dispute, walkover(winnerEntryID:), schedule(MatchSchedule) }` with `landed(on:callerID:) -> Bool`.
- `[lily/Features/Tournaments/Models/RoundRobinStandings.swift:RoundRobinStandings]`: `compute(entries:matches:) ->
  [TournamentStanding]`. `[lily/Features/Tournaments/Models/BracketLayout.swift:BracketLayout]`: `columns(of:)`,
  `slotHeight(round:cellHeight:spacing:)`, `roundTitle(round:of:format:)`. Both are caseless namespaces.
- `[lily/Features/Tournaments/Models/TeamNameIssue.swift:TeamNameIssue]`: `enum { tooShort, tooLong }`, `issue(in:)`.
  `[lily/Features/Tournaments/Models/TournamentConfirmation.swift:TournamentConfirmation]`: `enum { cancel, leave,
  start, removeEntry(TournamentEntry), removePlayer(EntryMember, entryID:) }` (`removePlayer` 2026-11-29;
  `makeCaptain(EntryMember, entryID:)` of the same day removed 2026-12-01) with `title(name:)`,
  `message(entries:)`, `buttonTitle`, `isDestructive`.
- `[lily/Features/Tournaments/Models/TournamentSchedule.swift:TournamentSchedule]`: namespace with nested `Pairing`;
  `pairings(format:seeds:)`, `matchID(round:position:)`.
- **2026-12-23, the backend's window.** `TournamentDraft.Issue.startsAtTooFar` and
  `.registrationClosesTooEarly`; `TournamentDraft.Rules.storedDeadline: Date?`,
  `Rules.editing(entryCount:isLocked:storedDeadline:)`, `Rules.keeps(_ deadline: Date) -> Bool`;
  `static func latestStart(now:) -> Date`; `func deadlineRange(now:rules:) -> ClosedRange<Date>`
  [`lily/Features/Tournaments/Models/TournamentDraft.swift:TournamentDraft.latestStart`,
  `TournamentDraft.deadlineRange`, `TournamentDraft.Rules.keeps`]. `MatchScheduleDraft.latest: Date`
  [`lily/Features/Tournaments/Models/MatchScheduleDraft.swift:MatchScheduleDraft.latest`].

- **2026-12-24.** `MatchScheduleDraft.init(proposal:stored:now:)`, `let stored: Date?`,
  `enum TimeIssue { tooFarBack, tooFarAhead }`, `func timeIssue(now:) -> TimeIssue?`, `func isValid(now:) -> Bool`
  (replace `init(proposal:now:)` and `var isValid`)
  [`lily/Features/Tournaments/Models/MatchScheduleDraft.swift:MatchScheduleDraft`].

## Invariants

- `[lily/Features/Tournaments/Models/Tournament.swift:Tournament]`: Codable is synthesized for every wire type
  (`Tournament`, `TournamentDetail`, `TournamentChange`, `TournamentEntry`, `TournamentMatch`, `MatchSchedule`,
  `TournamentStanding`, `TournamentSchedule.Pairing`): no `CodingKeys`, no hand-written `init(from:)`, so property
  names are the wire keys, non-optional keys must be present and nil optionals are omitted. The deletion contract's
  additive `deleted` flags (`Tournament`, `EntryMember`) ride this as optionals: absent unless true, never re-encoded
  when absent.
- `[lily/Features/Tournaments/Models/TournamentFormat.swift:TournamentFormat]`: a value this build does not know
  decodes as `.unknown(name)` and re-encodes as it came; for it `drawsBracket`, `isOver`, `isDecided`, `isOpen` and
  `TournamentEntry.isRegistered` are false, `displayName` is the raw name, `entriesRange` is the widest
  (`AppConfig.Tournaments`), `TournamentSchedule.pairings` is `[]`, `TournamentDetail.champion` is `nil` and
  `TournamentMatch.placing(_:in:)` with an unknown slot leaves the match unchanged.
- `[lily/Features/Tournaments/Models/Tournament.swift:Tournament.isRegistrationOpen(now:)]`: `status == .registration
  && (registrationClosesAt.map { now < $0 } ?? true)`; `isFull = entryCount >= maxEntries`; `isListed = isPublic &&
  status == .registration`; `canStart = status == .registration && entryCount >= format.minimumEntriesToStart`;
  `permitsDraws = allowsDraws && format == .roundRobin`; `fillRatio` clamps to 1 and never divides by zero.
  `lastChangedAt = updatedAt ?? createdAt` (2026-11-29), when the backend last wrote the tournament: how the detail
  cache, the detail's first frame and the preloader tell which of two copies is the newer
  (`TournamentDetailViewModel.initialState`, `TournamentDetailPreloader.needsDetail`).
- `[lily/Features/Tournaments/Models/Tournament.swift:Tournament.starting(at:)]`: `starting`, `completing`,
  `cancelling` and `updating(with:at:)` stamp `updatedAt` and never validate the prior status (refusals stay with the
  repositories); `updating` copies only name, description, dates, place (keeping the old coordinate when the draft has
  none), `allowsDraws` and `maxEntries`. `TournamentScope.group` has no `wireName`.
- `[lily/Features/Tournaments/Models/TournamentDetail.swift:TournamentDetail.settling(_:at:)]`: unchanged when no
  held match has the id; otherwise swaps the match, advances a decided winner into `nextMatchId`/`nextSlot`,
  recomputes standings (round robin only) and completes the tournament only when every match is decided (`champion`:
  the final's winner or the table leader, `nil` for an unknown format). `registeredEntries` filters `isRegistered` and sorts by `seed` on every
  access.
- `[lily/Features/Tournaments/Models/TournamentDraft.swift:TournamentDraft.issues]`: `nameIssues + placeIssues +
  scheduleIssues + entriesIssues + detailIssues`, in form order. Name `3...60` (`AppConfig.Tournaments.nameLength`),
  description `<= 1000`, the composed place name (address plus the optional detail line) `<= 120`
  (`AppConfig.Events.Creation.locationNameMaxLength`), a typed name really chosen (`placeNotChosen` otherwise, which
  stands in for `coordinateMissing` while unchosen; round 5, 2026-11-12), team size `1...11`,
  `maxEntries` within `format.entriesRange` (`2...64` single elimination, `3...12` round robin) and `>=
  rules.minimumEntries`; lengths are `wireLength` (UTF-16). The schedule is judged only when `rules.judgesSchedule`; a
  deadline must be strictly before the start.
- `[lily/Features/Tournaments/Models/TournamentDraft.swift:TournamentDraft.Rules]`: `creation` uses
  `AppConfig.Events.Creation.minimumLeadTime` and `minimumEntries = 2`; `editing(entryCount:isLocked:)` uses the
  editing lead time, `minimumEntries = max(2, entryCount)` and `judgesSchedule = !isLocked`; `entriesRange(for:)` is
  never inverted; `select(format:)` clamps `maxEntries`; `proposedDeadline = max(now, startsAt -
  AppConfig.Tournaments.defaultDeadlineLead)`.
- `[lily/Features/Tournaments/Models/TournamentDraft.swift:TournamentDraft.clientId]`: a fresh lower-cased UUID on
  create, the tournament id on edit; sent as `clientTournamentId`, the create's idempotency key. `effectiveVisibility
  = group?.visibility ?? visibility`; `resolvedAllowsDraws = allowsDraws ?? type.allowsDrawsByDefault` (true for
  football, basketball, volleyball).
- `[lily/Features/Tournaments/Models/TournamentPayloads.swift:CreateTournamentPayload.init?(draft:)]`: both failable
  inits return nil without a coordinate; `visibility` is sent only for a standalone tournament; an update never
  carries `type`, `format`, `teamSize`, `group` or `visibility`; a `MatchSchedulePayload` with both fields nil clears
  the schedule.
- `[lily/Features/Tournaments/Models/TournamentEntry.swift:TournamentEntry.removing(userID:)]`: nil once no
  account-holding member remains (a team of hand-added players has no owner, so the entry goes whole; 2026-11-29);
  when the captain is removed, the captaincy passes to the first remaining account-holding member in join order,
  never to a hand-added one. This succession is the only way the captaincy moves: `transferringCaptain(to:)`
  (2026-11-29: it set `captainUserId` and moved that member to the head of `members`, as the backend keeps the
  captain first) was removed 2026-12-01 with the captaincy hand-over.
- `[lily/Features/Tournaments/Models/TournamentMatch.swift:TournamentMatch.settled]`: a settled score sets
  `.confirmed`, the confirmer stamps, and `winnerEntryId` nil on a draw; `reporting` only overwrites the report;
  `confirming` is a no-op without both scores; `disputing()` clears the report, returns to `.scheduled`/`.pending` and
  sets `isDisputed`, which nothing resets; `walkover` leaves scores nil; `scheduling` recomputes the status only while
  open. `isReadyForResult = hasBothSides && (status.isOpen || status == .reported)`.
- `[lily/Features/Tournaments/Models/TournamentCallerStanding.swift:TournamentCallerStanding]` (2026-12-01):
  `enum { organizing, entered, registrationClosed }` with a failable `init?(tournament:role:participation:)` for
  the detail header's chip: `.organizing` whenever `role.isOrganizer`, whatever the state; otherwise `nil` once
  `tournament.status.isOver`; then `.entered` while `tournament.hasEntered` (from the day of the entry, a
  cancelled or completed tournament excepted), `.registrationClosed` when `participation == .registrationClosed`,
  and `nil` for everyone else (a guest, a caller who can still enter)
  [`lilyTests/Tournaments/TournamentParticipationTests.swift`:`standingNamesWhatTheCallerIsHere`].
- `[lily/Features/Tournaments/Models/TournamentParticipation.swift:TournamentRole.init]`: nil user is `.guest`; the
  organiser wins over an own entry. `TournamentParticipation` precedence: hidden, leave or entered (by registration
  open), registrationClosed, full, createTeam or join (by `isTeam`). `offersAction` is `true` for `join`,
  `createTeam`, `leave` and `full` (the control is a button of its own, the full one disabled) and `false` for
  `hidden`, `entered` and `registrationClosed`; without one the detail's bar gives the primary slot to the chat
  (`[lily/Features/Tournaments/Models/TournamentParticipation.swift:TournamentParticipation.offersAction]`).
- `[lily/Features/Tournaments/Models/TournamentPanelAction.swift:TournamentPanelAction.init]` (2026-12-04) maps
  `TournamentParticipation(tournament:userID:now:)`: `join` → `join` (an individual enters in one tap);
  `createTeam` → `team` (the caller is sent to the tournament's page, where the team's name is asked for);
  `leave` and `entered` → `entered` (the panel offers no leave: its confirmation lives on the page); `full` →
  `full`; `registrationClosed` → `closed`; and `hidden`, which is every guest, splits: `signIn` when `userID ==
  nil && tournament.isRegistrationOpen(now:) && !tournament.isFull` (a guest who could enter is offered the join,
  which leads to sign-in, for a team tournament too), `none` otherwise
  [`lilyTests/Tournaments/TournamentPanelActionTests.swift`]. `drawn` (2026-12-04, later) is `.join` for `.signIn`
  and the action itself otherwise: a guest's join and an entrant-to-be's look the same and are one control on the
  page, so the panel's foot, which replaces the main control whenever its identity changes, and the page's morph
  key are both keyed on `drawn`, and a guest signing in swaps and animates nothing
  (`[lily/Features/Tournaments/Models/TournamentPanelAction.swift:TournamentPanelAction.drawn]`).
- `[lily/Features/Tournaments/Models/TournamentPermissions.swift:TournamentPermissions.init]`: `canEdit = canCancel =
  organiser && !isOver`; `canRemoveEntries = organiser && .registration`; `canOpenChat = chatEnabled && involved && context ==
  .standalone` (2026-11-23: from the room's own chat there is no chat to open); `canInvite = involved && registration
  open`; `canReport = signed in && !organiser`; `canStart = showsStart &&
  tournament.canStart`, else `startBlockedReason` from `AppBranding.Tournaments.startNeeds`;
  `showsMenu = showsStart || canEdit || canCancel || canReport` (2026-11-27: chat and invite live in the pinned bar,
  so they open no menu). `showsActionRow` (`canOpenChat || canInvite`: the bar's circles; the in-body row of
  2026-11-15) was removed 2026-12-01: the detail's bar mounts by `DetailBarPrimary` (`lily/Core/UI/Components`).
- `[lily/Features/Tournaments/Models/MatchActions.swift:MatchActions.init]`: `.none` unless the tournament is
  `.inProgress` and the user is known; an entrant acts only on a match containing their entry; the organiser may
  confirm a reported match, record or give a walkover while `isReadyForResult`, and schedule while undecided; a side
  may report while ready and the other side has not, confirm or dispute the other side's report, and
  `awaitsOtherSide` after its own.
- `[lily/Features/Tournaments/Models/MatchScoreDraft.swift:MatchScoreDraft.parsed]`: both scores must parse and sit
  in `AppConfig.Tournaments.scoreRange` (`0...999`); a draw is refused unless `permitsDraws`.
  `MatchScheduleDraft.isValid` checks only the place name's `wireLength <= 120`; `earliest = min(now, proposed)` so a
  past schedule stays selectable.
- `[lily/Features/Tournaments/Models/MatchWrite.swift:MatchWrite.landed(on:callerID:)]`: a write already stands when
  the match shows its scores with the caller as reporter or confirmer, is confirmed by the caller, is an open dispute,
  is a walkover to that winner confirmed by the caller, or carries that exact schedule.
- `[lily/Features/Tournaments/Models/RoundRobinStandings.swift:RoundRobinStandings.compute]`: 3 points a win, 1 a
  draw; only decided matches with both sides count; a walkover is a 0-0 win; order is points, difference, scored, then
  seed; ranks are 1-based; entries are keyed with `Dictionary(uniqueKeysWithValues:)`, so duplicate ids trap.
- `[lily/Features/Tournaments/Models/BracketLayout.swift:BracketLayout]`: columns are rounds ascending, positions
  ascending; `slotHeight` spans `2^(round-1)` feeders; single-elimination titles are final, semi-finals,
  quarter-finals, then "round of 2^(d+1)"; other formats use numbered rounds.
- `[lily/Features/Tournaments/Models/TournamentSchedule.swift:TournamentSchedule.pairings]`: `[]` below two seeds
  and for an unknown format;
  ids are `r%02dp%03d`; single elimination fills the smallest power-of-two bracket in `bracketOrder` (seed 1 meets
  seed N, byes fall to top seeds and advance at once); round robin is the circle method, no `nextMatchId`.
- `[lily/Features/Tournaments/Models/TeamNameIssue.swift:TeamNameIssue.issue(in:)]`: trimmed `wireLength` against
  `AppConfig.Tournaments.teamNameLength` (`2...40`; a hand-added player's name is judged by the same limits,
  2026-11-29). `TournamentConfirmation`: every case but `.start` is destructive and only `.start` has a message
  (`.makeCaptain`, the other non-destructive case of 2026-11-29, removed 2026-12-01).
  `TournamentDetailSection.title(for:)` reads bracket or standings by
  `format.drawsBracket` (the teams-or-players title is the pushed entries list's, 2026-11-27).
- **2026-12-23.** While `rules.judgesSchedule`: `.startsAtTooFar` when `startsAt > latestStart(now:)` (now +
  `AppConfig.TimeWindow.future`); `.registrationClosesTooEarly` when a deadline lies before
  `InstantWindow.forms.earliest(now:)` and `rules.keeps(_:)` is false, that is, it is not the stored deadline at
  the second; an absent deadline raises neither deadline issue. A locked edit judges nothing
  [`lily/Features/Tournaments/Models/TournamentDraft.swift:TournamentDraft.scheduleIssues`].
  `deadlineRange(now:rules:)` is `min(InstantWindow.forms.earliest(now:), rules.storedDeadline ?? startsAt,
  startsAt)...startsAt`, never a range that runs backwards. `MatchScheduleDraft.latest` is
  `max(InstantWindow.forms.latest(now:), proposed)` and `isValid` also requires `scheduledAt <= latest`
  (the picker's beginning is not judged) [`lily/Features/Tournaments/Models/MatchScheduleDraft.swift:MatchScheduleDraft.isValid`].
  `MatchSchedule.proposal` keeps the match's own time and cuts a proposed one at
  `InstantWindow.forms.latest(now:)`
  [`lily/Features/Tournaments/Models/TournamentMatch.swift:MatchSchedule.proposal`].

- **2026-12-24, a match's time is what the backend takes (supersedes "the picker's beginning is not judged").**
  `timeIssue(now:)` is `nil` exactly when `InstantWindow.forms.admits(scheduledAt, keeping: stored, now:)`: the
  stored time on its second (kept range permitting) or a time inside the forms' window; otherwise `.tooFarBack`
  before now and `.tooFarAhead` after. `isValid(now:)` needs no time issue and a place name within the limit.
  The picker still runs `earliest ... latest` (now or the stored earlier time, to the window's end or the
  stored later one), so the times between a stored time outside the window and the window are offered and
  refused by the draft [`lily/Features/Tournaments/Models/MatchScheduleDraft.swift:MatchScheduleDraft.timeIssue`].
  `TournamentDraft.Rules.keeps` is `InstantWindow.isKept(_:stored:)` (the kept range), and
  `deadlineRange(now:rules:)` begins at `InstantWindow.forms.pickerEarliest(now:)`
  [`lily/Features/Tournaments/Models/TournamentDraft.swift:TournamentDraft.deadlineRange`].

## Side Effects

- None. Every function is pure; the in-place mutations are `TournamentDraft.select(format:)` and the drafts' plain
  `var` fields, always on the caller's copy. The one default that reads the clock is `TournamentPanelAction.init`'s
  `now: Date = .now` (2026-12-04); the view model hands it its own `now()`.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Tournaments`;
  `TournamentParticipationTests.onlyAStateWithAButtonOffersAnAction` pins `offersAction`; since 2026-12-04
  `TournamentPanelActionTests` pins the map panel's offer: `entering` (an individual joins, a team is sent to the
  page), `drawn` (later that day: `signIn` is drawn as `join`, every other offer as itself), `entered` (with
  registration open or closed), `noRoom` (full; closed by the deadline and by a started
  tournament), `guest` (`signIn`, team or not), `guestWithNoRoom` (`none`) and `throughTheViewModel`
  (`TournamentDetailViewModel.panelAction` and `show`, see [`../ViewModels/EGM.md`](../ViewModels/EGM.md))).
- **2026-12-23.** `lilyTests/Tournaments/TournamentDraftWindowTests` (nine cases) and the three new cases of
  `MatchScheduleDraftTests` (`thePickerEndsAtTheWindowOrTheMatchsOwnLaterTime`,
  `aProposedTimeNeverLiesPastTheWindow`, `aTimePastThePickersEndHoldsTheSend`).

- **2026-12-24.** `MatchScheduleDraftTests` (12 cases); `TournamentDraftWindowTests`
  (`aStoredDeadlineOutsideTheKeptRangeIsNotKept`, `theFirstDeadlineThePickerOffersIsTaken`: 11 cases).
