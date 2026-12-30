# Events Implementations

Source: `lily/Features/Events/Implementations/`

## Overview

The concrete types behind the two Events protocols in [Interfaces](../Interfaces/EGM.md). `RemoteEventRepository`
maps each `EventRepository` call to one Laurel request through `APIClient.send(_:failingWith:)`;
`MockEventRepository` serves `MockEventFixtures` from memory with the backend's refusals and mirrors joins, leaves,
creates and edits into the group mock's event rooms (2026-11-15), for previews, UI tests and
`-mock-events` runs without a backend. `UserDefaultsEventFilterStore` keeps Explore's filter across launches as
`PersistedEventFilter` JSON, every criterion and, since 2026-12-10, the chosen days while their last one has not
passed; `NoOpEventFilterStore` stores nothing for lists whose filter is not worth keeping. The
classes carry no `nonisolated` marker and so run on the main actor by the target's default; `MockEventFixtures` is a
`nonisolated enum`.

## Interface

- `RemoteEventRepository` (`lily/Features/Events/Implementations/RemoteEventRepository.swift`): `final class`,
  `init(client: any APIClient)`; `EventRepository` conformance: `events(in:near:)`, `event(id:)`,
  `participants(eventId:)`, `join(eventId:)`, `leave(eventId:)`, `create(_:)`, `update(id:_:)`. Private
  `static listRequest(for: EventScope, near: Coordinate?) -> APIRequest<[SportEvent]>` and `scopeItems(for:)`.
