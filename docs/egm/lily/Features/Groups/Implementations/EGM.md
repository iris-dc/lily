# Groups Implementations

Source: `lily/Features/Groups/Implementations/`

## Overview

The concrete types behind the protocols in [Interfaces](../Interfaces/EGM.md). Four `Remote*` repositories build an
`APIRequest` from `AppConfig.API.Paths` and call `client.send(request, failingWith:)` with a per-route fallback
`AppError`; they perform no retry of their own (the one `TRY_AGAIN` repeat belongs to the callers in
[ViewModels](../ViewModels/EGM.md)) and emit no log lines. Four `Mock*` repositories replay Laurel's refusals and
orders in memory, over six fixture communities around Berlin, one direct conversation with Marta, the fixture
tournament and event rooms (a room per fixture event, 2026-11-15) and the fixture group chat (2026-12-01), so the simulator and the UI tests run without a backend. `MockInviteCandidatePool` and
`MockInviteLedger` are shared by the group, tournament and event invite mocks (event rooms never enter the pool,
2026-11-15); the pool also serves the group chat mock's candidates (2026-12-01,
[GroupChats Implementations](../../GroupChats/Implementations/EGM.md)). The value types they move are in
[Models](../Models/EGM.md).

## Interface

- `RemoteGroupRepository: GroupRepository`, `init(client: any APIClient, identity: any IdentityProvider)`; a private
  `roster(at:)` serves `members` and `bans`; a private `GroupScope` extension supplies `takesPosition` (true only for a
  Discover browse without a search prefix) and `queryItems` (`scope`, and for Discover `q`, `type`, `limit`)
  [`lily/Features/Groups/Implementations/RemoteGroupRepository.swift`:`RemoteGroupRepository`].
- `RemoteInviteRepository: InviteRepository`, `RemoteMeRepository: MeRepository`,
  `RemoteModerationRepository: ModerationRepository`, each `init(client: any APIClient)`; the moderation one funnels
  its three block routes through a private `blockList(_ request: APIRequest<BlockedUsers>)`
  [`lily/Features/Groups/Implementations/RemoteModerationRepository.swift`:`RemoteModerationRepository.blockList`].
- `MockGroupRepository: GroupRepository` (`final class`), `init(identity: any IdentityProvider, logger: any Logging,
  now: @escaping () -> Date = { .now })`; internal state `groups: [SportGroup]`, `rosters: [String: [GroupMember]]`,
  `hiddenConversationIDs: Set<String>`; extra entry points for the other mocks: `admit(id:) throws -> SportGroup`
  (the invite-acceptance path, private groups included), `markRead(id:messageID:) throws -> String`,
  `noteMessage(_:in:)`, `membershipOnJoin(of:)`, `find(_:)`, `roster(of:)` (`rosters[groupID] ?? []`, the one roster read,
  banned rows included), `store(_:)`
  [`lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.admit`].
- `MockGroupRepository` extensions: `displayName(ofUser:)`, `startDirect(with:name:)`, `hideConversation(id:)`,
  `unhideConversation(id:)` [`lily/Features/Groups/Implementations/MockGroupRepository+Direct.swift`:`MockGroupRepository.startDirect`];
  `discover(prefix:type:near:) -> Page<SportGroup>` with a private `SportGroup.matches(prefix:type:)`
  [`lily/Features/Groups/Implementations/MockGroupRepository+Discover.swift`:`MockGroupRepository.discover`];
  `registerRoom(for:memberCount:)`, `syncRoom(for:memberCount:)`, `admitToRoom(id:)`, `leaveRoom(id:userID:)`
  [`lily/Features/Groups/Implementations/MockGroupRepository+Tournaments.swift`:`MockGroupRepository.registerRoom`];
  `registerEventRoom(for:role: MemberRole? = .owner)`, `syncEventRoom(for:)`, `admitToEventRoom(for:)`,
  `leaveEventRoom(for:)` — the event mock's mirror of a create (the creator owner), an appended fixture's
  registration (`role` `.member` or nil), an edit, a join and a leave (the leave following the event's bumped
  `channelEpoch`); `holdsRow(inEventRoom:) -> Bool` (the caller is a member of the room) and
  `leaveBegunEventRoom(for:)`, the departure from a begun game's room whose roster stays: the caller's
  membership goes, an owner's too, the room id joins `roomsLeftOnRoster: Set<String>`, and `syncEventRoom`
  counts such a room one below its game's `participantCount` until `leaveEventRoom(for:)` takes the id out,
  2026-11-15 [`lily/Features/Groups/Implementations/MockGroupRepository+Events.swift`:`MockGroupRepository.registerEventRoom`].
