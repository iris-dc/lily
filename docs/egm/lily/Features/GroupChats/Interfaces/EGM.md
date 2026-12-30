# GroupChats Interfaces

Source: `lily/Features/GroupChats/Interfaces/`

## Overview

The group chats boundary: `GroupChatRepository` names what only a chat has, creating one, listing the people the
caller may pick, adding people, renaming, and (2026-12-02) the chat's invite links: asking for one, resetting
them, previewing what a link leads to and joining by one. `InviteLinkKeeping` is where the link a session was
answered is kept in memory, since the backend answers a new one at every ask. Reading a chat, leaving it, removing a member and deleting it go through
`GroupRepository` ([Groups Interfaces](../../Groups/Interfaces/EGM.md)), since a chat is a group on the wire. The
sheet view models depend on this protocol; the remote and mock types live in
[Implementations](../Implementations/EGM.md), the values in [Models](../Models/EGM.md).

## Interface

- `protocol GroupChatRepository` `[lily/Features/GroupChats/Interfaces/GroupChatRepository.swift:GroupChatRepository]`
  (main-actor isolated by the target's default):
  - `func create(_ draft: GroupChatDraft) async throws -> SportGroup`: creates the chat for the caller, who owns it,
    with the picked people in it at once. Repeating a create with the same `GroupChatDraft.clientId` answers the same
    chat instead of a second one; the same id with another name or other people throws `AppError.createIdReused`
    (doc comment).
  - `func candidates(chatID: String?) async throws -> [InviteCandidate]`: the people the caller may pick, by name:
    everyone they share a group, a room or a game with for a new chat (`nil`), the same minus its members for the
    chat named (doc comment).
  - `func add(userIDs: [String], to chatID: String) async throws -> SportGroup`: puts people into a chat the caller
    is in; ids already in it are skipped, so a repeat answers the same chat (doc comment).
  - `func rename(id: String, to name: String) async throws -> SportGroup`: owner only (doc comment).
  - `func inviteLink(chatID: String) async throws -> URL`: a new invite link of the chat, made by this ask. The
    backend keeps no link it could answer again (it stores digests only), so two asks are answered two links
    and both join. A chat holds `AppConfig.InviteLinks.maxLivePerChat` (20) at a time; one more ends the
    asker's own oldest, else the chat's oldest. Whoever holds a link may join while the chat has room, so it is
    never logged (doc comment). The route has an allowance of its own: over it the call throws
    `AppError.rateLimited`; a race for the chat's links is `AppError.tryAgain`.
  - `func resetInviteLink(chatID: String) async throws -> URL`: owner only; every link of the chat stops
    working with this answer, which is the only one that joins from then on. An answer that was lost is
    settled by resetting again, never by asking for a link (doc comment).
  - `func previewInvite(token: String) async throws -> GroupChatInvitePreview` (2026-12-02): what the holder of a
    link sees before joining; a link that was reset or dropped, or whose chat is gone, throws
    `AppError.inviteLinkNotFound`.
  - `func join(token: String) async throws -> SportGroup` (2026-12-02): puts the caller into the link's chat as a
    member; one already in it gets the chat as it is, so a repeat is no error; throws `AppError.inviteLinkNotFound`
    for a dead link and `AppError.groupChatFull` when there is no room.
- `protocol InviteLinkKeeping: AnyObject`
  `[lily/Features/GroupChats/Interfaces/InviteLinkKeeping.swift:InviteLinkKeeping]` (main-actor isolated by the
  target's default): `link(of chatID: String) -> URL?`, `keep(_ link: URL, of chatID: String)`,
  `forget(chatID: String)`, `owesReset(of chatID: String) -> Bool`, `noteResetOwed(of chatID: String)`,
  `settleReset(of chatID: String)`. One link a chat, in memory alone: a link lets its holder into the chat and
  is written nowhere. A reset the person asked for that went unanswered is owed: `noteResetOwed` holds no link
  for the chat, and the debt ends with a link that is kept (`keep`) or with the backend's word that the person
  resets nothing there (`settleReset`). Its conformer is `InviteLinkMemory`
  ([Implementations](../Implementations/EGM.md)).

## Invariants

- Doc-comment contract only, no executable guards: every write answers the chat as the server now sees it; failures
  arrive as `AppError`, ready for the popup; `create` is idempotent on the draft's client id and `add` on the ids
  already in the chat `[lily/Features/GroupChats/Interfaces/GroupChatRepository.swift:GroupChatRepository]`.
- The token is a secret: `previewInvite(token:)` and `join(token:)` take it as a value and both implementations
  send or compare it without logging it; `join` is idempotent for a caller already in the chat
  `[lily/Features/GroupChats/Interfaces/GroupChatRepository.swift:GroupChatRepository]`.

## Side Effects

- None: a protocol declaration only.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats` exercises both implementations through this protocol;
  `FakeGroupChatRepository` in `lilyTests/Support/GroupChatDoubles.swift` stands in for it under the view models).
- Invite links: `lilyTests/GroupChats/RemoteGroupChatInviteLinkTests.swift`,
  `MockGroupChatInviteLinkTests.swift` and `InviteLinkSecrecyTests.swift`.