- `MockEventRepository` (`lily/Features/Events/Implementations/MockEventRepository.swift`): `final class`,
  `init(now: Date = .now, identity: any IdentityProvider, logger: any Logging, failsFirstLoad: Bool = false,
  deletedHost: Bool = false, sharedVenue: Bool = false)` (the fixture set is always
  `MockEventFixtures.feed(now:)`, so the repository and the
  group fixtures' rooms can never disagree on which games exist; `now` stays stored as the divide between upcoming
  and history, 2026-11-25; `sharedVenue`, 2026-12-10, appends `MockEventFixtures.sharedVenueEvents(now:)`, the
  `-mock-shared-venue` fixtures, after the feed and the deleted-host game); the same seven methods over an
  in-memory `[SportEvent]`; `rooms: MockGroupRepository?` (the event rooms the writes mirror into, set by the
  composition root; wiring registers a room for any held event the group fixtures do not ship — the appended
  deleted-host game and, since 2026-12-10, the two shared-venue games) and `stored(_ eventId:) throws ->
  SportEvent` (the invite mock's read), 2026-11-15.
- `MockEventFixtures` (`lily/Features/Events/Implementations/MockEventFixtures.swift`,
  `MockEventFixtures+Participants.swift`, and `MockEventFixtures+Rooms.swift`, 2026-11-15: `eventIDPrefix` =
  `mock-event-`, `sunsetEventID` = `mock-event-0`, `isInitiallyJoined(index:)` (every fourth), `feed(now:)` (the one
  fixture feed, `mockFeedSize` events, that the repository serves and `rooms(now:)` / `roster(for:now:)` build from),
  `rooms(now:)`,
  `room(for:membership:lastMessageId:lastMessageAt:createdAt:)` — kind `.event`, the event's `channelEpoch`, private
  visibility iff the group fixture's — and `roster(for:now:)`, the host the owner): `static func make(now: Date, count: Int) -> [SportEvent]`;
  `static func deletedHostEvent(now:) -> SportEvent` (2026-11-07, `-mock-deleted-user`: id `mock-event-deleted-host`,
  started three days ago, the placeholder host name with `deleted: true` — the stamp pass's shape, past because the
  job cancels upcoming hosted games — joined, appended by `MockEventRepository.init` under `deletedHost`, its room
  registered with a member row when `rooms` is wired);
  `static func pastGames(now:) -> [SportEvent]` (2026-11-25: three joined, started games — ids
  `mock-event-past-0/1/2`, 2, 9 and 30 days back, so the latest leads — served for `.past` alone and outside the
  feed, yet resolving by id with rooms registered on wiring, so an Activity row opens the detail, 2026-11-26);
  `static let participantNames` (11 names), `hostJoinLead: TimeInterval` (7 days), `joinSpacing` (1 hour); the
  fixtures start `firstStartHours` (3) plus `hoursBetweenEvents` (7) per index after `now`, in `TimeInterval.hour`;
  `static func participantNames(for: SportEvent, count: Int) -> [String]`. And, in
  `MockEventFixtures+SharedVenue.swift` (2026-12-10), `static func sharedVenueEvents(now: Date) -> [SportEvent]`
  (`lily/Features/Events/Implementations/MockEventFixtures+SharedVenue.swift:MockEventFixtures.sharedVenueEvents(now:)`):
  the `-mock-shared-venue` fixtures, two more games on the spot of "Sunrise yoga", so its pin stands for three
  and the pages of its panel can be walked without a backend.
- `UserDefaultsEventFilterStore` (`lily/Features/Events/Implementations/UserDefaultsEventFilterStore.swift`):
  `final class`, `init(defaults: UserDefaults = .standard, logger: any Logging, now: @escaping () -> Date = {
  .now })` (`now` since 2026-12-10: what a stored range of days is judged against); `load() -> EventFilter?`,
  `save(_:)`, `clear()`.
- `NoOpEventFilterStore` (`lily/Features/Events/Implementations/NoOpEventFilterStore.swift`): `final class`;
  `load()` answers `nil`, `save` and `clear` do nothing.
- `RemoteEventInviteRepository: InviteRepository`
  (`lily/Features/Events/Implementations/RemoteEventInviteRepository.swift`): `init(client:)`; the two
  `InviteRepository` calls over `GET AppConfig.API.Paths.eventInvitees(id:)` and `POST eventInvites(id:)`; a private
  send remaps the shared wire codes to event copy — `.alreadyJoined` → `.inviteeAlreadyJoined`,
  `.insufficientRole` → `.cannotInviteToEvent`, `.tournamentInviteLimit` (the shared `INVITE_LIMIT`) →
  `.eventInviteLimit` — with fallback `.inviteUnavailable`. `INVITE_LIMIT` is the event's own word that it takes
  no more invites: its cap on the send, and on both routes a game withheld while its host is suspended, which
  answers a player so and anybody else `EVENT_NOT_FOUND` (`.eventNotFound`, unchanged by the remap;
  `RemoteEventInviteRepositoryTests`).
- `MockEventInviteRepository: InviteRepository`
  (`lily/Features/Events/Implementations/MockEventInviteRepository.swift`, 2026-11-15):
  `init(groups:events:identity:logger:now:)`; refuses a guest (`.sessionExpired`) and a caller neither hosting nor
  joined (`.cannotInviteToEvent`); the send refuses, in the backend's order (2026-11-23), a missing invitee
  (`.userNotFound`), one already in (`.inviteeAlreadyJoined`), then a started event (`.eventStarted`), while the
  candidates still answer for a started event; candidates from the shared
  `MockInviteCandidatePool` minus the event's participants and the caller, and for the host with the people
  they took out of the game (`via: .event`, the game's title), by name among the rest
  (`[InviteCandidate].withAssured`), so a removal is the host's to undo; sends through the shared
  `MockInviteLedger` into `InviteTarget.event(id:)`.
- **2026-12-23, the cap on upcoming events.** `MockEventRepository.create` and `update` throw
  `AppError.eventLimit` as Laurel answers `EVENT_LIMIT`; `private var hostedUpcomingCount: Int` is what is counted
  [`lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository.hostedUpcomingCount`].

- **2026-12-24.** `MockEventRepository.init(now:clock:identity:logger:failsFirstLoad:deletedHost:sharedVenue:)`:
  `clock` (`(() -> Date)?`, default `nil`) [`lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository.init`].
- **2026-12-26.** `[lily/Features/Events/Implementations/RemoteEventRepository.swift:RemoteEventRepository.page]` and
  `pageItems(for:after:)` (`scope`, `limit=50`, `cursor`).
  `[lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository]`: init takes `hostedGame:
  MockHostedGame? = nil` and `pageSize: Int = AppConfig.Events.ownGamesPageSize`; `page(of:after:)`; `owedHostedGame`.
  `[lily/Features/Events/Implementations/MockEventRepository+Roster.swift:MockEventRepository.gamesOfCaller]`.
  `[lily/Features/Events/Implementations/MockEventRepository+Schedule.swift:MockEventRepository]`:
  `hasTimesInWindow(_:)`, `static finishesAfterStart(_:)`, `requireEditedSchedule(_:of:)`.
  `[lily/Features/Events/Implementations/MockEventFixtures+HostedGame.swift:MockHostedGame]`: `nonisolated enum
  MockHostedGame: Equatable, Sendable { case upcoming, begun }` with `init?(arguments: [String])`;
  `MockEventFixtures.hostedGame(_:now:hostUserId:)`.

## Invariants

- Request shape (`RemoteEventRepository.listRequest`): `.group(id)` → `GET` `AppConfig.API.Paths.groupEvents(id:)`
  with no query; `.upcoming` → `GET` `AppConfig.API.Paths.events` with `scope=upcoming` plus the position's `lat`
  and `lon` (`Coordinate.queryItems`, `lily/Core/Networking/Models/Coordinate+QueryItems.swift`: the `coarse`
  position printed with `AppConfig.Events.positionPrecision` decimals) when one is given; `.joined` →
  `scope=joined` and never a position.
- Fallback errors (`RemoteEventRepository`): reads fail with `.eventsUnavailable`, `join` and `leave` with
  `.participationFailed`, `create` with `.eventCreationFailed`, `update` with `.eventUpdateFailed`; `create` and
  `update` throw their fallback before any request when `CreateEventPayload(draft:)` or `UpdateEventPayload(draft:)`
  is `nil` (no coordinate).
- Room mirroring (2026-11-15): the mock's `join` runs `rooms?.admitToEventRoom(for:)` on the joined answer; `leave`
  bumps the event's `channelEpoch` by one (`updatingParticipation(..., channelEpoch:)`) when the caller's row in
  the room goes with it (`MockGroupRepository.holdsRow(inEventRoom:)`; always when no `rooms` is wired) and by
  nothing when they hold none, the backend's rule, and runs `leaveEventRoom(for:)`; `create` runs `registerEventRoom(for:)`; `update` runs `syncEventRoom(for:)`; every fixture
  event ships a room (`MockGroupFixtures.make` appends `MockEventFixtures.rooms(now:)`), and wiring `rooms` registers
  one for any held event the fixtures do not ship, so every event has a room, as on the backend.
- `RemoteEventRepository.participants` decodes `Page<EventParticipant>` and returns `items`: the backend sends
  `{items: [...]}` without a cursor.
- Fixtures (`MockEventFixtures.make`): nine `Template`s cycled by `index % templates.count`; id
  `mock-event-<index>`; start `now + 3 h + index * 7 h`; coordinates `Coordinate.aroundMockCenter(lat:lon:)`
  (`lily/Core/Location/Models/Coordinate+MockOffset.swift`: offsets as fractions of
  `AppConfig.Location.fixtureSpreadDegrees` around `AppConfig.Location.mockCenter`); prices in
  `AppConfig.Currency.defaultCode`; two templates carry a group (`MockGroupFixtures.kickersID`, `padelID`); two
  carry `durationHours` (the Hills ride 3 h, Sunrise yoga 1 h), so `endsAt` reaches the mock world in both shapes
  (2026-11-11). In
  `MockEventRepository.init` every fourth fixture starts joined (`joinedStride = 4`).
- The shared venue (2026-12-10, `MockEventFixtures.sharedVenueEvents(now:)`): two games at
  `EventLocation(name: "Tempelhofer Feld", coordinate: .aroundMockCenter(lat: -1.0, lon: 0.1))`, the name and
  the offset of the "Sunrise yoga" template, so `EventMapStack.stacks(of:)` puts the three on one pin:
  `mock-event-shared-venue-0`, "Airfield intervals" (running, no limit, 4 in, hosted by Aiko, 30 h after `now`,
  with a description, so its page of the panel has something to pull up), and `mock-event-shared-venue-1`,
  "Kickabout on the field" (football, 14 places, 9 in, hosted by Marta, 37 h after `now`, no description).
  Neither is a group's game, and neither is passed through the joined stride. They are served only under
  `sharedVenue` (`-mock-shared-venue`, read by the composition root with the mock events), so the default mock
  world has no pin that stands for several things and no other walk meets one; like the deleted-host game they
  are appended after the feed and get their rooms when `rooms` is wired
  (`lily/Features/Events/Implementations/MockEventFixtures+SharedVenue.swift:MockEventFixtures.sharedVenueEvents(now:)`,
  `lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository.init`).
- `MockEventRepository.events(in:near:)` ignores the position: `.upcoming` → the listed games (`isListed`: a
  private group's game is never on Explore) that have not started, `.joined` → the games the caller is in that
  have not started (`startsAt >= now`, as the backend's listings hold both to), `.past` → the held events plus
  `MockEventFixtures.pastGames(now:)`, filtered to joined games that have started and sorted latest first,
  `.group(id)` → `group?.id == id`. A game that began is therefore in the history alone. With
  `failsFirstLoad`, the first list call throws `AppError.network` once (`failsNextLoad` then clears); reads by id,
  joins and creates never fail that way.
- Refusals mirror Laurel (`MockEventRepository`): `find` throws `.eventNotFound`; `join` throws `.alreadyJoined`
  before `.eventFull`; `leave` throws `.hostCannotLeave` before `.notAParticipant`; `update` throws `.notHost`,
  then `.capacityTooLow` when `playerLimit == .maximum && capacity < participantCount`; `create` throws
  `.eventCreationFailed` without a coordinate.
- `MockEventRepository.create` is idempotent on `draft.clientId`: an event already stored under that id is returned
  unchanged ("replayed") when the draft equals the one stored for it (`drafts`), and refused with `.createIdReused`
  when it differs, as Laurel compares the request with what it stored; otherwise `draft.makeEvent(hostUserId:
  identity.currentUserID, hostName: AppBranding.Events.Create.mockHostName, coordinate:)` is appended. `update`
  stores the new draft, so a replay must match the latest details.
- `MockEventRepository.participants`: the host first (`joinedAt = startsAt - hostJoinLead`), then
  `participantCount - 1` deterministic names an hour apart, or `participantCount - 2` when the caller's own row
  follows, so the roster is always `participantCount` long (`participantNames(for:count:)` starts at an offset from
  the id's scalar sum, excludes the host), then the caller as `mockHostName` when they joined and are not the host;
  the host id is `hostUserId` or `MockGroupFixtures.memberID(for: hostName)`, other ids resolve through
  `MockGroupFixtures.memberID(for:)`. Since 2026-12-22 every row carries the person's `avatar` as the backend
  resolves it: `var photos = MockPhotoStore()` is the mock world's bucket (the composition root hands every mock
  the same one), and each row asks `photos.avatar(of:caller:)`, so the caller's own row wears the photo they set
  through the profile mock, or none, and everyone else the drawn portrait two in three of the world's people have
  (`lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository.participants(eventId:)`,
  `MockEventRepository.avatar(of:)`; `lily/Core/Media/Implementations/MockPhotoStore.swift:MockPhotoStore.avatar(of:caller:)`).
- Filter store (`UserDefaultsEventFilterStore`): key `AppConfig.Storage.Keys.eventFilter` = `lily.events.filter`;
  a stored value that fails to decode reads as `nil` so the defaults apply; an encoding failure leaves the stored
  value untouched; the criteria themselves are never logged. `load()` answers
  `PersistedEventFilter.filter(now: now())` (2026-12-10): every stored criterion, and the stored days only
  while their last moment has not passed at the injected `now` (the wall clock by default), read on each load;
  days that lie behind are left out and the rest of the filter comes back ([Models](../Models/EGM.md)). `save`
  stores the days with the rest. The key is removed by `clear()`, which nothing but the debug-only
  `-reset-session` path calls: on a Release or Staging build a saved filter stays until the user changes it
  (`docs/notes/events.md`, 2026-12-10)
  (`lily/Features/Events/Implementations/UserDefaultsEventFilterStore.swift:UserDefaultsEventFilterStore.load`).
- **2026-12-23, the cap on upcoming events** (the backend's `events.max-hosted-upcoming`,
  `AppConfig.Events.maxHostedUpcoming`, 30). Counted: the stored events the caller hosts
  (`isHosted(by: identity.currentUserID)`) that start after the mock's `now`; other hosts' events and the
  history fixtures never count. `create`: a replay (an id already stored) is answered or refused as
  `createIdReused` before the cap is asked, so it is never held to it; a new event at the count is
  `eventLimit`, before the missing-coordinate check, and stores nothing. `update`: after `notHost` and
  `capacityTooLow`, an edit that moves an event from at or before `now` to after it is `eventLimit` at the
  count and leaves the event as it was; an edit that keeps an event upcoming, or moves one into the past,
  takes no place and goes through
  [`lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository.create`,
  `MockEventRepository.update`].
- **2026-12-23, the window.** `MockEventRepository.create` and `update` first refuse a draft whose start or set
  finish lies outside `InstantWindow.backend` around the mock's `now` (both ends in), with
  `.eventCreationFailed` and `.eventUpdateFailed`: what the backend's bare `VALIDATION_FAILED` becomes on each
  route. The check stands before the replay of a create and before an update reads its event, as the backend
  judges the times before any read; nothing is stored. A game has no stored-time exception
  [`lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository.hasTimesInWindow`]. The
  mock does not mirror `@Future` on the start.

- **2026-12-24, the mock's times are the backend's (narrows the entry of 2026-12-23).** A create and an update
  are refused with their route's fallback unless the start lies after now (Laurel's `@Future`), a set finish
  after the start at the second, and both in `InstantWindow.backend`. The fixtures are laid out around the
  launch instant (`now`); writes, the cap and the history divide read `clock`, which is that instant unless one
  is handed in [`lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository.hasTimesInWindow`].
  Not mirrored: the hourly cap on creates (429).
- The host's removal and a game that is not there (2026-12-25).
  `RemoteEventRepository.removeParticipant` sends `DELETE /api/events/{eventId}/participants/{userId}`
  (fallback `.participationFailed`) and restates `NOT_A_PARTICIPANT` as `.eventRemoval(.alreadyOut)` and
  `EVENT_STARTED` as `.eventRemoval(.gameBegan)` (nobody is taken out of a game that has begun; on an invite
  the same code closes the invites and stays `.eventStarted`); `join`
  restates `BANNED` as `.eventRemoval(.removedByHost)`
  [`lily/Features/Events/Implementations/RemoteEventRepository.swift:RemoteEventRepository`].
  `MockEventRepository.removeParticipant` refuses in the backend's order: no session `.sessionExpired`, a game
  that is not there `.eventNotFound`, anyone but the host `.notHost`, the host themselves `.hostCannotLeave`, a
  repeat for somebody already removed answers the game, anybody else not in `.eventRemoval(.alreadyOut)`, then a
  game that has begun `.eventRemoval(.gameBegan)`; the
  removed leave the count and the roster, the room's epoch moves, and their later `join` is
  `.eventRemoval(.removedByHost)`. `find` answers `.eventNotFound` for a private group's game whose group the
  caller is not in (`isThere`; the mock keeps no guests), and `joined` and `past` leave such games out.
  `withdrawFromGames(ofGroup:)`, called by the group mock's leave of a private community
  (`MockGroupRepository.onPrivateDeparture`), settles each game of that group the way the backend's pass does
  (`../laurel`, `GroupWithdrawals`): a game ahead that the caller hosts is cancelled with its room; one ahead
  that they joined loses them (count down by one, `isJoined` false, `channelEpoch` up by one, the room's row
  gone); one that began, however long ago and whether or not they host it, keeps its roster (`participantCount`,
  `isJoined`, `hostUserId` unchanged), moves its `channelEpoch` by one and loses the caller's row in its room
  (`MockGroupRepository.leaveBegunEventRoom(for:)`), only where they hold one (a second pass changes nothing).
  It touches nothing, and logs so at info, when the group mock holds the caller as a member of the group again;
  what a pass took is not given back by a later admission. The pass is the caller's alone: the mock holds
  nobody else's place in a game, so removing or banning another member runs none.
  `noteRemovedByHost(_:from:)` is the seam for the one thing the mock's single actor cannot do
  [`lily/Features/Events/Implementations/MockEventRepository+Roster.swift:MockEventRepository`].
- `-mock-hosted-game`: one game the caller hosts with three other people in it, added once for whoever is
  signed in at the first read, with its room, in its place by its start among the held games;
  `removedUserIDs(from:)` lists whom the host took out, by id
  [`lily/Features/Events/Implementations/MockEventFixtures+HostedGame.swift:MockEventFixtures.hostedGame`,
  `lily/Features/Events/Implementations/MockEventRepository+Roster.swift:MockEventRepository.addHostedGameIfOwed`].
- The mock's list of a group's games (2026-12-25): `groupNotFound` for a private group the caller is not in, as
  the backend's read guard answers [`lily/Features/Events/Implementations/MockEventRepository.swift:MockEventRepository.events`].
- **2026-12-26.** `RemoteEventRepository.update` rethrows `.eventStarted` as `.overtaken(.eventBegan)`; the invite
  repositories keep `.eventStarted`. The remote `page(of:after:)` decodes `PageOrList`. The mock's `page(of:after:)`
  answers `pageSize` rows, its cursor the id of the next page's first game, and refuses a cursor that names none
  (`.eventsUnavailable`). The mock's `update` refuses in Laurel's order: a set finish not after the start
  (`.eventUpdateFailed`) before the read, `.eventNotFound`, `.notHost`, then `requireEditedSchedule`: a start sent
  back as stored stands; another start of a game with `startsAt <= now` is `.overtaken(.eventBegan)`; a new start lies
  ahead of now in the backend's window; a finish is kept as stored or lies in the window; then `.capacityTooLow`. An
  edit takes no place again (`EVENT_LIMIT` is a create's alone). `-mock-begun-game` wins over `-mock-hosted-game`; the
  begun game starts an hour before the launch.

## Side Effects

- Network (`RemoteEventRepository`, paths from `AppConfig.API.Paths` in `lily/Config/AppConfig.swift` and
  `lily/Config/AppConfig+Groups.swift`): `GET /api/events?scope=…[&lat=…&lon=…]`, `GET /api/groups/{id}/events`,
  `GET /api/events/{id}`, `GET`, `POST` and `DELETE /api/events/{id}/participants`, `POST /api/events` with a
  `CreateEventPayload` body, `PUT /api/events/{id}` with an `UpdateEventPayload` body.
- UserDefaults (`UserDefaultsEventFilterStore`): `data(forKey:)`, `set(_:forKey:)` and `removeObject(forKey:)` under
  `lily.events.filter`.
- Logging: the filter store under `.cache` (debug on a miss and on save, info on restore with `isActive` and on
  clear, warning on a decode or encode failure); `MockEventRepository` under `.events` (debug for each served scope,
  event and roster; info on create and update with `spotsDescription` and on replay with the id alone; warning for
  the requested first-load failure).
- In-memory state (`MockEventRepository`): `events` is mutated by `join`, `leave`, `update` (`store`) and `create`
  (`append`); `drafts` keeps each client id's draft, so a repeated create with other details is `.createIdReused`;
  `failsNextLoad` flips to `false` after the one failure.
- Clock: `MockEventRepository.init` defaults `now` to `.now`; `MockEventFixtures.make` and
  `sharedVenueEvents(now:)` derive every start from the `now` they are given; `UserDefaultsEventFilterStore`
  calls its `now` closure once per `load()` (the wall clock unless a test injects another; 2026-12-10).
- 2026-12-25, the mock's info lines: "Mock participant <id> removed from event <id> by the host", "... was removed from
  event <id> already", "Mock event <id> cancelled: its host left group <id>", "Mock event <id> left: the caller
  left group <id>", "Mock event <id> added: the caller hosts it".

## Verification

- Run: `./scripts/ci.sh unit` from the repository root (`lilyTests/Events/RemoteEventRepositoryTests.swift`,
  `MockEventRepositoryTests.swift`, `MockEventRepositoryCreateTests.swift`,
  `MockEventRepositoryParticipationTests.swift`, `MockEventRepositoryUpdateTests.swift`,
  `MockEventRepositoryFailureTests.swift`, `EventFilterStoreTests.swift`).
- The stored days (2026-12-10), `EventFilterStoreTests`, whose store is built with a fixed `now`:
  `aSavedFilterComesBackWithItsDays` (every criterion and the days, from the same store and from a second one
  over the same defaults; the save and both loads logged with `active: true` and never with a criterion),
  `daysThatHavePassedAreNotRestored` (five days on, the window is gone and the rest of the filter is back),
  `daysComeBackOnTheirLastDay` (at the window's last moment the days come back; a second later they do not)
  and `thePersistedShapeSortsTypesAndOmitsAbsentCriteria` (a filter with no days stores no key for them). On a
  simulator `LilySmokeTests.testTheFilterSurvivesARelaunch` (`lilyUITests/LilySmokeTests+Filter.swift`,
  `./scripts/ci.sh ui`) chooses football, terminates the app, launches it again without `-reset-session` and
  finds the basketball game still filtered out, the line naming "Football" and the filter button's value
  "On". The owner's report of a filter reset after reopening the app was not reproduced on the simulator, and
  the phone has not been checked (`docs/notes/events.md`, 2026-12-10).
- The shared venue (2026-12-10): `MockEventRepositoryTests.theSharedVenueFixturesStandOnOneSpotWithAnExistingGame`
  (with `sharedVenue: true` exactly one stack of the upcoming list holds more than one game, it holds three,
  and "Sunrise yoga" is among them); `LilySmokeTests.testAStackedPinPagesThroughItsEvents`
  (`lilyUITests/LilySmokeTests+MapPages.swift`) launches with the literal `-mock-shared-venue` and pages through
  the three by their titles.
- A participant's photo (2026-12-22): `MockEventRepositoryParticipationTests` holds the host's row to the drawn
  portrait of their id and the caller's own row to no photo while they set none
  (`lilyTests/Events/MockEventRepositoryParticipationTests.swift`); the wire's key is pinned by
  `lilyTests/Media/PhotoWireTests`.
- **2026-12-23, the cap.** `lilyTests/Events/MockEventRepositoryCapTests` (four cases: the thirty-first is
  refused and nothing is stored, a replay at the cap answers the stored event, an event moved into the past
  gives its place back, an edit that moves a started event ahead of now is refused at the cap while an edit of
  an upcoming one is not). Passed in the hosted run of 5,789 tests the same day; the create and edit walks of
  `LilyEventEditTests`, `LilyGroupsTests` and `LilySmokeTests` passed over the changed mock.
- **2026-12-23, the window.** `lilyTests/Events/MockEventRepositoryWindowTests` (six cases: the window's end
  stored and a second past refused with nothing stored, a finish past it, a start more than a day back, what
  the form takes the mock stores, an edit held to it and unchanged when refused, the order).

- **2026-12-24.** `MockEventRepositoryWindowTests` (`aStartNotAheadOfNowIsRefused`, `aFinishNotAfterTheStartIsRefused`,
  a fixed instant); `MockEventRepositoryCapTests` (five cases over a clock that moves).
- 2026-12-25: `lilyTests/Events/MockEventRosterTests.swift`, two cases in `RemoteEventRepositoryTests`.
- The mock's departure pass, game by game as Laurel's `GroupWithdrawals` settles them:
  `lilyTests/Events/MockPrivateGroupGamesTests.swift` (a game ahead loses the leaver and its room moves on; a
  hosted game ahead is cancelled with its room; a begun game, an hour or five weeks old, keeps its roster and
  its room loses the leaver's row, one member fewer and one epoch on, mirrored by the game, and a second pass
  changes nothing; the same for a begun game the leaver hosts, which stays theirs; a game with no row of
  theirs is left alone; back in the group nothing is given back, a pass takes nothing, and a leave without a
  row moves no epoch).
- **2026-12-26** (compiled, not run). `OwnGamesPageTests`, `MockEventRepositoryBegunGameTests` (8),
  `MockEventRepositoryCapTests.aStartedGameNeverComesBackToTakeAPlace`,
  `MockEventRepositoryWindowTests.theFinishIsJudgedBeforeTheEventIsReadAndTheWindowAfter`,
  `EditBegunEventTests.theRemoteRepositoryRestatesEventStartedOnAnEdit`.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `MockEventRepository.startMoves: [String: [Date]]`, `requireStartMoveAllowed(_:of:)`,
  `noteStartMove(from:by:of:)`
  [`lily/Features/Events/Implementations/MockEventRepository+Schedule.swift:MockEventRepository.requireStartMoveAllowed`].
- Invariants: `RemoteEventRepository.update` restates `.rateLimited(retryAfter:)` with a wait over
  `AppConfig.API.longRetryAfter` as `AppError.startMovesSpent(retryAfter:)`; a shorter or unnamed wait stays the
  throttle [`lily/Features/Events/Implementations/RemoteEventRepository.swift:RemoteEventRepository.update`]. The
  mock takes `AppConfig.Events.maxStartMovesPerDay` moves of one game's start within a day and refuses the next
  with the wait to the oldest one's end, after the schedule check and before the capacity floor; an edit that
  keeps the start is never counted. A repeated mock create is compared as `CreateEventPayload`s.
- Side Effects: info "Mock event <id> had its start moved <n> times within a day; refused".
- Verification: `lilyTests/Events/MockEventRepositoryStartMovesTests.swift` (4),
  `RemoteEventRepositoryStartMovesTests.swift` (2), `MockEventRepositoryCreateTests.swift` (+1; written, not run).

### The follow-up after the merge, 2026-12-26 (part 11)

- `MockEventInviteRepository.invite(groupID:userID:)` refuses a self-invite first, with `.inviteUnavailable`,
  as Laurel does (it answered "already joined")
  [`lily/Features/Events/Implementations/MockEventInviteRepository.swift:MockEventInviteRepository.invite(groupID:userID:)`].
  Tests (unrun): `MockEventInviteRepositoryTests.theBackendsRefusals` (one case added).
- The `Mock*.swift` files of this directory are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one. `MockEventFixtures` keeps `Template`, `templates`,
  `make(now:count:)` and `coordinate(for:)` in every build (the landing's `IntroFixtures` reads them)
  [`lily/Features/Events/Implementations/MockEventFixtures.swift:MockEventFixtures.make(now:count:)`].