- `nonisolated enum MockGroupFixtures`: ids `kickersID`, `runnersID`, `padelID`, `basketballID`, `volleyID`,
  `climbingID` (`"mock-group-<name>"`), `conversationCounterpart` (Marta) and `martaConversationID`;
  `make(now:) -> [SportGroup]` (the six templates, Marta's conversation, `MockTournamentFixtures.rooms(now:)`,
  `MockEventFixtures.rooms(now:)`, 2026-11-15, and `MockGroupChatFixtures.chats(now:)`: the fixture group chat
  "Friday padel", 2026-12-01, and since 2026-12-02 two chats the caller is not in, reachable by invite link alone,
  which carry no membership and so never show in Mine, Discover or the candidate pool),
  `roster(for:now:)` (an event-prefixed id answers `MockEventFixtures.roster(for:now:)`; a fixture chat's id
  answers `MockGroupChatFixtures.roster(for:now:)`, 2026-12-02), `memberID(for:)` (`"mock-user-<lowercased name>"`), `directConversationID(for:)`
  (`"mock-dm-<userID>"`), `ref(for:) -> EventGroupRef?`
  [`lily/Features/Groups/Implementations/MockGroupFixtures.swift`:`MockGroupFixtures.make`]; the `Template` and
  `Place` structs that describe a fixture
  [`lily/Features/Groups/Implementations/MockGroupFixtures+Template.swift`:`MockGroupFixtures.Template`].
- The six fixtures: Kreuzberg Kickers (public, football, caller a member, 34 members, unread), Tempelhof Runners
  (public, running, caller an admin), Sunday Padel Crew (private, padel, caller the owner; Priya banned), Berlin
  Basketball (public, no role), Spree Volley (public, 12 of 12, full), Climbing Buddies (private, no role); each with a
  Berlin place [`lily/Features/Groups/Implementations/MockGroupFixtures.swift`:`MockGroupFixtures.templates`].
- `MockInviteCandidatePool { groups: MockGroupRepository, now }` with
  `candidates(excludingGroup: String?, seen:isInvited:) async throws -> [InviteCandidate]` (the id is optional since
  2026-12-01: `nil` when there is no room yet, a new group chat); `[InviteCandidate].withAssured(_:)` puts the
  people a host or an organiser took out among the pool's choice, by name, somebody both name keeping the pool's
  word (the event and tournament invite mocks call it); `MockInviteLedger` with
  `isInvited(_:into:)` (`existing(for:into:) != nil`) and `send(to:among:into:now:logger:) throws -> SentInvite`
  [`lily/Features/Groups/Implementations/MockInviteCandidatePool.swift`:`MockInviteLedger.send`].
- `MockInviteRepository: InviteRepository`, `init(groups: MockGroupRepository, identity:, logger:, now:)`;
  `candidates(groupID:)` and `invite(groupID:userID:)` build the list once each through the private `candidates(in:)`
  after one `requireInviteRights(in:)`
  [`lily/Features/Groups/Implementations/MockInviteRepository.swift`:`MockInviteRepository`];
  `MockMeRepository: MeRepository`, `init(identity:, logger:)`
  [`lily/Features/Groups/Implementations/MockMeRepository.swift`:`MockMeRepository`];
  `MockModerationRepository: ModerationRepository`, `init(logger:, reviews: MockCoachRepository? = nil,
  people: MockGroupRepository? = nil, events: MockEventRepository? = nil, now:)`
  (`report`, `blocks`, `block`; no unblock; `reviews`, 2026-12-07, is the mock coaches world a reported review is
  looked up in, when the run has one; `people`, 2026-12-22, is the group mock whose bucket says who shows a
  profile photo, whose rosters say whom the caller met and whose identity says who is asking; `events` is the
  event mock whose games say whom the caller met besides)
  [`lily/Features/Groups/Implementations/MockModerationRepository.swift`:`MockModerationRepository`].
- Fixture dates are built from `TimeInterval.hour` and `.day` (`lily/Core/System/TimeInterval+Units.swift`): days ago
  and hours ago times the unit [`lily/Features/Groups/Implementations/MockGroupFixtures.swift`:`MockGroupFixtures.makeGroup`].
- **2026-12-26.** `[lily/Features/Groups/Implementations/RemoteInviteRepository.swift:AppError.asInviteRefusal]`: `var
  asInviteRefusal: AppError`, `.userNotFound` as `.overtaken(.personOutOfReach)`, anything else itself; used by the
  group, event and tournament invite repositories and the group chat repository.
  `[lily/Features/Groups/Implementations/MockInviteCandidatePool.swift:MockInviteCandidatePool]`: `let events:
  MockEventRepository?`, `func knows(_ userID: String) async throws -> Bool`;
  `[lily/Features/Groups/Implementations/MockInviteCandidatePool.swift:MockInviteLedger.send]`: `func send(to
  candidate: InviteCandidate, into target: InviteTarget, now: Date, logger: any Logging) -> SentInvite` (no longer
  throwing). `[lily/Features/Groups/Implementations/MockInviteRepository.swift:MockInviteRepository]`'s init takes
  `events:`.
  `[lily/Features/Groups/Implementations/MockGroupRepository.swift:MockGroupRepository.onPrivateDeparture]`:
  `[(String) -> Void]` (was one optional closure).
  `[lily/Features/Groups/Implementations/MockGroupRepository+Tournaments.swift:MockGroupRepository.shutRoom]`: `func
  shutRoom(id: String)`.

