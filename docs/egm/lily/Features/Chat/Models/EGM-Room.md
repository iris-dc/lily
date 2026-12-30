# Chat: Models, the room

Source: `lily/Features/Chat/Models/` (`ChatRoomState.swift`, `PendingMessage.swift`, `ChatTimeline.swift`,
`ChatRow.swift`, `ChatDayLabel.swift`, `SystemRowContent.swift`, `SystemRowDestination.swift`,
`SystemRowLinks.swift`, `MessageLinks.swift`, `MessageMenuItems.swift`, `PinnedBarPosition.swift`,
`ReturnKeyPolicy.swift`, `BubbleFill.swift`, `ChatClearPrompt.swift`, `ChatDestination.swift`,
`ConversationSelection.swift`). One part of the directory's contract; the index is [`EGM.md`](EGM.md).

The state of one cached room (what the cache is known to hold of it, and what it is known not to hold), the
caller's unsent messages, the rows the transcript draws from both, what a system row says and opens, and the small
pure rules of the chat screen (the long-press menu, the pinned bar, Return, the clear prompt).

`ChatRoomState` must never hold rows with a gap above them: it holds one unbroken run of rows as REST answered
them, up to the watermark, and the rows that came live after it. The watermark moves forward only, and only by a
REST page. A local cache is a hint: the backend's pages and deletes win over what the room holds.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### The room's state

- `ChatRoomState`: everything known about one room, ordered by message id and deduplicated; read-only stored state
  `messages`, `channelEpoch`, `restWatermark`, `tombstonedIDs`, `hasOlder`, `olderCursor`, `hasHistory`, `pins`,
  `pollRevision`, `isFollowing`, `deletesNamedSinceRead`, `historyFloor`
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState`].
- Reads: `displayMaxID`, `oldestID`, `olderPageAnchor`, `message(clientMessageID:from:)`, `contains(id:)`,
  `isDeleted(id:)`, `pollIDs(limit:)`, `trimmed(toNewest:)`
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.olderPageAnchor`].
- Pages: `applyNewest(_:)`, `applyLatest(_:replacingRowsBefore:)`, `applyOlder(_:before:)`, `applyNewer(_:)`
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyLatest(_:replacingRowsBefore:)`].
- Single changes: `insert(_:)`, `markDeleted(id:)`, `applyDeleted(id:)`, `restore(_:)`, `applyPolls(_:revision:)`,
  `applyPoll(messageID:poll:revision:)`, `applyPins(_:)`, `applyCleared(floor:epoch:)`, `noteEpoch(_:)`,
  `noteFollowing(_:)`, `noteDeletesNamed(_:)` [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyDeleted(id:)`].
- `PendingMessage`: a message of the caller's the backend has not confirmed; `State`, `AttachmentLoss`, `DeadEnd`,
  `canRetry`, `needsUpload`, `isUploadingAgain`, `shownAttachments`, `draft`, `fail(losing:for:)`, `beginUpload()`,
  `noteUpload(of:share:)`, `adopt(_:)`, `droppingReply()`, `deleteLocalFiles()`
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage`].

### Rows

- `ChatTimeline`: turns a room's messages and the unsent ones into rows; `Input`, `rows(_:)`, and `Memo`, which
  keeps one room's rows while their input stands [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.rows(_:)`].
- `ChatRow` (`day`, `message`, `system`, `pending`) with `id`, `messageID`, `runsOn`, `isOwn`; `MessageRow`
  [`lily/Features/Chat/Models/ChatRow.swift:ChatRow`].
- `ChatDayLabel`: a day separator's words and its row id, shared with the inbox timeline
  [`lily/Features/Chat/Models/ChatDayLabel.swift:ChatDayLabel`].

### System rows

- `SystemRowContent`: main-actor and observable; `text(for:)`, `load(for:)`, `destination(for:roomName:)`,
  `recordChange(for:)`, `linked` [`lily/Features/Chat/Models/SystemRowContent.swift:SystemRowContent`].
