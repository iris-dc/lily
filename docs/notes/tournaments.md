# Tournaments

> Entries and teams, brackets and standings, results and disputes, scheduling, invites, contract checks against Laurel. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

- Tournaments (debug builds, behind `AppConfig.FeatureFlags.tournaments`, since 2026-10-04): organiser-run competitions for one event type with a format (single elimination or round robin), entries (players alone, or teams a captain names and teammates join), a chat room of their own, and once the organiser starts it a bracket or standings, matches whose results the players report and confirm (the organiser records, decides disputes and gives walkovers), and system rows in the room for the start, every result, every dispute and the winner. A "Tournaments" carousel sits under the groups on Explore with "See all" leading to Discover tournaments (soonest first (corrected 2026-11-02: nearest first around the position, by start without one, since 2026-10-07), a type dropdown, distances), Home shows "Your tournaments" between your groups and your games (superseded 2026-11-14: a Tournaments segment of the segmented Home, shown alone, no heading), a group's detail has a Tournaments segment and "Create tournament" in its menu, the "+" on Explore offers "New tournament", and the Chats tab lists every tournament you organise or play in as a room captioned "Tournament · N players" with a trophy for its mark. Entrants and the organiser invite people from the detail's menu (the invite lands in the inbox as a card that names the tournament's shape; Accept enters you, or opens the detail to pick a team), the organiser sets a time and a place for any match from its sheet (a match reminder reaches both sides an hour before, in the inbox and as a push whose tap opens the match), anyone may report a tournament, and a finished one shows its winner with the trophy. See [Tournaments](#tournaments). (Superseded 2026-11-11: the "+" menu's New tournament item opens the creation wizard seeded — no kind page; see the slice-3 entry and the third-round line below.)

### Tournaments

A tournament (slice L1 of the tournaments plan, 2026-10-04; debug builds, behind `AppConfig.FeatureFlags.tournaments`) is an organiser-run competition for one event type: a `format` (`single_elimination`, byes to the next power of two with seed 1 meeting seed N, or `round_robin`, the circle method), `teamSize` (1 means players enter alone; more means a captain names a team and teammates join it until it is full; one entry per user), `maxEntries` (2 to 64 for a bracket, 3 to 12 for a round robin: a start writes every match in one transaction; `AppConfig.Tournaments.entriesRange(for:)` runs from `minEntries(for:)` to `maxEntries(for:)`, the form's stepper takes that floor through `TournamentDraft.Rules.entriesRange(for:)`, `TournamentDraft.select(format:)` raises two entries to three when the format moves to a round robin and lowers nothing on the way back, and a round robin stored at 2 shows "Between 3 and 12 entries" when edited until it is raised; Laurel refuses it too, as a bare `400 VALIDATION_FAILED` with no code, so the mock answers each route's fallback), `allowsDraws` (team sports by default, racket sports, esports and board games not; always sent by the app), a start, an optional registration deadline before it, a place, and optionally the group that hosts it (then its visibility is the group's and creating it follows "members can create games"); a standalone one picks public or private. The lifecycle is `registration` -> `in_progress` (the organiser starts it by hand from the detail's menu once the format's minimum is in: 2 entries for a bracket, 3 for a round robin) -> `completed` (the final's result in a bracket, the last result in a round robin) or `cancelled`; entries are taken while in registration and before the deadline.

