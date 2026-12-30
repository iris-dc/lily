# GroupChats Implementations

Source: `lily/Features/GroupChats/Implementations/`

## Overview

The two `GroupChatRepository` types and the mock's fixture. `RemoteGroupChatRepository` sends one `APIRequest` per
method to Laurel through `APIClient.send(_:failingWith:)` and restates three of the group table's codes in a chat's
words (`AppError.inAGroupChat(fallback:)`, declared in the same file). `MockGroupChatRepository` works on the shared
group mock's rooms and rosters, so Mine, the chat rooms and the rosters treat a chat made here like any group; it
refuses what the backend refuses, in its order, and answers through the same restating. `MockGroupChatFixtures`
holds the fixture chat "Friday padel" (the caller a member, so the member's side is walkable from the start), two
chats the caller is not in behind fixed invite tokens (2026-12-02: "Morning runners" with room, "City league" full)
and the one place the mock spells out a group chat's fixed shape. The invite link routes (2026-12-02) are four more
methods on each repository; the mock's are in `MockGroupChatRepository+InviteLinks.swift`. So previews, UI tests and `-mock-events` runs need no
backend.

## Interface

- `final class RemoteGroupChatRepository: GroupChatRepository`
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:RemoteGroupChatRepository]`:
  `init(client: any APIClient)`; `create(_:)`, `candidates(chatID:)`, `add(userIDs:to:)`, `rename(id:to:)`; private
  `send(_:failingWith:)`.
- `nonisolated extension AppError { func inAGroupChat(fallback: AppError) -> AppError }`
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:AppError.inAGroupChat(fallback:)]`: the
  group table's answer as a chat route means it; both repositories answer through it.