- `LinkedContent`: the games and tournaments behind the rows on screen, fetched once each or known to be gone
  [`lily/Features/Chat/Models/SystemRowContent.swift:LinkedContent`].
- `SystemRowLinks`: the repositories and change counters a system row points at
  [`lily/Features/Chat/Models/SystemRowLinks.swift:SystemRowLinks`].
- `SystemRowDestination` (`event`, `eventRoom`, `tournament`) with `open(through:)`
  [`lily/Features/Chat/Models/SystemRowDestination.swift:SystemRowDestination`].

### Rules of the chat screen

- `MessageLinks`: a message's words with its web addresses made tappable, kept per text; `shared`, `attributed(_:)`,
  `holds(_:)`, `forget()` [`lily/Features/Chat/Models/MessageLinks.swift:MessageLinks`].
- `MessageMenuItems`: what a long press on a bubble offers, in menu order
  [`lily/Features/Chat/Models/MessageMenuItems.swift:MessageMenuItems.items(for:isOwn:canReply:canDelete:pinning:canRetractVote:)`].
- `PinnedBarPosition`: which pin the bar shows, where a tap steps and which segments the stripe draws
  [`lily/Features/Chat/Models/PinnedBarPosition.swift:PinnedBarPosition`].
- `ReturnKeyPolicy`: what a hardware Return in the composer does
  [`lily/Features/Chat/Models/ReturnKeyPolicy.swift:ReturnKeyPolicy.action(modifiers:canSend:)`].
- `BubbleFill`: whether a bubble's attachments are the bubble
  [`lily/Features/Chat/Models/BubbleFill.swift:BubbleFill.standsAlone(kinds:hasText:hasQuote:)`].
- `ChatClearPrompt`: the words of clearing a room, for the menu item and the confirmation alike
  [`lily/Features/Chat/Models/ChatClearPrompt.swift:ChatClearPrompt`].
- `ChatDestination`: a group's chat as a navigation value, distinct from the group
  [`lily/Features/Chat/Models/ChatDestination.swift:ChatDestination`].
- `ConversationSelection`: what the Chats split view shows in its detail column (`inbox`, `room(id:)`)
  [`lily/Features/Chat/Models/ConversationSelection.swift:ConversationSelection`].

## Invariants

### What a room holds

- Messages are kept in id order without duplicates; a duplicate is kept as held unless the newcomer is the deleted
  form of a row held live [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.insert(_:)`].
- `insert` refuses a message of another group and one at or below the caller's history floor
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.insert(_:)`].
- `message(clientMessageID:from:)` answers the first row held under that client id whose sender is the one
  named: the backend deduplicates a client id per sender, so another member's row under the same id is no row
  of that send, and a `nil` sender finds none
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.message(clientMessageID:from:)`].
- `displayMaxID` is the newest row held, moved by live rows and REST alike; `restWatermark` moves only through
  `applyNewest`, `applyLatest`, `applyNewer` and `applyCleared`, and only forward
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.advanceWatermark(to:)`].
- A live `insert` never moves the watermark, so a live message cannot hide a gap behind it: the next catch-up
  starts where REST last left off [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.restWatermark`].
- `hasHistory` is false for a live-only stub and true once a `newest` page, a latest page or a clear is applied
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.hasHistory`].
- `hasOlder` says rows lie before the run held; `olderCursor` is the `nextBefore` the last backward page named, and
  `olderPageAnchor` falls back to the oldest id held
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.noteOlder(from:)`].
- `isFollowing` false means rows may be missing after the watermark and rows held may be deleted on the backend;
  only `ChatCatchUp` sets it true and the realtime controller takes it back
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.isFollowing`].
- `deletesNamedSinceRead` says the backend that answered the room's last read names its deletes on `after` pages
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.deletesNamedSinceRead`].

### Pages

- `applyNewest` takes the page's rows, pins and older cursor, marks the room as having history, moves the watermark
  to the page's last id and takes the page's epoch
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyNewest(_:)`].
- A room's first page with no poll held takes the page's poll revision; a room that held polls keeps its own, so a
  refresh is still owed [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyNewest(_:)`].
- `applyLatest` merges a page that reaches the rows held, and replaces them (every row before the page's first
  leaves) when it does not reach them or when `replacingRowsBefore`; it answers whether the rows held stayed
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyLatest(_:replacingRowsBefore:)`].
- A page reaches the rows held when it has no more before it, when the room has no watermark, or when its lowest id
  (`nextBefore`, else its first row) is at or below the watermark
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.reachesRowsHeld(_:)`].
- `applyLatest` takes the page's older cursor only where nothing older than the page is held, and never lowers the
  epoch [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyLatest(_:replacingRowsBefore:)`].
