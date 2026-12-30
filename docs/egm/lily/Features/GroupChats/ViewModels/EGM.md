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
[Views](../Views/EGM.md). Invite links (2026-12-02) add two more: `GroupChatInviteLinkViewModel` (the link sheet of
the info screen: a link asked for once a session and kept in memory, copied, reset by the owner) and `JoinGroupChatViewModel` (the sheet a link
opens: the preview, then the join made by a tap). Neither is a `DraftSubmitting`; neither logs a link or a token.
Since 2026-12-11 (Phase 2) the link sheet's model keeps the moment its Copy button reads "Copied" in a
`MomentaryFlag` ([Concurrency](../../../Core/Concurrency/EGM.md)), the flag the coach share sheet's model
(`lily/Features/Coaches/ViewModels/CoachShareViewModel.swift`) holds too, for
`AppConfig.AssociatedLinks.copiedDuration`.

## Interface

- `@Observable final class PeoplePicker` `[lily/Features/GroupChats/ViewModels/PeoplePicker.swift:PeoplePicker]`;
  `init(limit: Int, purpose: String, errorCenter: ErrorCenter, logger: any Logging, fetch: @escaping () async throws -> [InviteCandidate])`;
  read-only `candidates`, `pickedIDs: [String]` (in the order picked), `isLoading`, `loadFailed`, `limit`; settable
  `query`; computed `visible`, `content: CandidateListContent`, `showsSearch`, `isFull`; `isPicked(_:)`,
  `canToggle(_:)`, `toggle(_:)`, `limit(to:)`, `load() async`.
- `@Observable final class NewGroupChatViewModel: DraftSubmitting`
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:NewGroupChatViewModel]`;
  `init(repository: any GroupChatRepository, groups: any GroupRepository, identity: any IdentityProvider, store: MyGroupsStore, errorCenter: ErrorCenter, logger: any Logging, clientID: String = UUID().uuidString.lowercased(), tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, startRoom: @escaping @MainActor (SportGroup) -> Void = { _ in }, onCreated: @escaping @MainActor (SportGroup) -> Void)`;
  settable `name`; `let picker: PeoplePicker`; read-only `isSubmitting`, `createdChat: SportGroup?`; computed
  `draft: GroupChatDraft`, `issues`, `canSubmit`, `status: Status`, `isDone` (`createdChat != nil`);
  `prepare() async`, `submit() async`; private `flow: CreateFlow<SportGroup>`, `gate: WriteGate`, `startRoom`
  (told of a chat the create itself answered, before it opens), `unsettled`,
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
- `@Observable final class GroupChatInviteLinkViewModel`
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:GroupChatInviteLinkViewModel]` (2026-12-02);
  `init(chat: SportGroup, repository: any GroupChatRepository, links: any InviteLinkKeeping, pasteboard: any Pasteboard, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, sleep: @escaping Sleep = systemSleep)`;
  read-only `link: URL?`, `isLoading`, `loadFailed`, `isResetting`, `justCopied` (since 2026-12-11 (Phase 2)
  computed, `copied.isRaised`; a stored flag until then); `let canReset: Bool`;
  `phase: LoadPhase` (2026-12-10; [Changes](../../../Core/Changes/EGM.md));
  `load() async`, `retry() async`, `reset() async`, `copy() async`; private `gate: WriteGate`, `copied: MomentaryFlag` (since
  2026-12-11 (Phase 2), built in `init` from `AppConfig.AssociatedLinks.copiedDuration` and the `sleep` given;
  until then the model kept `sleep` and a count of its copies, `copies`), `noteLoadFailure()`,
  `landed(_:replacing:despite:)`.