- `final class MockGroupChatRepository: GroupChatRepository`
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:MockGroupChatRepository]`:
  `init(groups: MockGroupRepository, identity: any IdentityProvider, logger: any Logging, now: @escaping () -> Date = { .now })`
  (builds its own `MockInviteCandidatePool(groups:now:)`); the four protocol methods; private `Creation` (the name
  and the set of people a chat was created with), `creations: [String: Creation]`, `replay(_:for:)`,
  `restating(_:_:)`, `requireCaller()`, `chat(_:)`, `named(_:)`, `areDistinct(_:without:)`, `row(for:at:)`.
- `nonisolated enum MockGroupChatFixtures`
  `[lily/Features/GroupChats/Implementations/MockGroupChatFixtures.swift:MockGroupChatFixtures]`:
  `fridayPadelID = "mock-chat-friday"`; `fridayPadel(now:) -> SportGroup`; `fridayPadelRoster(now:) -> [GroupMember]`;
  `chat(id:name:ownerName:memberCount:membership:lastMessageId: = nil, lastMessageAt: = nil) -> SportGroup`.
- Invite links (2026-12-02): `RemoteGroupChatRepository.inviteLink(chatID:)`, `resetInviteLink(chatID:)`,
  `previewInvite(token:)`, `join(token:)`
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:RemoteGroupChatRepository]`; the same
  four in `extension MockGroupChatRepository`
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository+InviteLinks.swift:MockGroupChatRepository]` with
  private `chat(holding:)`, `newToken()` and `link(carrying:)`. For that extension the mock's `groups`,
  `logger`, `restating(_:_:)`, `requireCaller()` (now `@discardableResult`) and `chat(_:)` are internal, and it
  stores `var inviteLinks: [String: [MockInviteLink]]` (chat id to its live links, oldest first), seeded from
  `MockGroupChatFixtures.inviteLinks`; `nonisolated struct MockInviteLink` (`token`, `askedBy`) stands beside
  the fixtures.
- `MockGroupChatFixtures` (2026-12-02): `morningRunnersID = "mock-chat-runners"`, `cityLeagueID =
  "mock-chat-league"`, `fridayPadelToken`, `morningRunnersToken`, `cityLeagueToken` (22 characters each),
  `inviteLinks` (each fixture chat's one starting link, as its owner asked for it), `inviteTokenBytes = 16`,
  `chats(now:) -> [SportGroup]` (the three fixture chats),
  `roster(for:now:) -> [GroupMember]?`; private `Outsider` and `outsiders`
  `[lily/Features/GroupChats/Implementations/MockGroupChatFixtures.swift:MockGroupChatFixtures]`.

## Invariants

- Remote fallbacks: `create` fails with `AppError.groupChatCreationFailed`, `candidates` with
  `.groupChatPeopleUnavailable`, `add` and `rename` with `.groupChatUpdateFailed`
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:create]`,
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:candidates]`,
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:add]`,
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:rename]`.
- Restating: every `AppError` a route throws passes through `inAGroupChat(fallback:)`. `.groupCreationFailed`
  (Laurel's `GROUP_ID_TAKEN`: the id is someone else's, a tombstone or another kind) and `.insufficientRole`
  (`FORBIDDEN`: a rename by someone who is not the owner, a room that is no chat) become the route's own fallback;
  `.groupFull` becomes `.groupChatFull`; every other error is itself, so `.createIdReused`, `.groupChatLimit`,
  `.userNotFound`, `.groupNotFound`, `.tryAgain`, `.network` and `.sessionExpired` reach the caller unchanged. An
  error that is no `AppError` (a cancellation) is not caught
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:send]`,
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:AppError.inAGroupChat(fallback:)]`.
- Remote: each method is one `client.send`, no retry of its own, no log line, no local state (the one `TRY_AGAIN`
  repeat belongs to the callers in [ViewModels](../ViewModels/EGM.md))
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:RemoteGroupChatRepository]`.
- Mock: every method requires `identity.currentUserID`, else throws `AppError.sessionExpired`
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:requireCaller]`.
- Mock create, in the backend's order: a draft that is not `isValid`, or whose ids repeat or name the caller, throws
  `.groupChatCreationFailed` (the route's 400); then the id: a room the group mock already holds under
  `draft.clientId` (a deleted one included) is judged at once by `replay`, before the cap and the people, so a
  repeat is answered even at the cap or after a picked person has gone; then the cap, counted over the chats the
  caller owns (every live group chat in the group mock whose membership role is `.owner`; a deleted chat frees its
  place and chats other people put the caller into do not count): `AppConfig.GroupChats.maxChats` (100) of them throws
  `.groupChatLimit`; then the people: an id neither a roster nor the candidate pool names throws `.userNotFound`;
  then the chat is made
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:create]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.GroupChats.maxChats]`.
- Mock replay: a room under the id that is deleted, is no group chat or is not the caller's own throws
  `.groupChatCreationFailed` (`GROUP_ID_TAKEN`); the caller's chat created from another trimmed name or another set
  of people throws `.createIdReused` (`GROUP_ID_REUSED`); otherwise the chat is answered as it is now, whatever it
  was renamed to and whoever joined or left since (`Creation` keeps the creation's name and people, the order of the
  people aside) `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:replay]`.
- A chat the mock makes is `MockGroupChatFixtures.chat(...)` under `draft.clientId` with the trimmed name,
  `AppBranding.Groups.Create.mockOwnerName` as its owner, `memberCount` the people plus one and the caller's `owner`
  membership joined at `now()`; its roster is one `.member` row per picked person
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:create]`.
- Mock read gate `chat(_:)`: `groups.group(id:)` first (an unknown id or a private room the caller is not in is
  `.groupNotFound`), then not a member `.notAMember`, then a room that is no group chat `.insufficientRole`: a
  non-member is refused before the kind is looked at
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:chat]`.
- Mock candidates: for a new chat (`nil`) the caller's whole pool; for a chat, the read gate, then the pool minus its
  roster; the caller is never offered, `isInvited` is always false, and the list is by name (the pool's order). A
  failure is restated with `.groupChatPeopleUnavailable`
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:candidates]`,
  `[lily/Features/Groups/Implementations/MockInviteCandidatePool.swift:MockInviteCandidatePool.candidates]`.
- Mock add: an empty list, a repeated id or the caller's own id throws `.groupChatUpdateFailed`; then the read gate;
  ids already on the roster are skipped, the rest must be known (`.userNotFound`); people who do not fit under
  `chat.maxMembers` throw `.groupFull`, restated as `.groupChatFull`; otherwise one `.member` row per new person and
  the chat stored with the new count, so a repeat answers the same chat
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:add]`.
- Mock rename: a name with a `GroupChatDraft.nameIssues(of:)` issue throws `.groupChatUpdateFailed`; then the read
  gate; anyone but the owner throws `.insufficientRole`, restated as `.groupChatUpdateFailed`; otherwise the chat is
  stored under the trimmed name (`SportGroup.renamed(to:)`)
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:rename]`,
  `[lily/Features/Groups/Models/SportGroup.swift:SportGroup.renamed(to:)]`.
- Mock restating: `candidates`, `add` and `rename` run inside `restating(_:_:)`, which maps their `AppError`s
  through `inAGroupChat(fallback:)` like the remote repository; `create` throws its chat-worded errors directly
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:restating]`.
- A group chat's fixed shape, spelled once: `visibility: .private`, no description, type or place,
  `maxMembers = AppConfig.GroupChats.memberRange.upperBound` (50), `membersCanCreateEvents: false`,
  `membersCanInvite: true`, `createdAt` the caller's `joinedAt`, `kind: .groupChat`
  `[lily/Features/GroupChats/Implementations/MockGroupChatFixtures.swift:chat]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.GroupChats.memberRange]`.