- `applyOlder` is refused, changing nothing, when `olderPageAnchor` moved after the request went out (a compaction or
  a clear); it never moves the watermark [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyOlder(_:before:)`].
- `applyNewer` moves the watermark to the page's `nextAfter`, else to its last row, and applies every id of
  `deletedIds`, held or not [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyNewer(_:)`].
- A row already held takes from a page only what the backend changes on a stored row: a quote whose original went
  loses its words, and a poll takes the page's counts when the page's revision is at least the room's
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.take(_:revision:)`].

### Deletes, polls, pins and the floor

- `markDeleted` tombstones an id whether its message is held or arrives later; a message inserted under a tombstoned
  id is stored deleted [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.markDeleted(id:)`].
- `applyDeleted` also takes the message's words out of every quote held of it and removes its pin; a tombstone the
  backend sends through `insert` does the same [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.withholdWords(of:)`].
- `restore` puts back a message this device tombstoned ahead of a delete the backend refused
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.restore(_:)`].
- `applyPolls` never lowers the revision; `applyPoll` moves it only when the answer's revision is the next one, so a
  vote that others' votes preceded leaves the next catch-up a refresh to do
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyPoll(messageID:poll:revision:)`].
- A deleted message's poll is never replaced, and `pollIDs(limit:)` lists live polls newest first
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.pollIDs(limit:)`].
- `applyPins` leaves out a pin of a message at or below the floor
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyPins(_:)`].
- `applyCleared` raises the floor (never lowers it), drops every row, pin and tombstone at or below it, clears
  `hasOlder` and the cursor, marks the room loaded and seats the watermark at the floor; a line above the floor stays
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyCleared(floor:epoch:)`].
- `trimmed(toNewest:)` keeps the newest rows, sets `hasOlder` and forgets the cursor
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.trimmed(toNewest:)`].

### Unsent messages

- A `PendingMessage` lives in memory only and carries the draft's `clientMessageID`, so a retry replays the stored
  message [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.draft`].
- `canRetry` is false once its files left the device (`AttachmentLoss.files`) or the backend refused it for good
  (`DeadEnd`) [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.canRetry`].
- A dead end is `.attachmentTypeNotAllowed`, `.attachmentTooLarge` or `.pollsNotAllowed`; every other failure is
  none. What a message says is never one: nothing judges its words
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.DeadEnd.init(_:)`].
- `fail` keeps what an earlier failure said when it is told nothing new, and ends an upload made again
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.fail(losing:for:)`].
- `adopt` takes the files under their new tickets and clears the loss; `noteUpload` is dropped once no upload runs
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.adopt(_:)`].
- `droppingReply()` is the same message without its quote, for a retry after `REPLY_TARGET_NOT_FOUND`
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.droppingReply()`].

### The timeline

- A blocked sender's rows and rows of an unknown kind are hidden; a coaching note is hidden in a build without
  coaches and when it carries no booking or pack; dividers and runs are judged over what is shown
  [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.isShown(_:_:)`].
- An unsent message whose client id a stored message of the caller's own carries is left out: one row, never
  two. Another member's row under the same client id hides no bubble: the backend deduplicates a client id per
  sender, so two members' messages may carry the same one
  [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.rows(_:)`].
- A day row stands before the first message shown and before the first of each new day, in the input's calendar
  [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.startsDay(after:_:_:)`].