- `@Observable final class JoinGroupChatViewModel`
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:JoinGroupChatViewModel]` (2026-12-02);
  `init(link: GroupChatInviteLink, repository: any GroupChatRepository, identity: any IdentityProvider, store: MyGroupsStore, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, confirmSession: @escaping () async -> Void = {}, onJoined: @escaping @MainActor (SportGroup) -> Void)`;
  read-only `state: State`, `isJoining`, `joinedChat: SportGroup?`; computed `canJoin`; `load() async`,
  `join() async`; private `gate: WriteGate`, `isLoading`, `finish(with:)`, `show(_:)`, `markDead(on:)`,
  `landed(_:wasMember:despite:)`, `catchUp()`.
- `enum State: Equatable { loading, ready(GroupChatInvitePreview), dead, failed }`, with
  `phase: LoadPhase` (2026-12-10: the case without the chat it carries — `.loading` is `.waiting`, `.ready`
  `.arrived`, `.dead` `.gone`, `.failed` `.failed`)
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:JoinGroupChatViewModel.State]`.
- `GroupChatInfoViewModel.canShareInviteLink` (2026-12-02): `access.canAddPeople`, every member of the chat
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:canShareInviteLink]`.
- **2026-12-13.** `GroupChatInviteLinkViewModel.shareRequest: ShareRequest?`
  [`lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:GroupChatInviteLinkViewModel.shareRequest`]: the link for
  the system's share once one is held, `nil` before.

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
- An answer for a caller who signed out or changed meanwhile is dropped (`isStillCaller`): no `startRoom`, no
  `createdChat`, nothing in Mine, no `onCreated`
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:submit]`.
- Starting the room: `startRoom(chat)` runs for a chat the create itself answered (`Origin.answered`), and only
  when no earlier attempt's outcome stayed unknown (`unsettled.isEmpty`), so nothing can have been said in it yet
  and it may open without a first page to wait for. After an attempt whose outcome stayed unknown the answer may be
  that attempt's chat replayed, which somebody may have written in since; that chat, one read back under a reused
  id and one the lookup finds start no room and are loaded like any other
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:chat(for:sentBy:)]`.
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
- Order after a landed create: `startRoom(chat)` when it is due, `createdChat = chat`, `store.add(chat)`, then
  `onCreated(chat)`, so the chat is in Mine, its room started, before it opens
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:submit]`.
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
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:endIfOut]` (gone 2026-12-26: `closeIfOut` sets `hasEnded` alone and the detail ends the room, see the entry of that date),
  `[lily/Core/Realtime/Interfaces/RoomEnding.swift:RoomEnding]`.
- `refreshFromStore()` forwards to the detail, then sets `hasEnded` when `rooms.hasEndedLocally(chat.id)`: a chat
  the caller ended from a screen pushed over this one closes this one too; `accept(_:)` forwards to
  `detail.accept(_:)`, which shows the chat and writes Mine, unless the chat has ended (`hasEnded` or
  `detail.isGone`): a removal's answer that arrives after the delete landed must not put the chat back
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:refreshFromStore]` (gone 2026-12-26: `followStore()`, see the entry of that date),
  `[lily/Features/Groups/ViewModels/GroupDetailViewModel.swift:GroupDetailViewModel.accept]`.
- The three `WriteGate`s are built with category `.groups`, `tryAgainDelay` (400 ms by default) and
  `report: { errorCenter.report($0) }`; the add-people gate and the new-chat sheet's align gate name
  `.groupChatFull` and `.userNotFound` expected refusals, logged at warning (the align gate since 2026-12-02)
  `[lily/Core/Networking/WriteGate.swift:WriteGate.run(_:settling:_:)]`,
  `[lily/Config/AppConfig.swift:AppConfig.API.tryAgainDelay]`.
- Main-actor isolated by the target's default; the `startRoom`, `onCreated` and `onChange` callbacks are
  `@MainActor`.