- **2026-12-26** (step Y7, the second track). `MockModerationRepository.blocked` is readable (`private(set)`), for the
  mock inbox [`lily/Features/Groups/Implementations/MockModerationRepository.swift:MockModerationRepository.blocked`].

- **2026-12-26, later (part 11, track t2).** `MockGroupRepository.blockedUsers: () -> Set<String>` (wired to the
  mock moderation: Mine leaves out a direct room with somebody the caller blocked) and `gameStarts: [String: Date]`
  with `isListedInMine(_:)` (a game's room is listed until its start is `AppConfig.Groups.mineGameRoomsWindow`
  behind; a room whose start is unknown stays)
  [`lily/Features/Groups/Implementations/MockGroupRepository.swift:MockGroupRepository.blockedUsers`,
  `lily/Features/Groups/Implementations/MockGroupRepository+Events.swift:MockGroupRepository.isListedInMine`].
  Pinned by `lilyTests/Events/MockEventRoomsTests.swift` and `lilyTests/App/AppDependenciesPeopleTests.swift`
  (written, not run).

## Invariants

- Every repository is a `final class` under the target's main-actor default; only `MockGroupFixtures` and its
  `Template` extension are `nonisolated` [`lily/Features/Groups/Implementations/MockGroupFixtures.swift`:`MockGroupFixtures`].
- Remote fallbacks: group reads fail with `.groupsUnavailable`, `create` with `.groupCreationFailed`, the other group
  writes with `.groupActionFailed`; invite routes with `.inviteUnavailable`; `report` with `.reportFailed`; `me`
  and the block routes with `.unknown`; `deletionPlan` with `.deletionPlanUnavailable` and
  `deleteAccount` with `.accountDeletionFailed` (its post-completion 401 maps to `.sessionExpired`, which callers treat
  as landed) [`lily/Features/Groups/Implementations/RemoteGroupRepository.swift`:`RemoteGroupRepository.create`]
  [`lily/Features/Groups/Implementations/RemoteMeRepository.swift`:`RemoteMeRepository.deleteAccount`].
- Remote decoding: `members`/`bans` decode `Page<GroupMember>` and answer `.items`, `unban` decodes `UnbanReceipt` and
  discards it, `setRole` decodes `GroupMember`, the block routes decode `BlockedUsers` into a `Set`
  [`lily/Features/Groups/Implementations/RemoteGroupRepository.swift`:`RemoteGroupRepository.roster`].
- `RemoteGroupRepository.leave` throws `AppError.notAMember` without a current user, else delegates to
  `remove(id:userID:)` with the caller's id; a position goes out only for a Discover browse, `cursor` only when present,
  and Discover always sends `limit = AppConfig.Groups.discoverPageSize` (50)
  [`lily/Features/Groups/Implementations/RemoteGroupRepository.swift`:`GroupScope.takesPosition`]
  [`lily/Config/AppConfig+Groups.swift`:`AppConfig.Groups.discoverPageSize`].
- Mock readability gate `readable(id)`: an unknown or deleted id, or a private group the caller is not in, throws
  `AppError.groupNotFound`; `requireGroupRoute` throws `.insufficientRole` for a direct conversation, a tournament
  room or an event room (2026-11-15; unknown kinds pass) and, since 2026-12-01, for a group chat, which has its own
  routes: `update`, `bans`, `unban` and a non-member's `join` go through it. `requireGroupOrChatRoute` (2026-12-01)
  refuses the first three kinds and lets a chat through: `leave` and `delete`, the routes a chat shares with a
  group; removing a chat's member is judged by `GroupAccess.canRemove` alone, and `setRole` on a chat is refused by
  `canBan` and `canChangeRoles`, both false for it
  [`lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.readable`,
  `MockGroupRepository.requireGroupRoute`, `MockGroupRepository.requireGroupOrChatRoute`].
- Mock role rules: `update`, `bans`, `unban` need `isAdmin`; `delete` needs the owner; `remove` needs
  `GroupAccess.canRemove(target.role)`; `setRole(.banned)` needs `canBan`, other roles `canChangeRoles`; a target not on
  the roster throws `.notAMember` [`lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.setRole`].
- Mock join and leave: a member joining again is answered unchanged, except a group chat's member, who is told the
  chat takes no joins (`.insufficientRole`, 2026-12-01); a private group throws `.groupNotFound` (a group chat's
  non-member included), a full
  one `.groupFull`; leaving without a membership throws `.notAMember`, as the owner `.ownerCannotLeave`; `remove` of
  the caller's own id is a leave [`lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.join`].
- Mock orders: `.mine` is the caller's live groups minus hidden conversations in `SportGroup.mineOrder`; `members` is
  owner, admins, then `joinedAt`, without banned rows, and throws `.sessionExpired` for a guest; Discover offers only
  public, live communities, by name with a prefix, nearest first with a position (no distance last, ties newest), else
  newest first [`lily/Features/Groups/Implementations/MockGroupRepository+Discover.swift`:`MockGroupRepository.discoverOrder`].