- Two consecutive member messages of one sender on the same day within `groupingWindow` (300 s) form one run; a
  system row breaks a run [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.continuesRun(from:to:_:)`;
  `lily/Config/AppConfig+Chat.swift:groupingWindow`].
- The caller's newest stored message runs on into their first unsent one, and unsent ones into each other, as they
  will once stored; a failed one neither gives its time up nor takes one over
  [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.continuesRun(from:into:_:)`].
- An unsent message stamped on an earlier day than the row before it stays under that day: no divider repeats a day
  or goes back in time [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.startsLaterDay(after:_:_:)`].
- A row names its sender by the roster's current name, else the name stored with the message
  [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.rows(_:)`].
- `Memo` rebuilds only when its input changed; `builds` counts the rebuilds
  [`lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.Memo.rows(for:)`].
- A message's row is identified by `ChatMessage.rowID(isOwn:)`: the caller's own keeps the id of the unsent
  bubble it replaces (the client id), so the transcript sees one row change when the echo lands; anybody
  else's stands under its message id, so two senders' rows under one client id are two rows
  [`lily/Features/Chat/Models/ChatRow.swift:ChatRow.id`;
  `lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.rowID(isOwn:)`].
- A day row's id is `day-<seconds since 1970>`, the same in the chat and the inbox
  [`lily/Features/Chat/Models/ChatDayLabel.swift:ChatDayLabel.rowID(for:)`].

### System rows

- `text(for:)` words an `event_created` row with the fetched title or a fallback, a tournament's start with the
  fetched format, a result with the server's text, and a pin's note with its quote's `displayText`
  [`lily/Features/Chat/Models/SystemRowContent.swift:SystemRowContent.text(for:)`].
- A session's or a pack's row drawn as a line is an update this build cannot name; it says only that the session or
  the pack changed [`lily/Features/Chat/Models/SystemRowContent.swift:SystemRowContent.text(for:)`].
- `load(for:)` fetches each game and each started tournament once; a not-found is never asked again, a transient
  failure is asked again the next time the row appears, and a failure is a warning, never a popup
  [`lily/Features/Chat/Models/SystemRowContent.swift:SystemRowContent.load(for:)`].
- `destination` answers a tournament note without a fetch (the room is the tournament, with the match the row
  names), the room's own game as `eventRoom` without a fetch, any other game by fetching it, and a failure as a
  result for the room to show [`lily/Features/Chat/Models/SystemRowContent.swift:SystemRowContent.destination(for:roomName:)`].
- The tournament and the room's own game are answered with the `.fromChat` context, so the detail offers no chat
  back into the room
  [`lily/Features/Chat/Models/SystemRowContent.swift:SystemRowContent.destination(for:roomName:)`].
- `recordChange(for:)` bumps the event changes for `eventCreated`, the tournament changes for a tournament note and
  the coach changes for a coaching note; a text message bumps nothing
  [`lily/Features/Chat/Models/SystemRowLinks.swift:SystemRowLinks.recordChange(for:)`].
- A destination opens through `AppNavigation.openInChat`
  [`lily/Features/Chat/Models/SystemRowDestination.swift:open(through:)`].

### Rules of the chat screen

- Only `http` and `https` addresses become links, and only where the host the link opens is spelled out in the
  words; no markdown is read [`lily/Features/Chat/Models/MessageLinks.swift:MessageLinks.opensWhatItShows(_:shown:)`;
  `lily/Config/AppConfig+Chat.swift:linkSchemes`].
- Linked text is kept per text, at most `linkedTextCacheSize` (500) entries, and dropped with the session
  (`forget()`) [`lily/Features/Chat/Models/MessageLinks.swift:MessageLinks.forget()`].
- The menu's order is Reply, Copy, Pin or Unpin, Retract vote, Delete, Block; Copy needs text; Block stands on
  another member's message that is not deleted. No item reports a message
  [`lily/Features/Chat/Models/MessageMenuItems.swift:MessageMenuItems.items(for:isOwn:canReply:canDelete:pinning:canRetractVote:)`].