- Link sheet: `canReset` is `chat.role == .owner`. The backend answers a new link at every ask and a chat holds
  only so many, so the sheet asks once a session: `init` takes the link the session holds for the chat
  (`InviteLinkKeeping.link(of:)`), which is on the first frame of a sheet that opens again, and `load()` is
  dropped while one is out and once a link is held. The backend ends links without a word to their holders
  (the owner's reset on another device, the chat's cap), so a link held as the sheet opened is asked about
  once an opening, by the first `load()`: `repository.previewInvite(token:)`, a read that makes no link.
  `AppError.inviteLinkNotFound` takes the link off the screen and out of the session's memory
  (`InviteLinkKeeping.forget`), unless a reset put another in its place meanwhile, and the same `load()` asks
  for one; any other answer, a failure of any other kind and a cancellation keep the link and show nothing
  (debug lines). A link the sheet was answered itself, a later `load()` and a link that is not the app's shape
  are not asked about
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:dropIfDead]`. The ask makes a link, so it runs in the gate (one
  `TRY_AGAIN` repeat, a cancellation silent), and its answer is kept (`InviteLinkKeeping.keep`). A failed ask
  keeps nothing, sets `loadFailed`, is logged (at warning for the route's used-up allowance, `.rateLimited`,
  else at error) and reaches the popup, the allowance in the popup's rate-limit words; the next `load()` clears
  the flag and asks again. While a reset is owed and the caller may reset (`canReset` and
  `InviteLinkKeeping.owesReset`), `init` sets `loadFailed`, so the sheet stands on its retry from its first
  frame, and `load()` does nothing: the opening asks for no link and writes nothing. `retry()` is the sheet's
  retry: the owed reset when one is, else `load()`
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:load]`,
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:retry]`,
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:hold]`. `phase` (2026-12-10) is
  `.arrived` once a link is held, else `.failed` while `loadFailed`, else `.waiting` (before the first read and
  through a retry), never `.gone`; a reset swaps the link under `.arrived`, so what the sheet keys by the phase
  stays put
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:phase]`.
- `reset()` needs `canReset`, a held link and no reset in flight; its answer is shown and kept. It runs in the
  gate like the ask, so a lost race for the chat's links (`TRY_AGAIN`) is repeated once and the repeat's answer
  is the link; lost twice it is a refusal. A refusal
  reaches the popup and keeps the link on screen and in the session's memory. A failure that leaves the outcome
  unknown (`.network`, `.inviteLinkUnavailable`) cannot be settled by asking for a link (that is always a new
  one), so the reset is made once more (with its own `TRY_AGAIN` repeat): two resets leave one live link as one
  does, the repeat's answer is shown and nothing is reported. When the repeat gives no answer or is refused,
  nothing says whether the link held still joins, nor whether the others were ended: `link` becomes `nil`,
  `loadFailed` is set so the sheet stands on its retry, the first failure reaches the popup, and the reset is
  owed (`InviteLinkKeeping.noteResetOwed`), unless the repeat's refusal is for good
  (`AppError.refusesInviteLinkResetForGood`: `.groupNotFound`, `.notAMember`, `.insufficientRole`), which only
  forgets the link. An owed reset is made by `retry()` (`resetOwed`): in the gate, `isResetting` throughout,
  its answer shown, kept and the debt ended; a failure reaches the popup and leaves the retry with the reset
  still owed, except a refusal for good, which ends the debt (`InviteLinkKeeping.settleReset`) so that the
  next retry asks. No link is asked for, by this sheet or the next opening, while the reset is owed: an ask
  ends no link
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:reset]`,
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:resetAgain]`,
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:resetOwed]`.
- `copy()` puts `link.absoluteString` on the pasteboard, sets `justCopied` and clears it after
  `AppConfig.AssociatedLinks.copiedDuration` (2 s; `AppConfig.InviteLinks.copiedDuration` until 2026-12-11
  (Phase 2), when the constant moved) unless a later copy started meanwhile; without a link it
  does nothing. Since 2026-12-11 (Phase 2) the moment is a `MomentaryFlag`'s: `copy()` ends in
  `await copied.raise()`, `justCopied` is the flag's `isRaised`, and the rule that an earlier copy's timer does not
  end a later one's confirmation is the flag's (until then the model counted its copies, `copies`). `copy()`
  returns when its own moment is over, and a cancelled one at once
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:copy]`,
  `[lily/Core/Concurrency/MomentaryFlag.swift:MomentaryFlag]`,
  `[lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks]`.
- Join sheet: `load()` is single-flight, joins the session check (`confirmSession`, the root's
  `SessionController.restore()`) and asks nothing with nobody signed in. `INVITE_LINK_NOT_FOUND` sets `.dead` and is
  logged at warning, never reported; any other failure sets `.failed`, is logged at error and reaches the popup, and
  the next `load()` goes back through `.loading`; an answer for a previous caller is dropped (`isStillCaller`)
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:load]`. `state.phase` (2026-12-10) names the
  case alone: two `.ready` states with different previews (the catch-up after a chat filled up, a lost answer
  read back) share `.arrived`, so the sheet's content keeps its identity
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:JoinGroupChatViewModel.State.phase]`.
- `canJoin` is `.ready`, not joining, not joined, and `!preview.isClosedToCaller`: a member opens a full chat, a
  newcomer to a full chat is offered nothing `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:canJoin]`.
- `join()` for someone already in the chat (`preview.isMember`) whose Mine holds `preview.chatId` sends nothing:
  the held chat is the answer, `joinedChat` is set and `onJoined` runs, so "Open chat" costs no gated,
  rate-limited write and cannot fail. When Mine does not hold it yet, the same `repository.join(token:)` fetches
  it (the backend answers a member the chat as it is), and a failure reaches the popup: the read-back is told the
  caller was a member before the request (`wasMember`), so "still a member" is never read as landed
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:join]`,
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:landed]`.
- `join()` is single-flight and runs `repository.join(token:)` in the gate (one `TRY_AGAIN` repeat). `.inviteLinkNotFound`
  turns the sheet `.dead` without a popup; `.groupChatFull` (the gate's `isExpected`, logged at warning) reaches the
  popup and the preview is read again (`catchUp`), so the sheet says the chat is full; an unknown outcome
  (`.network`, `.inviteLinkUnavailable`) reads the preview back through `LostAnswer`: it is shown, and for a caller
  who was not in the chat before, `isMember` means the join landed, leaving the sheet on Open chat with no popup.
  On an answer: dropped for a previous caller (nothing in Mine, nothing opens); else `store.add(chat)` runs, then
  `joinedChat` is set and `onJoined(chat)` runs. `isJoining` is true for exactly the request, which is what the
  sheet's Close and swipe are off for
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:join]`,
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:catchUp]`.
- Neither model logs the link, the token or a chat's name: the lines name the chat id, and a dead link's line names
  nothing `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:markDead]`.
- **2026-12-13.** `shareRequest` is `link.map { ShareRequest(link: $0, subject: "the invite link of group
  chat \(chatID)") }`: the subject names the chat by its id and never the link, which is a secret, so the
  line the share presenter logs discloses no token. The link it carries is the one the sheet shows and
  copies, on the site's host [`lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:GroupChatInviteLinkViewModel.shareRequest`].
- 2026-12-26. `GroupChatInfoViewModel.followStore()` (async) replaces `refreshFromStore()`: it awaits
  `detail.followStore()` and then asks `rooms.hasEndedLocally`. Ending the room is the detail's
  (`GroupDetailViewModel.endRoomIfOut`); `leave()` and `delete()` here only set `hasEnded`
  [`lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:GroupChatInfoViewModel`].
- **2026-12-26.** `NewGroupChatViewModel` and `AddGroupChatPeopleViewModel` align their lists on
  `.overtaken(.personOutOfReach)` where they did on `.userNotFound`.

## Side Effects

- Repository calls: `repository.candidates(chatID:)` on every picker load; `repository.create(draft)`, and
  `groups.group(id:)` for a lookup or after a reused id; while aligning `repository.rename`, `groups.members(id:)`,
  `repository.add`, `groups.remove(id:userID:)`; `repository.add(userIDs:to:)`, with `groups.group(id:)` and
  `groups.members(id:)` for a read-back and `groups.group(id:)` for a catch-up; `repository.rename(id:to:)`; the
  detail's `leave()` and `delete()` `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:aligned]`,
  `[lily/Features/GroupChats/ViewModels/AddGroupChatPeopleViewModel.swift:standing]`.
- Store and callbacks: `startRoom(chat)` (an answered create with nothing unsettled; the composition root hands in
  `ChatHistoryCache.startEmpty`), `store.add(chat)` and `onCreated(chat)` after a create; `onChange(chat)` from the
  add-people
  and rename models (the info screen hands them `accept`, which writes Mine through the detail);
  `rooms.endRoomLocally(_:reason:)` once the caller is out
  `[lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:submit]`,
  `[lily/Features/GroupChats/ViewModels/GroupChatInfoViewModel.swift:endIfOut]` (gone 2026-12-26: the info model ends no room, the detail does, see the entry of that date).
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
- Invite links: `repository.inviteLink(chatID:)` on a load while the session holds no link of the chat,
  `repository.resetInviteLink(chatID:)` on a reset, once more after a lost answer and on every retry of an
  owed reset, the session's `InviteLinkKeeping` written with every answer and, after an unsettled reset,
  emptied of the chat's link and told the reset is owed,
  `pasteboard.copy(_:)`, one `sleep` per copy (slept by the model's
  `MomentaryFlag` since 2026-12-11 (Phase 2));
  `repository.previewInvite(token:)` on a load, a read-back and a catch-up, and once by the link sheet that
  opens on a held link, `repository.join(token:)`,
  `store.add(chat)` and `onJoined(chat)` after a join. Logging under `.groups`: debug "Invite link of group chat
  <id> answered" and "... copied", debug "Invite link of group chat <id> held from an earlier opening still
  joins" and "... could not be checked and is kept: <error>", info "Invite link of group chat <id> held from an
  earlier opening joins no longer: asking for another", info "Invite link of group chat <id> reset" and "... reset by the repeat",
  info "Resetting the invite link of group chat <id>: the answer was lost, resetting once more", warning "Invite
  link of group chat <id> is held no longer: its reset's answer was lost and the repeat failed (<error>); the
  reset is owed" (or "is off"), info "Invite link of group chat <id> reset: the reset owed is settled" and
  "The reset owed for group chat <id> is off: this person resets nothing there"; the
  gate's "<what> failed" lines for "Asking for an invite link of group chat <id>", "Resetting the invite link of
  group chat <id>", "Resetting the invite link of group chat <id>, as owed" and "Joining group chat <id> by invite link"; debug "Invite link leads to group chat <id> (<n> members)", warning "An invite link no
  longer works", error "Reading an invite link failed", info "Group chat <id> entered by invite link (<n>
  members)" and "Group chat <id> opened from its invite link; the caller is in it already", warning "Could not
  refresh an invite link's chat after a refused join"; the gate's line for someone already in reads "Fetching group
  chat <id> by invite link"; under `.cache` debug "Invite
  link preview for a previous caller dropped" and "Group chat join answer for a previous caller dropped"
  `[lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:reset]`,
  `[lily/Features/GroupChats/ViewModels/JoinGroupChatViewModel.swift:join]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats/PeoplePickerTests.swift`, `NewGroupChatViewModelTests.swift`
  (`startRoom` in `submitCreatesTheChatPutsItInMineAndHandsItOn`,
  `aLostAnswerWhoseChatLandedOpensItWithoutAPopup` and `aCreateAnsweredAfterAnUnknownOutcomeStartsNoEmptyRoom`),
  `NewGroupChatViewModelTests+Aligning.swift`
  (the aligned create in `aDraftChangedAfterAnUnknownOutcomeIsBroughtInLineWithTheStoredChat` and
  `aFailedAligningKeepsTheSheetAndTheNextSubmitAlignsAgain`), `GroupChatSheetsViewModelTests.swift` (the add's
  read-back and catch-up, the rename), `GroupChatInfoViewModelTests.swift`).
- Invite links: `lilyTests/GroupChats/GroupChatInviteLinkViewModelTests.swift` (`theLinkIsAskedForOnceForTheChat`,
  `onlyTheOwnerResets`, `aRefusedResetReachesThePopupAndKeepsTheLink`) and `+Kept.swift`
  (`theAnsweredLinkIsShownAgainWithoutAnotherAsk`, `theLinksGoWhenTheSessionChangesHands`,
  `aFailedAskKeepsNothing`, `anAskOverItsAllowanceIsSaidByThePopup` (with the wait the refusal names and
  without), `anAskThatLosesTheRaceTwiceLeavesTheRetry`, `aLostRaceOnTheResetIsRepeatedOnce`,
  `aResetThatLosesTheRaceTwiceKeepsTheLinkUnderThePopup`, `aResetWhoseAnswerWasLostIsMadeOnceMore`,
  `theRepeatedResetRepeatsALostRace`), `+OwedReset.swift` (`aResetThatWentUnansweredIsOwedAndTheRetryMakesIt`,
  `anOwedResetThatFailsAgainStaysOwed`, `aSheetOpenedAgainWithTheResetOwedStandsOnItsRetry`,
  `aResetRefusedForGoodIsOwedNoLonger`, `theDebtIsTheOwnersAndTheSessions`), `+HeldLink.swift` (the check
  of a held link: `aHeldLinkThatStillJoinsIsCheckedOnceAnOpeningAndKept`, `aLinkAnsweredInThisOpeningIsNotChecked`,
  `aHeldLinkThatDiedIsForgottenAndAnotherAskedFor`, `aDeadLinkWhoseReplacementFailsLeavesTheRetry`,
  `aCheckThatCouldNotBeMadeKeepsTheLinkAndSaysNothing`, `aCheckCutShortByTheSheetKeepsTheLink`,
  `aCheckAnsweredAfterAResetLeavesTheResetsLinkAlone`) and, over the mock backend,
  `InviteLinkSheetOverMockTests.swift` (a link the owner's other phone reset and one the chat's cap ended are
  replaced when the sheet opens again; one that still joins is shown again and none is spent; a reset tapped
  offline is made by the retry, in the same sheet and in one opened again, leaving the mock one link and the
  earlier ones dead: `aResetTappedOfflineIsMadeByTheRetry`),
  `copyPutsTheLinkOnThePasteboardAndConfirmsInPlace` (the one sleep asked for is
  `AppConfig.AssociatedLinks.copiedDuration` since 2026-12-11 (Phase 2)),
  `anEarlierCopysTimerDoesNotEndALaterOnesConfirmation`, `thereIsNothingToCopyBeforeTheLinkIsRead`, and,
  2026-12-10, `thePhaseNamesWhatTheSheetShowsNotTheLink`; the flag itself is
  `lilyTests/Concurrency/MomentaryFlagTests.swift`),
  `JoinGroupChatViewModelTests.swift` (every state, `thePhaseNamesTheStateWithoutTheChatItCarries` (2026-12-10),
  `aChatThatFilledUpReachesThePopupAndTheSheetCatchesUp`, `aLinkResetBeforeTheTapTurnsTheSheetDead`,
  `aJoinAnswerForAPreviousCallerIsDropped`, `theSheetIsHeldForAsLongAsAJoinIsOut`),
  `JoinGroupChatViewModelTests+Members.swift` (`someoneAlreadyInOpensTheChatFromMineWithoutARequest`,
  `someoneAlreadyInWhoseChatMineDoesNotHoldFetchesIt`, `aFailedFetchForSomeoneAlreadyInReachesThePopup`) and
  `InviteLinkSecrecyTests.swift` (no log line of either model carries a token or a link).
