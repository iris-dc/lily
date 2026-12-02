# GroupChats Interfaces

Source: `lily/Features/GroupChats/Interfaces/`

## Overview

The group chats boundary: `GroupChatRepository` names what only a chat has, creating one, listing the people the
caller may pick, adding people, renaming, and (2026-12-02) the chat's invite link: reading it, resetting it,
previewing what a link leads to and joining by one. Reading a chat, leaving it, removing a member and deleting it go through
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
  - `func inviteLink(chatID: String) async throws -> URL` (2026-12-02): the chat's one invite link, made the first
    time a member asks; whoever holds it may join while the chat has room, so it is never logged (doc comment).
  - `func resetInviteLink(chatID: String) async throws -> URL` (2026-12-02): owner only; the old link stops working
    with this answer, which is the new one (doc comment).
  - `func previewInvite(token: String) async throws -> GroupChatInvitePreview` (2026-12-02): what the holder of a
    link sees before joining; a link that was reset or whose chat is gone throws `AppError.inviteLinkNotFound`.
  - `func join(token: String) async throws -> SportGroup` (2026-12-02): puts the caller into the link's chat as a
    member; one already in it gets the chat as it is, so a repeat is no error; throws `AppError.inviteLinkNotFound`
    for a dead link and `AppError.groupChatFull` when there is no room.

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
