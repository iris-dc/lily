# GroupChats ViewModels

Source: `lily/Features/GroupChats/ViewModels/`

## Overview

Five `@Observable`, main-actor classes. `PeoplePicker` is the people a group chat may take and the caller's picks
among them; the new-chat sheet and the add-people sheet each own one. `NewGroupChatViewModel` owns the draft of a new
chat (the name here, the people in its picker) and sends it once through `CreateFlow`.
`AddGroupChatPeopleViewModel` adds the picked people to a chat in one write through a `WriteGate` with a
`LostAnswer` read-back. `RenameGroupChatViewModel` saves a new name. `GroupChatInfoViewModel` is the chat's info
screen: it wraps the group detail's `GroupDetailViewModel` for the reads, the leave, the delete and Mine, and adds
which actions the caller is offered and the ending of the room everywhere once the caller is out of it. The three
sheet models conform to `DraftSubmitting` (`Issue` is `GroupChatDraft.Issue`), so the shared `DraftSheet` drives
them. Failures reach the shared `ErrorCenter`; every log line is under `.groups`. The screens are in
[Views](../Views/EGM.md).

## Interface

- `@Observable final class PeoplePicker` `[lily/Features/GroupChats/ViewModels/PeoplePicker.swift:PeoplePicker]`;
  `init(limit: Int, purpose: String, errorCenter: ErrorCenter, logger: any Logging, fetch: @escaping () async throws -> [InviteCandidate])`;
  read-only `candidates`, `pickedIDs: [String]` (in the order picked), `isLoading`, `loadFailed`, `limit`; settable
  `query`; computed `visible`, `content: CandidateListContent`, `showsSearch`, `isFull`; `isPicked(_:)`,
  `canToggle(_:)`, `toggle(_:)`, `limit(to:)`, `load() async`.
- `@Observable final class NewGroupChatViewModel: DraftSubmitting`
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:NewGroupChatViewModel]`;
  `init(repository: any GroupChatRepository, groups: any GroupRepository, identity: any IdentityProvider, store: MyGroupsStore, errorCenter: ErrorCenter, logger: any Logging, clientID: String = UUID().uuidString.lowercased(), tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, onCreated: @escaping @MainActor (SportGroup) -> Void)`;
  settable `name`; `let picker: PeoplePicker`; read-only `isSubmitting`, `createdChat: SportGroup?`; computed
  `draft: GroupChatDraft`, `issues`, `canSubmit`, `status: Status`, `isDone` (`createdChat != nil`);
  `prepare() async`, `submit() async`; private `flow: CreateFlow<SportGroup>`, `gate: WriteGate`, `unsettled`,
  `namesUnknownPerson`, `chat(for:sentBy:)`, `create(_:)`, `add(_:to:)`, `reloadPeopleIfUnknown()`,
  `aligned(_:with:)`, `leavesOutcomeUnknown(_:)`; file-private `Origin` and `Asked`.
- `enum Status: Equatable { nameIssue(GroupChatDraft.Issue), needsPeople, needsName, full, picked(Int) }`
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:NewGroupChatViewModel.Status]`: what the line
  under the name says.
- `@Observable final class AddGroupChatPeopleViewModel: DraftSubmitting`
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:AddGroupChatPeopleViewModel]`;
  `init(chat: SportGroup, repository: any GroupChatRepository, groups: any GroupRepository, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, onChange: @escaping @MainActor (SportGroup) -> Void)`;
  `let picker: PeoplePicker`; read-only `isSubmitting`, `updatedChat: SportGroup?`; computed `issues` (always
  empty), `canSubmit`, `isDone` (`updatedChat != nil`); `prepare() async`, `submit() async`; private `Standing`
  (the chat and its roster, what a read-back learns), `gate: WriteGate`, `landed(_:_:despite:)`, `standing()`,
  `catchUp()`, `finish(with:)`, `adopt(_:)`, `room(in:)`.
- `@Observable final class RenameGroupChatViewModel: DraftSubmitting`
  `[lily/Features/GroupChats/ViewModels/RenameGroupChatViewModel.swift:RenameGroupChatViewModel]`;
  `init(chat: SportGroup, repository: any GroupChatRepository, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, onChange: @escaping @MainActor (SportGroup) -> Void)`;
  settable `name` (starts as the chat's); read-only `isSubmitting`, `renamedChat: SportGroup?`; computed `issues`,
  `hasChanges`, `canSubmit`, `isDone` (`renamedChat != nil`); `submit() async` (no `prepare` of its own); private
  `gate: WriteGate`.
- `@Observable final class GroupChatInfoViewModel`
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:GroupChatInfoViewModel]`;
  `init(detail: GroupDetailViewModel, rooms: any RoomEnding)`; `let detail`; read-only `hasEnded`; computed
  `chat: SportGroup` (`detail.group`), `access: GroupAccess` (`detail.access`), `canAddPeople`, `canRename`,
  `canLeave`, `canDelete`, `canReport`, `showsMenu`; `leave() async`, `delete() async`, `accept(_ updated:)`,
  `refreshFromStore()`; private `endIfOut()`.