- The fixture chat: "Friday padel" under `mock-chat-friday`, owned by Noor, four people (Noor, Tom, Ines and the
  caller), the caller a `member` since 20 days before `now` and read up to the newest fixture message, its last
  message 96 hours before `now`, so it sits under every community with a thread on Chats; its roster is the other
  three, the owner first, under `MockGroupFixtures.memberID(for:)` ids
  `[lily/Features/GroupChats/Implementations/MockGroupChatFixtures.swift:fridayPadel]`,
  `[lily/Features/GroupChats/Implementations/MockGroupChatFixtures.swift:fridayPadelRoster]`.
- Both classes are main-actor isolated by the target's default; `MockGroupChatFixtures` is `nonisolated` and pure
  (`now` is passed in, never read).
- Remote invite links: all four routes fall back to `AppError.inviteLinkUnavailable` and pass through
  `inAGroupChat(fallback:)`, so `GROUP_FULL` on a join is `.groupChatFull` and a `FORBIDDEN` (a member's reset, a room
  that is no chat) is `.inviteLinkUnavailable`; `INVITE_LINK_NOT_FOUND` is `.inviteLinkNotFound` and an outsider's
  `GROUP_NOT_FOUND` stays `.groupNotFound`. The token rides in the body alone (`GroupChatInviteTokenPayload`), never
  in the path or a query, which the client logs
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:previewInvite]`,
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:join]`.
- Mock invite links, by the backend's rules: `inviteLink` requires the caller and the read gate `chat(_:)` (an
  outsider `.groupNotFound`, a room that is no chat the fallback), makes a new token at every ask and answers
  it, never one it answered before. A chat's live links are kept oldest first with who asked for each
  (`MockInviteLink`); at `AppConfig.InviteLinks.maxLivePerChat` (20) an ask makes room by ending the asker's
  own links, oldest first, and the chat's oldest only for what the asker's own do not cover. `resetInviteLink` adds the owner check (`.insufficientRole`,
  restated as `.inviteLinkUnavailable`), ends every link of the chat and answers the only one that joins from
  then on. The mock keeps no allowance for the ask (the backend's is a `429`, which the remote repository
  reads as `.rateLimited`)
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository+InviteLinks.swift:inviteLink]`,
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository+InviteLinks.swift:resetInviteLink]`.
- Mock `chat(holding:)`: a token of another shape throws `.inviteLinkUnavailable` (the backend's 400); a well-formed
  one that no live chat holds (unknown, reset, dropped at the cap, the chat deleted) throws
  `.inviteLinkNotFound`; a fixture chat's link and every link asked for since join alike while they are live. `previewInvite`
  answers the chat's id, name, count, size and whether the caller is in, and joins nothing. `join` answers a member
  the chat as it is, refuses a full chat with `.groupFull` (restated `.groupChatFull`), and otherwise stores the
  chat with `groups.membershipOnJoin(of:)` and one more member, so the roster gains the caller's row and Mine lists
  the chat; someone who left comes back the same way
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository+InviteLinks.swift:chat(holding:)]`,
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository+InviteLinks.swift:join]`.
- A token the mock issues is `MockGroupChatFixtures.inviteTokenBytes` (16) random bytes as base64url without
  padding (22 characters); every link is `GroupChatInviteLink.url(carrying:)`, so it parses back
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository+InviteLinks.swift:newToken]`.
- `final class InviteLinkMemory: InviteLinkKeeping, SessionObserver`
  `[lily/Features/GroupChats/Implementations/InviteLinkMemory.swift:InviteLinkMemory]`: the links a session was
  answered, by chat id, in a dictionary in memory and nowhere else, and beside them the ids of the chats whose
  reset is owed. `sessionDidEnd()`,
  `sessionDidSignIn(overShell:isNewAccount:)` and `sessionDidRestore()` each empty both, so no link answered to
  one person is shown to the next, also where a guest signs in inside the app with no end between. One instance for the app's
  lifetime (`GroupDependencies.heldInviteLinks`), among the root's session observers.
- The outsider fixtures: "Morning runners" (`mock-chat-runners`, Aiko's, with Sam and Noor, 3 members, 12 days old)
  and "City league" (`mock-chat-league`, Dev's, 50 of 50, 40 days old) carry no membership, so Mine, Discover and
  the candidate pool never show them; `chats(now:)` shapes them through `chat(...)` and drops the caller's row
  `[lily/Features/GroupChats/Implementations/MockGroupChatFixtures.swift:chats]`.
- **2026-12-13.** `RemoteGroupChatRepository.inviteLink(chatID:)` and `resetInviteLink(chatID:)` return
  `GroupChatInviteLink.handedOut(answer.url)`: the backend's answer re-spelled on the site's host
  (`AppConfig.AssociatedLinks.host`) with the same token, so no caller ever holds the `api.iskra.red` spelling
  Laurel still writes. The requests, their fallback (`.inviteLinkUnavailable`) and the token's place in the
  body of the preview and the join are unchanged. The mock spells its links through
  `GroupChatInviteLink.url(carrying:)` and therefore on the site's host too
  [`lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:RemoteGroupChatRepository.inviteLink(chatID:)`,
  `RemoteGroupChatRepository.resetInviteLink(chatID:)`].
- **2026-12-26.** `RemoteGroupChatRepository` restates `USER_NOT_FOUND` on create and on adding people as
  `.overtaken(.personOutOfReach)` (`asInviteRefusal`). `MockGroupChatRepository` (init takes `events:`) names only
  people of the candidate pool; anybody else is out of reach, where any roster's name used to do.

## Side Effects

- `POST /api/group-chats` with body `CreateGroupChatPayload { clientChatId, name, memberIds }` decoding `SportGroup`
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:create]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.API.Paths.groupChats]`.
- `GET /api/group-chats/candidates` (a new chat) or `GET /api/group-chats/{id}/candidates` (a chat's own) decoding
  `Page<InviteCandidate>` and answering its `items`
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:candidates]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.API.Paths.groupChatCandidates(id:)]`.
- `POST /api/group-chats/{id}/members` with body `AddGroupChatMembersPayload { userIds }` decoding `SportGroup`
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:add]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.API.Paths.groupChatMembers(id:)]`.
- `PUT /api/group-chats/{id}` with body `RenameGroupChatPayload { name }` decoding `SportGroup`
  `[lily/Features/GroupChats/Implementations/RemoteGroupChatRepository.swift:rename]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.API.Paths.groupChat(id:)]`.