- Mock idempotency: a `create` whose `clientId` is an existing id replays that group when the draft equals the stored
  one, is refused with `.createIdReused` when it differs (`update` stores the new draft), and is refused with
  `.groupCreationFailed` when the id names a deleted group (Laurel's `GROUP_ID_TAKEN`: the tombstone keeps the id, so
  nothing replays it); `startDirect` replays (and
  unhides) the pair's conversation; `registerRoom` and `admitToRoom` are no-ops when already done; a pending invite for
  the same target and user is replayed [`lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.create`]
  [`lily/Features/Groups/Implementations/MockInviteCandidatePool.swift`:`MockInviteLedger.isInvited`].
- Mock bookkeeping (since 2026-12-18 `noteMessage` recomputes `hasUnread` too; see that date below): `markRead`
  keeps a monotonic marker and recomputes `hasUnread`; banning a live member drops the
  count through `dropping(_:)` before the roster row changes; only direct conversations can be hidden
  [`lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.markRead`].
- Mock invite refusals, in order: no user `.sessionExpired`; invisible group `.groupNotFound`; not `canChat`
  `.notAMember`; not `canInvite` `.insufficientRole`; self `.alreadyMember`; a roster member `.cannotInvite` when banned
  else `.alreadyMember`
  [`lily/Features/Groups/Implementations/MockInviteRepository.swift`:`MockInviteRepository.invite`]; not a candidate
  `.userNotFound` [`lily/Features/Groups/Implementations/MockInviteCandidatePool.swift`:`MockInviteLedger.send`].
- Mock candidates are the live members of the caller's other non-direct groups and rooms (event rooms left out,
  2026-11-15; a group chat's roster is a source like a group's, and with a `nil` room every such membership counts,
  2026-12-01), then the hosts of the mock event feed, deduplicated through `seen` (seeded with the target roster and the caller), sorted by display name
  [`lily/Features/Groups/Implementations/MockInviteCandidatePool.swift`:`MockInviteCandidatePool.candidates`].
