# GroupChats

Source: `lily/Features/GroupChats/`

## Overview

The group chats feature (2026-12-01): a private, named room on the Chats tab that its creator starts with 3 to 50
people (`AppConfig.GroupChats.memberRange`, the creator included), who are added directly, with no invite to answer.
A group chat is a group of kind `group_chat` on the wire (`GroupKind.groupChat`, `SportGroup.isGroupChat` and the
rule set `GroupAccess.groupChat(MemberRole)` live in [Groups Models](../Groups/Models/EGM.md)), so its transcript,
read marker, unread dot, realtime room, polls and attachments are the [Chat](../Chat/EGM.md) feature's, and reading
it, leaving it, removing a member and deleting it go through `GroupRepository`. This folder holds what only a chat
has: `GroupChatRepository` (create, candidates, add, rename over `/api/group-chats`), the compose sheet behind the
Chats roots' compose button, and the info screen the chat's info button pushes, with its add-people and rename
sheets. Roles are the owner (the creator) and members, nothing between. Data flows from `GroupChatRepository`
through the four sheet and screen view models (six since the invite links, 2026-12-02: the link's and the join's joined them; counted again 2026-12-26) to the views; a created chat goes into `MyGroupsStore` and is opened
on the Chats stack, and a chat the caller left or deleted is ended everywhere through `RoomEnding`
(`lily/Core/Realtime/Interfaces`). Since 2026-12-02 a chat also has one invite link
(`https://api.iskra.red/join#<token>`; written as `https://iskra.red/join#<token>` since 2026-12-13, with a
link on either host opened and the backend's `api.iskra.red` answer re-spelled by
`GroupChatInviteLink.handedOut`; the token a secret that is never logged): every member reads and shares it
from the info screen, the owner resets it, and a link the app is opened with (a universal link, kept by
`InviteLinkRouter` in `lily/Core/Navigation` and presented from the root) shows the chat and asks before joining,
behind the sign-in for anyone not signed in. No source files live at this level; the five subdirectories below hold them, and
no file here reads a feature flag.

## Subdirectories & Boundaries

- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `GroupChatRepository` with `create(_:)` (idempotent on
  `GroupChatDraft.clientId`; the same id with other details throws `AppError.createIdReused`), `candidates(chatID:)`,
  `add(userIDs:to:)` (ids already in are skipped) and `rename(id:to:)` (owner only).
- Models: [./Models/EGM.md](./Models/EGM.md) - `GroupChatDraft` (the client id, the name, the picked people; `Issue`,
  `nameIssues(of:)`, `issues`, `isValid` against `AppConfig.Groups.nameLength` and `AppConfig.GroupChats.pickedRange`)
  and the three request bodies `CreateGroupChatPayload`, `AddGroupChatMembersPayload`, `RenameGroupChatPayload` (since the invite links also `GroupChatInviteTokenPayload` and the answer `GroupChatInviteLinkAnswer`; counted again 2026-12-26).
- Implementations: [./Implementations/EGM.md](./Implementations/EGM.md) - `RemoteGroupChatRepository` (the five
  `/api/group-chats` routes, nine since the invite links: the link, its reset, the preview and the join; counted again 2026-12-26, each failure restated through `AppError.inAGroupChat(fallback:)`),
  `MockGroupChatRepository` over the shared group mock with Laurel's refusals in its order, and
  `MockGroupChatFixtures` (the "Friday padel" chat and the one spelling of a chat's fixed shape).
- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `PeoplePicker` (the candidates, the name search, the
  picks under a limit), `NewGroupChatViewModel` (the create through `CreateFlow`, a stored chat aligned with a
  changed draft), `AddGroupChatPeopleViewModel` (the add through `WriteGate` with a `LostAnswer` read-back and a
  catch-up after a stale refusal), `RenameGroupChatViewModel`, and `GroupChatInfoViewModel` (wraps
  `GroupDetailViewModel`; ends the room locally once the caller is out).
- Views: [./Views/EGM.md](./Views/EGM.md) - `View.newChatComposer(dependencies:)` (the compose button and its
  sheet), `NewGroupChatSheet`, `PeoplePickList` with `PeoplePickRow`, `AddGroupChatPeopleSheet`,
  `RenameGroupChatSheet` and `GroupChatInfoView` (header, roster, pinned bar, menu, confirmations).
- Invite links (2026-12-02), across the five: `GroupChatRepository.inviteLink(chatID:)`,
  `resetInviteLink(chatID:)`, `previewInvite(token:)` and `join(token:)`; `GroupChatInviteLink` (the parsed link) and
  `GroupChatInvitePreview`; `MockGroupChatRepository+InviteLinks` with the outsider fixtures "Morning runners" and
  "City league"; `GroupChatInviteLinkViewModel` and `JoinGroupChatViewModel`; `GroupChatInviteLinkSheet`,
  `JoinGroupChatSheet` and `View.inviteLinkSheets(dependencies:)`. Since 2026-12-11 (Phase 2) the invite link
  shares four pieces of `lily/Core` with the link to a coach's page: `AssociatedLink` (what makes a URL one of
  the app's own, and how one is spelled), `String.matchesWhole(_:)` (the token's whole-text match),
  `MomentaryFlag` (the moment Copy reads "Copied") and `LinkShareCard` (the link, the note, Share and Copy on
  the link sheet). Its scheme, host and "Copied" duration are `AppConfig.AssociatedLinks`'
  (`lily/Config/AppConfig+AssociatedLinks.swift`); `AppConfig.InviteLinks` keeps the path, the token's pattern
  and the redaction. And the root's `inviteLinkSheets(dependencies:)` hands every link the app is opened with
  to `AppDependencies.receiveLink(_:)`, which asks `InviteLinkRouter` first and offers what it did not take to
  the coach links.
