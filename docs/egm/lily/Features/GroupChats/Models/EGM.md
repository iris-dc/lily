# GroupChats Models

Source: `lily/Features/GroupChats/Models/`

## Overview

The values a group chat's writes are made of: `GroupChatDraft` (what the compose sheet fills in: a client-chosen id,
the name and the picked people, with the on-device rules that say whether it may be sent) and the three request
bodies `CreateGroupChatPayload`, `AddGroupChatMembersPayload` and `RenameGroupChatPayload`. The chat itself is a
`SportGroup` of kind `group_chat` and the people offered are `InviteCandidate`s, both in
[Groups Models](../../Groups/Models/EGM.md). All four types are `nonisolated`, `Equatable` and `Sendable`; the
bodies keep the backend's key names.

## Interface

- `GroupChatDraft: Equatable, Sendable` `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft]`:
  `let clientId: String`, `var name`, `var memberIDs: [String]` (the picked people in the order they were picked,
  never the caller); `init(clientId: = UUID().uuidString.lowercased(), name: = "", memberIDs: = [])`; `trimmedName`
  (`name.trimmed`), `issues: [Issue]`, `isValid`, `static func nameIssues(of name: String) -> [Issue]`.
- `GroupChatDraft.Issue: CaseIterable, Hashable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.Issue]`: `nameTooShort`, `nameTooLong`,
  `tooFewPeople`, `tooManyPeople`; its copy is `AppBranding.GroupChats.hint(for:)`
  `[lily/Config/AppBranding+GroupChats.swift:AppBranding.GroupChats.hint(for:)]`.
- `CreateGroupChatPayload: Encodable, Equatable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:CreateGroupChatPayload]`: `clientChatId`, `name`,
  `memberIds`; `init(draft: GroupChatDraft)`; the body of `POST /api/group-chats`.
- `AddGroupChatMembersPayload: Encodable, Equatable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:AddGroupChatMembersPayload]`: `userIds`; the body of
  `POST /api/group-chats/{id}/members`.
- `RenameGroupChatPayload: Encodable, Equatable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:RenameGroupChatPayload]`: `name`; the body of
  `PUT /api/group-chats/{id}`.

## Invariants

- `clientId` is chosen once per draft, lower-case, and travels as `clientChatId` with every attempt: the backend
  uses it as the chat's id, so a create repeated after a lost answer finds its chat instead of making a second one
  `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.clientId]`,
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:CreateGroupChatPayload.init(draft:)]`.
- `nameIssues(of:)` measures the trimmed name in UTF-16 units (`wireLength`) against `AppConfig.Groups.nameLength`
  (3...60): `[.nameTooShort]` below it, `[.nameTooLong]` above it, `[]` inside; never both. A rename judges only
  these `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.nameIssues(of:)]`,
  `[lily/Config/AppConfig+Groups.swift:AppConfig.Groups.nameLength]`.
- `issues` is the name's issue first, then `.tooFewPeople` when fewer than
  `AppConfig.GroupChats.pickedRange.lowerBound` (2) people are picked and `.tooManyPeople` when more than its
  `upperBound` (49); `isValid` is `issues.isEmpty`. Duplicate ids and the caller's own id are not judged here, and
  the word filter and link policy stay the backend's
  `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.issues]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.GroupChats.pickedRange]`.
- `CreateGroupChatPayload.init(draft:)` sends `draft.trimmedName` and `draft.memberIDs` in their picked order
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:CreateGroupChatPayload.init(draft:)]`.
- Every type is `nonisolated`; the three bodies are encode-only and `let`-only
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:CreateGroupChatPayload]`.

## Side Effects

- None beyond `GroupChatDraft.init` generating a `UUID()` when no id is given
  `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.init]`: value types.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats/GroupChatModelsTests.swift`:
  `aDraftNeedsANameAndTwoToFortyNinePeople`, `aNewDraftCarriesALowerCaseClientId`,
  `theCreatePayloadCarriesTheIdTheTrimmedNameAndThePeople` and `everyDraftIssueHasAHint` pin the draft and the create
  body; the same suite pins the kind, the caption and `GroupAccess.groupChat`, which live in Groups Models).