- **2026-12-13.** `lilyTests/GroupChats/InviteLinkShareRequestTests.swift`: `theSheetSharesTheLinkItHolds`,
  `sharingTheLinkLogsTheChatAndNeverTheLink`.
- **2026-12-26** (compiled, not run). `NewGroupChatViewModelTests` (+`Aligning`), `GroupChatSheetsViewModelTests`
  (adapted).

### The follow-up after the merge, 2026-12-26 (part 11)

- `AppError.leavesInviteLinkOutcomeUnknown` (`.network` or `.inviteLinkUnavailable`) is the one test of both link
  view models: the join's hands it to `LostAnswer`, the link sheet's repeats its reset on it
  [`lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:AppError.leavesInviteLinkOutcomeUnknown`].
- `GroupChatInviteLinkViewModel.copy()` copies through `Pasteboard.copy(secret:for:)` with
  `AppConfig.InviteLinks.copyLifetime`: the link stays on this device and leaves the clipboard after ten minutes
  [`lily/Features/GroupChats/ViewModels/GroupChatInviteLinkViewModel.swift:GroupChatInviteLinkViewModel.copy`].
- Log line: `NewGroupChatViewModel`'s create logs `.groupChatLimit` and `.overtaken(.personOutOfReach)` at
  warning (`isExpected`), a fault at error as before
  [`lily/Features/GroupChats/ViewModels/NewGroupChatViewModel.swift:NewGroupChatViewModel`]. Tests (unrun):
  `lilyTests/GroupChats/NewGroupChatViewModelTests+Logging.swift` (3).