- `MockMeRepository.me()` throws `.sessionExpired` without a user, marks the Apple mock user as operator (mirroring the
  backend's operators group; lily has no operator UI) with the terms stamped accepted, as Laurel stamps them at
  account creation (2026-11-08). `MockMeRepository` rehearses the deletion contract in memory: `deletionPlan()` answers the contract's sample counts
  (2/1/1/3/0); `deleteAccount()` claims a job and a replay while it runs answers success again; the poll's first `me()`
  still answers while the job "runs", then the account is deleted and `me()`, `deletionPlan()` and `deleteAccount()`
  all throw the tombstone's 401 as `.sessionExpired`, so the delete flow settles without a backend
  [`lily/Features/Groups/Implementations/MockMeRepository.swift`:`MockMeRepository.deleteAccount`];
  `MockModerationRepository.block` throws `.blockLimitReached` at `AppConfig.Moderation.maxBlocks` (500) blocked,
  except for a user already in the list, who is answered the list unchanged
  [`lily/Features/Groups/Implementations/MockMeRepository.swift`:`MockMeRepository.me`]
  [`lily/Config/AppConfig+Moderation.swift`:`AppConfig.Moderation.maxBlocks`].
- `MockModerationRepository.report` judges a review's report like the backend (2026-12-07). When the payload's
  `targetType` is `.review` and the repository was given a coaches world, the `targetId` is split at its first
  slash into the coach's id and the review's: an id without the two parts throws `.reportFailed`; a coach the
  world does not hold throws `.coachNotFound` (`COACH_NOT_FOUND`, from `MockCoachRepository.holdsReview(_:ofCoach:)`);
  a coach without a review of that id throws `.reviewNotFound` (`REVIEW_NOT_FOUND`). Only then is the report
  accepted. Without a coaches world every review is taken as there, and a report on any other kind is accepted
  and forgotten as before
  [`lily/Features/Groups/Implementations/MockModerationRepository.swift`:`MockModerationRepository.report`]
  [`lily/Features/Coaches/Implementations/MockCoachRepository.swift`:`MockCoachRepository.holdsReview`].
- Photos in the mock world (2026-12-22). `MockGroupRepository` has `var photos = MockPhotoStore()`, the mock
  world's bucket, which the composition root replaces with the one every mock shares
  (`lily/App/AppDependencies+GroupMocks.swift`). A roster's fixture members, the fixture conversation's counterpart
  (`MockGroupFixtures.conversationCounterpart`) and the counterpart and roster row of a conversation started in the
  run carry `MockPhotoStore.fixturePortrait(of:)` for their id, the drawn portrait two in three of the world's
  people have, the same on every launch. That is what the rows are seeded with; `members(of:)` answers every
  row's photo as the bucket holds it at the ask (`photos.avatar(of:caller:)`), whatever the roster was seeded
  with: the caller's own row carries what they set through the profile mock, and none until then, and a person
  the bucket is told wears no portrait (`withoutPhoto`, the mock world's deleted account) has none in any roster.
  `MockMeRepository.me()`
  answers `photosEnabled: true` beside `attachmentsEnabled: true`, so a mock run offers every way to a photo
  [`lily/Features/Groups/Implementations/MockGroupFixtures.swift`:`MockGroupFixtures.conversationCounterpart`, `MockGroupFixtures.members`;
  `lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.photos`, `MockGroupRepository.members`;
  `lily/Features/Groups/Implementations/MockGroupRepository+Direct.swift`:`MockGroupRepository.startDirect`;
  `lily/Features/Groups/Implementations/MockMeRepository.swift`:`MockMeRepository.me`].
- `MockModerationRepository.report` judges a coach photo's report like a review's (2026-12-22). When the payload's
  `targetType` is `.coachPhoto` and the repository was given a coaches world, the `targetId` is split at its first
  slash into the coach's id and the photo's: an id without the two parts throws `.reportFailed`; a coach who
  holds no photo of that id throws `.photo(.gone)` since the review of the same day (`.reportFailed` until
  then), as the backend tells a reported photo that is no longer there; a coach the world does not hold throws
  `.coachNotFound`
  (`MockCoachRepository.holdsPhoto(_:ofCoach:)`). Without a coaches world every photo is taken as there
  [`lily/Features/Groups/Implementations/MockModerationRepository.swift`:`MockModerationRepository.report`]
  [`lily/Features/Coaches/Implementations/MockCoachRepository.swift`:`MockCoachRepository.holdsPhoto`].
- A reported photo that is gone (2026-12-22, the follow-up). `RemoteModerationRepository.report` rethrows
  `AppError.photo(.notFound)`, the mapping of `PHOTO_NOT_FOUND`, as `AppError.photo(.gone)`: answered to a
  report the code is about the reported photo, taken down before the report arrived, not about an upload of the
  caller's. The rethrow does not ask the target's kind, so a coach photo's report answered `PHOTO_NOT_FOUND` is
  told as gone too, and since the review of the same day the mock tells that case the same (the entry above)
  [`lily/Features/Groups/Implementations/RemoteModerationRepository.swift`:`RemoteModerationRepository.report`].
- A reported person out of reach. `RemoteModerationRepository.report` rethrows `AppError.userNotFound`, the
  mapping of `USER_NOT_FOUND`, as `.overtaken(.personOutOfReach)` when the payload's `targetType` is `.user`,
  and only then: the backend answers that code to a reporter who shares no room and no game with the person,
  whether or not the account is there, so the popup never says the account is gone. Every other failure
  passes as it was mapped, `.reportFailed` being the fallback
  [`lily/Features/Groups/Implementations/RemoteModerationRepository.swift`:`RemoteModerationRepository.report`].
- `MockModerationRepository.report` judges a person's report like the backend. When the payload's `targetType`
  is `.user` and the repository was given `people`, a person the caller has not met throws
  `.overtaken(.personOutOfReach)`, before a report already filed is answered: met is a live roster in common
  among the caller's groups, group chats and tournament rooms or a game of the caller's
  (`MockInviteCandidatePool.knows`, the games through `events`), or the conversation with the person, which
  counts while the person is blocked too. Without `people` every person is taken as met
  [`lily/Features/Groups/Implementations/MockModerationRepository.swift`:`MockModerationRepository.report`].
- `MockModerationRepository.report` judges a profile photo's report like the backend (2026-12-22, the follow-up).
  When the payload's `targetType` is `.avatar` and the repository was given `people`, the caller is that mock's
  `identity.currentUserID`: a `targetId` that is the caller throws `.reportFailed` (nobody reports their own), and
  a person the bucket shows no photo for at the ask (`people.photos.avatar(of:caller:)` is `nil`) throws
  `.photo(.gone)`. Only then is the report accepted. Without `people` every profile photo is taken as there
  [`lily/Features/Groups/Implementations/MockModerationRepository.swift`:`MockModerationRepository.report`]
  [`lily/Core/Media/Implementations/MockPhotoStore.swift`:`MockPhotoStore.avatar(of:caller:)`].
- Mock state is built once in `init` from one `now()` read and lives in instance properties; it resets only with a
  new instance [`lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.init`].
- **2026-12-18, a new line leaves the mock room unread until the marker reaches it.**
  `MockGroupRepository.noteMessage(_:in:)` moves the group's last message to the line, as before, and for a
  group the caller is in also sets the membership's `hasUnread` to `lastMessageId > lastReadMessageId`
  (role, `joinedAt` and the marker kept). The backend judges unread by the two ids alone, whoever sent the
  line: a sender's own plain send moves no marker. Until then the mock left `hasUnread` as it stood after a
  send, so it could not show what the app must do for the sender's own line: a hello written from a session's
  page left an unread dot and a tab badge on the sender's own conversation, and the fix (the sender follows
  its own message with the read marker, `RoomMessageSender`, `docs/egm/lily/Features/Chat/EGM.md`) had
  nothing to be tested against. A group with no membership is stored with the last message alone
  [`lily/Features/Groups/Implementations/MockGroupRepository.swift:MockGroupRepository.noteMessage(_:in:)`].
- Pending invites (2026-12-25). `RemoteInviteRepository` conforms to `PendingInviteRepository`: the list is
  `GET /api/groups/{id}/invites` read with `sendIfServed` (a 405, which a backend with the path for the send
  alone answers, and a bare 404 are `nil`), the withdrawal
  `DELETE /api/groups/{id}/invites/{userId}` answered without a body; both fall back to `.inviteUnavailable`
  [`lily/Features/Groups/Implementations/RemoteInviteRepository.swift:RemoteInviteRepository`].
  `MockInviteRepository` lists what was sent in the run and still stands (`MockInviteLedger.pending(into:now:)`)
  and withdraws it (`withdraw(_:from:)`), for the owner and admins: no session `.sessionExpired`, an outsider
  what the group's read tells them, a non-member `.notAMember`, a member below an admin `.insufficientRole`
  [`lily/Features/Groups/Implementations/MockInviteRepository.swift:MockInviteRepository`].
- A private group's departure (2026-12-25). `MockGroupRepository.leave` tells `onPrivateDeparture` the id of a private
  community the caller left; `closeEventRoom(id:)` ends the room of a cancelled game; `leaveBegunEventRoom(for:)`
  takes the caller's row out of the room of a game that began, the game's host included, where they hold one: the
  room keeps its name and owner, is one member fewer than its game's roster and takes the event's moved epoch, and
  being private it answers the leaver `.groupNotFound` from then on, also after they are admitted to the group again
  [`lily/Features/Groups/Implementations/MockGroupRepository.swift:MockGroupRepository.onPrivateDeparture`,
  `lily/Features/Groups/Implementations/MockGroupRepository+Events.swift:MockGroupRepository.closeEventRoom`,
  `lily/Features/Groups/Implementations/MockGroupRepository+Events.swift:MockGroupRepository.leaveBegunEventRoom`].

- **2026-12-25** (LF-01, XB-01). `RemoteMeRepository.deleteAccount()` sends through the client's raw `send` and answers
  `.alreadyDeleted` only for `APIError.saysTheAccountIsDeleted`; every other `APIError` maps through
  `appError(fallback: .accountDeletionFailed)`, a `URLError` other than a cancellation is `.network`
  (`lily/Features/Groups/Implementations/RemoteMeRepository.swift:RemoteMeRepository.deleteAccount`). `me()` and
  `deletionPlan()` map every 401 to `.sessionExpired` as before.
- **2026-12-25.** `MockMeRepository.deleteAccount()` answers `.claimed` for the claim and for a replay while the job
  runs, `.alreadyDeleted` once the job completed, and throws `.sessionExpired` with nobody signed in; its plan
  holds `bookingsCancelled: 2` (`MockMeRepository.swift:MockMeRepository.deleteAccount`, `.plan`).
- **2026-12-26.** The mock knows a person the backend's way: on a roster the caller shares, or in one of the caller's
  own games (`MockEventRepository.gamesOfCaller()`), no longer the host of every mock game.
  `MockInviteRepository.invite` refuses in Laurel's order: the inviter's right, the caller themself, reach
  (`.overtaken(.personOutOfReach)`), then the target's row (`cannotInvite`, `alreadyMember`). Every hook of
  `onPrivateDeparture` runs on a leave of a private group.

- **2026-12-26.** `MockModerationRepository.report` refuses a report of the caller themselves (`.user`) and of a photo
  of their own coach with `.reportFailed`, answers a report already filed with its receipt and counts nothing,
  and refuses a new one past `AppConfig.Moderation.maxReportsPerDay` within 24 hours with
  `.rateLimited(retryAfter:)` [`lily/Features/Groups/Implementations/MockModerationRepository.swift:MockModerationRepository.report(_:)`].
- **2026-12-26 (part 11).** `MockMeRepository`'s plan answers `packsClosed: 1`, so the seventh row is drawn in a mock
  run [`lily/Features/Groups/Implementations/MockMeRepository.swift:plan`].

## Side Effects

- Group routes: `GET /api/groups?scope=mine|public[&q=][&type=]&limit=50[&lat=&lon=][&cursor=]`,
  `GET /api/groups/{id}`, `POST /api/groups` (`CreateGroupPayload`), `PUT /api/groups/{id}` (`UpdateGroupPayload`),
  `DELETE /api/groups/{id}`, `POST /api/groups/{id}/members`, `DELETE /api/groups/{id}/members/{userID}`,
  `PUT /api/groups/{id}/members/{userID}` (`RoleChangePayload`), `GET /api/groups/{id}/members`,
  `GET /api/groups/{id}/bans`, `DELETE /api/groups/{id}/bans/{userID}`
  [`lily/Features/Groups/Implementations/RemoteGroupRepository.swift`:`RemoteGroupRepository.groups`]
  [`lily/Config/AppConfig+Groups.swift`:`AppConfig.API.Paths.groups`].
- Invite routes: `GET /api/groups/{id}/invitees`, `POST /api/groups/{id}/invites` (`SendInvitePayload`)
  [`lily/Features/Groups/Implementations/RemoteInviteRepository.swift`:`RemoteInviteRepository.invite`]
  [`lily/Config/AppConfig+Groups.swift`:`AppConfig.API.Paths.groupInvites`].
- Account and moderation routes: `GET /api/me`,
  `GET /api/me/deletion-plan`, `DELETE /api/me` (asynchronous-accepted 202, empty body), `POST /api/reports`
  (`ReportPayload`), `GET /api/blocks`, `PUT /api/blocks/{userID}`, `DELETE /api/blocks/{userID}`
  [`lily/Features/Groups/Implementations/RemoteMeRepository.swift`:`RemoteMeRepository.me`]
  [`lily/Features/Groups/Implementations/RemoteModerationRepository.swift`:`RemoteModerationRepository.blocks`]
  [`lily/Config/AppConfig+Moderation.swift`:`AppConfig.API.Paths.reports`].
- Mock state mutation: `groups` appended by create, `startDirect`, `registerRoom` and replaced through `store(_:)` by
  every other write except `syncRoom(for:memberCount:)`, which rewrites the room in place; `rosters` rewritten by create, `registerRoom`, `startDirect`, `remove`, `unban`, `leaveRoom`,
  `setRole`; `hiddenConversationIDs` by hide/unhide; the ledger's `sent` map and `sentCount`; `blocked`; `drafts` by
  create and update (a repeated create with other details is `.createIdReused`)
  [`lily/Features/Groups/Implementations/MockGroupRepository.swift`:`MockGroupRepository.store`].
- Logging, ids only, under `.groups`: debug for `groups(in:)`, candidates (from `candidates(groupID:)` only, never on
  an invite), `me()` and the mock deletion plan; info for the mock deletion (claimed, replayed, already deleted),
  create, join, leave,
  direct start, hide and unhide, room register/admit/leave, terms acceptance and reports (a review's mock report
  too: "Mock report filed on review <coachId>/<reviewId>" stays under `.groups`, as does a profile photo's,
  "Mock report filed on avatar <userId>", 2026-12-22; a refused one logs nothing);
  `MockInviteLedger.send` logs
  info under the target's `logCategory` [`lily/Features/Groups/Implementations/MockInviteCandidatePool.swift`:`MockInviteLedger.send`].
- Clock reads through the injected `now()` (once in `MockGroupRepository.init`, then per create, delete, direct start,
  join, invite, terms acceptance and report); `UUID()` for each mock report receipt id
  [`lily/Features/Groups/Implementations/MockModerationRepository.swift`:`MockModerationRepository.report`].
- No `Task.sleep`, disk or `UserDefaults` access anywhere in the directory.
- 2026-12-25, the mock's lines (category groups): debug "Mock pending invites served for group <id> (<n>)", info "Mock
  invite into group <id> withdrawn for <user> (pending: <bool>)", info "Mock room <id> closed (event cancelled)".

## Verification

- The room of a begun game after its private group was left (`leaveBegunEventRoom(for:)`, `roomsLeftOnRoster`,
  the count `syncEventRoom` gives such a room): `lilyTests/Events/MockPrivateGroupGamesTests.swift`.
- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Groups`, for
  example `RemoteGroupRepositoryTests`, `RemoteInviteRepositoryTests`, `RemoteMeRepositoryTests`,
  `RemoteModerationRepositoryTests`, `MockGroupRepositoryTests` (refusal cases in `MockGroupRepositoryRefusalTests.swift`),
  `MockGroupRepositoryOrderTests`, `MockInviteRepositoryTests`, `MockMeAndModerationRepositoryTests`). The fixture
  chat moved Mine's order, role and count pins in `MockGroupRepositoryTests` and `MockGroupRepositoryRefusalTests`
  (2026-12-01); the routes a chat keeps and loses are pinned by
  `lilyTests/GroupChats/MockGroupChatRepositoryTests.aChatKeepsOnlyTheGroupRoutesItShares`.
- A review's mock report (2026-12-07): `lilyTests/Coaches/MockRequestCapsTests.swift`,
  `MockRequestCapsTests.theWorldAnswersTheOtherMocks` (a `MockModerationRepository` given the world accepts a
  report of a review the coach has and throws `.reviewNotFound` for one that is gone; `holdsReview` throws
  `.coachNotFound` for a coach who is not there), and through the composition root and the report sheet's view
  model `lilyTests/App/AppDependenciesCoachNoticeTests.swift`,
  `AppDependenciesCoachNoticeTests.aReviewIsReportedThroughTheExistingFlow` (the gone review reaches the popup as
  `.reviewNotFound`). The malformed-id branch (`.reportFailed`) has no test.
- **2026-12-18.** `MockChatRepositoryRoomTests.aSendLeavesTheRoomUnreadToItsSenderUntilTheirMarkerReachesIt`
  (`lilyTests/Chat/MockChatRepositoryRoomTests.swift`) for the mock's rule;
  `RoomMessageSenderReadMarkerTests` (`lilyTests/Chat`) for the sender that follows its own line.
  The merge gate of 2026-12-18.
- **2026-12-22, photos.** `lilyTests/Groups/MockGroupRepositoryTests` reads a started conversation's counterpart by
  its id and name, since it now carries a portrait. That a roster's rows are read off the bucket at the ask is
  pinned by `lilyTests/Media/MockPhotoWorldTests.aRosterCarriesThePhotosAsTheyStandWhenItIsAnswered` (the
  caller's row without a photo and the others with their drawn portraits, then the caller's row with the photo
  they set), and a person the bucket is told wears none by
  `theCallerHasNoPhotoUntilTheySetOneAndADeletedAccountNever` of the same suite, on the bucket itself; no test
  asks a roster that holds such a person. The bucket's other answers are pinned through the mocks that read it: `lilyTests/Events/MockEventRepositoryParticipationTests`,
  `lilyTests/Profile/ProfilePhotoTests.theMockKeepsTheBackendsRules` and
  `lilyTests/Coaches/CoachPhotoWritesTests` (`MockCoachPhotoRulesTests`). The mock's judgement of a coach photo's
  report is pinned since the review of the same day by
  `MockCoachPhotoRulesTests.aPhotoJoinsLastAndARepeatAnswersTheCoachAsStored`
  (`lilyTests/Coaches/CoachPhotoWritesTests.swift`): a photo the coach holds is reported, one the coach does not
  hold throws `.photo(.gone)`. A malformed id has no test, and the UI walk
  `lilyUITests/LilyCoachesTests+Photos.swift` opens the report flow and does not send it.
- **2026-12-22, a profile photo's report.** `lilyTests/Media/PhotoReportTests.swift`:
  `aPhotoTakenDownBeforeTheReportIsToldAsGone` (a 404 with `PHOTO_NOT_FOUND` answered to
  `RemoteModerationRepository.report` is thrown as `.photo(.gone)`) and `theMockTakesAReportOfAPhotoThatIsShown`
  (over a `MockGroupRepository`: a person who wears a portrait is reported, with the one info line "Mock report
  filed on avatar <userId>"; one who wears none throws `.photo(.gone)`; the caller's own id throws
  `.reportFailed`). On screen `lilyUITests/LilyProfileTests+Photo.swift`,
  `testAnotherPersonsPhotoIsReportedFromTheirProfile`, sends Marta's report through the mock to the sheet's
  thanks. That the composition root hands the mock its `people` is pinned since the review of the same day by
  `lilyTests/App/AppDependenciesPeopleTests.theMockProfilesFollowTheMockRostersAndConversationsReachMine`:
  through the root's own moderation repository Marta's photo is reported and the caller's own throws
  `.reportFailed`, which a mock without `people` would take.
- 2026-12-25: `lilyTests/Groups/MockPendingInvitesTests.swift`, `PendingInvitesTests` (both routes and the absent one).


- **2026-12-25.** `RemoteMeRepositoryTests` (`aPostCompletionReplayIsToldTheAccountIsDeleted`,
  `a401ThatNamesNoDeletionOnTheDeleteIsAnExpiredSession`, `theGatesCodeCountsOnlyOnA401`,
  `aLostConnectionOnTheDeleteIsANetworkFailureAndACancellationPassesThrough`,
  `theAccountReadMapsEvery401ToAnExpiredSession`), `MockMeAndModerationRepositoryTests
  .theMockDeletionRunsTheContractsStateMachine`.
- **2026-12-26** (compiled, not run). `InviteReachTests` (6); `MockInviteRepositoryTests`
  (`someoneOnNoRosterComesInThroughAGameTheCallerIsIn`, `someoneTheCallerSharesNothingWithIsOutOfReach`).
- **2026-12-26**: `lilyTests/Groups/MockMeAndModerationRepositoryTests.swift`
  (`reportsAreCappedByTheDayAndARepeatCountsNone`, `aPersonIsReportedByAnyoneButThemselves`).
- 2026-12-26 (part 11): `MockMeAndModerationRepositoryTests.theMockDeletionRunsTheContractsStateMachine`.

### The follow-up after the merge, 2026-12-26 (part 11)

- Refusals, as Laurel's: `MockGroupRepository.remove(id:userID:)` answers `.memberBanned` for a banned row to a
  caller who may remove at all (a plain member still gets `.insufficientRole`); `setRole` to `.banned` on a row
  banned already answers the row unchanged
  [`lily/Features/Groups/Implementations/MockGroupRepository.swift:MockGroupRepository.remove(id:userID:)`].
  `MockInviteRepository.invite(groupID:userID:)` refuses a self-invite first, with `.inviteUnavailable`
  [`lily/Features/Groups/Implementations/MockInviteRepository.swift:MockInviteRepository.invite(groupID:userID:)`].
  Tests (unrun): `MockGroupRepositoryTests.aBannedRowIsNotRemovedAndABanOfItChangesNothing`,
  `MockInviteRepositoryTests.theBackendsRefusals`.
- The `Mock*.swift` files of this directory are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one. Two stay in every build for the landing's
  `IntroFixtures`: `MockGroupFixtures+Template.swift` whole, and of `MockGroupFixtures` the ids, `templates`,
  `memberID(for:)` and `ref(for:)`
  [`lily/Features/Groups/Implementations/MockGroupFixtures.swift:MockGroupFixtures.ref(for:)`].