## Invariants

- Picker rules: `visible` is `candidates.matching(query)` (the name search shared with the invite sheet); `content`
  is `CandidateListContent(hasLoaded:loadFailed:isEmpty:hasMatches:)`; `showsSearch` is true once there is a
  candidate; `isFull` is `pickedIDs.count >= limit`
  `[lily/Features/GroupChats/ViewModels/PeoplePicker.swift:PeoplePicker.content]`,
  `[lily/Features/Groups/Models/CandidateList.swift:CandidateListContent]`.
- A tap lets a picked person go, or picks one only while the picker is not full; `canToggle` is `isPicked || !isFull`,
  so a picked row can always be let go. `limit(to:)` stores the new limit and keeps the first `limit` picks: the
  latest picks beyond what fits are let go `[lily/Features/GroupChats/ViewModels/PeoplePicker.swift:toggle]`,
  `[lily/Features/GroupChats/ViewModels/PeoplePicker.swift:limit(to:)]`.
- `PeoplePicker.load()` is dropped while one is in flight. An answer replaces the candidates, lets go of every pick
  the fresh list no longer names and clears `loadFailed`; a failure keeps what is shown, sets `loadFailed`, logs at
  error and reaches the popup; a cancellation changes nothing and is silent
  `[lily/Features/GroupChats/ViewModels/PeoplePicker.swift:load]`.
- New chat: one `clientID` per view model (a lower-cased `UUID` by default) is the draft's id on every attempt;
  the picker's limit is `AppConfig.GroupChats.pickedRange.upperBound` (49) and its people are
  `repository.candidates(chatID: nil)`; `canSubmit = !isSubmitting && createdChat == nil && draft.isValid`
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:NewGroupChatViewModel.init]`,
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:canSubmit]`.
- `status`, in order: a name that is not blank and has a name issue is `.nameIssue`; fewer than
  `pickedRange.lowerBound` (2) picks is `.needsPeople`; a blank name is `.needsName`; then `.full` when the picker is
  full, else `.picked(count)` `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:status]`.
- `submit()` is single-flight (`guard canSubmit`, the flag set and reset with `defer`) and goes through
  `CreateFlow.submit`: one `TRY_AGAIN` repeat under the same client id; a failure that leaves the outcome unknown
  (`.network`, or `.groupChatCreationFailed`, which also covers an id someone else owns) looks the id up through
  `groups.group(id:)` and counts the chat created only when it `isGroupChat` and the caller's role is `.owner`
  (`.groupNotFound` means it did not land); `.createIdReused` is answered by reading the stored chat back
  (`groups.group(id: clientId)`), not by an update; a kept failure reaches the popup and a cancellation (a
  dismissed sheet) stays quiet `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:submit]`,
  `[lily/Core/Networking/CreateFlow.swift:CreateFlow.submit(clientID:describing:send:update:)]`.
- A create refused with `.userNotFound` reloads the picker once after the flow, so a pick the fresh list no longer
  names is let go `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:reloadPeopleIfUnknown]`.
- An answer for a caller who signed out or changed meanwhile is dropped (`isStillCaller`): no `createdChat`,
  nothing in Mine, no `onCreated` `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:submit]`.