- Mock: reads `groups.groups`, `groups.group(id:)`, `groups.roster(of:)`, `groups.displayName(ofUser:)` and the
  candidate pool (which reads the caller's Mine); mutates the group mock by appending to
  `groups.groups`, writing `groups.rosters` and calling `groups.store(_:)`; keeps its own `creations`; reads the
  injected `now()` once per create and per add
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:create]`,
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:add]`.
- Mock logging under `.groups`, ids and counts only: info "Mock group chat <id> created with <n> people", "Mock
  create replayed for group chat <id>", "Mock group chat <id> took <n> more people", "Mock group chat <id> renamed";
  debug "Mock chat candidates served (<n>)"
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:MockGroupChatRepository]`.
- No disk, UserDefaults, timers or spawned tasks.
- Invite links (2026-12-02): `POST /api/group-chats/{id}/invite-link` and `.../invite-link/reset` without a body,
  decoding `GroupChatInviteLinkAnswer { url }`; `POST /api/group-chats/invite-links/preview` and `.../join` with
  body `GroupChatInviteTokenPayload { token }`, decoding `GroupChatInvitePreview` and `SportGroup`
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.API.Paths.groupChatInviteLink(id:)]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.API.Paths.groupChatInvitePreview]`.
- Mock invite links mutate `inviteLinks` and, on a join, the group mock through `groups.store(_:)`; they log under
  `.groups` with chat and user ids and never a token: debug "Mock invite link of group chat <id> made for <user
  id>: <n> live" and "Mock invite preview served for group chat <id>", info "Mock invite links of group chat <id>
  reset" and "Mock group chat <id> joined by link by <user id>"
  `[lily/Features/GroupChats/Implementations/MockGroupChatRepository+InviteLinks.swift:MockGroupChatRepository]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats/RemoteGroupChatRepositoryTests.swift`,
  `MockGroupChatRepositoryTests.swift`; the wiring and the mock's life in Mine through
  `lilyTests/App/AppDependenciesGroupChatTests.swift`). The mock's create order and its cap are pinned by
  `MockGroupChatRepositoryTests.createRefusesWhatTheBackendRefusesInItsOrder` and
  `theCapRefusesANewChatAndNeverARepeat`.