- The pinned bar shows the newest pin unless a tap stepped back; a step goes to the pin before and round to the
  newest after the oldest [`lily/Features/Chat/Models/PinnedBarPosition.swift:PinnedBarPosition.steppedBack(from:count:)`].
- Shift+Return is a newline whatever the draft holds; a plain Return sends while the draft can go and does nothing
  otherwise [`lily/Features/Chat/Models/ReturnKeyPolicy.swift:ReturnKeyPolicy.action(modifiers:canSend:)`].
- A bubble stands alone only with pictures and videos, no words and no quote; a file card or an unknown kind keeps
  the fill [`lily/Features/Chat/Models/BubbleFill.swift:BubbleFill.standsAlone(kinds:hasText:hasQuote:)`].
- A direct conversation is "deleted", any other room "cleared"; the menu item and the dialog's button read the same
  [`lily/Features/Chat/Models/ChatClearPrompt.swift:ChatClearPrompt.actionTitle`].
- A room selection is available while the room is among the rooms handed in; the inbox always
  [`lily/Features/Chat/Models/ConversationSelection.swift:ConversationSelection.isAvailable(in:)`].

## Side Effects

- Network: `SystemRowContent` asks `EventRepository.event(id:)` and `TournamentRepository.tournament(id:)` through
  `SystemRowLinks` [`lily/Features/Chat/Models/SystemRowContent.swift:SystemRowContent.fetchEvent(id:)`].
- Other stores: `SystemRowLinks.recordChange(for:)` bumps `ChangeTracker`s; `SystemRowDestination.open(through:)`
  navigates through `AppNavigation` [`lily/Features/Chat/Models/SystemRowLinks.swift:SystemRowLinks`].
- Logs: `.chat` warnings "Event <id> behind a system row in group <id> is unavailable: <error>" and the same for a
  tournament [`lily/Features/Chat/Models/SystemRowContent.swift:SystemRowContent.load(for:)`].
- Memory: `MessageLinks` keeps linked text in an `NSCache`
  [`lily/Features/Chat/Models/MessageLinks.swift:MessageLinks.cache`].
- Disk: `PendingMessage.deleteLocalFiles()` removes its attachments' files
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.deleteLocalFiles()`].
- Everything else is pure.

## Verification

Unit tests (`lilyTests/Chat/`):

- The room's state: `ChatRoomStateTests.swift`, `ChatRoomStateLatestPageTests.swift`, `ChatRoomStateFloorTests.swift`,
  `ChatRoomStatePollTests.swift`, and through its writers `ChatCatchUpTests.swift`, `ChatCatchUpFollowingTests.swift`,
  `ChatCatchUpNamedDeletesTests.swift`, `ChatHistoryClearerTests.swift`.
- Unsent messages: `ChatViewModelPendingTests.swift`, `ChatViewModelOutboxTests.swift`,
  `ChatViewModelDeadEndTests.swift`, `ChatViewModelLandedBubbleTests.swift`, `AttachmentUploadAgainTests.swift`.
- Rows: `ChatTimelineTests.swift`, `ChatTimelineMemoTests.swift`, `ChatDayLabelTests.swift`; a client id as
  its sender's alone (two senders' rows are two rows, a row's identity across its echo, whose row stands for an
  unsent bubble): `ChatRowIdentityTests.swift`.
- System rows: `SystemRowContentTests.swift`, `SystemRowSenderNameTests.swift`, `SystemRowTapPlaceTests.swift`,
  `TournamentSystemMessageTests.swift`.
- Rules of the screen: `MessageLinksTests.swift`, `MessageMenuItemsTests.swift`, `PinnedBarPositionTests.swift`,
  `ReturnKeyPolicyTests.swift`, `BubbleFillTests.swift`, `ChatClearPromptTests.swift`,
  `ConversationSelectionTests.swift`.

UI tests (`lilyUITests/`): `LilyChatTests.swift`, `LilyChatTests+Rows.swift`, `LilyChatTests+Links.swift`,
`LilyChatTests+Composer.swift`, `LilyChatBubbleTests.swift`.