- Aligning: `unsettled` keeps what every attempt with an unknown outcome asked for (`Asked`: the stripped name and
  the set of people; recorded in `create(_:)` on `.network` or `.groupChatCreationFailed`), since any of them may
  have landed. A chat the create itself answered was made from the draft and is never aligned. A chat read back
  under a reused id, or found by the lookup while an earlier unsettled attempt differs from the draft, is brought in
  line before it opens, inside one `WriteGate` run: `repository.rename` when the name differs,
  `groups.members(id:)`, `groups.remove(id:userID:)` for every roster member who is not the owner, was picked by an
  unsettled attempt and is no longer in the draft (people somebody else put in stay), then `repository.add` for the
  picked people missing from the roster (out before in, so a swap of many still fits). A failed aligning reaches
  the popup, puts the chat as it stands into Mine (`store.add`), answers `nil` (the sheet stays, nothing opens), and
  the next submit aligns again; a `.userNotFound` from its add reloads the picker like a create's
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:chat(for:sentBy:)]`,
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:aligned]`.
- Order after a landed create: `createdChat = chat`, `store.add(chat)`, then `onCreated(chat)`,
  so the chat is in Mine before it opens `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:submit]`.
- Add people: the picker's limit is the chat's free places, `max(0, maxMembers - memberCount)`, and its people are
  `repository.candidates(chatID: chat.id)`; `canSubmit = !isSubmitting && updatedChat == nil && !picker.pickedIDs.isEmpty`
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:AddGroupChatPeopleViewModel.init]`,
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:canSubmit]`.
- The add is single-flight and runs in `gate.run(_:settling:_:)`: one `TRY_AGAIN` repeat, a cancellation silent. A
  failure that leaves the outcome unknown (`.network`, `.groupChatUpdateFailed`) is read back through `LostAnswer`
  before any popup: the chat and its roster are refetched through `GroupRepository`, the fresh chat is adopted, and
  a roster holding every picked id means the add landed (`updatedChat` set, nothing reported)
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:submit]`,
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:landed]`,
  `[lily/Core/Networking/LostAnswer.swift:LostAnswer.settle(_:despite:intent:)]`.
- A refusal that says the sheet is stale, `.groupChatFull` or `.userNotFound` (the gate's `isExpected`, logged at
  warning), reaches the popup and the sheet then catches up: the chat is refetched and adopted and the picker
  reloaded; a failed refetch stays a warning, a cancelled one is silent
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:catchUp]`.
- `adopt(_:)` replaces the held chat, lowers the picker's limit to the fresh free places (`picker.limit(to:)`) and
  calls `onChange(fresh)`, so the screen behind follows every chat this sheet learns of
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:adopt]`.
- Rename: `issues` is `GroupChatDraft.nameIssues(of: name)`; `hasChanges` is `name.trimmed != chat.name`;
  `canSubmit = !isSubmitting && renamedChat == nil && hasChanges && issues.isEmpty`; the name sent is the trimmed
  one read before the request; one `TRY_AGAIN` repeat through the gate and no read-back, since repeating a rename is
  harmless `[lily/Features/GroupChats/ViewModels/RenameGroupChatViewModel.swift:canSubmit]`,
  `[lily/Features/GroupChats/ViewModels/RenameGroupChatViewModel.swift:submit]`.
- Info screen gating: `canAddPeople = access.canAddPeople && !chat.isFull` (every member while the chat has room),
  `canRename = access.canEdit` (the owner), `canLeave = access.canLeave` (a member), `canDelete = access.canDelete`
  (the owner), `canReport` and `showsMenu` are the detail's
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:canAddPeople]`,
  `[lily/Features/Groups/Models/GroupAccess.swift:GroupAccess.canAddPeople]`.
- `leave()` and `delete()` run the detail's write, then `endIfOut()`: when the detail `isGone` or the chat carries
  no membership, `hasEnded` is set and `rooms.endRoomLocally(chat.id, reason: "left or deleted on this device")`
  runs, once per instance. A refused write, or an answer the detail dropped for a previous caller, leaves the caller
  a member and ends nothing; a lost answer the detail's refetch found landed ends the room like an answered one
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:endIfOut]`,
  `[lily/Core/Realtime/Interfaces/RoomEnding.swift:RoomEnding]`.