- **The room is a group.** A tournament's chat is a `Group` of kind `tournament` under the tournament's id: the organiser holds the `owner` row, every player a `member` row; `name`, `visibility` and `type` are the tournament's, `maxMembers` is `maxEntries * teamSize + 1`, both member permissions are off. `GET /api/groups?scope=mine` lists it, so the Chats tab shows it like any room (trophy mark, "Tournament · 6 players"); it is never on Discover groups, never a community on Home or in the forms (`SportGroup.isCommunity`), and `GroupAccess.room` gives its members chat and the roster only: entering and leaving go through the tournament's entries, and the group routes (join, leave, edit, delete, invites, roles) answer `403` for it. A room row on Chats opens the chat, whose info button opens the tournament; a room pushed as a group (a profile's "Groups in common") opens the tournament too (`GroupDestinations`).
- **Reads and writes.** `GET /api/tournaments?scope=upcoming[&type=&lat=&lon=]` (public, in registration, soonest first; the coarse position is for the statistics only) (corrected 2026-11-02, deep-review finding L015: public, in registration; with `lat`/`lon`, or a signed-in caller's home area, the relevance ranking around that position with distance among the signals, since 2026-10-07, see `events.md`; in start order otherwise), `?scope=mine` (every tournament whose room the caller is in: in progress first, then registration by start, then the finished newest first), `GET /api/groups/{id}/tournaments` (all but cancelled), `GET /api/tournaments/{id}` answering `TournamentDetail {tournament, entries, matches, standings}` (anyone for a public one, a guest without a token getting the root alone with the three lists empty, since 2026-11-01 in Laurel and mirrored by the mock 2026-11-02; a private one to its players, its organiser and the hosting group's members, `404 TOURNAMENT_NOT_FOUND` otherwise). `POST /api/tournaments` with `CreateTournamentPayload` (`clientTournamentId` chosen once per draft, so a create repeated after a lost answer finds its tournament; `visibility` omitted with a `groupId`), `PUT /api/tournaments/{id}` with `UpdateTournamentPayload` (every field while in registration; after the start only the name, description and place may differ, `409 TOURNAMENT_LOCKED` otherwise, and `maxEntries` never drops below the entries in: `409 CAPACITY_TOO_LOW`), `POST .../entries` (`{name}` for a team, empty for an individual) answering the `Entry`, `POST .../entries/{entryId}/members` (join a team), `DELETE .../entries/{entryId}/members/{userId}` (leave, or the captain or organiser removes a player; `204` when the entry emptied), `DELETE .../entries/{entryId}` (the organiser drops an entry; a join or leave moves the caller's room in the same transaction, which is why the detail reloads Mine after it, see the Screens bullet), `POST .../start`, `PUT .../matches/{matchId}/result`, `POST .../confirm`, `.../dispute`, `.../walkover`, `PUT .../schedule`, `POST .../cancel`. `TournamentRepository` (`Features/Tournaments/Interfaces`) is the seam, `RemoteTournamentRepository` and `MockTournamentRepository` the implementations; the two `204` routes decode through `NoContent` / `OptionalBody` (`Core/Networking/Models/EmptyBody.swift`), the first empty answers the client meets. Refusals with copy of their own: `TOURNAMENT_NOT_FOUND`, `TOURNAMENT_LIMIT` (10 open per organiser), `NOT_ORGANIZER`, `TOURNAMENT_LOCKED`, `REGISTRATION_CLOSED`, `TOURNAMENT_FULL`, `ALREADY_ENTERED`, `TEAM_FULL`, `ENTRY_NOT_FOUND`, `NOT_ENOUGH_ENTRIES`, `NOT_IN_MATCH`, `MATCH_NOT_READY`, `MATCH_NOT_FOUND`, `DRAW_NOT_ALLOWED`, plus the reused `CAPACITY_TOO_LOW`, `MEMBERSHIP_LIMIT` (answered by a tournament route, or by the inbox accept of a tournament invite, it is `AppError.tournamentMembershipLimit`: "Too many tournaments" / "You can be in at most 20 tournaments. Leave one that hasn't started yet to enter another.", the number `AppConfig.Tournaments.maxPerUser`, Laurel's `tournaments.max-per-user`, finished ones included; the group routes keep `.membershipLimitReached`, "Too many groups"), `GROUP_NOT_FOUND`, `FORBIDDEN`, `TRY_AGAIN` (repeated once by every write), `TERMS_REQUIRED`.
- **Screens.** `TournamentCard` (type and status chips, the group's badge, name, place and distance, an `EntriesBar` "4 of 8 teams") in `TournamentCardList`, `TournamentTile` in the Explore `TournamentCarousel` (one row, hidden until the list answered; since 2026-10-30 the last run's snapshot shows before the answer, see `shell-and-navigation.md`), `DiscoverTournamentsView` (the cards soonest first (corrected 2026-11-02: nearest first around the position, by start without one), public and in registration only, a spinner (a wait that draws nothing since 2026-12-10) until the list answered and never an empty state before; `TypeFilterButton` in the toolbar, shared with Discover groups), `GroupTournamentsSegment` (drawn through `ListSegment` over the list's `ListState`). Dates on the facts cards follow the app language (`LilyTheme.DateStyles.dateTime`). The create form's format picker clamps the entries into the format's range (a round robin raises two entries to its floor of three; the way back lowers nothing); the match sheet's score rules are `MatchScoreDraft`'s. `TournamentDetailView` fetches by id (a tile, a card, a room row, the chat's info button and a match reminder all carry `TournamentDestination {id, name, matchID?}`; the name shows until the detail answers (since 2026-10-17 a card or a tile also carries the tournament as `preview`, drawn at once; see the last bullet), a loaded detail stays on a failed reload, a `TOURNAMENT_NOT_FOUND` after it loaded (an operator deleted the tournament) dismisses the screen like a gone group's, drops its room from Mine and bumps `tournamentChanges` so the lists behind drop the row, and the screen reloads whenever `tournamentChanges` moved past the version it last agreed with, so a live room event or a sibling screen's write reaches it while an own write costs no second request): chips for type, format and status, the name, "Organised by <name>" (a link to the organiser's profile), "Hosted in <group>", the description, a facts card (start, deadline, place, team size, the entries bar), a Players | Bracket or Standings | Matches picker (the last two show "The matches are drawn when the organiser starts the tournament." until the start; see the next bullet), the Players (or Teams) segment of `EntryRow`s (a person row for an individual, a card with the seed, "2 of 5 players", the members with the captain's chip and "Join team" for a team with a seat, shown to anyone signed in and not yet in while registration is open, even once every entry is taken, since joining a team adds no entry; the organiser's long press offers "Remove entry"), and the control `TournamentParticipation` decides: Join, Create team (a `TeamNameSheet` with one field), Leave (confirmed), "You're in", "Registration closed" or "Tournament is full", with "You organise this tournament" above it for the organiser, who may also enter. Every entry write of the caller's own (Join, Create team, Join team, Leave) refetches the detail and reloads Mine, because the backend moves the caller's room in the same transaction, so the Chats tab lists or drops the room at once; a leave also drops the room locally, since Mine's by-user index may still list it for a moment; a refetch that fails after the write landed logs a warning and marks the tournament changed, so the screen's keyed task and the lists behind reload while the popup stays with the write that landed, and an answer to an earlier load never overwrites a Join or Confirm accepted meanwhile. Who may do what on the detail, besides a match (`MatchActions`) and the primary control (`TournamentParticipation`), is one value, `TournamentPermissions` (`Features/Tournaments/Models`: edit, cancel, remove entries, open chat, invite, report, start and its blocking reason, the organiser's profile link, joining teams; none of it before the detail loaded). The toolbar `TournamentMenu` offers Open chat (the room is fetched and pushed on the Chats stack), Start tournament for the organiser while registration is open (disabled under the format's minimum with "Needs at least N teams/players" as its subtitle; a `confirmationDialog` "Start Kickers Cup?" names the entries that are in, and the detail switches to the bracket or the standings once the draw is in), Edit and Cancel tournament (confirmed), Invite for entrants and the organiser while registration is open (the groups' `InvitePeopleSheet` over the tournament's invite routes) and "Report tournament" for everyone else who is signed in (`ReportSheet`: a reason, an optional comment, Send, then thanks). Creating and editing share `TournamentDraftSheet` over `TournamentDraftForm` (segmented pickers for the format, the draws, "Until the start | Earlier" for the deadline and the visibility; steppers for the team size and the entries; the type chips; the event form's Group row and map picker): a create offers everything, an edit never the type, format, team size or visibility, and after the start neither the schedule, the draws nor the entries (`EditTournamentViewModel.isLocked`). `TournamentDraft.issues(now:rules:)` mirrors the backend's limits (`AppConfig.Tournaments`), so a passing draft never earns a 400. A created tournament opens its detail on Home (`AppNavigation.open(tournament:)`); every list (`TournamentListViewModel(scope:)`, `ContentFreshness` rules, the position among them) reloads on `tournamentChanges`, bumped by every change made on a detail, and Home's row takes the detail's answer at once (`replace`: in place, removed, or inserted by start as the scope says).
- **Matches and results.** `MatchActions` (`Features/Tournaments/Models`) decides in one place what the caller may do with a match, from the tournament's status, the match's status and `TournamentRole`: nothing before the start or after the end, to guests, outsiders or in someone else's match; a side reports (`PUT .../result`, `reported` until the other side agrees) until the other side has reported, then confirms (`POST .../confirm`) or disputes (`POST .../dispute`: the match is open again, `pending` or `scheduled` as it was, the report dropped and `isDisputed` set for good, so the screens flag an open dispute only); a report of its own waits ("Waiting for the other side to confirm") and may still be corrected; the organiser records (confirmed at once with the organiser as reporter and confirmer; the winner advances, the final completes a bracket and the last result a round robin, whose winner is the table's leader), confirms a reported score and gives a walkover (`POST .../walkover` with the winner); a knockout match never ends level whatever `allowsDraws` says (`Tournament.permitsDraws`). `TournamentDetailViewModel+Matches` runs `start`, `report`, `confirm`, `dispute` and `walkover` through `WriteGate` (one `TRY_AGAIN` repeat); every answer is the whole `TournamentDetail`, which replaces the one on screen and bumps `tournamentChanges`; a report, confirm, dispute, walkover or schedule whose answer was lost (`.network`, or the route's `.tournamentActionFailed` fallback for a 5xx) is read back before it is reported, as a join is on the event detail: the detail is refetched and `MatchWrite.landed(on:callerID:)` judges the match; when the write landed the fresh detail stands in for the answer and no popup shows (info "<action> landed for match <id> of tournament <id> despite <error>; nothing to report"), when it did not the fresh detail replaces the stale one and the popup follows, and a failed read logs "Could not read tournament <id> back after <error> on match <id>" at warning and reports the write's own error; refusals never trigger a read-back, and entry writes are not second-guessed (superseded 2026-11-01 for entry writes: see below); failures reach the popup through `GroupErrorReporter` (the shared `ErrorCenter` since 2026-11-08, the terms gate's removal); logs carry ids only ("Match r01p001 of tournament <id>: result confirmed", "Tournament <id> completed"). Views: `BracketView` (a horizontal `ScrollView` of round columns titled Final / Semi-finals / Quarter-finals / Round of N by `BracketLayout`, each later round's cell centred on its two feeders through `BracketLayout.slotHeight`), `StandingsTable` (rank, name, P W [D] L +/- Pts, the D column only while draws are allowed, the caller's row washed in the accent; plain rows, one accessibility element each), `MatchList` (every match by round with its status and, when set, its time and place), `MatchCell` (a plain fill on `Color.lilySurface`, never glass: seeds and names, the score or an en dash, the winner in ink and the loser faded (a confirmed draw fades neither), "Bye" and "TBD", a flag on an open dispute, and under the status a scheduled match's time and place, wrapping when long, an accent border on the caller's own match) and `MatchSheet` (both sides, the notice, two `numberPad` score fields `match-score-a` / `match-score-b` when a report or a record is on offer, then Report / Record / Confirm / Dispute / a Walkover menu naming the winner, every button disabled while a request runs, its own `.errorPopup`, closing once the write went through). **System rows in the room** (`MessageKind.tournamentStarted / matchResult / matchDisputed / tournamentCompleted`, `ChatMessage.tournamentId` / `matchId`): "The bracket is out" / "The schedule is out" by format (the tournament is fetched once per screen for it; "The tournament started" until then), the server-rendered "Marta 3–1 Noor", "Result disputed: Noor – Ayşe", "Marta won the tournament"; a tap opens the tournament on the Chats stack through `TournamentDestination(id:name:matchID:)`, and the detail raises that match's sheet once, after its first successful load (so Try again after an offline first load still raises it, and no reload or own write raises it again); a live one bumps `tournamentChanges` through `SystemRowContent`, the one value `ChatViewModel` holds for its system rows (its `SystemRowLinks` names what they point at (`events`, `tournaments`) and change (`eventChanges`, `tournamentChanges`); its `LinkedContent` what was fetched for them and what the backend says is gone, so a deleted game or tournament is looked up once).
- **Scheduling and reminders** (2026-10-04, slice L3). The organiser's match sheet offers "Schedule match" on any match not yet decided (`MatchActions.canSchedule`; a later round's time may be set before its sides are known): `MatchScheduleView`, pushed in the sheet, has a date picker (the match's own time, else the start or the next full hour: `MatchSchedule.proposal`), a place name prefilled with the tournament's venue (the spot stays the venue's unless picked on the map; an empty name sends the time alone; the rules are `MatchScheduleDraft`'s) and "Clear schedule" while the match has one; Save sends `PUT .../matches/{matchId}/schedule` `{scheduledAt?, location?}` (both absent clears), whose answer is the `Match` alone, swapped into the detail (`TournamentDetailViewModel.schedule`, `TournamentDetail.replacing(match:)`); the Matches list and the cell show "Scheduled", the time and the place. The backend's reminder sweep then writes a **match reminder** to both sides an hour before (an `inbox_item` of kind `match_reminder`: `{tournamentId, tournamentName, matchId, opponentName, scheduledAt, locationName?}`) and pushes it (`kind: "match_reminder"`, `tournamentId`, `matchId`, `inboxItemId`); the inbox card ("Match reminder", the tournament, "vs Riverside Rovers", the place, "Today, 12:00 · in 1 hour") and a tap on the push both open the tournament's detail on the Chats stack with that match's sheet up (`MatchReminderPayload.destination`; `TournamentOpener` fetches the tournament for its name behind a push, `PushTap.match`).
- **Invites.** `InviteRepository` has a second implementation for tournaments (`RemoteTournamentInviteRepository`: `GET /api/tournaments/{id}/invitees` in the group invitee shape, `POST .../invites {userId}` answering a `SentInvite` with `tournamentId`; `InvitePeopleViewModel` takes an `InviteTarget`, group or tournament, so the sheet is shared; its log lines and `ReportViewModel`'s go to the target's category, `.tournaments` for a tournament); the backend's `ALREADY_ENTERED` and `FORBIDDEN` read as `.inviteeAlreadyEntered` ("They're already in this tournament") and `.cannotInviteToTournament` ("Only players can invite") there. The invitee's inbox gets a `tournament_invite` item (`{tournamentId, tournamentName, type, format, teamSize, inviterUserId, inviterName, status, expiresAt, respondedAt?}`): the card shows the trophy, "**Noor** invited you to **Kickers Cup**", "Football · Single elimination · Teams of 5" and Accept / Decline; `POST /api/me/inbox/{id}/accept` answers `{item, tournament}` (no `group`: `InviteAcceptance.group` and `.tournament` are optional), the caller entered (`myEntryId`) for an individual tournament, the item flipped alone for a team one, and `InboxViewModel.accept` bumps `tournamentChanges`, reloads Mine when the accept entered the caller (their new room reaches the Chats tab) and opens the detail on Home (`navigation.open(tournament:)`), where Leave shows while registration is open, or Create team / Join team wait. A **report** of a tournament goes through `ModerationRepository` as `ReportTarget.tournament(id:)` (`targetType: "tournament"`, the room id being the tournament's).
- **Realtime (additive).** `tournament_changed {tournamentId, status, entryCount, channelEpoch, updatedAt?}` and `match_updated {match}` arrive on the tournament's room channel after every write; `RealtimeSessionController` bumps `tournamentChanges` on either (the screens refetch) and adopts a change's newer epoch; `ChatViewModel` leaves them alone.
- **Mock.** `-mock-events` ships three tournaments (`MockTournamentFixtures`, `+PadelOpen`, `+Rooms`): the "Kickers Cup", a 5-a-side bracket in Kreuzberg Kickers in registration with four teams, organised by the caller and not entered (name a fifth team and Start draws a bracket of eight with three byes; schedule the first-round match from its sheet, or give walkovers until the final decides the winner); "Tuesday Table Tennis", Marta's round robin of six players, the caller among them, under way with three results in, a score Jonas reported against the caller (so Confirm and Dispute are a tap away), a disputed match between Noor and Ayşe and the caller's next match against Dev scheduled an hour ahead at the hall (the mock draws through `TournamentSchedule`, the pure Swift copy of the backend's pairings, pinned to the shared fixtures in `lilyTests/Fixtures/pairings`, and computes the standings through `RoundRobinStandings`; its result rules are the backend's: a side's report waits, the same score from the other side confirms, the organiser's is final, a dispute reopens the match without its report and the flag stays; a same-caller repeat of a standing result, confirmation or walkover answers the detail with no write, Laurel's `MatchSides.repeats*` rule, logged "Mock <write> for match <id> of <id> repeated; answering the detail", and a dispute is never a repeat); and Noor's private "Padel Open", a singles round robin in registration with four players, which the caller is invited into (the mock inbox's oldest item) and reaches only by accepting. The rooms are in `MockGroupFixtures` (so Chats lists the two the caller is in; `mockGroupCount` keeps counting communities (removed 2026-11-02, the tests count the fixtures)), the table-tennis room has lines of its own in `MockChatFixtures` with a `tournament_started`, a `match_result` and a `match_disputed` row between them, and the caller is `callerMarker` in every stored row (an entry's member, a match's reporter or confirmer), swapped for whoever is signed in on the way out, so `-mock-user-id` works unchanged. Every write refuses a guest with `.sessionExpired` (the backend's 401; reads stay anonymous), the tournament's `channelEpoch` is the one epoch source of its room (a departure of anyone but the organiser bumps it once), and the draw and the settle (advance, table, completion) are `TournamentDetail.starting(at:)` / `settling(_:at:)`, which the mock and the test fake both call; fewer than two seeds draw nothing. `MockTournamentInviteRepository` offers the people of the caller's communities and the game hosts minus everyone already in; `MockInboxRepository` enters the caller into the Padel Open on Accept (through the tournament mock, so the room follows); `MockModerationRepository` accepts the report.
- **Try it on the simulator.** Run the `lily` scheme with `-reset-session -mock-location -mock-auth -mock-events` (the UI tests' launch), sign in with the mock Apple button, and: Home's Tournaments segment (the picker under the title — Home is segmented since 2026-11-14) lists the Kickers Cup you organise and Tuesday Table Tennis you play in; open the Kickers Cup, "Create team", then Start from its menu for the bracket, any match for its sheet and "Schedule match" (its Invite sheet is empty: every fixture person you know plays in one of its teams); open Tuesday Table Tennis for the standings, Jonas's report to confirm or dispute, your scheduled match against Dev, and "Report tournament" in its menu; the Chats tab's inbox holds Noor's invite into the Padel Open (Accept enters you and opens it with Leave showing, registration being open; Invite in its menu then offers Marta, Jonas and the rest; the room joins the Chats tab) and the match reminder (a tap opens the match).
- **Statistics.** `tournament_viewed` (the id, the format and the event type; never the name) when a detail opens; the backend records creates, joins, leaves, starts, results, completions and cancellations itself.

## Dated notes

- **Tournaments, slice L1 (2026-10-04; plan `~/.claude/projects/<project>/groups-plan/tournaments-plan.md`, section 2 the wire contract).** `Features/Tournaments/{Models,Interfaces,Implementations,ViewModels,Views}` (no `State` folder: there is no store; every list is a `TournamentListViewModel(scope:)` over `ContentFreshness` reloading on `tournamentChanges`, a `ChangeTracker` on `TournamentDependencies` (removed 2026-10-14) (`App/AppDependencies+Tournaments.swift`, one stored property on `AppDependencies`; `GroupRepositories.tournaments` in both factories). **A tournament's room is a `SportGroup` of kind `tournament`** under the tournament's id (`GroupKind.tournament`, `SportGroup.isTournamentRoom`, never a community); `GroupAccess` maps a member of one to the existing `.room` case (the plan's `tournamentRoom` powers: chat and the roster only; no new case, so `GroupActionRow`/`isMember` needed nothing), `SportGroup.caption` reads "Tournament · N players", `GroupRowContent` draws the trophy in the mark (`avatarSymbol`), `GroupDestinations.detail(for:)` opens the tournament detail for such a room (and registers `TournamentDestination` + `DiscoverTournamentsDestination` on every stack), `ChatView.infoButton` pushes `TournamentDestination`, and the group mock's Discover skips rooms (`isCommunity`), as the backend's does. The location and group ref reuse `EventLocation` / `EventGroupRef`: Laurel's B1 reuses its `LocationDto` (nested `coordinate`) and `GroupRefDto` (`isDeleted`), so the plan's `{name, latitude, longitude}` / `deleted` shorthand is not the wire. `TournamentDetailView` fetches by id (`TournamentDetailViewModel(destination:)`, the name shown until it answers, a loaded detail kept on a failed reload), so there is no `TournamentLoaderView`; every entry write answers an `Entry` alone and the view model refetches the detail after it (`refetch()` became `load(reportingFailures: false)` 2026-10-11) (one GET; the `onChange` that `GroupDestinations` registers only bumps `tournamentChanges`, which every list reloads on; `TournamentListViewModel.add` is what a create from the group segment uses, `replace` waits for a list that holds the detail's row). `TournamentParticipation` has no "organiser" case: the organiser may also enter, so they get Join / Create team like anyone and the "You organise this tournament" notice sits above the control; the organiser's own actions are the menu's (Edit, Cancel; Start/Invite/Report are L2/L3 and are **left out** of `TournamentMenu`, not disabled). The Bracket/Standings and Matches segments exist in `TournamentDetailSection` and show `AppBranding.Tournaments.resultsPending` until L2 draws them. `TournamentSchedule.Pairing` is exactly the fixture shape (`lilyTests/Fixtures/pairings/*.json`, copied from the plan's `tournaments-contract`; the files reach the bundle flat, `Bundle(for:).url(forResource:withExtension:)`), and `TournamentScheduleTests` decodes each file into `[Pairing]` and compares with `pairings(format:seeds:)` by `==`; `RoundRobinStandings` is the mock's table (B2's rule). `TournamentDraft.allowsDraws` is `Bool?` (nil follows `EventType.allowsDrawsByDefault`: football, basketball, volleyball) and the form binds `resolvedAllowsDraws`; the deadline is a segmented picker "Until the start | Earlier" (never a `Toggle`), the create form offers type/format/team size/visibility, an edit never (`TournamentDraftEditing.allowsStructureChanges` is a protocol requirement, true on create and false on edit (`self is CreateTournamentViewModel` until 2026-10-14)) and after the start also no schedule/draws/entries (`isLocked`). `AppBranding.Tournaments.Create.message(for:format:)` takes the format because the entries cap depends on it. The `204` routes (`removeEntry`, an emptied `leave`) decode through `NoContent` / `OptionalBody` (`Core/Networking/Models/EmptyBody.swift`; `URLSessionAPIClient.decode` answers `EmptyDecodable.empty` for empty data, the first empty answers the client meets). `Coordinate.queryItems` moved out of `RemoteEventRepository` into `Core/Networking/Models/Coordinate+QueryItems.swift` for the two Explore lists; `GroupTypeFilterButton/Panel` became `TypeFilterButton/Panel` over a `Binding<EventType?>` in `Core/UI/Components`; `CapacityBar` draws through the new `EntriesBar(fillRatio:text:isFull:isNearlyFull:showsTrack:)` (removed 2026-11-02; `EntriesBar(event:)`). Mock: `MockTournamentFixtures` stores the caller as `callerMarker` and `MockTournamentRepository.resolved` swaps the signed-in id in on the way out (so `-mock-user-id` works); `MockGroupRepository+Tournaments` registers, syncs, admits into and leaves rooms; `MockGroupFixtures.make` appends `MockTournamentFixtures.rooms`, so Mine has six rows (`AppDependenciesTests`, `MockGroupRepositoryTests` count them) while `mockGroupCount` stays 6 communities (removed 2026-11-02, the tests count the fixtures); the Kickers Cup's room uses the generic chat lines, the table-tennis room has lines of its own (`MockChatFixtures.tournamentLines`), and no `tournament_started` system row exists yet (the kind is L2's). `ErrorMessageMapper.message(for:)` routes the 17 tournament cases together with the people cases to `peopleMessage`, whose default falls to `tournamentMessage` (the main switch was at the complexity limit) (2026-11-02: the tournament cases have their own arm of `message(for:)` since wave 3 freed the slot); `BackendErrorCode` links the 15 codes of 2.6 in two switches (`tournamentError`, `entryError`). Lessons: a segmented `Picker` inside a `Form` section draws no label, so the form's format, registration and draws pickers carry a caption above them (`TournamentDraftForm.captioned(_:content:)` (replaced by `CaptionedControl` 2026-10-14), the type chips' look; "Allowed | Not allowed" alone said nothing about draws, seen in the 2026-10-04 screenshots); `TournamentEntry.fixture(captainUserId:members:)` and `Tournament.fixture(maxEntries:entryCount:)` keep the memberwise order; `APIJSONCoding.makeEncoder()` has no sorted keys, so a two-key payload is compared decoded, not as text; a `try await` inside `#expect(...)` does not compile (hoist it); `NavigationPath.count` needs `import SwiftUI` in a test; a main-actor default argument (`NoPushOptIn()`) in a harness warns, so take an optional and build it in the body. Tests: `lilyTests/Tournaments/*`, `AppDependenciesTournamentTests`, the room cases in `GroupAccessTests`, `MyGroupsStoreTests.communitiesLeaveTournamentRoomsOut`, `SportGroupCaptionTests`, `TournamentCodingTests` (`ContractSamples.tournament/startedTournament/entry/match/confirmedMatch/standing/tournamentDetail/tournamentRoom` in `lilyTests/Support/TournamentFixtures.swift`); UI `LilyTournamentTests` (four cases). L2 picks up: the bracket, standings and matches segments, `start()`/results in `TournamentDetailViewModel+Matches` (the repository and mock already implement start, report, confirm, dispute, walkover and schedule, with `MockTournamentRepositoryTests` pinning them), `MessageKind.tournamentStarted/...` with the system rows, and a Start item in `TournamentMenu`.
- **Tournaments, slice L2 (2026-10-04): start, bracket, standings, results.** `TournamentDetailViewModel+Matches` (`showsStart`/`canStart`/`startBlockedReason` moved into `TournamentPermissions` 2026-10-11; `showsStart` = organiser in registration, `canStart` = `Tournament.canStart`, `startBlockedReason` "Needs at least N teams/players" for the menu item's subtitle; `actions(for:)`, `isMine`, `entry`, `entryName` ("TBD" for a side no feeder decided); `start()`, `report(_:scoreA:scoreB:)`, `confirm`, `dispute`, `walkover(_:winnerEntryID:)`, every one through the main file's `perform`, which now answers `Bool` (`@discardableResult`) so a sheet can close on success, and every answer the whole `TournamentDetail` through `accept` -> `onChange` -> `tournamentChanges`; logs ids only, plus "Tournament <id> completed" when the status flips). **`MatchActions`** (`Features/Tournaments/Models`, pure, `MatchActionsTests`) is the one rule for who may do what: nothing before the start, after the end, for guests, outsiders or someone else's match; a side `canReport` while `isReadyForResult` and the other side has not reported, `canConfirm`/`canDispute` once it has (the reporter judged by entry membership, so a teammate's report is the caller's own: `awaitsOtherSide`), the organiser `canRecord`/`canWalkover` while ready and `canConfirm` a reported score, never disputes; after a dispute the match is `pending` again, so a side may report afresh while the sheet also says "Disputed. The organiser decides." (the plan's "organiser can override" with the sides still free to agree; a product call, not a bug); `TournamentRole` already lets the organiser win over their own entry, so an organiser who plays records. **Views** (`Features/Tournaments/Views`): `TournamentResultsSegment` (the empty state `AppBranding.Tournaments.notStarted` until `matches` is non-empty, then `StandingsTable` for a round robin or `BracketView` for a bracket under `.results`, `MatchList` under `.matches`), `BracketView` (a horizontal `ScrollView` of `bracketColumnWidth` columns titled by `BracketLayout.roundTitle`; every cell is `frame(height: matchCellHeight)` inside a slot of `BracketLayout.slotHeight(round:cellHeight:spacing:)` = `(h + s) * 2^(round-1) - s`, so a later round's match sits level with the middle of its two feeders; `.padding(.horizontal, -Spacing.xl)` + `.contentMargins(.horizontal, Spacing.xl, for: .scrollContent)` lets the columns scroll under the detail's padding to the screen edge), `MatchCell` (a plain `Color.lilySurface` fill in `Radius.md`, never glass: seed, name, the flag `Symbols.disputed` and the score or `Match.noScore` per side, the winner semibold in `lilyInk`, the loser at `Opacity.matchLoser`, an empty side `.secondary` reading "Bye" on a bye and "TBD" otherwise, `Opacity.ownMatchStroke` border on the caller's match; `showsDetails` adds the status caption (`Match.status(_:)`, "Disputed" in accent) and the scheduled time and place), `StandingsTable` (HStack rows with fixed number columns `standingsRankWidth/StatWidth/DifferenceWidth/PointsWidth`, the name flexible, the D column only while `allowsDraws`, the caller's row on `Color.lilyAccent.opacity(standingsHighlight)`; `.accessibilityElement(children: .combine)` then `standing-<entryId>` per row and `.contain` on the table, so a UI test reads one row's label and asserts its rank prefix and points suffix; a `Grid` was not used because a `GridRow` cannot be one accessibility element with an identifier nor carry a row-spanning background), `MatchList` (rounds as `RoundTitle` sections of `MatchButton`s, the `.plain` button with the `match-<id>` identifier that `BracketView` uses too, with a fixed `height` there), `MatchSheet` (`.sheet(item:)` with `DetailSheet.match(id:)`; reads the match from `viewModel.detail` so a write's answer changes it under the sheet; the cell, a notice (`disputedNotice`, `awaitingOtherSide`, or `reported(by:score:)` naming the entry of `reportedBy`), two `numberPad` `lilyField()` fields `match-score-a`/`match-score-b` at `scoreFieldWidth` seeded from the match's scores when `takesScore`, "Draws are not allowed in this tournament" in accent under a tied score where `!allowsDraws` (the button stays disabled), then Record or Report (prominent, `match-record`/`match-report`), Confirm (prominent, `match-confirm`), Dispute (glass, `match-dispute`) and a Walkover `Menu` (`.menuStyle(.button)` + `lilyGlassButton`, `match-walkover`, items `match-walkover-<entryId>` reading "<name> wins by walkover"); everything disabled while `isBusy`; its own `.errorPopup`; `dismiss()` when the write answered `true`). `TournamentConfirmation` (`Models`; `cancel`, `leave`, `start`, `removeEntry`; `title(name:)`, `message(entries:)` for the start alone, `buttonTitle`, `isDestructive` false for the start) replaced the detail's private enum; the dialog gains a `message:` closure and the start's button has no destructive role; after a start the detail switches `section` to `.results`. `TournamentMenu` gained `onStart` and the Start item between Open chat and Edit: `Button(action:) { Label(...); if let reason { Text(reason) } }` draws the reason as the menu item's subtitle, `.disabled(!canStart)`, identifier `tournament-start`. `TournamentDestination` gained `matchID: String?` (default `nil`; `Hashable` with it): the detail's `.task` calls `showLinkedMatchIfNeeded()` after the load, which selects `.matches` and presents that match's sheet once (`hasShownLinkedMatch`) (both removed 2026-10-11: `linkedMatchToShow`/`consumeLinkedMatch()` on the view model). **Chat**: `MessageKind.tournamentStarted/matchResult/matchDisputed/tournamentCompleted` (wire names of 2.4; `isTournamentNote`), `ChatMessage.tournamentId`/`matchId` (hand-written `CodingKeys` + `init(from:)` extended, kept by `markingDeleted()`; `ContractSamples.tournamentStartedMessage/matchResultMessage/matchDisputedMessage/tournamentCompletedMessage` in `TournamentFixtures.swift` put the two ids last, as Laurel appends them). **`ChatViewModel` gained no stored property**: `events` + `eventChanges` became one `links: SystemRowLinks` (since 2026-10-14 inside `systemRows: SystemRowContent`) (`Features/Chat/Models`: `events`, `tournaments`, `eventChanges`, `tournamentChanges`, and `recordChange(for kind:)`, which `+Live` calls for every live message: `event_created` bumps the events, a tournament note the tournaments, text nothing) and `linkedEvents` became `linked: LinkedContent` (`events` + `tournaments` by id); `AppDependencies.makeChatViewModel` and `RealtimeHarness.makeChatViewModel` build the links. `ChatViewModel+Events`: `systemText(for:)` switches on the kind ("The bracket is out" / "The schedule is out" by the linked tournament's format, "The tournament started" until it loaded; a result shows its `text` or "A result is in"; "Result disputed: <text>"; "<text> won the tournament"), `loadLinkedContent(for:)` (was `loadEvent`) fetches a game by `eventId` and, for a started note only, the tournament by `tournamentId` (a failure is a warning, the row keeps its fallback), `destination(for:) async -> SystemRowDestination?` (was `eventToOpen`): `.event(SportEvent)` fetched and reported on failure, or `.tournament(TournamentDestination(id: tournamentId, name: linked name ?? group.name, matchID: message.matchId))` **without a fetch**, because the room is the tournament and `group.name` is its name; `SystemRowDestination.open(through:)` pushes either onto the Chats stack and `ChatTranscript` calls it. `SystemMessageRow` draws `Symbols.tournament` for a tournament note and `Symbols.disputed` for a dispute (the review dropped the unused `reportResult`/`confirmResult`/`dispute` symbols; `walkover` and `scheduled` stay). **Mock**: `MockTournamentFixtures.tableTennisReport` (Jonas reported 3–2 over the caller in `r02p003`, status `reported`) and `tableTennisDispute` (Noor 3–1 over Ayşe in `r02p002`, then `disputing()`: pending, flagged, scores kept), built by `tableTennisMatches(...)`; `MockTournamentRepository.resolved` now also maps a match's `reportedBy`/`confirmedBy` from `callerMarker` (`TournamentMatch.replacingUser`, a method because the fields are `private(set)`), without which `MatchActions` read the caller's own report as the other side's; `MockChatFixtures.tournamentLines` are `TournamentLine`s (sender, kind, text, matchID) and the table-tennis room opens with a `tournament_started` row first, "Marta 3–1 Noor" (`match_result`, r01p001) and "Noor – Ayşe" (`match_disputed`, r02p002) between the lines; the mock's result rules were checked against plan section 3 and needed no change (a side's same score confirms, a different one re-reports, the organiser is final, walkover needs the winner in the match, the final completes). The mock posts no live system row after a mock result (the tournament mock does not hold the chat mock): the fixtures carry the rows. Copy in `AppBranding+TournamentResults.swift` (`nonisolated extension AppBranding.Tournaments`: `start`, `notStarted`, `toBeDecided`, `bye`, `startConfirmationTitle/Message`, `startNeeds`, `enum Match`, `enum Standings` with the P/W/D/L/Pts headers localised as abbreviations) and `AppBranding+ChatTournaments.swift`; `resultsPending` and its key are gone. Tests: `MatchActionsTests`, `TournamentDetailMatchesTests`, `TournamentConfirmationTests`, `TournamentSymbolsTests` (every tournament SF Symbol exists; a misspelt name fails there instead of drawing nothing), `TournamentSystemMessageTests`, `ChatViewModelTournamentRowsTests`, the slot case in `BracketLayoutTests`, the report/dispute/walkover/completion cases in `MockTournamentRepositoryTests` (`aPlayersReportWaitsForTheOtherSide` now picks a `.pending` match: the first undecided one is Jonas's report); `FakeTournamentRepository+Matches` applies results like the backend (advance, complete) and records `reports`, `confirmedMatchIDs`, `disputedMatchIDs`, `walkovers`; `ChatMessage.fixture` keeps `text` for a tournament note (it drops it for every other system kind) and took `tournamentID:`/`matchID:`; `MessageKindTests` uses `poll_created` as its unknown kind now. UI: `LilyTournamentTests/testOrganizerStartsAndTheBracketShows` (a fifth team, then Start from the menu, `app.sheets.firstMatch.buttons["Start tournament"]`, the bye cell's label contains "Bye") and `testConfirmingAndReportingResultsUpdateTheStandingsAndTheMatches` (the plan's `testReportingAResultUpdatesTheStandings`, renamed because a side's report alone never moves the table under the plan's own rules: it confirms Jonas's report first, reads his standings row by `standing-01J9ENTRYTT00000000000001` with `hasPrefix("1")` and `hasSuffix("6")`, then reports 1–3 against Dev and finds "Reported" in that row's label); helpers in `LilyTournamentTests+Helpers.swift` (`openKickersCup`, `openTableTennis`, `createTeam(named:)`, `pickSection(_:)` swiping down until the picker is hittable, `openMatch(_:)`). Rendering lessons (screenshots `/tmp/tournaments/L2-shots/`, 2026-10-04): a `Button(action:) { Label(...); Text(reason) }` inside a `Menu` renders the second `Text` as the item's subtitle, and `.disabled` dims it only faintly on glass in dark mode, so the subtitle is what tells the organiser why; a `confirmationDialog(presenting:)` raised from a toolbar `Menu` renders as a popover anchored at the menu button on iPhone, and `app.sheets.firstMatch.buttons[...]` still finds its button; the standings' number columns are 22/22/36/32 pt with `Spacing.xs` gaps, which leaves about 140 pt for a name on a 402 pt screen (wider columns squeezed it under 70 pt); the bracket's second column peeks in at the right edge as the scroll hint, like the group carousel's; a screenshot run that scrolled a detail far down must relaunch before a tab tap (the L1 lesson again).
- **Tournaments, contract check 1 (2026-10-04; Laurel `cd983f6` against Lily L1+L2).** `TournamentContractTests` holds Laurel's strict-JSON literals verbatim (`TournamentControllerIt`, `TournamentMatchControllerIt`, `GroupControllerIt`'s room; the system rows built in `MessageResponse`'s field order under `@JsonInclude(NON_NULL)`) in `LaurelTournamentJSON` and decodes them with the app's conventions, and compares the five-entry bracket literal match for match with `TournamentSchedule.pairings`, so a drift on either side fails a test. Fixed on the Lily side: **`MATCH_NOT_FOUND`** (B2's 404 for a well-formed match id that names nothing) is `BackendErrorCode.matchNotFound` -> `AppError.matchNotFound` with copy in all seven languages (`matchError` in `APIFailureMapping` and `matchMessage` in `ErrorMessageMapper+Tournaments` are third switches, because the tournament and entry ones stood at nine cases); **a knockout match refuses a draw whatever `allowsDraws` says**: `Tournament.permitsDraws` (= `allowsDraws && format == .roundRobin`) is what `MatchSheet`, `StandingsTable` and the mock read, and the Kickers Cup fixture now carries `allowsDraws: true` (football's default, as the backend fills it), so the sheet's "Draws are not allowed" shows on a bracket; **`TournamentMatch`'s transitions follow `MatchWrites`**: `reporting` (the reporter stamped; replaced `scored(confirmed: false)`), `recording` (the organiser's score, stamped as reporter and confirmer alike; replaced `scored(confirmed: true)`), `confirming` (keeps the reporter), `disputing` (open again, `scheduled` when the match has a time, else `pending`; the score and the reporter dropped; `isDisputed` set **for good** and never cleared by a later result) and `walkover` (drops any report), so the screens read `TournamentMatch.isOpenDispute` (`isDisputed && status.isOpen`; `MatchStatus.isOpen` = pending or scheduled) for the flag, the "Disputed" caption and the sheet's notice, and a match settled after a dispute reads "Played"; the L2 note's "scores kept" on `r02p002` is history. The mock's refusals come in `DynamoTournamentMatchService`'s order (`MockTournamentRepository+Matches`): not in progress -> `MATCH_NOT_READY` whoever asks, a missing match -> `MATCH_NOT_FOUND`, then `NOT_IN_MATCH`, then the open check and the draw; a report is answered (confirm **or dispute**) by the other side or the organiser only, judged by entry membership (`reportedBySide`), and the reporting side reports again instead; a round robin completes when its last open match settles, the table's leader as winner (the mock never completed one before); walkover and schedule check the status before the organiser; `+Entries` reads the entry's refusal before the root's (`joinTeam`: gone -> already in -> full -> registration) and `leave` judges who may remove before the registration window; `update` locks on the fields alone (Laurel compares them for any status but registration, completed and cancelled included; the detail still hides Edit once over, Lily's choice); Mine's finished ones order by `completedAt ?? updatedAt ?? createdAt`. **An edit of a started tournament** sends the schedule as stored, so `TournamentDraft.Rules` gained `judgesSchedule` (`editing(entryCount:isLocked:)` sets it false once started; `EditTournamentViewModel.isLocked` reads it) and `scheduleIssues` skips the start and the deadline then: until this change a past `startsAt` made every rename of an in-progress tournament `.startsAtTooSoon` and `canSubmit` false. Confirmed, nothing to change: every key, nesting (`location.coordinate`, `group.isDeleted`), enum wire value, `{items}` answer and payload; optionals omitted, never `null`; Laurel writes no `attachments` key on a system row (`toResponse` passes `null`) and Lily reads a missing one as `[]`; the pairing fixtures are byte-identical in the plan folder, Laurel and Lily; every Lily route, method and query name (`scope`, `lat`, `lon`) exists in Laurel (its `type` filter on `GET /api/tournaments` is unused: Discover narrows on device). Kept as Lily's narrower product choices, not contract breaks: `MatchActions` offers the organiser no Dispute (they record instead; Laurel would accept one) and hides Report from a side once the other side reported (Laurel would let a different score replace the report; Lily's side disputes first). Handed to B3 (`/tmp/tournaments/contract-check-1.md`): Laurel's `InteractionKind` has no `TOURNAMENT_VIEWED` and `InteractionRequest` no `tournamentId`/`tournamentFormat`, so a statistics batch carrying Lily's `tournament_viewed` is refused whole (`400`, the kind is unreadable) and every interaction in it is lost until B3 adds the kind plan 2.5 names. Tests: `TournamentContractTests`, `TournamentMatchTransitionTests`, `MockTournamentRepositoryRulesTests` (took `aPlayersReportWaitsForTheOtherSide` over from the main mock suite, which sits at the type-body limit), the locked cases in `TournamentDraftTests` and `EditTournamentViewModelTests`, `MATCH_NOT_FOUND` in `ErrorHandlingTests`.
- **Tournaments, slice L3 (2026-10-04; completes the plan: scheduling, invites, inbox, reminders, moderation, realtime). Laurel B3's JSON is the contract (`/tmp/tournaments/B3-notes.md`), pinned verbatim in `LaurelTournamentInboxJSON` (`lilyTests/Support/TournamentInboxFixtures.swift`; folded into `ContractSamples` 2026-11-02, `sentInvite` and `inboxItemEnvelope` became `tournamentSentInvite` and `tournamentInboxItemEnvelope`) and decoded by `TournamentInboxContractTests`.** The model in one paragraph, for whoever reads this first: a tournament's **room is a `SportGroup` of kind `tournament` under the tournament's id** (so every chat, realtime and report route keyed by a group id takes the tournament's), `MyGroupsStore.communities` leaves rooms and conversations out of "your groups", entries are players alone (`teamSize` 1) or teams a captain names and teammates join (one entry per user, seeds in registration order), the organiser may also enter and wins over their entry (`TournamentRole`), the server draws the matches (`TournamentSchedule` is the mock's copy, pinned to the shared pairing fixtures in `lilyTests/Fixtures/pairings`), results follow `MatchActions`, and `tournamentChanges` (one `ChangeTracker`, owned by `GroupDependencies` since L3 so the realtime controller shares it; `TournamentDependencies` (removed 2026-10-14) is now a plain two-field struct) is how every list, segment and detail learns of a change made elsewhere: the lists through `ContentFreshness`, the detail through `TournamentDetailViewModel.loadIfNeeded()` (the view's one `.task(id: tournamentChanges.version)`), which reloads when the version moved past `acknowledgedVersion`, the one `accept` records after telling the lists, so an own write costs no second request (found by the L3 review: until then the open detail never heard a live `match_updated`). **Inbox kinds:** `InboxItemKind.tournamentInvite` (`tournament_invite`, payload `tournamentInvite`: `TournamentInvitePayload {tournamentId, tournamentName, type, format, teamSize, inviterUserId, inviterName, status, expiresAt, respondedAt?}`) and `.matchReminder` (`match_reminder`, payload `matchReminder`: `MatchReminderPayload {tournamentId, tournamentName, matchId, opponentName, scheduledAt, locationName?}`, `destination` = `TournamentDestination(id:name:matchID:)`), both optional stored properties on `InboxItem` (`Features/Inbox/Models/TournamentInboxPayloads.swift`); `InviteAnswer` (`Models/InviteAnswer.swift`) is the protocol the group and tournament invite payloads share (`isOpen(now:)`, `statusCaption(now:)`), `InboxItem.inviteAnswer` the one the mock and the cards read, `InboxItem.responding(_:at:)` flips either kind, `InboxTimeCaption.text(for:now:calendar:)` is the one "Today, 12:00 · in 1 hour" formatter both reminders use. **`InviteAcceptance` is `{item, group?, tournament?}`** (B3: no `group` key on a tournament accept; `myEntryId` set when the accept entered the caller, absent for a team tournament): `InboxViewModel.accept` branches on which is present (a group: `myGroups.add` + `open(chat:)`; a tournament: `tournamentChanges.recordChange()`, `myGroups.reload()` when the accept entered the caller (the room is theirs now, and `MyGroupsStore` has no `SportGroup` to `add`), then `navigation.open(tournament:)`, the detail on Home, where Leave or Create team waits; log `Invite <id> accepted into tournament <tid>[ as entry <eid>]`), `openTournament(for:)` pushes `reminder.destination` on the Chats stack without a fetch (the detail fetches, like a system row). Cards: `InboxCardParts.swift` (`inboxCard()`, `InviteSentence` (the bold names through the two `\u{FFFC}` markers), `InboxInviteCard<Mark, Details>`, `InboxInviteActions`, `InboxOpenCard<Details>`) is what `InboxItemRow` and `InboxItemRow+Tournaments` (`TournamentInviteCard` with the trophy and "Football · Single elimination · Teams of 5" (`AppBranding.Tournaments.inviteDetails`), `MatchReminderCard` with "vs Dev", the place and the time) are built from; identifiers unchanged (`inbox-item-<id>`, `inbox-accept-<id>`, `inbox-decline-<id>`). **Invites:** `InvitePeopleViewModel` takes an `InviteTarget` (`.group(id:)` / `.tournament(id:)`, `logName` for the log lines) instead of a `SportGroup`; `InviteRepository` keeps its `groupID:` labels (the room id is the tournament id) and gains `RemoteTournamentInviteRepository` (`Paths.tournamentInvitees(id:)` decoding `Page<InviteCandidate>`, `Paths.tournamentInvites(id:)` with `SendInvitePayload`; `ALREADY_ENTERED` -> `.inviteeAlreadyEntered`, `FORBIDDEN` -> `.cannotInviteToTournament`, both new `AppError`s with copy in `ErrorMessageMapper+Tournaments`' fourth switch; the rest keep the shared mapping) and `MockTournamentInviteRepository` (entrants and the organiser while registration is open, the pool minus everyone in); `SentInvite.groupId` is optional and `tournamentId` new. The mock's candidate pool and sent-invite ledger moved out of `MockInviteRepository` into `MockInviteCandidatePool` + `MockInviteLedger` (`Features/Groups/Implementations/MockInviteCandidatePool.swift`), shared by both mocks. `TournamentMenu` gained Invite (`tournament-invite`, `canInvite` = organiser or entrant while `isRegistrationOpen`) and "Report tournament" (`tournament-report`, `canReport` = signed in and not the organiser) (both on `TournamentPermissions` since 2026-10-11); `TournamentDetailView` mounts `InvitePeopleSheet` over `makeTournamentInvitePeopleViewModel(for:)` and `ReportSheet` over `makeReportViewModel(for: .tournament(id:), title:)`. **Report:** no report UI existed before L3 ("Report group" and the message menu's Report were disabled placeholders and still are); `ReportViewModel` + `ReportSheet` (`Features/Groups/{ViewModels,Views}`: an inline `Picker` of `ReportReason` over `reason: ReportReason?` so nothing is preselected, a comment `TextField` capped at `AppConfig.Moderation.commentMaxLength`, `DraftSubmitButton` Send, then `EmptyStateView` "Thanks, we'll look into it" with Done; identifiers `report-comment`, `report-submit`, `report-done` in `AccessibilityIdentifiers+Moderation.swift`, where the unused placeholders of `+Groups` went; the reason rows carry none, since an inline `Picker`'s rows are cells XCUITest finds by label) and `ReportTarget.tournament(id:)` (`Kind.tournament`, `groupID` = the id). Wiring "Report group" onto it is a two-line follow-up. **Scheduling:** `MatchActions.canSchedule` is the organiser's on any match not yet decided (`!isDecided`, the backend refuses a confirmed match alone, so a later round's time may be set before its sides are known; `MatchActionsTests` changed accordingly), `MatchSheet` pushes `MatchScheduleView` in its own `NavigationStack` (`match-schedule`), whose state and rules are the pure `MatchScheduleDraft` (`Models`; opened from `MatchSchedule.proposal(for:in:now:calendar:)`: the match's own time, else `max(startsAt, the calendar's next full hour)`, at the tournament's venue; `earliest` = `min(now, the match's time)` so a past schedule stays within the picker; `location(venue:)` = the trimmed name at the picked spot or the venue, `nil` without a name; `isValid` caps the name at `locationNameMaxLength`): a `DatePicker` `match-schedule-time`, a place `TextField` `match-location-name`, a `NavigationLink` to `LocationPickerView`, "Clear schedule" `match-schedule-clear` while the match has one, Save `match-schedule-save` as a `DraftSubmitButton`; `TournamentDetailViewModel.schedule(_:_:)` sends `PUT .../schedule` and swaps the answered `Match` into the detail (`TournamentDetail.replacing(match:)`; log `Match <id> of tournament <tid>: scheduled` / `schedule cleared`), and `onDone` dismisses the whole sheet. **Push tap:** `PushTap` (`.event(id:)` / `.match(tournamentID:matchID:)`, `logName`) is what `PushPayload.tap(from:)` reads (`kind` `event_reminder` -> `eventId`; `match_reminder` -> `tournamentId` + `matchId`, the `inboxItemId` unused) and what crosses to the main actor; `PushEventRelay.notificationTapped(_:)`, `PushCoordinator.handleTap(_:)` / `pendingTap` / `openPendingTap()` (`AppRootView` calls it after the restore), and `TournamentOpener` (`Features/Tournaments/Services`, built in `PushDependencies` next to `EventOpener`) fetches the tournament for its name and pushes `TournamentDestination(id:name:matchID:)` on the Chats stack (Home while chat is off, like `EventOpener`). `TournamentDetail` has a file of its own now (`Models/TournamentDetail.swift`, with `opponent(in:of:)`, the one lookup of the other side the mock reminder and its test share). **Realtime:** `RealtimeEnvelope.tournamentChanged(TournamentChange)` (`Features/Tournaments/Models/TournamentChange.swift`, decoded from the envelope's own decoder since its fields sit beside `type`; `groupID` = `tournamentId`, `channelEpoch` carried) and `.matchUpdated(TournamentMatch)` (under `match`); `init(from:)` became three helpers (`chatEvent`, `groupEvent`, `tournamentEvent`) because one switch had reached the complexity limit; `RealtimeSessionController+Routing` bumps `tournamentChanges` on both and adopts a change's newer epoch (the `member_left` branch moved into `applyMemberLeft` for the same limit), `ChatViewModel+Live` leaves both alone. **Completed detail:** `TournamentHeader(winnerName:)` draws "Winner: <entry>" with `Symbols.winner` (`trophy.fill`) in the accent under the title when `status == .completed` (`TournamentDetailViewModel.winnerName`, identifier `tournament-winner`) and "This tournament was cancelled." for a cancelled one. `Interaction.tournamentViewed` already sent exactly B3's `kind`, `occurredAt`, `tournamentId`, `tournamentFormat`, `eventType` (`InteractionTests` pins the keys now). **Mock:** a third fixture, Noor's private "Padel Open" (`MockTournamentFixtures+PadelOpen.swift`: singles round robin, four players, `padelOpenID`), the caller invited and not in, so it is off Explore, off Mine and unreadable until the accept (`MockTournamentFixtures.ids` is the list `MockGroupFixtures.roster` and the rooms follow; `rooms(now:)` gives a room **no membership** when the caller neither organises nor plays, in `+Rooms.swift`, split out for the type-body limit); the caller's table-tennis match against Dev (`tableTennisScheduledMatchID` `r03p002`) is `scheduled` `mockReminderLead` ahead at `tableTennisLocation`, which the match reminder names; `MockInboxFixtures` has four items, ids renumbered oldest first (`tournamentInviteID` 1, `reminderID` 2, `matchReminderID` 3, `inviteID` 4; `LilyChatTests` mirrors the new literals and the group invite stays the newest, so the Chats row's preview is unchanged); `MockInboxRepository(groups:tournaments:...)` notes its pending tournament invites with `MockTournamentRepository.noteInvitee(of:)` (the mock's `invitedUserIds`: `readable` opens a private tournament to its invitee, as B3 does), enters the caller through `join` on an individual accept (the entry before the flip, as the backend's transaction) and answers `tournaments.invited(id)` (the resolved tournament whoever may read it); the Kickers Cup has nobody left to invite in the mock, since every fixture person the caller knows plays in one of its teams, so the invite sheet with people is the Padel Open's after the accept; `GroupRepositories.mock` builds the tournament mock first and hands it to the inbox and tournament-invite mocks. `GroupDependencies` now stores `repositories: GroupRepositories` and exposes the repositories as computed properties (the computed forwarders removed 2026-11-02; `AppDependencies` reads `groups.repositories.<name>`), which took its init off the function-length limit. Tests: `TournamentInboxContractTests`, `InboxViewModelTournamentTests`, `RemoteTournamentInviteRepositoryTests`, `MockTournamentInviteRepositoryTests`, `MockTournamentFixtureTests`, `RealtimeTournamentRoutingTests`, `TournamentOpenerTests`, `ReportViewModelTests`, the schedule cases in `TournamentDetailMatchesTests`, `RemoteTournamentRepositoryTests` and `MatchActionsTests`, the match-reminder cases in `PushCoordinatorTests`/`PushModelsTests`/`PushEventRelayTests`, the tournament cases in `MockInboxRepositoryTests`, `InvitePeopleViewModelTests`, `RemoteModerationRepositoryTests`, `ErrorHandlingTests`, `InteractionTests`, `AppDependenciesTournamentTests`; `FakeInboxRepository.acceptedTournament`, `FakeTournamentRepository.schedules` (its `schedule` stores the match now), `GroupHarness.tournamentChanges` + `makeInvitePeopleViewModel(for target:)`, `PushHarness.tournaments` + `makeTournamentOpener()`, `SentInvite.fixture(groupID:tournamentID:)`. UI: `LilyTournamentTests/testOrganizerSchedulesAMatchAndTheMatchShowsTheTime` and `testAcceptingATournamentInviteOpensTheDetail` (helpers `startKickersCup()`, `openInbox()`; after an accept the Chats stack still shows the inbox, which hides the tab bar, so the test returns through `app.tabBars.buttons["Chats"]` and waits for the "iskra" bar, never `openChatsTab()`). Follow-ups the review named and L3 left (the first and the third done in contract check 2, next bullet): `TournamentDetailViewModel+Entries.enter` (since L1) does not reload Mine after a join either, so a room entered from the detail reaches the Chats tab on Mine's next stale load; "Report group" and the message menu's Report are still disabled placeholders though `ReportSheet` would serve both; `InvitePeopleViewModel` and `ReportViewModel` log tournament work under `.groups`. Deviations from the plan: Invite via `InviteRepository` with `groupID:` labels rather than a new `TournamentInviteRepository` protocol (the room id is the tournament id, and the sheet is shared); `TournamentOpener` as a sibling of `EventOpener`, not a generalised `ContentOpener`; the organiser may schedule a match whose sides are not yet known (the backend allows it; B3's sweep skips such a match); the mock's third tournament is private (the plan's "invite-only standalone" story) so Explore and `upcoming` are unchanged. Rendering lessons (screenshots `/tmp/tournaments/L3-shots/`, 2026-10-04): the Matches list showed "Bye" twice on a bye (the empty side and the status caption), so `MatchCell` leaves the caption out for a bye unless a schedule is set (`hasDetails`); the report sheet's inline title was squeezed to "Report tourna…" by a "Send report" capsule, so the bar button reads "Send" (`AppBranding.Moderation.send`, the create form's one-word lesson again; the "Send report" key is gone); a `Form` section headed "Time" over a `DatePicker` labelled "Time" said it twice, so the section is headed "When" (`Schedule.when` = `Events.Create.startsAt`); the four inbox cards fit one screen, the invite card's trophy sits in the secondary tint like a group's initials and the reminder's in the accent like the game's calendar; `TournamentParticipation` reads `.leave` while registration is open, so a test that enters through an accept waits for `tournament-leave`, not "You're in" (that caption is the closed-registration state the table-tennis walk sees). `XCUIScreen` screenshots are taken by a throwaway subclass of the UI test class whose helpers it needs, which means dropping `final` from that class for the capture run and restoring it with the file's deletion (superseded 2026-10-11: an `@objc @MainActor func testShots...()` in an `extension` of the `final` class is discovered too).
- **Tournaments, contract check 2 (2026-10-04; Laurel B3 `15e8eb8` + `a4bee2a` against Lily L3 `c2734cb`).** Every B3 shape agreed with Lily already (the two inbox kinds and both accept answers, `expiresAt` judged the same to the second, the invite routes and their codes, the schedule body and its `Match` answer with a schedule allowed before the sides are known and a dispute reopening to `scheduled`, `tournament_changed`/`match_updated`, the push data keys at the payload's top level, the report body, `tournament_viewed`, every error code), so Laurel changed nothing; `TournamentInboxContractTests` now also pins the `inbox_item` envelope carrying the tournament kinds and the schedule request body against `TournamentMatchControllerIt`'s literal (`LaurelTournamentInboxJSON.inboxItemEnvelope`, `.scheduleRequest`; `ContractSamples.tournamentInboxItemEnvelope` since the 2026-11-02 fold). Lily fixed the three behaviours the check named: (1) `TournamentDetailViewModel.load` on a `tournamentNotFound` **after a loaded detail** (an operator deleted the tournament) runs `markGone()`: `isGone` (the view dismisses through `.onChange`, like `GroupDetailView`), `myGroups.remove(id:)` for its room (the room is the tournament's id) and a `tournamentChanges` bump so the lists behind drop the row, acknowledged as this screen's own version; a first load's 404 keeps the `.notFound` empty state, and `loadIfNeeded` asks for nothing once gone. (2) `+Entries` reloads Mine (`myGroups.reload()`; the view model took `MyGroupsStore`, wired in `makeTournamentDetailViewModel` and `TournamentHarness`) after a join, a team create, a team join and a leave, since the backend moves the caller's room in the same transaction, so the room reaches or leaves the Chats tab at once as the accepted invite's does (a leave also drops the room locally after the reload unless the caller organises, because Mine is read from the by-user index, which may still list it for a moment; a join has no such fallback and waits for that index); the organiser's `removeEntry` moves none and a refused entry reloads nothing. (3) `InviteTarget.logCategory` / `ReportTarget.logCategory` route `InvitePeopleViewModel`'s and `ReportViewModel`'s lines to `.tournaments` for a tournament (`GroupHarness.tournamentLogs`). Observed, not changed: Lily sends `groupId` = the tournament id on a tournament report, which Laurel accepts as optional context and derives from the target anyway; `inboxItemId` in the push data is not read. UI: `LilyTournamentTests/testLeavingATournamentFromTheDetailRemovesItsRoomFromChats` (the accept lists the Padel Open's room on Chats, Leave from the detail on Home takes it off at once); `acceptPadelOpenInvite()` is shared with the accept test; the Chats root under the inbox is reached by popping with the bar's first button, because `openChatsTab()` asserts the root's title; and a detail scrolled down to its Leave has **minimised the tab bar** (`MainTabView`'s `tabBarMinimizeBehavior(.onScrollDown)`): the `TabBar` element stays in the hierarchy but its buttons vanish, so `app.tabBars.buttons["Chats"]` does not exist until an unconditional `swipeDown()` restores the bar (the first run of that test failed on exactly this, read off the failure's hierarchy dump; a `for _ in 0..<3 where !tab.exists { app.swipeDown() }` guard ran no check and no swipe at all in the xcresult's activity tree, unexplained, while the same pattern in `scrollUntilHittable` logs every check, so swipe without the guard; superseded 2026-10-11: `openTab(titled:)` expands a minimised bar itself).
- **The detail draws the opener's copy first (2026-10-17, on the user's report of a dark blink when a tournament opens).** `TournamentDestination.preview: Tournament?` carries the tournament a card, a tile or a Home row showed (`Tournament.destination` fills it; the chat's info button, a room row, a system row and an inbox reminder still know the id and the name alone), and `TournamentOpener` passes the tournament of the detail it fetched (the screen fetches the entries and matches again); the create from Explore (`EventListView+Content`) and an accepted inbox invite (`InboxViewModel`) open through `Tournament.destination` too, so they carry one. `TournamentDetailViewModel.State.previewing(Tournament)` is the state a destination with a preview starts in; `tournament` answers the loaded one or the preview, so the header, the facts, the picker and the participation control draw at once and `permissions` follow the preview until the fetch answers, while `TournamentDetailView` puts a spinner (`tournament-loading`) where the entries and matches will be (since 2026-12-10 the room is kept and nothing is drawn in it, see the entry of that date; the identifier stays). The view draws the previewed and the loaded detail through one `shownDetail`, so the scroll view keeps its identity and offset when the fetch answers; the slot shows only where the segment will be (`permissions.showsEntries`, a guest has none). `load()` starts from the preview again rather than `.loading`, and a failed load while the preview is on screen keeps it and turns the slot into Try again (`previewLoadFailed`); a 404 shows `.notFound` without dismissing (nothing was loaded). A match a system row or reminder named opens its sheet only when no sheet is up (a sheet opened from the preview is not taken from under the user). Why: every opener passed only id and name, so the pushed screen was `ContentScreen { ProgressView() }`, the near-black aurora with a spinner, for the length of `GET /api/tournaments/{id}` against production (a 60 fps recording on the simulator showed no dark frame because the mock answers within one). Evidence: with a scratch eight-second delay in `MockTournamentRepository.tournament(id:)` (not committed), `XCUIScreen` captures of the Kickers Cup opened from Home showed the previewed screen (chips, title, organiser, facts, the Teams picker, a spinner in the slot, the organiser's notice) and, after the fetch, the same screen with the teams in the slot and nothing else moved. Tests: `TournamentDetailPreviewTests`.
- **The match sheet lost its Done button (2026-10-18, on the user's request: redundant, a swipe closes the sheet).** `MatchSheet` keeps the grabber (`presentationDragIndicator(.visible)`) as the hint and `interactiveDismissDisabled(viewModel.isBusy)`, so a write in flight still cannot be swiped away, as Done was disabled then; an action that lands dismisses as before. `LilyTournamentTests/testMatchReminderInTheInboxOpensTheMatchSheet` swipes the "Match" bar down instead of tapping Done.


- **Entry writes read the detail back (2026-11-01, deep-review findings L088 and L094).** Join, Create team, Join team, Leave and Remove entry go through `settleEntry` (`TournamentDetailViewModel+Entries`): the gate's new `perform(_:settling:_:)` hands a failure to `LostAnswer<TournamentDetail>` (`WriteGate.run(_:settling:_:)` underneath), whose read-back is `repository.tournament(id:)` applied through `accept`. A `.network` or `.tournamentActionFailed` (`leavesEntryOutcomeUnknown`; merged into `AppError.leavesTournamentWriteOutcomeUnknown` later the same day, see below) whose fresh detail shows the intent (`myEntryId` present, absent, the entry gone) reports nothing, reloads Mine and offers the reminders, as a direct answer does; one that does not shows the fresh detail and the popup; a refusal in `isTournamentRefusal` (now internal) except `.termsRequired` and `.tryAgain` refetches the detail so the control and the popup agree (the match writes keep their own `readBack`). The local `myGroups.remove` after a leave runs whenever the leave landed, directly or by the read-back. `createTeam(named:onEntered:)` answers the gate's Bool and runs `onEntered` (the sheet's `dismiss`) as soon as the team exists, before Mine reloads and the reminders are offered, so a landed Create whose refetch failed no longer leaves the sheet open and the system prompt never rises over it (the `myEntryId` onChange stays as the fallback for a live change; a reviewer's note on the integration moved the dismissal ahead of the offer). `FakeTournamentRepository.lostAnswerError` now covers the entry writes too (store, then throw once). Tests: `TournamentDetailEntryOutcomesTests` (`aLostAnswerOnAJoinThatLandedReportsNothing`, `aLostAnswerOnAJoinThatDidNotLandShowsTheFreshDetailAndThePopup`, `aFailedReadBackKeepsTheScreenAndThePopup`, `aLeaveWhoseAnswerWasLostIsReadBack`, `aRemovedEntryWhoseAnswerWasLostIsReadBack`, `aRefusalRefetchesTheDetailSoTheControlAndThePopupAgree`, `aTermsRefusalRefetchesNothing`, `createTeamAnswersTrueWhenTheWriteLandedEvenIfTheRefetchFailed`, `createTeamTellsTheSheetBeforeTheRemindersAreOffered`, `createTeamAnswersFalseOnARefusal`), `TournamentDetailEntriesTests.refusalsLogAtWarning`.
- **Pre-commit review of the 2026-11-01 patches (2026-11-01).** `CreateTournamentViewModel.accept` logs, per field, what the update after `TOURNAMENT_ID_REUSED` could not carry: `UpdateTournamentPayload` (mirroring Laurel's request) has no `format`, `teamSize`, `visibility` or `groupId`, so a repeat whose edit changed one of them closed the sheet as created with the first tap's structure, silently; now `noteStructureKept` compares the answered tournament with the draft (the visibility only for a draft without a group, whose own the tournament inherits) and warns "Tournament <id> keeps its <field>; the draft named another" for each, as `CreateEventViewModel.noteGroupKept` does for the game's group; tests `CreateTournamentOutcomeTests` (`aReusedIdKeepsTheFirstTapsStructureAndWarnsPerField`, `aReusedIdKeepsTheFirstTapsGroupAndWarnsForTheGroupAlone`, `aReusedIdWithTheSameStructureWarnsAboutNothing`; a file of its own because `CreateTournamentViewModelTests` is at the file limit). The byte-identical private `leavesMatchOutcomeUnknown` (`+Matches`) and `leavesEntryOutcomeUnknown` (`+Entries`) became one internal `AppError.leavesTournamentWriteOutcomeUnknown` beside `isTournamentRefusal`; `openChat()` and `cancel()` moved to `TournamentDetailViewModel+Actions.swift` (`groupRepository` and `navigation` went internal for it), taking the main file's type body from 194 to 180 lines against SwiftLint's 200-line warning. Follow-up recorded, not fixed: the read-backs applied through `accept` in `TournamentDetailViewModel.perform`'s settlements write state with no `isStillCaller` guard after the refetch (pre-existing; `BusyButton` runs the actions in an unstructured task, so a sign-out mid-read-back can land the previous caller's detail).
- **Accent captions and the score fields' names (2026-11-01, deep-review findings L555, L556, L557, L573; the rule in `design-and-ui.md` the same day).** Supersedes slice L2's "'Disputed' in accent": `MatchCell`'s status caption reads `.secondary` with the rest of `details` (6.31:1 on the surface in the Matches list, 7.29:1 on the match sheet; 3.15:1 before), the accent flag on side A still marks the dispute. Supersedes "'Draws are not allowed in this tournament' in accent": a `ValidationHint` in the caption font (accent glyph, `Color.secondary` words). Supersedes "'Winner: <entry>' with `Symbols.winner` in the accent": a `Label` whose text is ink and whose trophy is the accent (17.6:1 by arithmetic). The score fields keep "0" as their title and placeholder and carry `.accessibilityLabel(<entry name>)`, so VoiceOver says "Dev" (side A) and "You" (side B) instead of "0" on `r03p002`; the `TextField(title, text:, prompt:)` form was tried first and left the field's label empty under XCUITest. Pinned in `LilyTournamentTests.testConfirmingAndReportingResultsUpdateTheStandingsAndTheMatches` (the labels of `match-score-a` and `match-score-b`). Follow-up: the mock has no completed tournament and no draws-forbidden tournament with a reportable match, so the Winner line and the draws hint have no UI test and no in-app measurement.
- **Tolerant tournament enums (2026-11-01, deep-review finding L085).** `TournamentFormat`, `TournamentStatus`, `EntryStatus`, `MatchStatus` and `MatchSlot` conform to `WireNamedKind` with `case unknown(String)` (the protocol now carries `known` and `unknown(_:)` as requirements and `init(wireName:)` and `isUnknown` as defaults, so a conformer declares its cases, `known` and `wireName` only; `CaseIterable` left the two that had it), so a page, a detail or a room envelope with a state this build does not know decodes: the tournament is neither listed, startable nor over (`TournamentPermissions` shows no Start, `MatchActions` offers nothing), the match is neither decided nor open, the entry is not registered, an unknown slot leaves a bracket match unplaced (`placing`, `advancingByes`), and chips and cells show the raw name (`displayName`, `AppBranding.Tournaments.Match.status`); an unknown format draws no bracket and no table (`pairings` is `[]`, `champion` is `nil`, `BracketLayout.roundTitle` numbers the rounds), takes the widest entries range (`AppConfig.Tournaments.maxEntries/minEntries(for:)`, Laurel validates the real one) and the generic "The tournament started" row; the draft form's picker reads `TournamentFormat.known`; the two match logs read `wireName`. `Interaction.tournamentFormat` re-encodes through the protocol. Pinned by `TournamentUnseenValuesTests` (a paused status in a page, a forfeit status and slot "c" on a match, a banned entry, a swiss format), `TournamentCodingTests.wireNamesAreSnakeCase` (now over `wireName`), `TournamentDraftTests.theFormatPickerOffersTheKnownFormatsOnly`, `RealtimeEnvelopeTests.tournamentEnvelopesWithUnseenStatesStillDecode` and `WireNamedKindTests`. Laurel should know that from here a new constant in these enums decodes in older apps and shows as its lower-cased name, so new names should read acceptably in snake_case.
- **A reload cancelled by a disappearance is asked again (2026-11-01, deep-review finding L089).** `TournamentDetailView`'s `.task(id: tournamentChanges.version)` is cancelled by a push over the detail and re-runs with the same id on return, but `loadIfNeeded` had acknowledged the version before the load, so a reload cancelled mid-flight was never asked again. `load(reportingFailures:)` now answers `Bool` (`false` only for a cancellation while it was still the current load), and `loadIfNeeded` restores the previous `acknowledgedVersion` when the load answered `false` and the acknowledgement is still its own (an `accept` or `markGone` meanwhile keeps theirs); a reported failure stays acknowledged, so a return from a pushed profile raises no second popup (Try again and pull-to-refresh cover it), and own writes still cost no reload. Tests `TournamentDetailViewModelTests.aReloadCancelledByADisappearanceIsAskedAgainOnReturn` and `aReloadThatFailedStaysAcknowledgedUntilTheNextChange`.
- **Follow-up from the wave-2 integration review (2026-11-02, recorded, not fixed).** A format, status or slot this build does not know renders its raw snake_case wire name (`displayName`'s `.unknown` case and `AppBranding.Tournaments.Match.status`, e.g. "round_robin_swiss" in the header chip); the owner's call whether to keep it, show a localised "Unknown", or humanise the name.
- **Review pins (2026-11-02, wave-2 pre-commit review).** `TournamentUnseenValuesTests.aTournamentOfAnUnseenFormatDecodesAndDrawsPlainly` also settles a decided match in an unknown-format detail and pins `status == .inProgress`: `TournamentDetail.champion`'s `.unknown` branch names nobody, so nothing completes. `LilyTournamentTests` waits for `match-score-b` before reading its label (the rule: `waitForExistence`, never a read right after an action).
- **The mock mirrors the guest root and the two caps (2026-11-02, wave 3 of the 2026-10-31 review).** `MockTournamentRepository.tournament(id:)` answers a caller without a user (`identity.currentUserID == nil`) the root alone, `entries`, `matches` and `standings` empty and `myEntryId` nil, as Laurel's `TournamentDetails.of` has since 2026-11-01 (the roster is members-level information; `TournamentPermissions.showsEntries` already hid it from guests, so the Table Tennis detail a guest reaches from a public group's segment now matches production: no roster, bracket or table); a signed-in caller gets the full detail as before (`MockTournamentRepositoryTests.aGuestReadsTheRootAlone`). The two caps Laurel judges: `create` refuses with `.tournamentLimit` when the caller organises `AppConfig.Tournaments.maxOrganizedOpen` (10) open tournaments, judged after the group is read (`.groupNotFound`) and before the caller's role in it (`.insufficientRole`), as Laurel's `groupFor` precedes `DynamoTournamentService.requireOrganizerSlot` and the role is judged inside the write's transaction (the pre-commit review caught the mock judging the role first; `atTheCapTheCapAnswersAfterTheGroupAndBeforeTheRole`), and never on a repeat under a stored id, which the replay branch answers first (`tenOpenTournamentsRefuseAnotherCreate`, `aReplayAtTheOrganisersCapAnswersTheSameTournament`); `join` and `joinTeam` refuse with `.tournamentMembershipLimit` when the caller is in `AppConfig.Tournaments.maxPerUser` (20) open tournaments, organiser or player, judged before the room's own conditions (in `join` after the team's name and before the registration window, as Laurel validates the body before counting rooms; in `joinTeam` right after the read) as `DynamoTournamentEntryService.requireRoom` does, and a caller with a row in this room already is let through to those conditions, so the room's refusal answers (`twentyOpenTournamentsRefuseAnotherEntry`, `aBadTeamNameIsRefusedBeforeTheCap`, `aCallerAlreadyInTheRoomIsLetThroughAtTheCap`). Open means in registration or in progress (`MockTournamentRepository.isOpen`); finished and cancelled ones never count, nor does a status this build does not know (`finishedAndCancelledTournamentsNeverCountTowardsTheCap`, `openMeansInRegistrationOrInProgress`). `AppConfig.Tournaments.maxPerUser`'s comment said "finished ones included"; Laurel's `application.yaml` says the opposite and the comment now agrees, the copy ("Leave one that hasn't started yet to enter another") was right already. The fixtures leave the caller in two open tournaments and organising one, so neither cap fires in the UI tests. The mock does not log its refusals, like the rest of the mock: the view models log their own line.
- **Laurel's caller gate and read-route TRY_AGAIN (2026-11-02, recorded for lily; Laurel's `api-and-contract.md` is the source).** Since Laurel's 2026-11-01 caller gate every tournament write passes `CallerGate.admit`: create, update, start, the entry joins, the two entry removals, the six match routes and invites are content writes that may answer `403 ACCOUNT_SUSPENDED` or `403 TERMS_REQUIRED`; cancel and a player's own leave are withdrawals that refuse only a deleted account's 401. lily already maps both codes on every request (`BackendErrorCode.accountSuspended`, `.termsRequired`) and the tournament view models that write (`CreateTournamentViewModel`, `EditTournamentViewModel`, `TournamentDetailViewModel`) report through `GroupErrorReporter`, so `MeStore.noteTermsRequired()` re-raises the terms sheet (both removed 2026-11-08 with the terms gate: failures go straight to the shared `ErrorCenter`); `TournamentListViewModel` only reads, which the gate does not cover, and reports to `errorCenter.report`; nothing changed here. Also since 2026-11-01 a spent strict batch read and a positioned listing may answer `409 TRY_AGAIN` on a `GET`, which lily maps to `.tryAgain` and the list view models report through `errorCenter.report` with the write's copy "Please try again / Someone made a change at the same moment. Give it another tap." (`EventListViewModel`, `TournamentListViewModel`). A copy decision for the owner: read-neutral copy for `.tryAgain`, or the list loaders mapping it to their `*Unavailable` fallback. The invited cap: `INVITE_LIMIT` (`tournaments.max-invited` = 500 distinct invitees per tournament) now maps to `.tournamentInviteLimit` with "Can't invite more people / This tournament has invited as many people as it can." (see `auth-and-backend.md` 2026-11-02); the mock invite repository does not mirror the cap, since the fixtures cannot reach it.
- **"Soonest first" retired from the Explore wording (2026-11-02, deep-review findings L015, L083, L093).** Explore's tournaments are ranked around the position since 2026-10-07 (`TournamentListViewModel` reloads when the position moved, the mock sorts by distance), and only the group segment and a position-less answer are in start order; the Reference lines 7, 14 and 15 above carry the corrected markers, `DiscoverTournamentsView`'s doc comment says "nearest first around a position, like the backend's ranked answer, by start without one", and the `TournamentRepository.tournaments` and `TournamentScope.upcoming` doc comments and `docs/egm/lily/Features/Tournaments/Interfaces/EGM.md` say "ranked around the position, by start without one" (the second review round of wave 3 found the contract still saying soonest first). Behaviour unchanged; no test moved.
- **Wave 4 simplify (2026-11-02, findings L199, L203, L215).** `TournamentDraft.isValid(now:rules:)` removed (`issues(now:rules:).isEmpty` is the one rule; `TournamentDraftTests.aCompleteDraftHasNoIssues` reads it); `CreateTournamentViewModel.init` lost `calendar:` (every caller passed `.current`; `defaultStart` reads `Calendar.current`, the zone rule stays pinned by `CalendarNextFullHourTests` and the offset by `aNewDraftStartsOnTheHourAWeekAheadWithoutADeadline`); `MockTournamentFixtures.secondsPerHour`/`secondsPerDay` replaced by `TimeInterval.hour`/`.day` (`Core/System`), the `+Rooms` and `+PadelOpen` extensions and `MockTournamentRefusalsTests.tomorrow` reading the shared unit.
- **Simplify pass (2026-11-02, wave 4 of the 2026-10-31 review: L238, L240, L241, L242, L244, L245, L246, L247, L248, L250, L252).** The mock's organiser rule is `Tournament.isOrganized(by: MockTournamentFixtures.callerMarker)` at every site (the private `isOrganizer(of:)` in `+Matches` and six hand comparisons of `organizerUserId` are gone; refusal order unchanged, pinned by `MockTournamentRepositoryRulesTests.refusalsComeInTheBackendsOrder` and the caps tests). Both invite mocks build the candidate list once per call through a private helper (`candidates(for:in:)`, `candidates(in:)`), so an invite no longer logs a "Mock invite candidates served" debug line for a list nobody was served. `callerTableTennisSeed`, `TournamentDraft.isValid(now:rules:)`, `TournamentListViewModel.hasLoaded`, `CreateTournamentViewModel.init(calendar:)` and `MatchScheduleView.init(now:)` were test-only or never-passed seams and are deleted (L242 and L245 are L199 and L203 of the entry above, done once; the tests read `isInitialLoad`, `issues(now:).isEmpty` and the player order; `defaultStart` reads `Calendar.current`, as the test already did). `TournamentDetailViewModel`'s `reporter`, `now` and `onChange` are private, the shared members' comment names all three extension files. `schedule` routes through `writeMatch` like every other match write (its log line stays after the write, so a lost answer that landed counts once: `TournamentDetailLostAnswerTests.aLostAnswerToAScheduleIsReadOffTheMatch`); the one behaviour difference is theoretical: a schedule answered while the screen's detail is gone reads the tournament back instead of doing nothing, and a read-back that shows a tournament completed meanwhile logs `write`'s "completed" line; a read that 404s or fails reports like every sibling write. `TournamentDetailView.results(_:)` passes the computed `bracketInset` in both cases and `TournamentResultsSegment.bracketInset` is a plain `let`. `MatchSchedulePayload` maps through `CreateEventPayload.Location.init(_:)` (encoding byte-identical, pinned by the payload tests). L243 (`TournamentStatus: CaseIterable`) was already gone with the 2026-11-01 tolerant enums. Rendering checked on the simulator by the independent reviewer, by eye and not pixel for pixel against the base: the match sheet and the team-name sheet keep their grabber and swipe-down, Explore's failed state keeps the error glyph (the owner's `reviews/2026-11-02-wave4/L-tourn/shots/`).
- **`TournamentDraftForm`'s section contents are standalone views (2026-11-10, creation-wizard slice 1 and its review).** `TournamentBasicsControls`, `TournamentScheduleFields`, `TournamentEntriesFields` and `TournamentWhoMayJoinControls` extracted as `<Model: TournamentDraftEditing>` views for the wizard's pages; the sections recompose them with zero visual change, headers and first-issue footers staying in the form. The slice review then deduplicated the who-section: its group row is the shared `HostingGroupRow` (`lily/Features/Events/Views`, where the copy and the `createGroup` identifier already lived) and its visibility picker the shared `GroupVisibilityChoice` (`lily/Features/Groups/Views`) with the tournament's title and `tournamentVisibility`.
- **Creating a tournament walks the wizard (2026-11-11, creation-wizard slice 3).** `CreateTournamentSheet` is removed
  from `TournamentDraftSheet.swift` (the draft sheet and form stay for the edit); the wizard's tournament flow is nine
  one-idea pages — Name / Type (auto-advancing cards) / Format (auto; bracket vs standings symbols) / Schedule (the
  deadline caption) / Hosting group (conditional exactly like the event's: groups flag on, nothing locked, eligible
  groups at the opening — `CreationSteps.offersGroupChoice`) / Place / Entries / Who may join (auto-advancing
  visibility cards; a chosen group turns the page read-only — the tournament follows the group's visibility) /
  Details with the create button. The issue partition is exhaustive and pinned
  (`lilyTests/Create/CreationStepsTournamentTests.swift`; `TournamentDraft.Issue` is `CaseIterable` for it); the type,
  format, group and who-may-join pages own no issues. `TournamentDraft` carries the shared place bookkeeping
  (`PlacePickingDraft`) and `CreateTournamentViewModel` gains a `GeocodingService` with `placeSuggestions(for:)` and
  `hasLoadedGroups` (set by `prepare()`; `TournamentDraftEditing` defaults it true for edits), so the wizard's place
  page offers the suggestions the event form already had and the hosting-group page shows a placeholder until the
  groups read lands (the placeholder removed 2026-12-10: it never showed; `groups.md`, that date).
- **Review sweep after slice 3 (2026-11-11).** The wizard's create button reads "Create tournament"
  (`Tournaments.Create.submit` was aliased to the "+"'s one-word "Create"; `menuItem` now reuses `submit`), the Place
  step carries a caption ("Tournaments need a named place and a spot on the map.", all seven languages), and the
  draws control hides under single elimination, where `Tournament.permitsDraws` can never be true — in the wizard
  (Format precedes Entries) and the edit form alike. The create-only halves of the edit form went with the sweep:
  `TournamentBasicsControls` and `TournamentWhoMayJoinControls` are deleted (the wizard's cards own type, format and
  who-may-join; the edit shows the hosting group read-only through `HostingGroupRow`), along with the orphaned
  `tournament-format` and `tournament-visibility` identifiers and the unused `Tournaments.Create.eventType` alias.
- **The "+" menu returned, the kind page went (2026-11-11, the third design round).** New tournament on the menu
  opens the wizard seeded with the kind, so the flow starts on its Name step. The round's full record is in
  `events.md` and `design-and-ui.md`.
- **A tournament's place must be chosen (2026-11-12, round-5 item 14).** `TournamentDraft` raises `placeNotChosen`
  for a typed name that is neither a tapped suggestion nor backed by a set spot (while unchosen it stands in for
  `coordinateMissing`); the optional detail line (`tournament-location-detail`) joins the stored name on the wire.
  `walkTournamentWizard` now types the place and taps its first suggestion. The full record is in `events.md`
  (2026-11-12).
- **The owner's corrections round (2026-11-15): the empty-tournament jump, Back from the room's chat, and the
  group-parity action row.** (1) *Join no longer jumps on a tournament with no entries.* Opened from a card the detail
  previews and drew `loadingSlot` (a spinner under `Spacing.xl` vertical padding, ≈68 pt); a fetch answering zero
  entries replaced it with the bare "Nobody has entered yet" subheadline (≈20 pt, no padding), so
  `TournamentParticipationControl` leapt up ≈50 pt on the first open. The two states now share `TournamentSegmentSlot`
  (in `TournamentEntriesSegment.swift`): hidden copies of the slot's occupants — the spinner (its copy removed 2026-12-10), the empty line and,
  since the round's review pass, the failed preview's Try again button, the tallest of the three — fix the floor
  under whichever content stands in the slot, with the same vertical padding, so the footprints are equal and the
  control keeps its place on every path, the failed first load included. The slot's `tournament-loading` identifier
  sits on an `.accessibilityElement(children: .contain)` container (the a11y container rule), so Try again keeps
  its own element. Evidence: before/after capture of the open of the no-entries fixture with
  the detail held two seconds (`~/.claude/projects/<project>/groups-plan/corrections-2026-11-15/item3-jump/`:
  loading and loaded shots, `small/` copies, `join-y.txt` with the Join button's measured Y — before the fix the
  button moved 50.0 pt up between the loading and the loaded frame, after it 0.0 pt). The results/matches
  segments' "not started" `EmptyStateView` also sits above the control but appears only on a section switch the user
  makes (the default section is entries, and a preview keeps `loadingSlot` for every section), so its taller footprint
  is left alone on purpose. The surface this needed: the mock gained a fourth fixture, Ines's public no-entries
  "Moabit Badminton Open" (`MockTournamentFixtures+BadmintonOpen.swift`), so the empty detail is reachable on any mock
  run; the pinned fixture lists grew it (`MockTournamentFixtureTests`, `MockTournamentRepositoryTests`, including the
  exact upcoming orders). The review pass also emptied its room: `MockChatFixtures.rowCount` is 0 for
  `badmintonOpenID` (a guard keeps it empty under `-mock-chat-replies` too) and `rooms(now:)` stamps `lastMessageId`
  through the new `MockChatFixtures.lastMessageID(for:)`, nil for a row-less room, so a just-announced tournament no
  longer opens on weeks of generic lines after a join (pinned in
  `MockTournamentFixtureTests.theBadmintonOpenHasNoEntries`).
- **Back from the tournament's chat returns to the tournament (2026-11-15, item 2 of the round).** `openChat()` had
  pushed the room through `navigation.open(chat:)`, so Back landed on the Chats list; it now mirrors the 2026-11-05
  profile fix: the view model sets `openedRoom` and `TournamentDetailView` pushes `ChatView` through
  `navigationDestination(item: $viewModel.openedRoom)` on the detail's own stack, with `\.tabBarHiding` cleared on
  the pushed room, as the profile's and the group detail's chat destinations do: an item push never moves the bound
  path, so the stack root's bar animator would never prune the room's registration and the tab bar stayed hidden
  after Back (caught by the new UI walk's Chats-tab step on the first run). `myGroups.add(room)` stays, so the
  Chats tab and the split sidebar still list the room at once, and `AppNavigation` left the view model's dependencies
  (the harness keeps one only to pin that it stays untouched). `openChat` is guarded by `permissions.canOpenChat`
  (chat flag and involvement), so a caller the row and the menu never offer it to cannot reach it either. Pinned by
  `openChatFetchesTheRoomPlacesItInMineAndOpensItsChatInPlace` (openedRoom set, Mine fed, `selectedTab != .chat`,
  `chatPath` empty — the `UserProfileViewModelTests` pattern) and `openChatNeedsTheChatPermission`, and walked in
  `LilyTournamentTests+ActionRow` (Kickers Cup, in-body chat, Back shows the detail, Chats lists the room). Recorded
  difference from groups: a detail reached from the chat's info button still offers Open chat (pushing the chat again,
  one level deeper) — the menu behaved exactly so before this change and `TournamentDestination` carries no origin
  context, while the group detail hides its button through `showsOpenChat`; the owner's call if it ever grates.
- **Group parity: the in-body action row (2026-11-15, item 3 of the round).** New `TournamentActionRow` mirrors
  `GroupActionRow`'s look — prominent "Open chat", glass ink "Invite", `Spacing.md` apart — under the facts and above
  the section picker, drawn for `permissions.showsActionRow` (= `canOpenChat || canInvite`, the new
  `TournamentPermissions` member). The copy reuses the group's "Open chat" and "Invite" keys (the same role —
  buttons for the same two actions — and the translations carry no group-specific wording, so no new catalog keys);
  the identifiers are `tournament-action-chat` and `tournament-action-invite`, and the toolbar menu keeps its items
  and identifiers, as the group detail keeps both. Invite stays gated on registration-open through `canInvite`; the
  row's Invite presents the same `.invite` sheet. UI-pinned in the `LilyTournamentTests+ActionRow` walk (the row's
  Invite opens the "Invite people" sheet).
- 2026-11-17 — A tournament room the backend does not hold (or the caller may not read) answered "Open chat" with
  the group 404's "Group not found" copy; `openChat` now rethrows exactly that `.groupNotFound` as
  `.tournamentChatUnavailable` ("The chat isn't available for this tournament." — no "yet", since the 404 also covers
  a private room the caller is not in), the event detail's recipe of the same date, the shared block extracted as
  `RoomChatOpener` (see events.md). Other failures pass through unchanged
  (`TournamentDetailLoadTests.openChatPassesOtherFailuresThroughUnchanged`).
- 2026-11-23 — The merge review's loop fix, the events' twin: `TournamentDestination` gained
  `context: GroupDetailContext` (default `.standalone`); the chat's info button and the transcript's tournament
  note (the room is the tournament, so that push is from its own chat too) pass `.fromChat`, and
  `TournamentPermissions` zeroes `canOpenChat` there, which also drops the menu's Open chat
  (`TournamentPermissionsTests.aDetailReachedFromItsChatOffersNoChat`; the info-button walk asserts the absent
  row button). `openChat` now runs through `performChat` and a dedicated `chatGate` whose one expected refusal is
  `.tournamentChatUnavailable`, logged at warning (`isTournamentRefusal` stays untouched — it feeds the entries
  refetch); `TournamentDetailLoadTests.openChatRemapsAMissingRoomToTheTournamentsChatCopy` pins the level.
- 2026-11-27 — Tournament detail redesigned (the dated entry in `design-and-ui.md`): centered header with "format · status" and the winner line under it; the facts card gained the "Hosted in" line; the People card's Organised-by row opens the organiser's profile and the Players/Teams row pushes `TournamentPeopleView` (the entries list, Join team, and the organiser's removals asked there); `TournamentDetailSection` lost `.entries` and the picker defaults to the bracket or standings. Enter/Create team/Leave moved to the pinned bar; `TournamentMenu` keeps Start, Edit, Cancel and Report alone. "You organise this tournament" now shows only once registration closed — while it is open the menu's Start and Edit already say it.
- 2026-11-28 — The People card is one row (`design-and-ui.md`, same date): "Organised by <organiser>" over the entries count; the pushed list now opens with an "Organised by" section whose row is the organiser's profile. Join and Join team act without the spinner.
- 2026-11-29 — The team flow made obvious (the owner: "Create team" said nothing, and a fresh team's captain had no
  idea how to add people): the bar's entry button reads "Join with your team" (the sheet it opens keeps "Create team"
  as its submit); naming a team opens the invite sheet at once (`TournamentDetailView`'s `onChange(of: presentedSheet)`
  — a cancelled sheet opens nothing); and the caller's own team's card in the entries list carries "Invite players"
  while registration is open and the team has a seat (`mayInvitePlayers(to:)`, `tournament-team-invite-<id>`), the
  sheet hosted by `TournamentPeopleView`. Machine translations for the two new keys; the native read owed since
  2026-11-27 covers them.

## 2026-11-29 (second round): the Your team card, hand-added players and the captaincy (the hand-over removed 2026-12-01)

The owner: team management was concealed in the People push and a team's captain had no way to fill it. The caller's
own team now manages itself on the detail (`TournamentTeamCard`, under People): the roster with the captain chip,
"Invite players" and "Add player" while a seat is free, and a menu beside every other member (make captain for real
members (removed 2026-12-01), remove from team; both ask through the shared confirmation, now a centered alert). The entries list dropped
last round's own-team "Invite players": the People push reads and joins, the card manages. Wire: members carry
`manual: true` for a hand-added player (`POST .../entries/{entryId}/members/manual {name}`, judged by the team-name
limits), and `PUT .../entries/{entryId}/captain {userId}` moves the captaincy (never to a manual member, who has no
account, no profile and no room row; the route and its client call removed 2026-12-01); Laurel grew both endpoints
the same day. `mayManage` = captain or organiser,
while the entry stands and registration is open; writes settle on the fresh detail like every entry write
(`TournamentTeamTests`, the card walk in `LilyTournamentTests+Team`). Deploy Laurel before shipping this build: the
app sends the new routes.

## 2026-11-29 (third round): a detail's first frame, the Tempelhof Sevens, the team-size line

- **The Your team card no longer arrives late.** The owner: opening "Futsal Winter Cup" drew the page, then the team
  card a moment later, pushing everything under it down. A detail opened from a card starts on the list's copy (no
  entries), so the caller's team could only come with the fetch. Now `TournamentDetailCache`
  (`InMemoryTournamentDetailCache`, bounded by `AppConfig.Tournaments.detailCacheLimit`, swept with the session) keeps
  the details the caller last saw and `TournamentDetailViewModel` starts on the cached one (unless the list's copy is
  newer by `lastChangedAt`), then loads as before: the cache is a hint, never the truth. `TournamentDetailPreloader`
  fills it ahead: every tournament list answer offers its tournaments, and the caller's own open team tournaments
  (in registration or in progress; the backend caps those at 20 per user, under the cache's 30) that the cache lacks
  or holds older than the list's copy are fetched in the background, at most `detailPreloadLimit` per answer, never
  one id twice at a time, dropped for a caller who signed out meanwhile or when the detail screen stored a newer
  answer while the fetch was out. Cost: one detail request per open entered team tournament per change, nothing for
  the rest; a finished one is cached when it is first opened. A cached first frame is not a loaded detail: its first
  load's 404 shows "no longer available" like any stale opener's, and only a 404 after a fresh answer dismisses the
  screen as deleted (`hasFreshAnswer`). A cold open (the tap beat the
  preload) draws `TournamentTeamPlaceholder`, a card of a short roster's height, so the page starts close to where it
  will stand. A guest's rosterless read is not cached. Tests: `TournamentDetailCacheTests`.
- **Tempelhof Sevens** (`MockTournamentFixtures+TempelhofSevens`): a fifth fixture, Aiko's, in which the caller captains
  "Night Owls", six of seven in, five with accounts and "Kuba" added by hand, registration open, so add / make captain
  (removed 2026-12-01) / remove are a tap away on a mock run. The mock now keeps hand-added players out of the room (roster, member count,
  no departure and no epoch bump when one is removed), as Laurel does (`MockTempelhofSevensTests`).
- **Team requirements at creation** (the owner asked whether a team's maximum size can be set): it can, on the
  wizard's Entries page: "Teams of N" (1 to 11, fixed once the tournament exists) is the most players a team may hold,
  "Up to N teams" the entry cap. The page now says so in a line under the card
  (`AppBranding.Tournaments.Create.teamSizeNote`). There is no minimum: a team may enter and play short.
- **Removal outlives the deadline** (review): the Your team card's member menu follows `mayRemovePlayers(from:)`
  (status `registration`, as Laurel's leave asks), while Add player and Make captain follow `mayManage` (registration
  open, the deadline included, as Laurel's add and hand-over ask). The mock's add and hand-over now refuse past the
  deadline and stamp the root, like the backend. (Make captain and the hand-over removed 2026-12-01; the rule stands
  for Add player.)

## 2026-11-30: the Your team card's actions, and Change captain

The owner's seventh round: the hand-over was hidden in each member's "…" menu, the card's buttons hugged the leading
edge and read too heavy.

- **Change captain is a button of its own** (superseded 2026-12-01, then the hand-over was removed altogether the
  same day: "Make captain" on the teammate's row; the
  menu, `captainCandidates(in:)`, `tournament-change-captain` and `testChangeCaptainHandsTheTeamOver` are gone). Under the roster, beside Invite players and Add player: a menu listing
  the teammates the captaincy can go to (`TournamentDetailViewModel.captainCandidates(in:)`: members with an account,
  not deleted, not the captain, and only while the caller manages the team); picking one raises the existing
  "Make … the captain?" alert. The member's "…" menu keeps Remove from team alone, so the hand-over lives in one
  place. Identifiers: `tournament-change-captain`, `tournament-make-captain-<userId>`.
- **The actions sit on centred rows in a lighter face.** `FlowLayout(centersRows:)`
  (`FlowArrangement.leadingInset`) wraps the capsules and centres each row, whatever the language's label lengths;
  the labels are `.subheadline` at regular weight instead of the semibold button face (the button face is medium since 2026-12-03, `design-and-ui.md`), since they sit among the
  roster's body text.
- Tests: `TournamentTeamTests.theCaptaincyCanGoToARealTeammateOnly`, `FlowArrangementTests`, and the UI walk
  `LilyTournamentTests.testChangeCaptainHandsTheTeamOver` on the Tempelhof Sevens.

## 2026-12-01: Make captain sits on the teammate's row (removed the same day, see the next note)

The "Change captain" menu under the roster (2026-11-30) was still not where the owner looked: the hand-over belongs
on the person it goes to. Every teammate who can take the captaincy now carries a "Make captain" capsule on their own
row (`TournamentDetailViewModel.mayMakeCaptain(_:in:)`: an account, not deleted, not the captain, while the caller
manages the team; it replaced `captainCandidates(in:)`), which raises the same "Make … the captain?" alert. The menu
under the roster, its copy ("Change captain") and its identifier are gone, so the action lives in one place; the
member's "…" menu still only removes. Where the name, the button and the menu do not fit on one line (a long
name, Russian's "Сделать капитаном", a large text size) the button drops under the name (`ViewThatFits`; the
review's find: a fixed-size capsule squeezed the name out), and VoiceOver hears whose button it is. Tests:
`TournamentTeamTests.theCaptaincyCanGoToARealTeammateOnly`, the UI walk
`LilyTournamentTests.testMakeCaptainHandsTheTeamOver`.

## 2026-12-01 (second change): no captaincy hand-over; the creator is the captain

The owner tried the row button on a real tournament whose only teammate was hand-added (no account, so no button)
and decided the function is not worth its confusion: "the creator is a captain". The hand-over is gone from the
app and from Laurel: the "Make captain" button, its alert and copy, `mayMakeCaptain` / `makeCaptain`, the
repository call, `CaptainPayload`, the path, the mock's and the fake's versions and their tests; in Laurel the
`PUT /api/tournaments/{id}/entries/{entryId}/captain` route with its request, service method and tests. What stays:
the captain chip, the captain's rights (invite, add by name, remove a player, report results), and the automatic
succession when a captain leaves (the next member with an account, never a hand-added one; a team with none left
is deleted), with the leave's pin on the captain it read. The hand-added players of 2026-11-29 are untouched. The
order of deploys does not matter: an app build that still shows the button would get a refusal from a Laurel
without the route, and only the owner's development builds ever had it.
The UI suite keeps a walk over the Tempelhof Sevens' standing team in the hand-over's place
(`testCaptainRemovesATeammateFromAStandingTeam`: teammates with accounts beside a hand-added one, a removal through
the row's menu), so a roster of real teammates is still rendered by a test.

## 2026-12-04: tournaments on the Explore map

The owner asked for it when choosing the map's pull-up panel that day. The public tournaments in registration,
the same list Explore's carousel shows (`dependencies.lists.exploreTournaments`, handed to the map as
`EventsMapHost.tournaments`; `nil` while `AppConfig.FeatureFlags.tournaments` is off), stand on the map beside the
games under a trophy pin. The map asks the backend for nothing new, the events filter does not narrow them
(superseded 2026-12-10, see below: its sports and radius do), and a
tournament at a game's venue shares that pin (`MapEntry`, `EventMapStack`). The map's mechanics, the new tap model
the crowded pins forced, the tests and the evidence are in `events.md`, same date ("Tournaments stand on the
Explore map"); this entry is what the panel offers.

`TournamentMapPanelPage` (`Features/Tournaments/Views`) is a tournament's page of the panel. At rest: the sport's
mark, the name over "Organised by …" (or over the group and the organiser), the start with how soon, the place with
how far, and the entries ("0 of 8 players", "4 of 8 teams") with the format and a team's size as chips. Pulled up:
the description, "Registration closes" with its date when one is set, and the row "Tournament page", which pushes
the detail (superseded 2026-12-04, round 4: "Tournament page" is a capsule in the panel's foot, at rest too; a
tournament with neither a description nor a registration close has nothing to pull up; and the join morphs in
place. `events.md`, "The selected pin stays on top", same date). Under them the main control, Directions, and
Invite for whoever may invite (the organiser or an entrant
while registration is open), through `ExploreSheet.inviteToTournament(id)` and the shared `InvitePeopleSheet`.

The main control is `TournamentPanelAction` (`Features/Tournaments/Models`,
`TournamentDetailViewModel.panelAction`): the detail's `TournamentParticipation` folded for a panel that has no
sheets of its own.

- An individual joins in one tap ("Join tournament", the detail's own `join()`, so the refusals, the read-back,
  the room and the reminder offer are the same).
- A team is sent to the tournament's page: "Join with your team" is a link, because the team's name is asked for
  in a sheet there.
- An entrant reads "You're in", with registration open or closed. Leaving stays on the page, where its
  confirmation lives.
- A full tournament shows the disabled "Tournament is full", one whose registration closed the line
  "Registration closed".
- A guest who could enter (registration open, a place free) is offered the same Join, which leads to sign-in; a
  guest otherwise is offered nothing.

The page owns a `TournamentDetailViewModel` made with `onChange: listing.replace`, starting from the list's copy
(or the session's cached detail) and fetching nothing until a write, so a join from the panel reaches the list
through `replace`. The other way it follows the list: `TournamentDetailViewModel.show(_:)` (new) takes the list's
newer copy of the same tournament without calling `onChange`, keeping the entries, matches and standings loaded
under it, and the page calls it whenever the list's copy changes. For that copy to be right after an entry made
on the tournament's own page, Explore's stack now hands a pushed detail's change to its own list
(`groupDestinations(dependencies:onTournamentChange: dependencies.lists.exploreTournaments.replace)` in
`EventListView`; before, the default only recorded a change for the lists to reload on), so the carousel's tile
and the map's panel are right on the way back.

New string: "Tournament page" (`AppBranding.Events.tournamentPage`), in seven languages; ru, es, fr, uk, pl and pt
owe a native read. Tests: `TournamentPanelActionTests` (the cases above, and `throughTheViewModel`: `panelAction`
through the view model, `show` taking the list's copy without telling the list, ignoring another tournament's and
keeping what is loaded), `EventMapStackTests` (a tournament shares a game's pin; alone it is a pin under its name
and the trophy) and the UI walk
`LilySmokeTests.testTheMapPanelEntersATournament` (the Moabit Badminton Open joined from the panel, then invited
to; the Kickers Cup's "Join with your team" opening its page). Screenshots, iPhone 17 Pro simulator (iOS 26.5):
`tournament-badminton-open.png` and `tournaments-badminton-joined-kickers-sevens.png` under
`~/.claude/projects/<project>/reviews/2026-12-04-corrections/map-panel/`. The evidence is the
simulator's; the phone runs iOS 27.

## 2026-12-10: no spinner on a tournament's screens, the map under the facts, and Explore's filter narrows tournaments

The owner's reports 7, 6 and 4 of that day's round. The rule against spinners, `LoadingSpace`, `arrivalFade(on:)`
and `LoadPhase` are in `design-and-ui.md`; the filter and the map on a detail page are in `events.md`, same date.
This entry is the tournaments' part.

- **The detail.** An opener that knew the id and the name alone (an inbox card, a room's info button or system
  row, a profile's shared row), with nothing in the detail cache, gets the name on the bar over a
  `LoadingSpace`, and the detail fades in when it answers. The fade runs on
  `TournamentDetailViewModel.phase` (new file `TournamentDetailViewModel+Phase.swift`): `.loading` waits, the
  opener's copy and the loaded detail are one phase, so the scroll view keeps its identity and its offset when
  the fetch answers under a preview, and gone and failed are a phase each. What a screen with no tournament to
  draw says is `TournamentEmptyState(phase:onRetry:)`, shared by the detail and the entries list; it takes the
  phase as a value, so the state a fade is taking away stays what it was.
- **Under a preview.** Where the bracket and the matches will be stands `TournamentPreviewRoom(loadFailed:onRetry:)`
  in the shared slot (identifier `tournament-loading`, as before): the room kept, or Try again fading into it
  once the fetch failed. `TournamentSegmentSlot` lost its hidden copy of the spinner; the hidden "Nobody has
  entered yet" line and Try again still fix the floor, both taller than the room. `TournamentTeamPlaceholder` keeps
  its card's height around a `LoadingSpace`, and Discover tournaments waits bare before its first answer.
- **The entries list** (`TournamentPeopleView`) stands on the phase too and draws the organiser's row at once,
  since the opener's copy names the organiser; the entries fade in under it. Before, the whole list was a
  spinner until the detail had loaded, and stayed one for a load that failed over the copy and for a tournament
  that was gone. Now the first offers Try again in the entries' place and the second says "no longer
  available" in the list's.
- **The map of the place stands under the facts**, inside the Details section (`detailsSection`:
  `TournamentFacts`, then `EventLocationMap` under the identifier `tournament-detail-map`); the tournament's
  page had no map before. UI: `LilySmokeTests.testTheMapStandsUnderTheFactsOnADetailPage`
  (`LilySmokeTests+MapPages.swift`: on the Kickers Cup the map's foot is above the People row). Capture:
  `09-tournament-detail.png` under `~/.claude/projects/<project>/reviews/2026-12-10-corrections/shots/`.
- **Explore's filter narrows the tournaments**, in the carousel and on the map. The owner: "I filtered by
  football but still see the Ping pong tournament on the map". The cause was `EventsMapView.stacks`, which
  appended the list's tournaments unfiltered (the filter was the games' own, as the entry of 2026-12-04
  records); the carousel ignored it the same way. The two criteria a tournament shares with a game now apply,
  the sports and the radius (`EventFilter.matches(_: Tournament, from:)`, `EventListViewModel.narrowed`,
  `ExploreTab.shownTournaments`); `TournamentCarousel` takes the tournaments to show instead of the list's view
  model. The Discover screen behind "See all" is not narrowed. Tests: `EventFilterExploreTests`
  (`aChosenSportHidesTournamentsOfAnother`, `theRadiusHidesWhatLiesBeyondItOnceThePositionIsKnown`,
  `aGamesOwnCriteriaHideNothingBesideTheGames`), `EventListNarrowingTests`; UI
  `LilySmokeTests.testTheFilterNarrowsGroupsAndTournamentsToo` (football chosen: the Moabit Badminton Open
  leaves the map, the Kickers Cup stays there and in the carousel). Captures: `02-explore-filtered.png` and
  `03-map-filtered.png` in the same folder.

Tests of the phases: `TournamentDetailPreviewTests.anIdAloneStartsWithTheNameAlone` (was `…WithTheSpinner`) and
`thePhaseMovesOnlyWhenTheScreenDrawsSomethingElse`; `TournamentListViewModelTests`
`discoverTournamentsWaitsUntilTheListAnswered` and `aFailedFirstLoadEndsTheWait` are renamed from their
"Spinner" names.

Open. The fades are not among the round's captures; the review read the code (`review/r5-groups.md` in that
folder). Older than this round and now more visible: after a first load's 404 over an opener's copy, every
re-run of the screen's task (a tab switch and back, any tournament change) puts the stale copy back before
asking again, so the copy fades in and "no longer available" fades back; `load()` resets the state whenever no
detail is loaded.

## 2026-12-18: a reminder's tournament opens only for whoever tapped, and a failed read after a sign-out is told to nobody

The fix wave before `staging` was merged into `main`; the mechanism and the reasons are in
`shell-and-navigation.md`, same date. Nothing is committed by this entry. Verification:
the merge gate of 2026-12-18.

- **`TournamentOpener` asks who is there before it lands.** A tapped match reminder fetches the tournament and
  then pushes its detail through `openFromNotification`. A caller who signed out inside the fetch left the
  page on a tab for whoever signed in next, and a tournament that was gone raised its popup for them. The
  opener takes a `PlaceKeeping` (the shell's, built with the push collaborators), stands before the fetch and
  asks `isStillCaller` before the landing and before the warning and the popup: an answer after the caller's
  session opens nothing and says nothing. Only the caller is asked, not the place, since a landing takes the
  caller from wherever they are. `AwaitedAnswerCallerTests.aTournamentFetchedForAReminderOpensOnlyForTheCallerWhoTapped`;
  `TournamentOpenerTests` builds the opener over the shell's keeper.
- **An accepted tournament invite leads on only for the caller.** The inbox's acceptance reads Mine again
  before it opens the tournament, a second wait the caller may leave in; the page is not opened for whoever
  comes next (`AwaitedAnswerCallerTests.aTournamentsAcceptanceOpensNothingOnceTheCallerLeftDuringMinesReload`;
  the inbox's side is in `inbox-people-and-push.md`).
- **The chat behind a tournament.** `TournamentDetailViewModel` is handed its `RoomChatOpener` by the root
  (`roomOpener`, where it held the group repository and built one), with the same check: a room fetched
  after the caller's session is not placed in Mine and nothing is pushed
  (`AwaitedAnswerCallerTests.aRoomAnsweredAfterTheCallersSessionIsNotKept`).
- **A failed read after a sign-out.** `TournamentListViewModel` dropped a signed-in caller's answer that
  landed after they signed out; it now drops a failure that lands then too (nothing recorded, nothing
  reported, one debug line under `.cache`). Home's reads are no longer cancelled with the screen
  (`HomeLoads`), so such a failure was reported on the landing and left the list failed for the next caller.
  `HomeLoadsTests.aReadThatFailsAfterItsCallerSignedOutIsToldToNobody`.

## 2026-12-23: a tournament's start and deadline and a match's time are held to the backend's window

Laurel refuses, with a bare `400 VALIDATION_FAILED`, an instant a client sends for a tournament or a match that
lies more than a day before now or more than 731 days after it (`time-window.*`, the rule `InstantWindow`; its
finding JB-01 and its review's point L1 #8); a deadline or a match's time sent back as it is stored is no new
instant and is kept wherever it lies (narrowed 2026-12-24: only a stored instant from 2020 to 2100, see the
section of that date below), and once a tournament started nothing is asked of its stored times. The
app's pickers had no end ahead and the deadline's none behind, so such a date ended in "Couldn't create the
tournament" with no word about it. The limits and the one type that reads them (`AppConfig.TimeWindow`,
`InstantWindow`) are in `events.md`, same date.

- **The pickers, before and now.**

  | Picker | Instant | Bounded before by | Bounded now by |
  |---|---|---|---|
  | `Features/Tournaments/Views/TournamentScheduleFields.swift`, first row (the wizard's schedule page and the edit form) | the tournament's start | `viewModel.earliestStart...` (a create: now + 15 minutes; an edit: now; no end) | `viewModel.earliestStart...viewModel.latestStart` (to now + 730 days) |
  | the same file, the row under "Earlier" | the registration deadline | `...viewModel.draft.startsAt` (no beginning) | `viewModel.deadlineRange`: from now − 23 hours, or the stored deadline or the start when either lies before that, to the start |
  | `Features/Tournaments/Views/MatchScheduleView.swift` | a match's time | `draft.earliest...` (now, or the match's own earlier time; no end) | `draft.earliest...draft.latest` (to now + 730 days, or the match's own later time) |

- **The draft.** `TournamentDraft.Issue.startsAtTooFar` (a start past `TournamentDraft.latestStart(now:)`, the
  hint "Pick a time within the next 2 years") and `.registrationClosesTooEarly` (a deadline before
  `InstantWindow.forms.earliest(now:)` that is not the stored one, the hint "Registration can't close that far
  back"), both owned by the wizard's schedule step and named in the edit form's When footer. A deadline may
  still lie in the past, as far as the window reaches: an organiser who closes registration "now" picks the
  current minute, which is behind the clock by the time Save is tapped. `TournamentDraft.Rules` gained
  `storedDeadline` (`editing(entryCount:isLocked:storedDeadline:)`, handed over by `EditTournamentViewModel`)
  and `keeps(_:)`, the comparison at the second Laurel makes: the organiser of a tournament whose registration
  closed last week still edits its place, and a deadline moved and moved back to the same minute with other
  seconds is a new instant on both sides. A stored start is not kept by an open edit (Laurel's is not either:
  the organiser moves it into the window; superseded 2026-12-26: Laurel keeps a start sent back as stored, and
  so do the form and the mock, see that date's entry), and a locked edit judges nothing, as before.
  `TournamentDraftEditing` gained `latestStart` and `deadlineRange`. `deadlineRange(now:rules:)` never runs
  backwards: a tournament still in registration whose start passed days ago would otherwise hand the picker a
  range from now − 23 hours to a start before it, which traps.
- **A match's time.** `MatchScheduleDraft.latest` is now + 730 days, or the match's own time when that lies
  later (sent back as stored, it is kept); `isValid` holds the time to `latest`, which only a value the picker
  never offered can pass (the picker's beginning is not judged: its wheels answer whole minutes, so the
  current minute lies seconds before "now", and the backend takes a time up to a day back). (Superseded
  2026-12-24: that left a hole, a time between a stored one outside the window and the window; the draft now
  judges every time, see the section of that date below.) A time the form
  proposes for a match without one
  (`MatchSchedule.proposal`) is a new instant, so it is cut at the window's end.
- **The mock mirrors the rule** (`MockTournamentRepository.hasTimesInWindow`, `schedule`): a create whose start
  or deadline lies outside `InstantWindow.backend` is `.tournamentCreationFailed` and stores nothing; an open
  edit the same as `.tournamentUpdateFailed`, with the stored deadline kept; an edit after the start asks
  nothing of the times it must repeat; a match's new time outside the window is `.tournamentActionFailed`
  with nothing written, and its own time sent back is kept while its place moves. Each is the route's
  fallback, which is what the backend's bare code becomes in the app. One existing test met the rule: it made
  its draft against the real clock for a mock whose clock is fixed elsewhere
  (`MockTournamentReplayTests.aRepeatedCreateWithOtherDetailsIsIdReused`, now made against the mock's clock).
- **Tests.** `lilyTests/Tournaments/TournamentDraftWindowTests` (nine: the start at the window's end and past
  it, a new deadline at the window's beginning and before it, the stored deadline kept and a moved one judged,
  a locked edit, the order of the issues, the range that never runs backwards, both view models, the hints and
  their step); `MatchScheduleDraftTests` (the picker's end, the proposal cut at the window, a time past the
  picker's end holds Save); `lilyTests/Tournaments/MockTournamentWindowTests` (six: a create at both ends and a second
  past either, what the form takes the mock stores, an open edit keeping its deadline, a stored start not kept,
  nothing asked after the start, a match's time); `CreationStepsTournamentTests` lists the two issues.
- **Not done.** No UI walk reaches a date two years ahead or a deadline a day back; the tournament create walk
  and the match schedule walk passed over the bounded pickers (`build-test-and-simulator.md`, same date). If
  Laurel narrows its exception for a kept instant to a range of plausible years (its review's point L1 #2),
  nothing here changes: the mock world holds no such row. (Wrong, and corrected 2026-12-24: Laurel did narrow
  it, and the forms and the mocks then accepted what the backend refuses; they follow the range now.)

## 2026-12-24: the match schedule's hole, the kept range, the mock's order (the review of the section above)

A review of the work of 2026-12-23 (`fix/part1-lily-review-A.md` under the review folder) found one must-fix and
three smaller points here; a screenshot judge found one more (its nit 6).

- **The match schedule form offered and accepted times the backend refuses (the must-fix).** A match scheduled
  three days ago and still undecided opened a picker from that time to now + 730 days, and Save took any time
  in it. Laurel takes the match's own time unchanged or a time inside its window, nothing between
  (`DynamoTournamentMatchService.requireTimeWithinWindow`), so "two days ago" earned the bare 400 and the
  generic popup. `MatchScheduleDraft` is now opened with the match's stored time
  (`init(proposal:stored:now:)`, from `match.scheduledAt`, not from the proposal) and judges the time:
  `timeIssue(now:)` is `.tooFarBack` or `.tooFarAhead` unless
  `InstantWindow.forms.admits(scheduledAt, keeping: stored, now:)`, and `isValid(now:)` needs none. The When
  section's footer names it ("A new time can't lie that far back", reworded later on 2026-12-24; the far side reuses "Pick a time within the
  next 2 years"). A `DatePicker` offers one unbroken range, so the picker of such a match still shows the times
  between its stored time and the window; the draft refuses them and the footer says why. A match without a
  time is as before: the picker begins at now, and the forms' window (23 hours back) leaves the whole-minute
  wheels their room, which is why the beginning can be judged after all.
- **The kept range.** Laurel keeps a stored instant sent back unchanged only when it lies from 2020-01-01 to
  2100-01-01, both ends in (`time-window.kept-from` / `kept-until`, `TimeWindowProperties.keeps`, added
  2026-12-24): one outside was written before the window, and the edit that touches it must send a new one.
  `AppConfig.TimeWindow.keptFrom` / `keptUntil` and `InstantWindow.isKept(_:stored:)` hold the rule;
  `admits(_:keeping:now:)`, `TournamentDraft.Rules.keeps` and the match draft ask it, and both mocks follow
  through `InstantWindow.backend`. A deadline stored in 2019 now shows "Registration can't close that far back"
  on the edit form instead of a Save that fails.
- **The mock's order.** `MockTournamentRepository.create` answered a replay before it judged the window; Laurel
  judges the schedule before any read (`TournamentRules.requireSchedule`). The mock now judges first, so a
  create repeated after its start left the window is refused like a new one.
- **The first deadline the picker offered was refused** (the judge's nit 6): the picker's beginning and the
  check each read the clock, a moment apart. The deadline picker now begins `AppConfig.TimeWindow.pickerMargin`
  (5 minutes) inside the earliest deadline the draft takes (`InstantWindow.pickerEarliest(now:)`), so the first
  time offered passes a check made up to five minutes later, the wheels' whole minute included.
- **Tests.** `MatchScheduleDraftTests` (12: both sides of the hole, the stored time kept, a match without a time
  at both ends of the window, the kept range, the clock the check is given, what the draft takes the backend's
  window takes); `MockTournamentWindowTests` (9: with a deadline stored outside the kept range, the window
  before a replay on a clock that moves, and the schedule form's verdict beside the mock's answer for the same
  three times); `TournamentDraftWindowTests` (11); `InstantWindowTests` (7, Laurel's block pinned key by key
  with its path named). The whole unit suite: 5,964 tests in 821 suites.
- **Not done.** The hint under the match's time has not been drawn on a simulator: the mock world holds no
  match with a time outside the window. The schedule walk (`LilyTournamentTests`) passed over the form.

## 2026-12-24, the evening: a row shows the time its draft holds, the back hint names its limit, the mock refuses what Laurel refuses

- **The Starts row showed a date the draft did not hold (the judge's S1, `fix/y4-shots/JUDGE.md` under the review
  folder).** A `DatePicker` given a range pulls a selection outside it to the nearer end and draws that, without
  writing it back: the edit form of a tournament stored past the two years read "23 Dec 2028" for a start of
  28 Dec 2029, under "Pick a time within the next 2 years", and the form of a started tournament, whose rows are
  off, read today for the stored start (read from the code by the judge, measured now). Each picker's range is
  widened to the time its row holds (`ClosedRange.holding(_:)`, `lily/Core/System/ClosedRange+Holding.swift`):
  the start and the deadline in `TournamentScheduleFields`, and the game forms' start and finish (`events.md`,
  same date). The rules are untouched: a start past the window is still `.startsAtTooFar` and Save stays off
  until it is moved (superseded 2026-12-26: the stored start is kept, a moved one is judged); the days between the limit and the stored start are offered and refused, as the match
  form's are. `TournamentScheduleFieldsTests` stands the rows in a window and reads the pickers' own labels
  (4: a start past the window, a started tournament, a deadline left behind a moved start, a start inside the
  window keeping the form's range). With the widening taken out the started tournament's row reads
  "15 Jan 2027" for 11 Dec 2025 and the far one "14 Jan 2029" for 19 Jan 2030
  (`fix/y4f3b-proofs/mutation-check.txt`).
- **The back hint (S3).** "A new time can't lie that far back" named no limit and no action, and spoke of "a new
  time" on a form nobody had touched (a time stored before 2020). It reads "Pick a time no more than 23 hours
  back" (`AppBranding.Forms.tooFarBack(hours:)`, the number `AppConfig.TimeWindow.pastHours`, which `past` is
  now made of), counted in the seven languages. `MatchScheduleDraftTests.theHintsNameTheLimitAndWhatToDo`,
  `.theBackHintCountsItsHoursInEveryLanguage`.
- **The mock (the third look, item 4).** `MockTournamentRepository` took a start up to a day back and a deadline
  at or after the start, which Laurel refuses (`@Future` on `CreateTournamentRequest.startsAt`,
  `TournamentEdit`'s start after now, `TournamentRules`' deadline before the start). `hasTimesInWindow` asks
  both first, for a create and an open edit, and each route answers its fallback.
  `MockTournamentWindowTests.aStartNotAheadOfNowIsRefused`, `.aDeadlineNotBeforeTheStartIsRefused`.
- **Left.** A match without a time opens its picker at now, though the form's rule takes 23 hours back (the
  third look, item 5: the owner's call). The Russian title of the edit form is cut between Cancel and Save
  ("Изменить тур…", the judge's S2, older than this round): "Изменить событие", "Изменить группу", the French
  "Modifier l’événement" and the Ukrainian "Редагувати турнір" are as long or longer in the same shell, so it
  is the draft sheet's title room between two text buttons, not one string. The hint stands under the
  Registration control, not under Starts (N11). The date label's slashes in Russian come from the simulator's
  region (N12).

## 2026-12-25: a guest's People card, Leave past the deadline, and when the detail is read again (review findings LE-01, LE-04, XB-05, LE-03)

- **A guest's People card counted the roster it never gets (LE-01).** A guest's detail is the root alone
  (Laurel's `TournamentDetails`, the mock since 2026-11-02), so "4 of 8 teams" from the opener's copy fell to
  "0 of 8 teams" when the fetch answered, under a facts card that kept saying four. The count is the view
  model's now (`TournamentDetailViewModel.enteredCount`): the registered entries of the roster where the caller
  is shown one (`permissions.showsEntries` and a loaded detail), else the root's `entryCount`. Test
  `TournamentDetailPreviewTests.thePeopleCardCountsTheRootWhereNoRosterCameWithTheDetail`.
- **Leave until the start (LE-04).** The backend's leave reads the status alone, on purpose
  (`DynamoTournamentEntryService.requireRegistration`: "a deadline that passed stops joins, not withdrawals");
  the mock already did, and so did a captain's removal of a teammate since 2026-11-29. Only the caller's own
  control followed the deadline, so past it a player could not withdraw and a captain could empty the team
  but not leave it. `TournamentParticipation` is `.leave` while the status is `registration`. The map panel
  is unchanged (it folds `.leave` into "You're in"). Tests: the matrix case "entered, past the deadline" and
  `TournamentTeamTests.removalOutlivesTheDeadlineWhileAddingDoesNot`.
- **When the detail is read again (XB-05, LE-03).** It reloaded only when `tournamentChanges` moved, and that
  moves for a live event only when the event's room is the open chat or among the ten rooms the realtime
  session keeps subscribed; room events are not replayed after the app was away; a signed-in spectator is in
  no room at all. The realtime layer was not touched in this step (it is the other track's). On the tournament
  side the detail no longer waits for an event: the view names its occasions and the view model reads when
  its copy is owed a read. The copy is stamped with what it was read for, `ReadStamp` (`Core/Changes`): the
  change count, the app's stay (`AppStays`) and the moment. It is owed a read when a change was recorded
  since, when the app was in the background since, or when it is older than the lists' TTL
  (`AppConfig.Lists.staleAfter`, a minute). The occasions: every appearance of the screen (a return from the
  chat or a profile, a tab switch), a tournament change anywhere, the scene active again, the reader turning
  to another segment, a match sheet opening, and the entries list pushed over the detail. No timer: a detail
  left open and untouched in front is still read by no one, which only a subscription can mend (below).
  An own write's answer and a pull are stamped like any read. A reload that failed is reported once and stays
  acknowledged until the next occasion, its age counting from the attempt, so a return from a pushed page
  raises no second popup inside a minute.
- **A refused match write shows the fresh detail before the popup (LE-03).** The entry writes had this since
  2026-11-01; a match write went straight to the popup and the sheet kept offering the same button. The
  refusals a stale detail earns (`AppError.isWorthAFreshDetail`: the tournament refusals bar the owed terms and
  a second try-again, one rule for entries and matches now) are read back and shown, then reported; a
  read-back that fails leaves the screen as it was.
- **FOR TRACK 1 (the realtime layer).** `RealtimeSessionController.desiredRooms` should take a watched room
  beside the open one: a screen holds a room subscribed while it is shown (`watch(roomID:)` and its release,
  counted, ahead of Mine's first `maxRoomSubscriptions` rows), and `TournamentDetailView` takes it on appear
  and gives it back on disappear for a caller who is in the room (the organiser, an entrant). Until then a
  detail left open in front hears a change only when its room is the open chat or among Mine's first ten;
  with it the routing's `tournamentChanges.recordChange()` reaches the detail as it does today. Nothing else
  is needed from the layer: the resume after a suspend needs no tournament bump, since the detail's stamp
  carries the app's stay.
- **Tests.** `ReadStampTests`; `TournamentDetailFreshnessTests` (six; five red when the detail is read for a
  change alone); `TournamentDetailReturnHostedTests` (the detail in a window: no read on a scene that was only
  inactive, none while away, one for the return); `TournamentDetailLostAnswerTests`
  (`aRefusalAStaleDetailEarnedShowsTheFreshOneBeforeItIsReported`, which replaces
  `aRefusalIsReportedWithoutAReadBack`, and two beside it). `TournamentHarness` has a movable `stay` and
  `moment`; `makeSignedInMockDependencies(logger:)` (`lilyTests/Support/LoggedMockWorld.swift`) is the mock
  world writing to a spy logger, taken out of `CoachesRootHost`.

## 2026-12-26: the detail keeps its room subscribed while it is shown (review finding XB-05, the realtime half)

`TournamentDetailView` holds a watch on the tournament's room (`watchesRoom(_:through:)`, `RoomWatching`), so
`tournament_changed` and `match_updated` reach `tournamentChanges` while the detail is in front, whatever the
room's place among the caller's chats; the re-read rules of 2026-12-25 then read the detail. A caller who is not
in the tournament has no room in Mine and nothing is subscribed. The cap and what gives way are in `chat.md`,
same date. Tests: `RealtimeWatchedRoomTests`, `TournamentDetailWatchHostedTests`.

## 2026-12-26: a confirmation names its score, the organiser corrects a result, a hand-added player has an id, a private tournament follows its group (step Y8: the app's half of Laurel's JB-03, XB-04 and L4)

Nothing below has run on a simulator: the simulator service was lost during the step
(`build-test-and-simulator.md`, same date). The tests are written and compile; the runs are owed.

- **A confirmation names the score it confirms.** `TournamentRepository.confirm(id:matchID:scoreA:scoreB:)` sends
  the score on screen (`MatchResultPayload`). Laurel answers `409 TRY_AGAIN` when the report standing says
  something else: on this one route `RemoteTournamentRepository` restates it as
  `AppError.overtaken(.reportChanged)`, because `TRY_AGAIN` everywhere else is a race `LostRace` repeats, and a
  changed report must be looked at, not sent again. The detail reads itself back (the refusal is in
  `isTournamentRefusal`), the sheet shows the new report, and the popup says "The score changed". When the
  match read back still holds the score that was named, the refusal was another write crossing this one (Laurel
  pins both sides of a match since the correction exists): `TournamentDetailViewModel.restated` hands the gate
  `.tryAgain`, which it repeats once as before.
- **The organiser's correction.** `PUT /api/tournaments/{id}/matches/{matchId}/correction` with `{scoreA, scoreB}`
  or `{winnerEntryId}` (`MatchCorrection`, `MatchCorrectionPayload`), on a match that is `confirmed` or
  `walkover`, while the tournament runs and for seven days after its end (`AppConfig.Tournaments
  .correctionWindow`, Laurel's `tournaments.correction-window`). `MatchActions.canCorrect` offers it; the
  organiser of a tournament that is over is offered nothing else. In the match sheet the score fields open on
  the standing score and "Correct result" stays off until the score differs; the Walkover menu writes through
  the correction there and leaves out the side that holds the walkover. No confirmation dialog stands before
  it: a correction is itself correctable, and the room is told each time.
  `409 LATER_MATCH_PLAYED` (`BackendErrorCode.laterMatchPlayed`) is `AppError.overtaken(.laterMatchPlayed)`:
  "The winner can't change / The next match was already played on this result." `409 MATCH_NOT_READY` keeps its
  copy (a stale screen only: the action is not offered after the week). `TRY_AGAIN` on the correction is
  repeated once by the gate; Laurel says that is safe. A completed tournament's detail already re-reads on
  `tournament_changed` (the re-read rules of 2026-12-25 ask no status), so another champion arrives by itself.
- **`AppError.overtaken(OvertakenWrite)`.** `AppError.swift` is at its length limit, so the four refusals this
  step adds are one case with a small enum: `personOutOfReach`, `reportChanged`, `laterMatchPlayed`,
  `eventBegan`. Each is a write the screen offered on what it knew and the backend refused because that changed.
- **A hand-added player has an id.** `POST .../members/manual` carries `clientMemberId`; `AddPlayerSheet` picks
  a UUID and keeps it while the typed name stands, so the gate's repeat and a second tap after a lost answer
  name the same player and Laurel adds one. "Landed" after a lost answer is the team holding
  `manual#<id, lower-cased>`; counting namesakes is gone.
- **A private tournament hosted in a group follows the group** (L4). A former member gets `404` on a private
  group's tournaments, and leaving cancels the open ones they organise. The leave alert says so ("You'll leave
  its events and tournaments, and the ones you host or run in it will be cancelled."); after a leave of a
  private community the app drops that group's private tournaments from the detail cache and their rooms from
  Mine and bumps `tournamentChanges` (`AppDependencies.wireGamesToMemberships`).
- **The mock** mirrors all of it: `MockTournamentRepository+Corrections.swift` (rules 1 to 6 of Laurel's
  correction in its order), the confirmation's named score, the member id, `+Membership.swift`
  (`isThere`, `withdrawFromTournaments(ofGroup:)`), and `409 CANNOT_INVITE` for somebody the hosting group
  banned (read as `.tournamentRemoval(.inviteeOut)`, not the group's `.cannotInvite`, since the merge of the
  two tracks, same date: see "One refusal for `CANNOT_INVITE`" below).
- **Left:** LE-02's app half (a confirmation before a walkover and before a Record on a final).
- **Tests (compiled, not run).** `MatchCorrectionTests`, `MockTournamentCorrectionTests` (+`Refusals`),
  `TournamentDetailCorrectionTests`, `RemoteTournamentCorrectionTests`, `MockTournamentMembershipTests`,
  `TournamentsFollowMembershipsTests`; the walk `LilyTournamentTests.testOrganizerCorrectsARecordedResult`.

- **A removal from a tournament is said as one (2026-12-26, step Y7; Laurel's L6).** `403 BANNED` on
  `POST /api/tournaments/{id}/entries` is the organiser's removal, on `.../entries/{entryId}/members` the
  captain's or the organiser's, on the accept of a singles invite the organiser's; `409 CANNOT_INVITE` on a
  player's invite is somebody the organiser took out (or banned from the hosting group). New
  `AppError.tournamentRemoval(TournamentRemovalFailure)` (`.byOrganizer`, `.fromTeam`, `.inviteeOut`), read by
  `RemoteTournamentRepository.join` / `joinTeam`, `RemoteTournamentInviteRepository.invite` and the inbox's
  verdict for a tournament invite (the card reads expired, as after a host's removal from a game); every other
  route keeps the group's reading of `BANNED`. Copy in seven languages: "You can't enter this tournament /
  The organiser removed you from this tournament.", "You can't join this team / Its captain or the organiser
  removed you.", "This person can't be invited / They were removed from this tournament or banned from its
  group." Logged at warning (`isTournamentRefusal`). **The mock mirrors:** the organiser's removal (of a
  player or a whole entry) is remembered on the tournament and answered before anything else on an entering
  route, a captain's on the team alone, a player who leaves by themselves may come back, a player's invite of
  somebody the organiser took out is refused and the organiser's own invite lifts the mark. A `429` on the
  entering routes (up to 900 s) reads the long-wait copy; no join is repeated blindly. Tests:
  `TournamentRemovalTests` (new, 9).

- **One refusal for `CANNOT_INVITE` on a tournament's invite (2026-12-26, the merge of steps Y7 and Y8).** The two
  tracks each mirrored one of Laurel's two reasons for the code (`DynamoTournamentInviteService.create`:
  `requireNotBanned`, somebody the private hosting group banned, then `letBackOrRefuse`, a player's invite of
  somebody the organiser took out) and read it two ways: Y8 as the group's `.cannotInvite` ("They were banned
  from this group."), Y7 as `.tournamentRemoval(.inviteeOut)` ("They were removed from this tournament or banned
  from its group."). The backend's code says which for nobody, so the app keeps Y7's reading alone, on the wire
  (`RemoteTournamentInviteRepository`) and in the mock, where both rules are now judged in Laurel's order in one
  place (`MockTournamentRepository.admitsInvite(of:into:)`, with `isBannedByHostingGroup(_:of:)` moved beside
  `isThere`), after reach, entry and registration (Y8's order). `.cannotInvite` stays the group invite's and the
  event invite's. `AppError` holds both new cases (`tournamentRemoval`, `overtaken`), `isTournamentRefusal` names
  both, and `addPlayer` keeps Y8's `clientMemberID` with Y7's `String.asName`. Evidence: lint and a device-less
  compile of the three targets (`build/results/merge-lint-3.log`, `merge-compile.log`);
  `MockTournamentMembershipTests.theInviteRefusesWhoTheHostingGroupBanned` expects the tournament's refusal;
  tests written, unrun.

## 2026-12-26, later: the stored start through an edit, Start and Cancel read back, and the low bucket of LE (part 11, track t2)

- **An open tournament past its start saves with its stored start (the app's half of Laurel's JB-15).** Laurel
  holds a start sent back as stored neither to its window nor to the future. `TournamentDraft.Rules.storedStart`
  (`keepsStart`, `InstantWindow.isKept`) drops `.startsAtTooSoon` and `.startsAtTooFar` for it;
  `EditTournamentViewModel` hands the tournament's start over; `MockTournamentRepository.update` keeps it the
  same way. A start that moves is a new instant and lies `AppConfig.Events.Editing.startMargin` (60 s) ahead:
  the tournament edit had no margin, on a comment's wrong word that its backend has no future check
  (`Editing.minimumLeadTime` is removed; LE-22, LE-11 (3), and LE-18 (1) in its scenario).
- **Start and Cancel settle a lost answer (LE-08).** Both go through `settleWhole`: the answer replaces the
  detail, a `.network` or a 5xx is read back (`LostAnswer`; landed when the status is `inProgress` /
  `cancelled`), and a refusal a stale detail earned (`NOT_ENOUGH_ENTRIES`) shows the fresh detail before its popup.
- **A read-back that finds the tournament gone says so (LE-07).** Every read-back goes through
  `detailReadBack()`, which routes `TOURNAMENT_NOT_FOUND` to `markGone()`: the screen dismisses and the room
  leaves Mine, under the write's own popup. That covers a lost leave of a private tournament too.
- **A detail is its asker's (LE-14).** `load` drops an answer, and a 404, that lands after the account changed.
  Not covered: `accept` after a write's answer.
- **The entries list reads on the detail's occasions (LE-06).** `TournamentPeopleView`'s task is keyed on
  `TournamentReadOccasion` (the tracker's version, the scene active), as the detail's is.
- **Copy.** A deadline that passed reads "Registration closed · <date>" on the facts card and the map's panel; a
  tournament cancelled before its start says "This tournament was cancelled." in its empty Bracket and Matches
  (LE-18 (2), (3)). A team's `FORBIDDEN` (the caller no longer captains it) reads "You can't change this team /
  Only its captain or the organiser can add or remove players." (`TournamentRemovalFailure.notTheirTeam`,
  restated by `RemoteTournamentRepository.managingTeam`; a warning line and a read-back like any refusal), and
  the create and edit forms log their expected refusals at warning (LE-23).
- **Smaller.** The proposed deadline is a day before the start, or halfway to a start nearer than that, never
  "now" (LE-05); a score is read in the digits of any script (LE-21); the opener behind a match reminder keeps
  the detail it fetched, so the pushed screen draws whole at once (LE-17; the screen still reads once on its
  first appearance); the mock answers the invite candidates after the start and renumbers seeds after a removal
  (LE-11 (1), (2)); `MatchSchedule` is no longer `Codable` (LE-16); a hand-added player's id is pinned as
  `manual%23...` on the wire (LE-13).
- **`-mock-deleted-user` (LE-19).** The launch argument stamps Noor's solo entry in Tuesday Table Tennis as a
  deleted account's (`MockTournamentFixtures.stampingDeletedPlayer`): the placeholder name and the member's flag.
- **Left.** LE-09 (`Core/Realtime`) (looked at again 2026-12-26 with the whole tree, and left for a
  measurement: the follow-up below), LE-10 (the owner's rule), LE-15 and LE-20 (questions), the sheets, cards and
  button of LE-16, a draft issue for a hand-typed past deadline (LE-05).
- **Tests (written, not run).** `MockTournamentStoredStartTests`, `TournamentDraftTests` (+1, 2 reworked),
  `TournamentDraftWindowTests` (+2), `TournamentDetailWholeWriteTests`, `TournamentDetailCallerTests`,
  `TournamentPeopleHostedTests`, `MockTournamentSeedsTests`, `URLSessionAPIClientPathTests`,
  `TournamentRemovalTests` (+1), `MatchScoreDraftTests` (+2), `TournamentModelTests` (+2),
  `TournamentOpenerTests` (+1).

- **The follow-up after the merge (2026-12-26, part 11; compiled, not run).**
  - **The type filter narrows on the device: a decision, with its limit (XB-06, LE-15).** Discover and Explore
    ask `GET /api/tournaments?scope=upcoming` without `type` and filter the answer by sport. Laurel cuts the
    listing at `tournaments.upcoming-limit` (50) after its own `type` filter, so once more than fifty public
    tournaments are in registration around a position, a sport whose tournaments rank past the cut reads
    "nothing found". Today's data is far under the cut. Sending `type` costs a request per pick, a freshness
    key per type and the mock's mirror: the owner's call when the data grows.
  - **The echo of an own write (LE-09) stays as it is.** Whether AppSync hands a publish back to the writer's
    own subscription was never seen; a tracker of its own for `match_updated` reaches the detail's freshness
    stamp, two views' read occasion and every writer of `tournamentChanges`. It wants a count of requests
    against a running backend first. The two comments that promised "no second request" now say what holds
    either way.
  - The invite mock refuses a self-invite first, as Laurel does (XB-13; see `groups.md`, this date). Laurel's
    cap of 500 invited people is not mirrored: no mock world holds that many.

## 2026-12-26, the evening: the chat of a started tournament is left, come back to, and a player is taken out of it (part 11, the app's half of Laurel's JB-04 and JB-10)

Nothing below has run: the simulator service is down and the plan runs one test flow before the merge. The tests
are written; the proof of this entry is lint and a device-less compile of the three targets
(`build/results/room-compile.log`).

- **What Laurel built.** After registration a tournament's room is its own thing: `DELETE
  /api/tournaments/{id}/room/members/{userId}` (the player themselves, or the organiser) and `POST` on the same
  path (a player who left by themselves comes back), both `204`. The entry, the matches and `myEntryId` stay, so
  the person still plays, still reports and confirms, and still gets match reminders; the room drops from
  `GET /api/groups?scope=mine` while `GET /api/tournaments?scope=mine` keeps the tournament. The organiser's
  removal has no undo (superseded the same night: the organiser takes their own removal back, the next
  entry). Laurel's `docs/notes/tournaments.md`, same date, has the row-as-marker design.
- **The wire** (`TournamentRepository.leaveRoom(id:userID:)`, `removeFromRoom(id:userID:)`,
  `rejoinRoom(id:userID:)`; `AppConfig.API.Paths.tournamentRoomMember`). The backend refuses under codes a
  group uses; on these two routes `RemoteTournamentRepository` restates them as
  `AppError.tournamentRoom(TournamentRoomFailure)`: `403 BANNED` on a return is `.removedByOrganizer` ("You can't
  rejoin this chat / The organiser removed you from this tournament's chat."; renamed `.removedFromChat` and
  reworded the same night, the next entry), `403 NOT_A_MEMBER` is `.notInChat`
  on the caller's own leave and return and `.personNotInChat` on the organiser's removal, `403 FORBIDDEN`
  (registration open; a return naming somebody else, which the app never sends) is `.followsEntry`, `409
  OWNER_CANNOT_LEAVE` is `.organizerStays`. `403 NOT_ORGANIZER`, `404 TOURNAMENT_NOT_FOUND`, `409 TRY_AGAIN`
  (repeated once by the gate), `403 ACCOUNT_SUSPENDED` and the return's `429` (the room's arrival limit, said
  with its wait) keep their meaning. Every room refusal is a tournament refusal (`isTournamentRefusal`): logged
  at warning, and the fresh detail is shown before the popup, so a tournament deleted meanwhile closes the
  screen.
- **Where the caller stands.** The tournament the backend answers says nothing of the room, so "a player
  without the room" is `myEntryId != nil` and no membership of the room. `TournamentDetailViewModel.roomStanding`
  (`TournamentRoomStanding`: `.member`, `.left`, `.removed`) asks only where the room is the caller's own to leave
  (`Tournament.hasRoomOfItsOwn`: a player, never the organiser, status in progress, completed or cancelled; a
  status this build does not know offers nothing). There, Mine's word that the caller holds the room stands
  first (kept current by the realtime session: a `membership_changed` or `member_left` naming the caller drops
  the room from Mine at once, so the detail follows without a request). Mine is a bounded listing, so its
  silence proves nothing: with every read of the detail `readRoom()` asks the room itself (`GET
  /api/groups/{id}` through `RoomChatOpener.isMember(ofRoom:)`: no membership, or a private room's 404, is
  "out") unless Mine holds it. Before the room answered, a Mine that answered in this run without the room
  speaks for a departure, so a player who left is shown no chat to open meanwhile. Cost: one group read per
  read of the detail for a player whose room Mine does not hold; nothing for everybody else.
- **A removal cannot be told from a departure by any read** (the room answers "out" for both). Only a refused
  return (`BANNED`) says it: the screen then remembers `.removed` for its lifetime and offers the return no more.
  A detail opened afresh offers "Rejoin chat" to a removed player once more and is refused with the reason
  again. Laurel could say it on the tournament (question 1 below).
- **Leave chat** is in the detail's menu (`TournamentMenu`, destructive, `tournament-leave-chat`), where a group
  chat's is on its info screen; the bar's slot is the chat itself by then. The centered confirmation names the
  chat, not the tournament: "Leave this tournament's chat?" / "You stay in the tournament and keep your matches.
  You can rejoin the chat later." A landed leave ends the room on this device (`RoomEnding.endRoomLocally`:
  Mine, the room cache, the dot, the subscription), so a chat under the screen closes on the way back as a left
  group's does. A detail reached from that chat (`.fromChat`) closes with it, as a group chat's info screen
  does; a detail that stands alone stays, the caller still playing. A leave whose answer was lost is read off
  the room before any popup.
- **Rejoin chat** stands where the chat's entry was: the pinned bar's primary slot (`tournament-rejoin-chat`,
  the chat's glyph), for a player who is out and was not taken out, on a detail that stands alone. No "Open
  chat" is drawn for somebody the room does not hold; a player the organiser took out gets no chat control at
  all. After the return the room is fetched once and placed in Mine, so the Chats tab lists it at once, and
  the bar morphs back to "Open chat". `openChat` is the safety net for a Mine that is behind (the caller left
  on another device): a room that answers without the caller is not opened, Mine's stale copy goes, and the
  bar offers the way back.
- **Remove from chat** is the organiser's long press on a player's row of the Players or Teams list
  (`TournamentEntriesSegment`, `tournament-remove-from-chat`), once the tournament started; while registration
  is open the long press on an entry keeps "Remove entry". Offered for every player with an account but the
  organiser themselves (a hand-added player has no room row, a deleted account is nobody to take out). The
  confirmation: "Remove <name> from the chat?" / "They stay in the tournament and keep their matches, but can't
  come back to the chat." The entries name who plays, not who is in the chat, so the list cannot show who is
  out: the screen remembers whom it took out and does not offer them again, and a detail opened afresh offers
  them once more (the backend answers a repeat as done, and for somebody who had left by themselves it closes
  their way back). (Superseded the same night, the next entry: the backend lists the organiser's removals, the
  row of somebody taken out offers "Let back into chat" instead, and the confirmation ends "until you let
  them".) A row the caller can do nothing to gets no menu, as in the games' and groups' rosters; the
  entry's menu is attached only while it has its item, so a player's menu is never under a second one.
- **The mock mirrors** (`MockTournamentRepository+Room.swift`): the refusals in Laurel's order (the read rule,
  `NOT_ORGANIZER`, the organiser's own place, the window, the row), the row a marker (`roomMarkers`: `.left` or
  `.removed`), the bracket untouched, the epoch moved once per departure and not by a return or by the
  organiser's word on somebody already out, the organiser's removal final (until they take it back: the next
  entry), the return after an own departure only. `isInRoom` became two questions, as in Laurel: `isOrganizerOrPlayer` (who a tournament is listed and
  readable for: Mine keeps the tournament of a player who left its room) and `isInRoom` (what the cap on open
  tournaments counts and what two profiles have in common). `markRoom(_:for:in:)` is how the one-actor mock
  comes to hold somebody else's write. The return's `429` is not mirrored.
- **Copy**, seven languages, 13 new keys (`AppBranding.Tournaments.Room`, `ErrorMessageMapper+TournamentRooms`);
  "Leave chat" and "Remove %@ from the chat?" are the group chat's keys in the same roles. ru, es, fr, uk, pl
  and pt are machine translations in the catalog's vocabulary and owe a native read. The backend's suggested
  "They stay in the bracket" became "They stay in the tournament": a round robin has no bracket.
- **What a player out of the room no longer hears.** `tournament_changed` and `match_updated` ride the room's
  channel, which the app stops hearing with the room (`endRoomLocally`). The detail of a player out of the room
  is therefore read on its other occasions only (`TournamentDetailViewModel+Freshness`: the first appearance, a
  change made on this device, the app back on screen, the lists' TTL, the pull); a result entered elsewhere
  shows on the next of them, not live. Match reminders are pushes and inbox items and still arrive (question 6).
- **Tests (written, not run).** `TournamentRoomPermissionsTests` (12), `TournamentDetailRoomTests` (20),
  `TournamentRoomRemovalTests` (6), `RemoteTournamentRoomTests` (8 with cases), `MockTournamentRoomTests` (8),
  `MockTournamentRoomRefusalsTests` (6), `TournamentConfirmationTests` (+1), `AppErrorCases` (the new case in
  both lists). UI walks in `LilyTournamentTests+Room.swift`:
  `testAPlayerLeavesTheChatOfAStartedTournamentAndKeepsTheirPlace` (from the chat's info button, Tuesday Table
  Tennis), `testRejoiningTheChatOfAStartedTournamentBringsItBack` (from Home), and
  `testOrganizerRemovesAPlayerFromTheChatOfAStartedTournament` (the started Kickers Cup's Teams list).
- **New controls, for the pictures owed at the end of the plan** (`-mock-events` world, signed in):
  1. "Leave chat" in the "…" menu: Home, Tournaments, Tuesday Table Tennis, the menu; also Chats, the Tuesday
     Table Tennis room, the info button, the menu. Then its centered alert.
  2. "Rejoin chat" as the bar's primary: after 1 from Home, on the same page.
  3. "Remove from chat" on a long press: Home, Tournaments, Kickers Cup, "Join with your team" (name a team,
     Done on the invite sheet), the menu's Start, then the People card, a player's row in a team. Then its
     centered alert.
  4. The popup of a refused return ("You can't rejoin this chat") has no way to it in the mock world's UI: the
     mock's caller is never taken out by somebody else (`markRoom` is the tests' seam).
- **Open, the owner's.** (1) Should the tournament answer where the caller stands to its room (in, left,
  removed)? It would spare the extra group read and stop offering "Rejoin chat" to a removed player on a fresh
  screen. (2) Should the roster say who is out of the chat, so the organiser sees what "Remove from chat" did
  and is not offered it twice? Needs the same from Laurel per entry member. (Answered the same night for the
  organiser's own removals, by a list of them: the next entry. Who left by themselves is still not shown.) (3) "Rejoin chat" rejoins and then
  shows "Open chat"; it does not open the chat by itself. (4) A detail reached from the chat closes with the
  chat on Leave; the way back is then Home's Tournaments. (5) The organiser's removal sits behind a long press,
  as "Remove entry" does; a visible "…" per row would be new chrome. (6) A player out of the chat sees a result
  entered elsewhere on the detail's next read, not live: is that enough, or should Laurel send the two
  tournament events to such a player's own channel?

## 2026-12-26, the night: the organiser lets a player they removed back into the chat (the owner's answer on the removal, the app's half of Laurel's "Room 1")

Nothing below has run: the simulator service is down. The tests are written; the proof of this entry is lint
and a device-less compile of the three targets (`build/results/answers2-compile.log`).

- **What Laurel built** (its branch at `9ec9cef`, its note dated 2026-12-26). `DELETE
  /api/tournaments/{id}/room/removals/{userId}` takes back the organiser's own removal, `204`; `GET
  /api/tournaments/{id}/room/removals` answers `{"items": [{"userId", "displayName", "leftAt"}]}`, the
  organiser's removals that still stand, the latest first, never paged. The undo puts nobody into the chat and
  tells nobody: the row stays a marker that grants nothing and becomes a departure of the player's own, so the
  player comes back by the "Rejoin chat" they already have. A removal an operator made is not listed and is not
  the organiser's to take back.
- **The wire** (`TournamentRepository.roomRemovals(id:)`, `allowBackIntoRoom(id:userID:)`;
  `AppConfig.API.Paths.tournamentRoomRemovals(id:)`, `tournamentRoomRemoval(id:userID:)`; `RoomRemoval`). The
  list is read as a `Page` row by row, so one unreadable row is left out and logged, not the list. On the undo
  `403 FORBIDDEN` (registration open, or an operator's removal) is restated as
  `.tournamentRoom(.removalNotOrganizers)`: "You can't let them back / Only a removal you made yourself can be
  taken back."; `403 NOT_A_MEMBER` is `.personNotInChat` as on the removal; `403 NOT_ORGANIZER`, `404
  TOURNAMENT_NOT_FOUND`, `403 ACCOUNT_SUSPENDED`, `409 TRY_AGAIN` (repeated once by the gate) and `429` keep
  their meaning. `403 BANNED` on a return is now `.removedFromChat` (was `.removedByOrganizer`) and reads "You
  were removed from this tournament's chat.", as Laurel's message does: an operator may have done it.
- **Who is offered what.** `TournamentDetailViewModel.readRoomRemovals()` runs with every read of the detail and
  when the list's page opens, for the organiser of a tournament past registration alone
  (`permissions.canRemoveFromRoom`): one request per read for that one person, none for anybody else. The
  answer is kept in `TournamentRoomState.removals` and replaces the screen's memory of whom it took out
  (`removedHere` is gone): a detail opened afresh no longer offers "Remove from chat" for somebody already
  out by the organiser's hand. A removal made on the screen joins the list at once with the device's time and
  is then read from the backend; an undo that landed leaves it at once. A list that could not be read is a
  warning in the log and no popup on the detail: the roster then offers the removal as before (a repeat is
  answered as done) and the list's page says that it could not load.
- **Where the organiser finds it.** Two places, by the detail's conventions. (1) The same long press the removal
  uses: the row of a player the organiser took out offers "Let back into chat" (`tournament-let-back-into-chat`)
  where the others offer "Remove from chat". (2) "Removed from chat" in the detail's "…" menu
  (`TournamentMenu`, `tournament-chat-removals`), where the organiser manages the tournament, as a group's
  "Pending invites" is in its menu: a pushed page (`TournamentChatRemovalsView`) listing who was taken out and
  when, each row with a "Let back" button; "Nobody is removed" when the list is empty, "Couldn't load the list"
  with Try again when it could not be read. The menu item stands for the whole time the organiser may remove
  (in progress, completed, cancelled), so `TournamentPermissions.showsMenu` counts `canRemoveFromRoom`: the
  organiser of a completed tournament, whose menu was empty, has a menu with this one item.
- **The undo asks first**, in the centered alert (`TournamentConfirmation.letBackIntoRoom`): "Let <name> back
  into the chat?" / "They can rejoin the chat themselves. The app doesn't tell them, so let them know." It is
  not destructive, but its consequence is not what the words "let back" promise by themselves, so it is said
  before the write. The removal's own confirmation now ends "but can't come back to the chat until you let
  them." An undo whose answer was lost is read off the list (gone from it: landed); a refusal a stale screen
  earned shows the fresh detail and list before its popup. `confirmRoom(_:)` answers the three chat questions
  for the detail, the People page and the list's page.
- **The mock mirrors** (`MockTournamentRepository+RoomRemovals.swift`): the markers are `.left`, `.removed`
  (the organiser's) and `.removedByOperator`; the list is the `.removed` markers under the roster's names with
  the moment of the departure (`roomDepartures`); the undo refuses in Laurel's order (the read rule,
  `NOT_ORGANIZER`, registration, the row, an operator's removal), turns `.removed` into `.left` and changes
  nothing for somebody in the room or out by themselves; a return after an operator's removal is refused for
  good. The `429`s are not mirrored.
- **Copy**, seven languages: eleven new keys ("Removed from chat", "Nobody is removed", "People you remove
  from this tournament's chat show up here, and you can let them back.", "Couldn't load the list", "Removed
  %@", "Let back into chat", "Let back", "Let %@ back into the chat?", "They can rejoin the chat themselves. The
  app doesn't tell them, so let them know.", "You can't let them back", "Only a removal you made yourself can
  be taken back.") and two replaced in place (the removal's message, the refused return's body). Machine
  translations in the catalog's vocabulary, owed a native read (`localization.md`, this date).
- **Tests (written, not run).** `TournamentRoomUndoTests` (9: the list read with the detail and by whom, the
  undo's request and what the row offers after it, a removal listed at once, a refusal's fresh detail and list,
  a lost answer read off the list, a failed undo, a failed list, the three questions in one place),
  `RoomRemovalTests` (4: the order, the caption, the screen's own changes, decoding row by row),
  `MockTournamentRoomRemovalsTests` (6), `RemoteTournamentRoomTests` (+3: the two routes, the undo's refusals,
  the shared answers), `TournamentConfirmationTests` (+1), `TournamentRoomPermissionsTests` (+1),
  `TournamentRoomRemovalTests` (the list read again after a removal; the row then offers the undo). UI walk:
  `LilyTournamentTests+Room.testOrganizerLetsARemovedPlayerBackIntoTheChat` (remove Jonas on the started
  Kickers Cup, the menu's "Removed from chat", his row, "Let back", the alert, "Nobody is removed", and the
  roster offers the removal again).
- **Contracts.** The room's entries are rewritten in the present tense with the undo in them: in the
  blueprint, `Interfaces`, `Models` and `Views` in place, and in `Implementations` and `ViewModels`, which
  stood at 47 KB each, as a part of its own beside the contract (`EGM-Room.md` in each; the contract keeps a
  pointer). Two citations of `ViewModels/EGM.md` that named `isWorthAFreshDetail` in the view model's file
  point at `Models/AppError+TournamentWrites.swift`, where it stands. The review's citation checker reads only
  files named `EGM.md`; a wrapper that also reads the parts found 6,836 citations in 184 files, none broken.
- **New controls, for the pictures owed at the end of the plan** (`-mock-events` world, signed in; first Home,
  Tournaments, Kickers Cup, "Join with your team", the menu's Start, then remove a player by the long press):
  1. "Removed from chat" in the "…" menu of the detail.
  2. The page "Removed from chat": a row (name, "Removed <date>", "Let back"); after the undo its empty state.
  3. The alert "Let <name> back into the chat?".
  4. "Let back into chat" on the long press of the removed player's row (People card, the team's row).
  5. The removal's alert with its new last words.
  6. Not reachable in the mock world's UI: the load-failed state of the page, and the popup "You can't let them
     back" (the mock's caller never meets an operator's removal; `markRoom` is the tests' seam).
- **Open, the owner's.** (1) The player learns of the undo from the organiser, not from the app (Laurel's
  choice, said in the alert); a push or an inbox line would be Laurel's to send. (2) Nothing takes back an
  operator's removal, in the app or through the API. (3) The removed player's own detail still offers "Rejoin
  chat" on a fresh screen and is refused with the reason until the organiser lets them back (question 1 of the
  entry above stands). (4) The list's page is two taps deep for an organiser who took nobody out; it could hide
  until there is somebody on it, at the cost of a menu that changes with a read.

## 2026-12-26: the contract of the tournaments' views is rewritten in the present tense (review finding LDOC-13, the owner's answer A24)

The owner decided on the review's finding LDOC-13: a contract (`EGM.md`) over 50 KB does not fit in one read, so
each is rewritten from the code in the present tense (what stands today, no dates), its history moves to the
notes, and from now on a contract is rewritten, never appended to. The moved file is an append-only history kept
for its reasons and dates; its superseded entries are not marked reliably, so the code and the present contract win
over it.

- **`lily/Features/Tournaments/Views`.** The contract at `docs/egm/lily/Features/Tournaments/Views/EGM.md` was
  rewritten (59 KB to 25 KB); its history is at `docs/notes/egm-history/Features-Tournaments-Views.md`.

## 2026-12-27: a refused return is offered again after a read the reader asked for (final review, Y-GAMES-01)

The rule "a removal learnt on this screen stays" (`TournamentRoomState.note(holdsCaller:)`) was written before the
organiser could take a removal back. With the undo it kept a player out for as long as the detail stayed on a
tab's stack: the undo puts nobody into the room and tells nobody (Laurel's choice, the entry of 2026-12-26, the
night), so the room answers "out" before and after it and `.removed` was never unlearnt; the player was told by
the organiser, pulled to refresh and still had no "Rejoin chat".

- **The rule now.** `TournamentDetailViewModel.load(reportingFailures:askedByReader:)` hands `askedByReader` to
  `readRoom(askedByReader:)`, and `note(holdsCaller:askedByReader:)` puts `.removed` back to `.left` for a room
  that does not hold the caller when the reader asked. The reader's asks are the pull and Try again (the three
  call sites in `Views`: `TournamentDetailView.retryLoad`, `TournamentPeopleView.retryLoad`, the content's
  `refreshable`). `loadIfNeeded`, the read after an entry write, the refused write's own read-back
  (`roomReadBack`) and the chat opener's answer keep `.removed`, so the button does not come back by itself to
  be refused again.
- **The cost.** A removal that stands earns one more refused tap after each pull: the refusal says why, and the
  button goes again.
- **Tests.** `TournamentDetailRoomReturnTests` (the "Coming back" tests moved out of `TournamentDetailRoomTests`,
  which stood at SwiftLint's file limit): `aReadTheReaderAskedForOffersARefusedReturnAgain` (refused, pulled,
  `.left` with `canRejoinRoom`, the second return lands), `aReadTheScreenOwesItselfKeepsARefusedReturnClosed`,
  and `aReturnTheOrganiserClosedIsRememberedAndOfferedNoMore`, whose words said the removal has no way back.

## 2026-12-27, later: a player the organiser took out is among their candidates (the app's half of Laurel's L-TOURN-02)

Laurel's organiser now gets the players in the tournament's `removedUserIds` among the invite candidates, with the
new wire value `via: "tournament"` and the tournament's name, and reaches them whatever else the two share (the
acquaintance rule is skipped for that pair alone): the organiser's invite is the removed player's only way back.
The list is by name, the removed players among the rest, so the caption is what marks them. (Not so, corrected
the same day after the rendered screens were judged: a removed player the caller shares a group or a game with
keeps that caption, on Laurel and in the mock, and nothing marks them; see the last paragraph of this entry.)

- **The app.** `InviteCandidateSource.tournament` (`lily/Features/Groups/Models/InviteCandidate.swift`); until
  now the value decoded as `.unknown("tournament")` and the row showed the tournament's name alone. The caption
  is `AppBranding.Groups.Invite.viaTournament`: "Played in <name>", beside "In <group>" and "Played <game>" (a
  new key in seven languages; Russian, Ukrainian and Polish read as the game's caption does; native read owed).
  It says where the organiser knows the person from, not "removed": somebody the pool names too keeps the
  pool's caption on Laurel, so no caption could mean "removed" reliably.
- **The mock.** `MockTournamentInviteRepository` offers the organiser the players of
  `MockTournamentRepository.removedUserIDs(from:)` the same way and lets the organiser's invite reach a removed
  stranger; the candidate is read before `admitsInvite` lifts the removal. A player's candidates and reach are
  as they were.
- **Tests.** `MockTournamentInviteRepositoryTests.theOrganiserIsOfferedWhomTheyTookOut` (a stranger named by a
  roster the caller is not on: refused before the removal, offered and invited after it by the organiser, and
  neither for a player of somebody else's tournament), `RemoteInviteRepositoryTests
  .aCandidateOfAnUnseenSourceDecodesAndCaptionsTheName` (the tolerance case now uses `conversation`).
- **Why the organiser's sheet showed no "Played in ..." (the same day, the rendered screens' doubt).** After
  "Remove entry" on Jonas's team the sheet listed its five players, each "In Kreuzberg Kickers". Neither the
  mock nor the sheet is at fault: Laurel's `InviteCandidates.withAssured` says "somebody both name keeps what
  the pool says the caller shares with them", the mock's `[InviteCandidate].withAssured` does the same, and in
  the mock world every player of the cup is also in a group or a past game of the caller's. "Played in <name>"
  is for the removed player the organiser shares nothing else with, whom the list could not name otherwise. No
  walk can show it without a new person in the mock world, and none was added for it; the proof stays a unit
  test, now read off what the sheet draws: `MockTournamentInviteRepositoryTests
  .theSheetCaptionsARemovedPlayerByWhatTheCallerSharesWithThem` loads the sheet's own view model after an entry
  was removed and finds "In Kreuzberg Kickers" under Jonas, "Played in Kickers Cup" under a removed stranger,
  and the six by name (`InviteCandidateRow` draws `candidate.caption` as it stands).
