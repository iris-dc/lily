# GroupChats Implementations

Source: `lily/Features/GroupChats/Implementations/`

## Overview

The two `GroupChatRepository` types and the mock's fixture. `RemoteGroupChatRepository` sends one `APIRequest` per
method to Laurel through `APIClient.send(_:failingWith:)` and restates three of the group table's codes in a chat's
words (`AppError.inAGroupChat(fallback:)`, declared in the same file). `MockGroupChatRepository` works on the shared
group mock's rooms and rosters, so Mine, the chat rooms and the rosters treat a chat made here like any group; it
refuses what the backend refuses, in its order, and answers through the same restating. `MockGroupChatFixtures`
holds the fixture chat "Friday padel" (the caller a member, so the member's side is walkable from the start) and the
one place the mock spells out a group chat's fixed shape. So previews, UI tests and `-mock-events` runs need no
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

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats/RemoteGroupChatRepositoryTests.swift`,
  `MockGroupChatRepositoryTests.swift`; the wiring and the mock's life in Mine through
  `lilyTests/App/AppDependenciesGroupChatTests.swift`). The mock's create order and its cap are pinned by
  `MockGroupChatRepositoryTests.createRefusesWhatTheBackendRefusesInItsOrder` and
  `theCapRefusesANewChatAndNeverARepeat`.
