# Chat ViewModels

Source: `lily/Features/Chat/ViewModels/`

## Overview

Two `@Observable final class`es under the app target's default `@MainActor` isolation, each split into `+Area`
extension files. `ChatViewModel` is one open chat room: the room's messages live in the shared `ChatHistoryCache`
(`lily/Features/Chat/Interfaces/ChatHistoryCache.swift`, which the realtime controller writes too) and its unsent
messages in the shared `ChatOutbox` (`../State/EGM.md`); the view model owns only what is local to the screen: the
draft, the attachments being composed, the roster, the read marker, the system rows' content, history paging and
the live subscription. `AttachmentComposerModel` is the pictures, videos and files picked for the message being
composed, each going from preparing to uploading to uploaded or failed on its own task. The screens in
`../Views/EGM.md` read both; every dependency is a protocol or a service type injected through `init`.

Since 2026-12-12 (Phase 4, session packs) a `pack_update` row that arrives live in the open conversation is
news for the coaches' lists and the packs, as a session's rows are: `ChatViewModel.handle` records it through
the system rows' links, which now ask `MessageKind.isCoachingNote`. No signature changed in this directory;
`ChatViewModel+Live.swift` changed in a comment alone. The record is `docs/notes/chat.md`, 2026-12-12.

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/chat.md`, the entry of that date) a tapped
system row asks `ChatViewModel.destination(for:heldBy:)`: the page behind the row is fetched first, and it is handed
on only for the caller who tapped, while they still look at the chat they tapped in (`PlaceKeeping`,
`lily/Core/Navigation/Interfaces`). Before, the page was pushed whenever the fetch answered: over the list for a
caller who had gone back, and onto the stack for whoever signed in next when the session had ended meanwhile.
`ChatViewModel+Events.swift` alone changed.

## Interface

- `[lily/Features/Chat/ViewModels/ChatViewModel.swift:ChatViewModel.init]` takes `group: SportGroup`,
  `repository: any ChatRepository`, `groups: any GroupRepository`, `links: SystemRowLinks`, `pasteboard: any
  Pasteboard`, `cache: any ChatHistoryCache`, `realtime: RealtimeSessionController`, `catchUp: ChatCatchUp`,
  `unread: UnreadCenter`, `me: MeStore`, `blocks: BlockListStore`, `attachments: AttachmentComposerModel`,
  `attachmentLoader: AttachmentLoader`, `identity: any IdentityProvider`, `errorCenter: ErrorCenter`,
  `outbox: ChatOutbox`, `recorder: any InteractionRecorder`, `logger: any Logging`,
  `now`, `sleep`, `tryAgainDelay = AppConfig.API.tryAgainDelay`; builds `SystemRowContent` and `ReadMarkerFlusher`.
- `[ChatViewModel.swift:ChatViewModel]` Observed state: `group`, `draft: MessageDraft`, `attachments`,
  `private(set) members: [GroupMember]`, `isLoadingHistory`, `historyLoadsFinished`, `hasLoadedHistory`,
  `historyLoadFailed`, `olderPageTask: Task<Bool, Never>?`, `cooldownUntil: Date?`, `isGone`, `liveTask`,
  `let openRoomHold: UUID` (this screen's hold on the open room),
  `subscribedEpoch`, `hasRecordedOpen`, `seenInMine: RoomStanding?` (2026-12-01: what Mine said of the room when
  this screen last looked). Derived: `room: ChatRoomState` (the cache's or an empty stub),
  `pending: [PendingMessage]` (get and set on the outbox), `blockedUserIDs`, `rows: [ChatRow]` (through an
  `@ObservationIgnored` `ChatTimeline.Memo`, rebuilt only when the inputs change; the inputs are still read on every
  access, so the observations that re-run a body are unchanged, 2026-11-13), `hasOlder`, `isCoolingDown`,
  `cooldownSeconds: Int?`, `canSend`.
- `[ChatViewModel.swift:ChatViewModel]` Lifecycle: `appear() async`, `cancel() async`,
  `sceneDidEnterBackground() async`, `noteRead()`, `mutateRoom(_ change:) -> ChatRoomState?`,
  `report(_ error:, during step:)`.
- `[ChatViewModel+History.swift:ChatViewModel]` `loadHistory() async`, `isAwaitingHistory`, `holdsHistory`,
  `isLoadingOlder`, `oldestID`, `loadOlder() async -> Bool`, `adoptEpoch(_:) async`.
- `[ChatViewModel+Send.swift:ChatViewModel]` `send() async`, `retry(_ message: PendingMessage) async`,
  `discard(_:)`, `delete(_ message: ChatMessage) async`, `updatePending(_ clientMessageID:, _ change:)`,
  `perform(_ draft: MessageDraft) async`.
- `[ChatViewModel+Live.swift:ChatViewModel]` `startLive()`, `handle(_ envelope: RealtimeEnvelope) async`.
- `[ChatViewModel+Resume.swift:ChatViewModel]` (2026-12-01) `resumeFromMine() -> Bool`, the first step of
  `appear()`. Same file: `[ChatViewModel+Resume.swift:RoomStanding]` `nonisolated struct RoomStanding: Equatable,
  Sendable` (`name`, `memberCount`, `channelEpoch`; `init(_ group: SportGroup)`): what of a room another screen can
  change while it covers the chat.
- `[ChatViewModel+Attachments.swift:ChatViewModel]` `attachmentsEnabled` (from `MeStore`), `outgoingDraft`,
  `confirmPending(clientMessageID:with:) async`.
- `[ChatViewModel+Conversation.swift:ChatViewModel]`
  `subtitle: String?`, `profile(of row: MessageRow) -> UserProfileDestination`.
- `[ChatViewModel+Events.swift:ChatViewModel]` `systemText(for:)`, `loadLinkedContent(for:) async`,
  `destination(for:) async -> SystemRowDestination?`, since 2026-12-18, the fixes before the merge,
  `destination(for:heldBy:) async -> SystemRowDestination?`, which a tap asks (the entry of that date), `copy(_:)`,
  `canDelete(_:) -> Bool`.
- `[ChatViewModel+Moderation.swift:ChatViewModel]` `block(senderOf:) async`. A message itself is not reported.
- `[ChatViewModel+Pins.swift:ChatViewModel]` `pins: [PinnedMessage]`, `canChangePins`, `canPin(_:)`,
  `pinning(of:) -> MessageMenuItems.Pinning`, `isPinned(_:)`, `pin(_:) async`, `unpin(_ messageID:) async`.
- `[ChatViewModel+Polls.swift:ChatViewModel]` `canCreatePolls`, `sendPoll(_ poll: PollDraft) async`,
  `vote(in:for optionIDs:) async`, `retractVote(in:) async`, `canRetractVote(in:)`,
  `voters(of:) async -> PollVoters?`.
- `[ChatViewModel+Reply.swift:ChatViewModel]` `replyTarget: ReplyQuote?`, `canReply(to:)`,
  `startReply(to row: MessageRow)`, `cancelReply()`, `quoteIsDeleted(_:)`, `revealQuoted(id:) async -> Bool`,
  `dropReply(from clientMessageID:)`.
- `[ChatViewModel.swift:AppError]` extension: `leavesSendOutcomeUnknown`, `leavesVoteOutcomeUnknown`,
  `leavesPinOutcomeUnknown`, `endsRoomAccess`, `isChatRefusal`, `static chatLogLevel(for:) -> LogLevel`.
- `[lily/Features/Chat/ViewModels/AttachmentComposerModel.swift:AttachmentComposerModel.init]` takes `groupID`,
  `caps: AttachmentCaps`, `repository: any ChatRepository`, `uploader: any AttachmentUploader`, `preparer: any
  MediaPreparer`, `cache: any AttachmentCache`, `errorCenter: ErrorCenter`, `logger`,
  `maxPerMessage = AppConfig.Chat.Attachments.maxPerMessage`,
  `maxConcurrentUploads = AppConfig.Chat.Attachments.maxConcurrentUploads` (a `SlotGate`).
- `[AttachmentComposerModel.swift:AttachmentComposerModel]` `private(set) drafts: [AttachmentDraft]`,
  `private maxPerMessage`, `private tasks`; `isEmpty`, `isFull`, `remainingSlots`, `isBusy` (the send reads
  `MessageDraft.uploadedRefs`; the model keeps no `refs` of its own);
  `add(_ source: MediaSource) -> AttachmentDraft?`, `remove(_:)`, `retry(_:)`, `reset()`,
  `seedCache(_ sent:, with stored: [Attachment]) async`; pipeline writes `holds(_:)`, `replace(_:with:) -> Bool`,
  `setState(of:to:)`, `dropRefused(_:_:)`, `finishUpload(_:ref:)`, `failUpload(_:_:)`.
- `[AttachmentComposerModel+Picking.swift:AttachmentComposerModel]` `picksWithoutPicker`,
  `add(pickerItems: [PhotosPickerItem]) async`, `add(cameraImage: UIImage)`, `add(imageData:)`, `add(videoAt:)`,
  `add(fileAt:)`, `add(fileURLs:)`, `addPhotoWithoutPicker()`, `addVideoWithoutPicker()`,
  `addFileWithoutPicker()`, `noteFileImportFailure(_:)`.
- `[AttachmentComposerModel+Upload.swift:AttachmentComposerModel.AttachmentWork]` struct holding the collaborators
  and `weak var owner`; `prepareAndUpload(from: MediaSource) async`, `upload(_ draft:) async`;
  `makeWork(for id:) -> AttachmentWork`.
- `[ChatViewModel+Events.swift:ChatViewModel.destination(for:heldBy:)]` (2026-12-18, the fixes before the merge) `func
  destination(for message: ChatMessage, heldBy places: any PlaceKeeping) async -> SystemRowDestination?`: where a
  tapped row leads, `nil` when it leads nowhere, when the fetch failed (which `destination(for:)` reported) or when
  the caller has moved on. `destination(for:)` stays, as what it runs on
  [`lily/Core/Navigation/Interfaces/PlaceKeeping.swift`:`PlaceKeeping`].
- **2026-12-23, a send whose uploads are gone.** `ChatViewModel.perform(_:mayUploadAgain:)` (default `true`),
  `pendingMessage(_:) -> PendingMessage?`
  [`lily/Features/Chat/ViewModels/ChatViewModel+Send.swift:ChatViewModel.perform`, `ChatViewModel.pendingMessage`];
  `uploadAgainAndSend(_ clientMessageID: String) async`
  [`lily/Features/Chat/ViewModels/ChatViewModel+UploadAgain.swift:ChatViewModel.uploadAgainAndSend`];
  `AttachmentComposerModel.uploadAgain(_:while:) async throws -> [AttachmentDraft]`
  [`lily/Features/Chat/ViewModels/AttachmentComposerModel+UploadAgain.swift:AttachmentComposerModel.uploadAgain`].

- **2026-12-24.** `AttachmentComposerModel.uploadAgain(_:while:progress:)` (replaces `uploadAgain(_:while:)`)
  [`lily/Features/Chat/ViewModels/AttachmentComposerModel+UploadAgain.swift:AttachmentComposerModel.uploadAgain`];
  `ChatViewModel.stopUploadingAgain(_:)` [`lily/Features/Chat/ViewModels/ChatViewModel+UploadAgain.swift:ChatViewModel.stopUploadingAgain`].

- **2026-12-24, the last polish.** `ChatViewModel.sleep: Sleep` (the init's `sleep`); `var landedBubbleIDs: [String]`;
  `func retireLandedBubbles() async`; `func landedMessage(for clientMessageID: String) -> ChatMessage?` (internal
  for the send's file)
  [`lily/Features/Chat/ViewModels/ChatViewModel.swift:ChatViewModel.sleep`,
  `lily/Features/Chat/ViewModels/ChatViewModel+Attachments.swift:ChatViewModel.retireLandedBubbles`,
  `lily/Features/Chat/ViewModels/ChatViewModel+Attachments.swift:ChatViewModel.landedMessage`].
- Since 2026-12-26: `ChatViewModel.isInBackground`, `isOnScreen`, `sceneDidBecomeActive()`
  [`lily/Features/Chat/ViewModels/ChatViewModel.swift:ChatViewModel`].

## Invariants

- `[ChatViewModel.swift:ChatViewModel.room]` The cache is the truth: reads go through `cache.room(for:)`, writes
  through `mutateRoom`, which answers `nil` when the room is not cached so a late answer never re-creates a room
  dropped meanwhile (`ChatCatchUp.loadNewest` caches the stub). `pending` is a view on the `ChatOutbox`, never a copy.
- `[ChatViewModel.swift:ChatViewModel.appear]` Order: `resumeFromMine()` (2026-12-01; `false` returns at once,
  nothing recorded, subscribed or requested), record the open once, `setOpenRoom` and `ensureSubscribed`,
  `loadHistory()`, then only if neither `Task.isCancelled` nor `isGone`: `startLive()`, `readMarker.opened()`,
  the roster. `cancel()` ends the live task, cancels the older page in flight, closes the open room through
  `RealtimeSessionController.closeRoom` (only while it is still this screen's, by `openRoomHold`) and flushes the marker; it never
  compacts, the controller does once another room opens.
- `[ChatViewModel+Resume.swift:ChatViewModel.resumeFromMine]` Coming back on screen after another screen covered
  this one (the room's info, a profile), when the live task was not listening: a room the caller ended on this
  device meanwhile (`realtime.hasEndedLocally(group.id)`) sets `isGone` and answers `false`, so the screen leaves
  without asking the backend for a room that is no longer theirs. Otherwise Mine's copy
  (`realtime.roomInMine(group.id)`) replaces `group` only when this screen has looked before (`seenInMine` set) and
  its `RoomStanding` (name, member count, epoch) differs from the one seen then; a copy that only moved with a
  message is left alone, since this screen's own count may be the fresher one; `seenInMine` is then set to the
  current standing (`nil` when Mine does not hold the room), so the first appearance adopts nothing. A live
  `member_joined`, `member_left` or `group_updated` this screen handles sets `seenInMine` to Mine's standing at that
  moment (`noteMineSeen()`), so an older Mine never replaces the live count on the way back.
- `[ChatViewModel+Resume.swift:ChatViewModel.closesAsEndedLocally]` True, with `isGone` set and an info line, when
  `realtime.hasEndedLocally(group.id)`. Asked by `resumeFromMine()`, again by `appear()` once the page is in, and by
  `report(_:during:)` before anything is shown: a leave confirmed on the info screen may answer while this screen
  is already loading, with no live task to hear it, and neither the page's refusal nor an open chat on a dropped
  room may follow.
- `[ChatViewModel+History.swift:ChatViewModel.adoptEpoch]` `subscribedEpoch` only grows (`guard epoch >
  subscribedEpoch`); a newer epoch moves the controller, resubscribes and catches up once, and re-registers the open
  room at the new epoch only while the live task runs and the open room is still this screen's
  (`realtime.isOpenRoom(_:heldBy:)`; an iPad switch where the next room registered first keeps that room open).
- `[ChatViewModel+History.swift:ChatViewModel.loadHistory]` A cached room (`room.hasHistory`) catches up from the
  watermark, else the newest page is loaded; `historyLoadFailed` is set only when the error is not a cancellation
  and does not end room access. `isAwaitingHistory` is false for a room the cache holds (`room.hasHistory`),
  whatever it holds and while its catch-up runs too, since a catch-up only adds to it: a chat made a moment ago
  opens on its empty state, not on a wait; for any other room it is `isLoadingHistory || (!hasLoadedHistory &&
  !historyLoadFailed)`. `[ChatViewModel+History.swift:ChatViewModel.holdsHistory]` is `room.hasHistory ||
  hasLoadedHistory`: the cache held the history or a load brought it.
- `[ChatViewModel+History.swift:ChatViewModel.loadOlder]` One older page in flight at a time: answers `false` while
  `olderPageTask` is set, `hasOlder` is false or the caller is cancelled; the slot is released inside the task, and a
  page cancelled by `cancel()` reports nothing (`report` is quiet for cancellations).
- `[ChatViewModel.swift:ChatViewModel.canSend]` `outgoingDraft.isValid && !attachments.isBusy && !isCoolingDown &&
  !isGone`. `[ChatViewModel+Send.swift:ChatViewModel.send]` is optimistic: the bubble is appended and the draft and
  composer reset before the request; the client id is kept through every retry. `retry` finds the bubble by
  `clientMessageID`, requires `hasFailed` and no cooldown.
- `[ChatViewModel+Send.swift:ChatViewModel.perform]` Writes repeat one `TRY_AGAIN` through
  `LostRace.attemptTwice(delay: tryAgainDelay)` (send, pins, vote). An unknown outcome (`.network`,
  `.messageSendFailed`) catches up before the bubble is marked failed, and only the caller's own row under the
  bubble's client id (`landedMessage(for:)`) settles it: another member's row under that id is theirs, since a
  client id is deduplicated per sender; a 429 sets `cooldownUntil` from `retryAfter`
  or `AppConfig.Chat.rateLimitCooldownFallback`; `.replyTargetNotFound` drops the quote from the failed bubble.
- `[ChatViewModel+Send.swift:ChatViewModel.delete]` The tombstone is written first; a failure restores the message
  unless the backend answered `.messageNotFound`.
- `[ChatViewModel.swift:ChatViewModel.report]` Cancellation is silent; `.notAMember` and `.groupNotFound`
  (`endsRoomAccess`) remove the group locally and set `isGone`; refusals in `isChatRefusal` log at warning, faults at
  error; everything but cancellation reaches `ErrorCenter.report`. `.contentRejected` is no refusal a room
  expects: nothing judges what a message says
  [`lily/Features/Chat/ViewModels/ChatViewModel.swift:AppError.isChatRefusal`].
- `[ChatViewModel+Live.swift:ChatViewModel.handle]` An own live echo (`clientMessageId` and sent by the current
  user) confirms the pending bubble; `memberLeft` naming the caller or `groupDeleted` sets `isGone`;
  `tournamentChanged`, `matchUpdated`, `messageDeleted`, `membershipChanged`, `inboxItem`, `unknown` change nothing
  here.
- `[ChatViewModel+Live.swift:ChatViewModel.handle]` (2026-12-12, Phase 4) Every `.message` that arrives for the
  open room is handed to `systemRows.recordChange(for: message.kind)`, whoever sent it, and what that records
  is the kind's (`../Models/EGM.md`, `SystemRowLinks.recordChange(for:)`): since Phase 4 one coaches change for a
  `pack_update` row as for a session's two kinds (`MessageKind.isCoachingNote`), whatever the row's event, one
  this build cannot name included, so My sessions, the Coaching pane and the packs behind the conversation read
  again; nothing for words. The view model's code did not change for it. Each row counts once: the realtime
  controller records a coaching row only for a room that is not open
  ([`../../../Core/Realtime/EGM.md`](../../../Core/Realtime/EGM.md), `applyMessage`), and leaves the open
  room's rows to this handler.
- `[ChatViewModel+Events.swift:ChatViewModel.canDelete]` `ChatMessage.isLiveMemberMessage` (not deleted, not
  system; the one predicate the three share) and the sender or `GroupAccess.canEdit`.
  `[ChatViewModel+Pins.swift:ChatViewModel.canPin]` `isLiveMemberMessage` and `GroupAccess.canPin(in:)`; `pins`
  leaves out messages the room marks deleted. `[ChatViewModel+Reply.swift:ChatViewModel.canReply]`
  `isLiveMemberMessage`.
- `[ChatViewModel+Pins.swift:ChatViewModel.changePins]` A pin or unpin answered applies the answer's pins and adopts
  its epoch; a pin then catches up once for the backend's note. A `.network` or `.pinFailed`
  (`leavesPinOutcomeUnknown`) is read back through `LostAnswer` with one `catchUp.catchUp(groupID:)` (every page
  carries `pins`): the room the catch-up answered showing `wanted` for the id in its `pins` means landed and nothing
  is reported; a catch-up answering `nil` (the room left the cache meanwhile) is unresolved, never judged on `room`'s
  empty stub; otherwise the failure reaches `report`. A refusal catches up nothing.
- `[ChatViewModel+Polls.swift:ChatViewModel.vote]` Optimistic `applyPoll(before.voting(optionIDs))`. A failure whose
  outcome is unknown (`leavesVoteOutcomeUnknown`) is read back through `LostAnswer` with
  `repository.polls(groupID:messageIDs:)`: the state the backend names replaces the shown poll whatever it says, and
  `myVotes` equal to the choice means landed (no popup); `before` returns only when the settlement is `.unresolved` (a
  refusal, a failed refresh, no state named). `retractVote` is a vote for `[]`.
- `[ChatViewModel+Reply.swift:ChatViewModel.revealQuoted]` Loads at most `AppConfig.Chat.maxReplyLookupPages`
  older pages; an in-flight `olderPageTask` is awaited and not counted, and ends the lookup when it was cancelled
  (the screen left); "before the history" is `id < oldestID`.
- `[ChatViewModel+Attachments.swift:ChatViewModel.confirmPending]` The bubble's files are seeded into the cache
  under the stored ids before the bubble is removed.
- `[AttachmentComposerModel.swift:AttachmentComposerModel.add]` Refused when `isFull` (`drafts.count >=
  maxPerMessage`); pickers take `prefix(remainingSlots)`. `isBusy` is any draft `isInFlight`. `retry` requires
  `hasFailed` and `holds(id)`, marks the slot `.uploading(0)` and hands the draft as received to the upload.
- `[AttachmentComposerModel.swift:AttachmentComposerModel.seedCache]` Each stored id is claimed in `seeded` before
  the first await, so the answer and the live echo settling the same message copy and delete once.
- `[AttachmentComposerModel+Upload.swift:AttachmentWork]` Holds the owner weakly; the owner is resolved only for
  state writes; a slot removed meanwhile is left alone and an owner that is gone deletes the prepared files;
  cancellation is silent. Order: `slots.acquire()`, `holds` check, `repository.requestUpload` ticket,
  `uploader.upload` with progress, `finishUpload`. `source.ownedFile` is removed after the preparer, whatever the
  outcome.
- `[AttachmentComposerModel.swift:AttachmentComposerModel.deinit]` Cancels every task and deletes every draft's
  files; `reset()` empties `drafts` before a send, so a sent message's files are never deleted here.
  `failUpload` re-raises `.attachmentTooLarge` with this room's `caps`.
- `[ChatViewModel+Events.swift:ChatViewModel.destination(for:heldBy:)]` (2026-12-18, the fixes before the merge) The
  place is taken before the fetch (`places.stand()`) and held against what stands after it
  (`places.stillStands(_:orDrop:)`, naming "The page behind system row <message id>"): the same caller in the same
  session, on the same tab and stack. A destination that answers after the caller went back to the list, chose another
  tab or ended their session is not handed on, so nothing is pushed over the list and nothing waits on the stack for
  whoever signs in next. The check stands after the fetch alone: a game that is gone or unreachable still reaches the
  popup from `destination(for:)`, whoever looks at the screen by then.
- **2026-12-23.** A send refused with `.attachmentNotFound` while `mayUploadAgain` uploads the bubble's files
  again and sends once more under the same `clientMessageID` with `mayUploadAgain: false`; refused again, the
  bubble fails with `attachmentLoss == .uploads` and the error is reported: one upload per tap, no loop.
  `retry(_:)` acts only on a bubble that `canRetry`, and goes through `uploadAgainAndSend` first when it
  `needsUpload` [`lily/Features/Chat/ViewModels/ChatViewModel+Send.swift:ChatViewModel.retry`].
  `uploadAgainAndSend` looks the bubble up before the upload, before each ticket (the `while` closure) and
  before the send; once it is gone nothing more is sent and nothing reported. A failed upload leaves
  `.uploads`; `AppError.attachmentFilesGone` leaves `.files`, which no tap retries
  [`lily/Features/Chat/ViewModels/ChatViewModel+UploadAgain.swift:ChatViewModel.uploadAgainAndSend`].
  `uploadAgain(_:while:)` checks every file first (`readyToUploadAgain`), then takes a slot, asks `while`,
  requests a ticket and uploads, draft by draft in order; it never touches `drafts`
  [`lily/Features/Chat/ViewModels/AttachmentComposerModel+UploadAgain.swift:AttachmentComposerModel.uploadAgain`].
  `seedCache(_:with:)` deletes the files of a sent draft whose upload the stored message does not name, before
  it copies the others; `confirmPending` calls it for every bubble with attachments
  [`lily/Features/Chat/ViewModels/AttachmentComposerModel.swift:AttachmentComposerModel.seedCache`,
  `lily/Features/Chat/ViewModels/ChatViewModel+Attachments.swift:ChatViewModel.confirmPending`].
  `AppError.isChatRefusal` is true for `.attachmentFilesGone`
  [`lily/Features/Chat/ViewModels/ChatViewModel.swift:AppError.isChatRefusal`].

- **2026-12-24, an upload made again: watched, stoppable, and no PUT on a file that went.**
  `uploadAgain(_:while:progress:)` asks `isWanted` before each ticket and again after it, then requires
  `readyToUploadAgain()` to answer the same draft (`.attachmentFilesGone` otherwise) before the PUT, and tells
  `progress` each draft's share by id. `uploadAgainAndSend` marks the bubble `beginUpload()`, runs the upload
  through `outbox.upload(of:)` (now `outbox.run(for:)`), writes the shares onto the bubble and adopts the result; `stopUploadingAgain`
  and `discard` cancel it through the outbox; a cancelled upload fails the bubble with `.uploads` owed and
  reports nothing [`lily/Features/Chat/ViewModels/ChatViewModel+UploadAgain.swift:ChatViewModel.uploadAgainAndSend`].
  `handleSendFailure` sets `PendingMessage.DeadEnd(refusal)` on the bubble for every refusal but the three it
  handles itself (`.rateLimited`, `.replyTargetNotFound`, `.attachmentNotFound`)
  [`lily/Features/Chat/ViewModels/ChatViewModel+Send.swift:ChatViewModel.handleSendFailure`]. `isChatRefusal`
  names `.tryAgainLater`. The corrected reading of `ATTACHMENT_NOT_FOUND` (replaces "those ids can never be
  sent" and "the ids are spent"): no refusal costs an upload on the backend; the code does not say which
  upload is gone, so every file goes up again.

- **2026-12-24, the last polish.** `perform` runs the send through `outbox.run(for:)` and `LostRace.attemptTwice` with the view model's
  `sleep`; before each request (the first and the repeat) it requires that the bubble is still in the outbox,
  that `isGone` is false and that `identity.currentUserID` is the one the send started under, and otherwise
  sends nothing; a send that ends as a cancellation leaves a bubble still there failed and reports nothing
  [`lily/Features/Chat/ViewModels/ChatViewModel+Send.swift:ChatViewModel.perform`]. `landedBubbleIDs` names the
  pending bubbles whose client id a stored message of the caller's own carries in the room;
  `retireLandedBubbles()` confirms each (`confirmPending`), and runs at the end of `loadHistory()`, at the start
  of `retry(_:)` and from the screen when `landedBubbleIDs` changes; another sender's message under the same id
  retires nothing [`lily/Features/Chat/ViewModels/ChatViewModel+Attachments.swift:ChatViewModel.retireLandedBubbles`].
  A send refused with an error that ends the room's access (`report`) removes the room, and with it the bubble
  [`lily/Features/Chat/ViewModels/ChatViewModel.swift:ChatViewModel.report`].
- Quotes and pins of a deleted message (2026-12-25). `quoteIsDeleted(_:)` is the quote's own word or the room's
  tombstone of its id; `systemText(for:)` hands the pin's note `withholdingQuotedWords()` while the original is
  gone, so it reads "... pinned «Message deleted»"; the caller's own delete calls the room's `applyDeleted(id:)`
  once the backend answered (or answered `.messageNotFound`), never before (any other refusal restores the
  message and nothing else had moved)
  [`lily/Features/Chat/ViewModels/ChatViewModel+Reply.swift:ChatViewModel.quoteIsDeleted`,
  `lily/Features/Chat/ViewModels/ChatViewModel+Events.swift:ChatViewModel.systemText`,
  `lily/Features/Chat/ViewModels/ChatViewModel+Send.swift:ChatViewModel.delete`].
- 2026-12-26. The live task reads `realtime.news(for:)`: `.caughtUp` runs `noteRead()` and
  `retireLandedBubbles()` [`lily/Features/Chat/ViewModels/ChatViewModel+Live.swift:ChatViewModel.startLive`]. A send's answer and
  a lost answer's read-back hand the stored id to `readMarker.ownMessageStored(_:onScreen: isOnScreen)`;
  `isOnScreen` is a live task and the app not in the background (`sceneDidEnterBackground` to
  `sceneDidBecomeActive`) [`lily/Features/Chat/ViewModels/ChatViewModel+Send.swift:ChatViewModel.perform`].
- **2026-12-26.** `[lily/Features/Chat/ViewModels/ChatViewModel+Polls.swift:ChatViewModel.voters]`: the read is asked
  through `LostRace.attemptTwice`, so one `TRY_AGAIN` is repeated; a second one is reported as `.chatUnavailable`.
- **2026-12-26 (part 11).** The Side Effects sentence that lists `reset` among the flusher's calls is superseded:
  `ReadMarkerFlusher.reset()` is gone, and `perform` calls `sendMovedMarker(to:)` before `ownMessageStored` when
  the send's answer names the message as read [`lily/Features/Chat/ViewModels/ChatViewModel+Send.swift:perform`].
  The roster is read on the first appearance and again only when `RoomStanding(group)` moved since the last read
  that answered [`lily/Features/Chat/ViewModels/ChatViewModel.swift:loadMembers`]; `RoomStanding` carries the
  caller's `role`, so a chat covered by another screen adopts a role changed meanwhile
  [`lily/Features/Chat/ViewModels/ChatViewModel+Resume.swift:RoomStanding`]. `sendPoll` during the cooldown
  keeps the poll as a failed bubble with Retry (INFO "Poll <id> kept unsent in group <id>: the composer is
  cooling down") [`lily/Features/Chat/ViewModels/ChatViewModel+Polls.swift:sendPoll`]. `copyWords(of:)` puts an
  unsent bubble's words on the pasteboard [`lily/Features/Chat/ViewModels/ChatViewModel+Events.swift:copyWords(of:)`].
  `AttachmentComposerModel`: `add(_:)` removes `source.ownedFile` when the message is full; `retry(_:)` judges
  the slot as the strip holds it and cancels a task still there; at most
  `AppConfig.Chat.Attachments.maxConcurrentPreparations` (2) items are prepared at once (`preparations`, a
  `SlotGate`) [`lily/Features/Chat/ViewModels/AttachmentComposerModel.swift:add(_:)`, `retry(_:)`;
  `lily/Features/Chat/ViewModels/AttachmentComposerModel+Upload.swift:prepared(from:)`].

## Side Effects

- `[ChatViewModel]` Network through `ChatRepository` (`send`, `delete`, `older`, `pin`, `unpin`, `vote`, `voters`,
  `polls`), `GroupRepository.members`, `ChatCatchUp.catchUp` and `loadNewest`, `BlockListStore.block`.
- `[ChatViewModel]` Realtime: `RealtimeSessionController.setOpenRoom`, `closeRoom`, `ensureSubscribed`, `moveEpoch`,
  `removeGroupLocally`, the reads `hasEndedLocally`, `roomInMine` (2026-12-01) and `isOpenRoom(_:heldBy:)`, and `envelopes(for:)` consumed by `liveTask`. Cache: `ChatHistoryCache.update`, `room`.
  Outbox writes through `pending`. Read marker through `ReadMarkerFlusher.opened`, `flush`, `noteRead`,
  `reset` (`reset` was never called from here and is removed, 2026-12-26; `sendMovedMarker(to:)` joined). `SystemRowContent.recordChange(for:)` on live messages (since 2026-12-12, Phase 4, the coach-changes
  counter moves for a `pack_update` row too); `recorder.record(.chatOpened)` once;
  `pasteboard.copy`; `ErrorCenter.report` for the popup.
- `[ChatViewModel]` Logs under `.chat` (`.cache` for "Room cache hit/miss for group"): "Message sent", "deleted in
  group", "Send outcome unknown for", "Send landed for", "Blocked user", "pinned in group", "unpinned in group",
  "Vote of", "Vote in poll <id> outcome unknown", "Pinning message <id> outcome unknown", "landed despite", "Could
  not read back after", "Quoted message", "Roster unavailable for group", "Catch-up after",
  "Older page before", "<step> failed in group <id>" (at `AppError.chatLogLevel(for:)`), and info "Group <id> was
  ended on this device; the chat closes" (2026-12-01). Tests pin these as count plus fragment.
- `[AttachmentComposerModel]` One `Task` per draft in `tasks`, cancelled by `remove`, `reset` and `deinit`. Disk:
  `deleteLocalFiles()`, `FileManager.default.removeItem(at: ownedFile)`, `AttachmentCache.store(copying:for:variant:)`.
  Network: `ChatRepository.requestUpload`, `AttachmentUploader.upload`. Media: `MediaPreparer.prepareImage`,
  `prepareVideo`, `prepareFile`; `PhotosPickerItem.loadTransferable`; `UIImage.jpegData`. `ErrorCenter.report`
  on a refusal and an upload failure. Logs under `.chat`: "uploaded as" (info), "upload failed" (error), "could not
  be prepared", "could not seed the cache", "The files importer failed", "could not be loaded" (warning),
  "Attachment dropped", "prepared for a slot that is gone: files deleted", "uploaded for a composer that is gone: files
  deleted" (debug).
- `[ChatViewModel+Events.swift:ChatViewModel.destination(for:heldBy:)]` (2026-12-18, the fixes before the merge) Reads
  the place twice (`stand()`, `stillStands(_:orDrop:)`); the line that says an answer was dropped is the keeper's
  (`lily/Core/Navigation/Implementations/ShellPlaceKeeper.swift`). The fetch, its popup and its log line are
  `destination(for:)`'s as before.
- **2026-12-23, log lines under `.chat`.** Warning, once per refused send: "Send <clientMessageID> in group <id>
  names uploads that are gone". Info, once per file: "Attachment <clientAttachmentID> uploaded again as
  <attachmentId> in group <id>". Info, when the bubble went meanwhile: "Message <clientMessageID> left group
  <id> while its files went up again" or "... before its files went up again". A failed upload is reported
  through `report(_:during:)` as "Uploading the files of message <clientMessageID> again failed in group <id>:
  <error>", at warning for `attachmentFilesGone`, at error otherwise. Each upload made again is one
  `POST .../uploads` and its PUTs; uploads the stored message never names stay under the backend's uploads
  prefix until they expire.

- **2026-12-24, the last polish.** Log, `.chat`, info: "Unsent message <clientMessageId> retired in group <id>: it is stored as <messageId>"
  [`lily/Features/Chat/ViewModels/ChatViewModel+Attachments.swift:ChatViewModel.retireLandedBubbles`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). The matching suites live under `lilyTests/Chat`: the
  sixteen `ChatViewModel*Tests` files, `AttachmentComposerModelTests` and `AttachmentComposerModelKindTests`; what
  the transcript waits for is pinned in `ChatViewModelLifecycleTests` (`aCachedRoomThatHoldsNothingIsNotAwaited`,
  `theHistoryIsAwaitedUntilALoadBringsItIn`); that only the caller's own row under a bubble's client id
  settles a send whose answer was lost is in `ChatRowIdentityTests`. The
  resume is pinned under `lilyTests/GroupChats/GroupChatRoomTests`
  (`aCoveredChatWhoseRoomWasEndedClosesOnTheWayBackWithoutARequest`, `aCoveredChatAdoptsWhatItsInfoScreenChanged`,
  `aCoveredChatKeepsItsOwnCountWhenMineOnlyMovedWithAMessage`).
- A pack's row that arrives live (2026-12-12, Phase 4), under `./scripts/ci.sh unit`:
  `PackUpdateRowTests.aRowThatArrivesInTheOpenConversationMarksTheCoachesListsStale`
  (`lilyTests/Chat/PackUpdateRowTests.swift`, over `RealtimeHarness.makeChatViewModel(for:)`: seven pack rows
  handed to `handle(.message(_))`, the unnamed event and the row that names the pack alone among them, bump the
  coach-changes counter once each and the events' and tournaments' counters never; a text message bumps
  nothing). That the open room's row is counted here and not by the controller as well:
  `RealtimeCoachingRowRoutingTests.aPacksRowForTheOpenRoomIsCountedByItsChatAlone`
  (`lilyTests/Realtime/RealtimeCoachingRowRoutingTests.swift`). After the review's fixes of the evening of
  2026-12-12 nothing could be run on a simulator: the tree compiles for all three targets and lints, and the
  unit and UI numbers are owed (`docs/notes/coaches.md`, "Phase 4", Verification).
- A tapped system row (2026-12-18, the fixes before the merge), under `./scripts/ci.sh unit`:
  `lilyTests/Chat/SystemRowTapPlaceTests.swift`, over `RealtimeHarness.openChat(for:room:appear:)` and a
  `ShellPlaceKeeper` on an `AppNavigation` with the chat on the Chats stack.
  `theGameBehindATappedRowOpensForTheCallerWhoStayed` (`.event` of the game) and
  `theGameBehindATappedRowIsNotOpenedOnceTheCallerMovedOn` (the fetch held, then the caller goes back to the list,
  chooses another tab, or their session ends: `nil` each time, the game having been fetched). The gate:
  the merge gate of 2026-12-18.
- **2026-12-23.** `lilyTests/Chat/ChatViewModelUploadAgainTests` (eleven cases) and
  `AttachmentUploadAgainTests` (the composer's four and the copy). No UI walk reaches a failed bubble.

- **2026-12-24.** `ChatViewModelUploadAgainRunTests` (5 cases, one over two errors), `ChatViewModelUploadAgainTests`
  (11), `AttachmentUploadAgainTests` (14), `ChatViewModelHeldSendTests` (3), `ChatViewModelOverMockTests` (2),
  `ChatViewModelDeadEndTests`.

- **2026-12-24, the last polish.** `ChatViewModelHeldSendTests` (7 tests, 9 cases, on the held sleep); `ChatViewModelLandedBubbleTests` (4);
  `ChatViewModelDeadEndTests.aRoomTheSenderIsOutOfTakesTheBubbleWithIt`.
- 2026-12-25: `lilyTests/Chat/DeletedQuoteTests.swift` (the open chat's five cases, the live event through the real
  controller); the walk `lilyUITests/LilyChatTests+DeletedQuote.swift`.
- 2026-12-26: `ChatViewModelReadMarkerTests` (`rowsACatchUpBroughtIntoTheOpenRoomAreRead` and the three
  own-send cases); `ChatViewModelHistoryTests.aCachedRoomShowsItsRowsAtOnceAndCatchesUpSilently` (the newest
  page once, none while the room follows).
- **2026-12-26** (compiled, not run). `ChatViewModelVotersRetryTests` (3).
- 2026-12-26 (part 11): `ChatViewModelRosterTests`, `AttachmentComposerModelGateTests`, `ChatViewModelPollTests.aPollSentDuringTheCooldownIsNotLost`, `ChatViewModelDeadEndTests.aFailedBubblesWordsCanBeCopied`, two send-marker cases in `ChatViewModelReadMarkerTests`.
