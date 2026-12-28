# Chat State

Source: `lily/Features/Chat/State/`

## Overview

Six main-actor objects, four of them `@Observable` (`ViewerMoveDriver` and `ComposerGiveBack` are not), that live beside or outlive a `ChatViewModel` (`../ViewModels/EGM.md`) and are read by the
chat views (`../Views/EGM.md`). Two are process-wide and session-bound: `ChatOutbox` keeps every room's unsent and
failed messages so a send that fails after Back is still a failed bubble on the next open, and `UnreadCenter` says
which rooms hold messages the caller has not seen (the Chats tab badge and the row dots). Four are per screen:
`FirstPageReveal` decides when a transcript shows its rows, `ViewerHero` is what a chat and its attachment viewer
share for the viewer's open and close move, `ViewerMoveDriver` runs that move one frame at a time on one clock
so both hierarchies draw the same frame, and `ComposerGiveBack` is what a room's composer tells its transcript a
sent draft gives back, so the transcript can tell that fall of its bottom from the keyboard's. The app target's
default isolation is `@MainActor`; the two `SessionObserver`s rely on it, the other four are marked explicitly.

## Interface

- `[lily/Features/Chat/State/ChatOutbox.swift:ChatOutbox]` `@Observable final class ChatOutbox: SessionObserver`.
  Private `rooms: [String: [PendingMessage]]`. `messages(in groupID:) -> [PendingMessage]`;
  `replace(_ messages:, in groupID:)` (the room's unsent messages as its screen now holds them);
  `discardAll(in groupID:)` (drops the room's messages with their files); `sessionDidEnd()`.
- `[lily/Features/Chat/State/UnreadCenter.swift:UnreadCenter]` `@Observable final class UnreadCenter: SessionObserver`.
  `private(set) var unreadGroupIDs: Set<String>`; `count: Int` (what the tab badge shows); `hasUnread(groupID:) -> Bool`;
  `apply(groups: [SportGroup])` (a Mine load, merged, not copied); `markUnread(groupID:messageID:)`;
  `markRead(groupID:upTo messageID: String? = nil)`; since 2026-12-18, the fixes before the merge,
  `followOwnMessage(groupID:messageID:) -> Bool` (the entry of that date); `sessionDidEnd()`. Private `liveUnreadIDs`
  and `readIDs`
  (newest live-unread and newest read message id per room).
- `[lily/Features/Chat/State/FirstPageReveal.swift:FirstPageReveal]` `@Observable @MainActor final class FirstPageReveal`.
  `init(isShown: Bool, sleep: @escaping Sleep = systemSleep)`; `private(set) var isShown: Bool`;
  `@ObservationIgnored private(set) var isSettled` and `@ObservationIgnored private(set) var isArriving = true`
  (readable since 2026-12-05, private until then: the transcript hands it to the scroll policy with each geometry
  report). `noteLayout(hasRows:onSettled:)`, `arrived()`, `departed()`,
  `historyEnded(hasRows:loaded:onSettled:)`, `isWaiting(hasRows:isAwaitingHistory:) -> Bool` (`showsSpinner`
  until 2026-12-10, when the spinner it showed left the app), `show()`.
- `[lily/Features/Chat/State/ViewerHero.swift:ViewerHero]` `@Observable @MainActor final class ViewerHero`,
  `init(logger: (any Logging)? = nil)`. Observed: `shownID: String?`, `progress: CGFloat` (0 fitted to the screen,
  1 on its tile), `drag: CGFloat`, `landing: CGRect?`, `moving: MovingPicture?`. `@ObservationIgnored`:
  `tiles: [String: TileGeometry]` (private(set)), `viewport: CGRect?`, `preloaded: [String: UIImage]` (private(set)),
  a weak thumbnail table. Methods: `place(_ geometry: TileGeometry?, for ids: [String])`,
  `preload(_ attachment: Attachment, in message: ChatMessage, through loader: AttachmentLoader) async`,
  `forgetPreloaded()`, `endMove()`, `log(_:)`, `static describe(_ rect: CGRect?) -> String`,
  `noteThumbnail(_ image: UIImage?, for id:)`, `thumbnail(for id:) -> UIImage?`.
- `[lily/Features/Chat/State/ViewerHero.swift:EnvironmentValues.viewerHero]` `@Entry var viewerHero: ViewerHero?`;
  `nil` where no viewer opens (a preview, an unsent bubble).
- `[lily/Features/Chat/State/ViewerMoveDriver.swift:ViewerMoveDriver]` `@MainActor final class ViewerMoveDriver`.
  `init(clock: any FrameClock)`; `convenience init()` uses `DisplayLinkFrameClock`
  (`lily/Features/Chat/Implementations/DisplayLinkFrameClock.swift`);
  `run(duration:curve:now: = CACurrentMediaTime(), apply: (Double) -> Void, completion: () -> Void)`; `cancel()`;
  `nonisolated static fraction(elapsed:duration:curve:) -> Double`; `step(at timestamp:)`.
- `[lily/Features/Chat/State/ComposerGiveBack.swift:ComposerGiveBack]` `@MainActor final class ComposerGiveBack`
  (not observable). `measured(_ height: CGFloat, isAtRest: Bool)`, `draftSent(at date: Date = .now)`,
  `claims(_ fall: CGFloat, at date: Date = .now, lasting: TimeInterval) -> Bool`. Private `height`,
  `restingHeight: CGFloat?` and `expected` (a height and when it was announced).
- `[lily/Features/Chat/State/UnreadCenter.swift:UnreadCenter.followOwnMessage]` (2026-12-18, the fixes before the
  merge) `func followOwnMessage(groupID: String, messageID: String) -> Bool`: the caller's own message went into a
  room they had read, sent from a screen that is not the room's chat. `true` when the room now reads as read up to the
  message, `false` when a line that arrived live meanwhile keeps it unread. Its one caller is `RoomMessageSender`
  (`../Services/EGM.md`); an open chat keeps marking its own room through `markRead(groupID:upTo:)`.

- **2026-12-24.** `ChatOutbox.upload(of:_:) async throws -> [AttachmentDraft]` and `stopUpload(of:)`
  (replaced later the same day by `run(for:_:)` and `stop(_:)`, the last polish below)
  [`lily/Features/Chat/State/ChatOutbox.swift:ChatOutbox`]. `final class UnsentFiles: SessionObserver`:
  `init(directory:fileManager:logger:)`, `let directory`, `nonisolated static var defaultDirectory`,
  `nonisolated static func make(_:fileManager:)`, `func sweep(because:)`
  [`lily/Features/Chat/State/UnsentFiles.swift:UnsentFiles`].

- **2026-12-24, the last polish.** `ChatOutbox.run<Value: Sendable>(for clientMessageID: String, _ work: @escaping () async throws -> Value)
  async throws -> Value` and `stop(_ clientMessageID: String)` (in place of `upload(of:_:)` and `stopUpload(of:)`)
  [`lily/Features/Chat/State/ChatOutbox.swift:ChatOutbox`]. `UnsentFiles.mockDirectory() -> URL` (`nonisolated
  static`); `UnsentFiles.init(directory:fileManager:logger:)` has no default folder
  [`lily/Features/Chat/State/UnsentFiles.swift:UnsentFiles`].

## Invariants

- `[ChatOutbox.swift:ChatOutbox.replace]` An empty list forgets the room (`rooms[groupID] = nil`), so `rooms` holds
  only rooms with unsent messages.
- `[ChatOutbox.swift:ChatOutbox.discardAll]` and `[ChatOutbox.swift:ChatOutbox.sessionDidEnd]` call
  `PendingMessage.deleteLocalFiles()` on every dropped message before forgetting it: a failed picture's files never
  outlive its bubble, and one account's unsent pictures never stay for the next.
- `[UnreadCenter.swift:UnreadCenter.isUnread]` "Newer" is a string comparison of message ids throughout (`>`,
  `max`); the comment states ids sort like ULIDs. A room is unread when a live mark is newer than the snapshot's
  `membership.lastReadMessageId`; otherwise only when `group.hasUnread` and either nothing was read here or
  `group.lastMessageId` is newer than the newest id read here.
- `[UnreadCenter.swift:UnreadCenter.apply]` A Mine snapshot is merged, not copied: `unreadGroupIDs` is recomputed
  through `isUnread`, and live marks survive only for rooms still unread.
- `[UnreadCenter.swift:UnreadCenter.markRead]` Removes the room and its live mark; `readIDs` only grows (`max`).
  `[UnreadCenter.swift:UnreadCenter.sessionDidEnd]` clears all three maps.
- `[FirstPageReveal.swift:FirstPageReveal.noteLayout]` Ignored once shown or without rows. Each layout pass restarts
  the quiet timer (`AppConfig.Chat.firstPageRevealQuiet`); the limit timer
  (`AppConfig.Chat.firstPageRevealLimit`) starts once, on the first pass, and is never restarted.
- `[FirstPageReveal.swift:FirstPageReveal.settles]` A timer that fires marks `isSettled` and calls `onSettled` only
  when it is the limit or the screen has arrived (`!isArriving`); a cancelled sleep, a cancelled task or a shown
  state fires nothing. `[FirstPageReveal.swift:FirstPageReveal.arrived]` runs `onSettled` if the layout settled while
  the push ran; `departed()` makes the way back a transition again.
- `[FirstPageReveal.swift:FirstPageReveal.isArriving]` True from `init` until `arrived()` (the push that brings
  the screen on, or the pop back to it, has ended) and true again after `departed()`, so also while another
  screen covers the room, whether the rows show or not. It is not observed. Since 2026-12-05 it has a second
  reader beside the reveal's own timers: the transcript's `geometryChanged` copies it to
  `TranscriptScrollPolicy.isScreenArriving` before every report, so an offset that falls while the screen
  arrives is not read as a scroll up (`../Models/EGM.md`, `../Views/EGM.md`).
- `[FirstPageReveal.swift:FirstPageReveal.historyEnded]` Rows wait for a quiet layout; no rows and `loaded` shows at
  once; no rows and not loaded (a failed page) stays hidden. `[FirstPageReveal.swift:FirstPageReveal.isWaiting]`
  is `!isShown` with rows, else `isAwaitingHistory`: the one wait from the first frame until the rows show, for
  which the transcript draws nothing and tells VoiceOver "Loading" (`../Views/EGM.md`).
  `[FirstPageReveal.swift:FirstPageReveal.show]` cancels both timers and drops `onSettled`.
- `[ViewerHero.swift:ViewerHero]` Only `shownID`, `progress`, `drag`, `landing` and `moving` are observed; tile
  places, the viewport, thumbnails and preloaded pictures are `@ObservationIgnored` because tiles write them on
  every layout pass and scroll. Thumbnails are held in an `NSMapTable.strongToWeakObjects()` table, so a tile that
  is gone frees its decoded picture.
- `[ViewerHero.swift:ViewerHero.preload]` Only `.image` attachments not already preloaded; bounded by
  `Deadline.within(AppConfig.Chat.viewerPreloadWait)`; a result after `Task.isCancelled` is dropped.
- `[ViewerHero.swift:ViewerHero.endMove]` Resets `moving`, `landing`, `progress = 1`, `drag = 0`: the viewer is gone
  and the composer is whole.
- `[ViewerMoveDriver.swift:ViewerMoveDriver.run]` A new run cancels the one before, whose completion never comes;
  `apply` is called from the next frame on. `[ViewerMoveDriver.swift:ViewerMoveDriver.fraction]` clamps the elapsed
  share to `0...1` and answers 1 for a non-positive duration. `[ViewerMoveDriver.swift:ViewerMoveDriver.step]` applies
  the fraction every frame; the frame at or past the end is exactly 1, and the completion runs once, after `cancel()`.
- `[ComposerGiveBack.swift:ComposerGiveBack.measured]` Keeps the composer's height as laid out; a height measured
  `isAtRest` (no text, quote, attachment or caption in the composer) is also the resting height, the last one seen
  so, and `nil` until one has been. `[ComposerGiveBack.swift:ComposerGiveBack.draftSent]` expects the height above
  the resting one to come back, from `date`; with no resting height seen yet, or a height not above it (a one-line
  draft), it expects nothing and drops an earlier expectation.
- `[ComposerGiveBack.swift:ComposerGiveBack.claims]` True only for a fall within
  `DesignTokens.Layout.composerGiveBackTolerance` (1 pt) of the expected height, less than `lasting` after the
  send that announced it; a claim drops the expectation, so a fall is claimed once, and a fall refused (another
  size: the keyboard's going, which the system animates itself; or a late one) leaves it as it was. Nothing draws
  from the object: it is held by reference and never observed.
- `[UnreadCenter.swift:UnreadCenter.followOwnMessage]` (2026-12-18, the fixes before the merge) The sender's own line
  is no news to them. With no live mark standing for the room (`liveUnreadIDs[groupID] == nil`) it is
  `markRead(groupID:upTo: messageID)` and answers `true`: the room leaves `unreadGroupIDs` and `readIDs` remembers the
  message, so a Mine snapshot that flags the room for that message alone is not taken (`isUnread`: the flag counts
  only while `group.lastMessageId` is newer than the newest id read here). With a live mark standing, a line the
  caller has not seen arrived while the message was on its way: nothing is written and the answer is `false`. A
  snapshot flag taken before the call (a list read while the message was out) goes with the call, being for the
  caller's own line. What was wrong before: the backend moves no read marker for a sender's own send and flags the
  room for it, so a hello sent from a screen that is not the chat left a dot on its sender's room and a badge on the
  Chats tab.

- **2026-12-24.** `ChatOutbox.upload(of:_:)` (now `run(for:_:)`, as `stopUpload(of:)` is `stop(_:)`: the last
  polish below) runs the closure as a task held under the client message id for as
  long as it runs; `stopUpload(of:)`, `discardAll(in:)` and `sessionDidEnd()` cancel it, the last two before
  they delete the bubble's files; cancelled, it throws `CancellationError`, and it is cancelled with its
  caller's task too [`lily/Features/Chat/State/ChatOutbox.swift:ChatOutbox.run`]. `UnsentFiles.sweep`
  removes the folder with everything in it and makes it again; `sessionDidEnd()` sweeps; a sweep that fails
  logs a warning [`lily/Features/Chat/State/UnsentFiles.swift:UnsentFiles.sweep`].

- **2026-12-24, the last polish.** The outbox holds one piece of work at most for a message, its send (the wait before a held send's
  repeat included) or its files going up again: `run(for:_:)` runs it as a task under the client message id for
  as long as it runs; `stop(_:)`, `discardAll(in:)` and `sessionDidEnd()` cancel it, the last two before they
  delete the bubble's files, and it is cancelled with its caller's task; cancelled, a wait or a request in it
  ends as a cancellation [`lily/Features/Chat/State/ChatOutbox.swift:ChatOutbox.run`]. `mockDirectory()` answers
  another folder under `tmp` on every call, named `AppConfig.Chat.Attachments.mockUnsentDirectoryPrefix` and a
  UUID [`lily/Features/Chat/State/UnsentFiles.swift:UnsentFiles.mockDirectory`].
- 2026-12-26. `UnreadCenter.apply(groups:openRoomID:)` never flags `openRoomID`, whatever the snapshot says
  [`lily/Features/Chat/State/UnreadCenter.swift:UnreadCenter.apply`]. Verified by
  `UnreadCenterTests.theMineLoadNeverFlagsTheRoomOnScreen`.

## Side Effects

- `[ChatOutbox.swift:ChatOutbox]` Deletes local files through `PendingMessage.deleteLocalFiles()` in `discardAll`
  and `sessionDidEnd`. No network, disk reads or logging.
- `[UnreadCenter.swift:UnreadCenter]` In-memory only; mutates the observed `unreadGroupIDs` that the badge and rows
  read. No network, disk or logging.
- `[FirstPageReveal.swift:FirstPageReveal.settles]` Spawns a `Task` per timer that awaits the injected `sleep`
  (default `systemSleep`); `noteLayout` and `show` cancel them.
- `[ViewerHero.swift:ViewerHero.preload]` Loads the full picture through `AttachmentImageLoad.load(..., through:
  loader)` (`AttachmentLoader`) and keeps the decoded `UIImage` in `preloaded` until `forgetPreloaded()`.
- `[ViewerHero.swift:ViewerHero.log]` Logs at debug under `.chat` ("Viewer ..."), ids and geometry only: a tile move
  of the shown attachment (`place`) and the preload outcome with the wait in ms (`preload`).
- `[ViewerMoveDriver.swift:ViewerMoveDriver]` Starts and stops the injected `FrameClock` (`clock.start`,
  `clock.stop`); reads `CACurrentMediaTime()` as the default start; calls `apply` once per frame and `completion`
  once.
- `[ComposerGiveBack.swift:ComposerGiveBack]` In-memory only; reads `Date.now` as the default `date` of `draftSent`
  and `claims`. No network, disk or logging.
- `[UnreadCenter.swift:UnreadCenter.followOwnMessage]` (2026-12-18, the fixes before the merge) In memory only,
  through `markRead`: it removes the room from the observed `unreadGroupIDs` and raises `readIDs`. No network (the
  backend's marker is the sender's request, `../Services/EGM.md`), no disk, no logging.

- **2026-12-24.** `UnsentFiles.sweep` deletes files under its `directory` (the app's: `tmp/UnsentAttachments`);
  it logs one debug line in `.cache`.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). The matching suites live under `lilyTests/Chat`:
  `ChatViewModelOutboxTests`, `UnreadCenterTests`, `FirstPageRevealTests`, `ViewerHeroTests`,
  `ViewerMoveDriverTests`, `ComposerGiveBackTests` (`theFallThatMatchesTheSentDraftIsClaimedOnce`,
  `anotherFallOrALateOneIsNotTheComposers`, `nothingIsExpectedWithoutSomethingToGiveBack`,
  `theRestIsTheLastEmptyHeight`).
- `followOwnMessage` (2026-12-18, the fixes before the merge) is pinned through its caller, under `./scripts/ci.sh
  unit`: `lilyTests/Chat/RoomMessageSenderReadMarkerTests.swift`, `theSendersOwnMessageLeavesNoUnreadDot` (a list read
  that still flags the room for the caller's line leaves `unreadGroupIDs` empty),
  `aLineThatArrivedWhileTheMessageWasOnItsWayKeepsTheRoomUnread` (a live mark set while the send was held: the room
  stays unread) and `aListReadWhileTheMessageWasOnItsWayFlagsNothing` (the snapshot's flag, taken before the answer,
  goes with it). `UnreadCenterTests` has no case of its own for it. The gate: the merge gate of 2026-12-18.

- **2026-12-24.** `UnsentFilesTests` (6); `ChatViewModelOutboxTests.theOutboxStopsTheUploadsItHolds`.

- **2026-12-24, the last polish.** `ChatViewModelOutboxTests.theOutboxStopsTheWorkItHolds` (renamed from `theOutboxStopsTheUploadsItHolds`);
  `ChatViewModelHeldSendTests`; `UnsentFilesTests` (8).