- Invite links: `lilyTests/GroupChats/RemoteGroupChatInviteLinkTests.swift`, `MockGroupChatInviteLinkTests.swift`
  (`everyAskMakesALinkOfItsOwnAndEachOfThemJoins`, `oneLinkMoreThanAChatHoldsEndsTheAskersOwnOldest`,
  `anAskerWhoHoldsNoneEndsTheChatsOldest`, `aListOverTheCapGivesUpTheAskersOwnFirst`,
  `aResetEndsEveryLinkAndAnswersTheOnlyOneThatJoins`,
  `joiningPutsTheCallerInOnce`, `aFullChatRefusesANewcomer`,
  `someoneWhoLeftComesBackByTheLink`, `theChatsTheCallerIsNotInStayOutOfSight`) and `InviteLinkSecrecyTests.swift`
  (the real `URLSessionAPIClient` over a stub backend: the token in the body alone, no log line with it).
- **2026-12-13.** `lilyTests/GroupChats/RemoteGroupChatInviteLinkTests.swift`:
  `aLinkAnsweredOnTheFormerHostIsHandedOutOnTheSites`; `theLinkAndItsResetArePostsWithoutABody` reads the
  handed-out link. `lilyTests/Navigation/LinkHostsRoutingTests.swift`: `theMocksHandOutLinksOnTheSitesHost`.
  `MockGroupChatInviteLinkTests` and `InviteLinkSecrecyTests` changed with the host only.
- **2026-12-22, photos.** `MockGroupChatRepository.named(_:)` gives each person it names the mock world's drawn
  portrait (`Counterpart(userId:displayName:avatar: MockPhotoStore.fixturePortrait(of:))`); the roster row it then
  builds from that person, `row(for:at:)`, carries the id, the name, the role and the date, and no photo. The
  rows are kept in the groups mock's rosters, and a roster is answered with every row's photo read off the mock
  world's bucket at the ask (`MockGroupRepository.members(of:)`,
  [Groups Implementations](../../Groups/Implementations/EGM.md)), so the people of a group chat made or grown in
  the run wear their portraits in its roster and beside their bubbles all the same
  [`lily/Features/GroupChats/Implementations/MockGroupChatRepository.swift:MockGroupChatRepository.named(_:)`,
  `MockGroupChatRepository.row(for:at:)`]. No test reads a photo off a group chat's roster.
- **2026-12-26** (compiled, not run). `MockGroupChatRepositoryTests`, `RemoteGroupChatRepositoryTests` (adapted).

### The follow-up after the merge, 2026-12-26 (part 11)

- The three `Mock*.swift` files of this directory are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one.