- `refreshFromStore()` forwards to the detail, then sets `hasEnded` when `rooms.hasEndedLocally(chat.id)`: a chat
  the caller ended from a screen pushed over this one closes this one too; `accept(_:)` forwards to
  `detail.accept(_:)`, which shows the chat and writes Mine, unless the chat has ended (`hasEnded` or
  `detail.isGone`): a removal's answer that arrives after the delete landed must not put the chat back
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:refreshFromStore]`,
  `[lily/Features/Groups/ViewModels/GroupDetailViewModel.swift:GroupDetailViewModel.accept]`.
- The three `WriteGate`s are built with category `.groups`, `tryAgainDelay` (400 ms by default) and
  `report: { errorCenter.report($0) }`; the add-people gate and the new-chat sheet's align gate name
  `.groupChatFull` and `.userNotFound` expected refusals, logged at warning (the align gate since 2026-12-02)
  `[lily/Core/Networking/WriteGate.swift:WriteGate.run(_:settling:_:)]`,
  `[lily/Config/AppConfig.swift:AppConfig.API.tryAgainDelay]`.
- Main-actor isolated by the target's default; the `onCreated` and `onChange` callbacks are `@MainActor`.

## Side Effects

- Repository calls: `repository.candidates(chatID:)` on every picker load; `repository.create(draft)`, and
  `groups.group(id:)` for a lookup or after a reused id; while aligning `repository.rename`, `groups.members(id:)`,
  `repository.add`, `groups.remove(id:userID:)`; `repository.add(userIDs:to:)`, with `groups.group(id:)` and
  `groups.members(id:)` for a read-back and `groups.group(id:)` for a catch-up; `repository.rename(id:to:)`; the
  detail's `leave()` and `delete()` `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:aligned]`,
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:standing]`.
- Store and callbacks: `store.add(chat)` and `onCreated(chat)` after a create; `onChange(chat)` from the add-people
  and rename models (the info screen hands them `accept`, which writes Mine through the detail);
  `rooms.endRoomLocally(_:reason:)` once the caller is out
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:submit]`,
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:endIfOut]`.
- `errorCenter.report(error)` on a failed picker load and, through the gates and the create flow, on a kept write
  failure `[lily/Features/GroupChats/ViewModels/PeoplePicker.swift:load]`.
- Logging under `.groups`, ids and counts only: debug "Loaded <n> people for <purpose>" and error "Loading the
  people for <purpose> failed" (the purpose is "a new group chat" or "group chat <id>"); the create flow's lines
  with the noun "group chat" and the tail "(<n> members)"; info "Group chat <id> brought in line with its draft
  (<n> members)"; info "Group chat <id> took <n> more people (<m> members)"; warning "Could not refresh group chat
  <id> after a refused add"; info "Group chat <id> renamed"; the gates' "<what> failed" lines for "Aligning group
  chat <id> with its draft", "Adding <n> people to group chat <id>" and "Rename of group chat <id>"; `LostAnswer`'s
  read-back lines; and under `.cache` debug "Group chat create answer for a previous caller dropped"
  `[lily/Features/GroupChats/ViewModels/PeoplePicker.swift:load]`,
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:submit]`,
  `[lily/Core/Auth/Interfaces/IdentityProvider.swift:IdentityProvider.isStillCaller]`.
- No `Task {}` spawns and no timers of their own beyond the `tryAgainDelay` sleep inside `WriteGate` and
  `CreateFlow`; no `.errorPopup` mounts.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats/PeoplePickerTests.swift`, `NewGroupChatViewModelTests.swift`
  (the aligned create in `aDraftChangedAfterAnUnknownOutcomeIsBroughtInLineWithTheStoredChat` and
  `aFailedAligningKeepsTheSheetAndTheNextSubmitAlignsAgain`), `GroupChatSheetsViewModelTests.swift` (the add's
  read-back and catch-up, the rename), `GroupChatInfoViewModelTests.swift`).
