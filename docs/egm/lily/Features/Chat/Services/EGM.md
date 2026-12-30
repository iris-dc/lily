# Chat: Services

Source: `lily/Features/Chat/Services/`

The services between the chat screens, the realtime controller and the chat data layer: they fetch an attachment's
bytes, bring cached rooms up to date over REST, clear a room for the caller, pace the read marker, send a message for
a screen that is not the room's chat, open the room behind an event or a tournament, route a link tapped in a message
and say which side of a booking a row is read from. The repository and the caches are reached through the protocols
of `lily/Features/Chat/Interfaces` (`ChatRepository`, `ChatHistoryCache`, `AttachmentCache`); every type here is
main-actor isolated except `PreviewFiles`.

This directory must never report a background failure to the popup (a download, a catch-up, a warm-up, a poll
refresh, a read marker: they log), never log a link, a file name or an error's description of a file, and never keep
a downloaded byte outside `AttachmentCache`.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### `AttachmentLoader`

The bytes of a stored attachment as a file on the device: the cache when it holds them, else one download. Built
once by `AttachmentDependencies` (`lily/App/AppDependencies+Chat.swift:AttachmentDependencies`).

- `file(for:variant:in:progress:)`: the cached file of a variant, downloaded first when the cache lacks it
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.file(for:variant:in:progress:)`].
- `cachedFile(for:variant:)`: a cache lookup, never a download
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.cachedFile(for:variant:)`].
- `ProgressHandler`: the share of a download received so far, called on the main actor, `1` once the bytes are on disk
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.ProgressHandler`].
- `makeSession()`: the session the downloads run on outside the mock world
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.makeSession()`].
- `previewFile(for:in:progress:)`: the full object under a file name QuickLook and `AVPlayer` can read
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:AttachmentLoader.previewFile(for:in:progress:)`].
- `sessionWillEnd()`, `sessionDidEnd()`: the loader's part of a sign-out (`SessionObserver`)
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.sessionWillEnd()`].

### `PreviewFiles`

A `nonisolated` namespace for the named copies under `tmp/AttachmentPreviews/<id>/<name>`.

- `directory`: the folder of every preview copy
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.directory`].
- `name(for:)`: the file name a copy is shown under
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.name(for:)`].
- `named(_:for:linking:in:)`: makes the copy and answers its address
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.named(_:for:linking:in:)`].
- `replaced(_:by:)`: the copy nobody shows once a sheet's file changed
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.replaced(_:by:)`].
- `remove(_:)`: removes one copy's folder
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.remove(_:)`].
- `removeAll(in:)`: removes every copy; the disk cache's sign-out sweep calls it
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.removeAll(in:)`].

### `ChatCatchUp`

Brings cached rooms up to date over REST pages anchored on each room's `restWatermark`, for the open chat and the
realtime controller alike. Built once by `GroupDependencies` (`lily/App/AppDependencies+Groups.swift:GroupDependencies`).

- `feed`: the live feed (the realtime controller sets itself); without one no room counts as heard
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.feed`].
- `loadNewest(groupID:epoch:)`: the newest page of a room, merged into the cached room
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.loadNewest(groupID:epoch:)`].
- `catchUp(groupID:reviewing:)`: everything after the room's watermark
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.catchUp(groupID:reviewing:)`].
- `isCatchingUp(_:)`: whether a read of the room is under way, one that waits for its turn included
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.isCatchingUp(_:)`].
- `catchUpMovedRooms(_:openRoomID:maxConcurrent:)`: the open room and every cached room whose newest message moved
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.catchUpMovedRooms(_:openRoomID:maxConcurrent:)`].
- `catchUpRooms(_:openRoomID:maxConcurrent:)`: the rooms named, whatever their watermarks say
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.catchUpRooms(_:openRoomID:maxConcurrent:)`].
- `preloadRooms(_:limit:maxConcurrent:)`: warms the first rooms of the Chats list that hold no history
  [`lily/Features/Chat/Services/ChatCatchUp+Preload.swift:ChatCatchUp.preloadRooms(_:limit:maxConcurrent:)`].
- `sessionDidEnd()`: forgets the warm-up and read bookkeeping (`SessionObserver`)
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.sessionDidEnd()`].

### `ChatHistoryClearer`

Clears a room for the caller alone and seats or drops the cached room on the backend's verdict. Built per use by
`lily/App/AppDependencies+Chat.swift:makeChatHistoryClearer`.

- `clear(_:)`: the backend's verdict, or `nil` when the history is not gone
  [`lily/Features/Chat/Services/ChatHistoryClearer.swift:ChatHistoryClearer.clear(_:)`].

### `ReadMarkerFlusher`

The read marker of one room: the badge hears at once, the backend at a pace. Built by `ChatViewModel` for its room.

- `opened()`: the room is on screen
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.opened()`].
- `noteRead()`: a line is read in the open room
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.noteRead()`].
- `sendMovedMarker(to:)`: the backend moved the marker with a send
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.sendMovedMarker(to:)`].
- `ownMessageStored(_:onScreen:)`: the caller's own message is stored
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.ownMessageStored(_:onScreen:)`].
- `flush()`: leaving or backgrounding, the backend hears at once
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.flush()`].
- `onEpoch`: called with the channel epoch of every answered flush
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.onEpoch`].
- `lastFlushedID`, `lastFlushAt`: read-only, for tests
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.lastFlushedID`].

### `RoomMessageSender`

The one `RoomMessageSending`: sends a message into a room for a screen that has no transcript of it, by the rules a
chat on screen sends by. Built per use by `lily/App/AppDependencies+Sessions.swift:makeRoomMessageSender`, with
the `IdentityProvider` that says who sends (the first argument after the repository).

- `send(_:to:)`: `.sent`, `.failed` with the reported error, or `.dropped` for a cancellation
  [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.send(_:to:)`].

### `RoomChatOpener`

A value that fetches the room behind an event or a tournament for its detail view model. Built by
`lily/App/AppDependencies+Events.swift:makeRoomChatOpener`.

- `room(id:whenUnavailable:)`: the room to push, placed in Mine when the caller is a member and Mine lacks it
  [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.room(id:whenUnavailable:)`].
- `isMember(ofRoom:)`: whether the room holds the caller, as the backend answers it
  [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.isMember(ofRoom:)`].

### `MessageLinkOpener`

A value the transcript builds: where a link tapped in a message leads.

- `takes(_:)`: `true` when the app took the link itself, `false` to leave it to the system
  [`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener.takes(_:)`].
- `coachLinks`: optional; without it a coach's share link goes to the browser
  [`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener.coachLinks`].

### `BookingSideReader`

A value the composition root builds on each asking (`lily/App/AppDependencies+BookingSide.swift:bookingSides`): the
side of a booking the caller reads one of its rows from, for the tap that opens the session.

- `side(reading:among:)`: always answers a side
  [`lily/Features/Chat/Services/BookingSideReader.swift:BookingSideReader.side(reading:among:)`].

## Invariants

### Attachments

- Between `sessionWillEnd()` and `sessionDidEnd()`, `file` throws `CancellationError` before any cache or network
  work [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.file(for:variant:in:progress:)`].
- A cache hit returns without a request, a task or a clock read
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.file(for:variant:in:progress:)`].
- An attachment without a `thumbnailUrl` is stored and looked up under `.full` whichever variant is asked, so the
  same bytes are never kept twice [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.keptVariant(_:of:)`].
- Two callers asking for the same id and variant share one download; the one that joins hears only `progress(1)` at
  its end [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.inFlight`].
- The link is refreshed through `ChatRepository.refreshAttachment` before the fetch when it expires within
  `urlRefreshMargin` (60 s) [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.download(_:variant:in:progress:)`;
  `lily/Config/AppConfig+Attachments.swift:urlRefreshMargin`].
- An answer of `forbiddenStatus` (403) earns exactly one refresh and one more fetch
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.download(_:variant:in:progress:)`;
  `lily/Config/AppConfig+Attachments.swift:forbiddenStatus`].
- A status outside `AppConfig.API.successStatuses` or a response that is not HTTP is `.attachmentUnavailable`; a
  `URLError` other than a cancellation is `.network`; a cancellation passes through unchanged
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.fetch(_:progress:)`].
- A cache that cannot keep the bytes fails the download with `.attachmentUnavailable`; a cache that refuses because
  the session is ending passes its cancellation on
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.stored(_:for:variant:)`].
- The download session is ephemeral, has no URL cache and never reads a cached answer, so a presigned link's answer
  leaves no second copy on disk [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.makeSession()`].
- `sessionWillEnd()` sets the ending flag first, then cancels every download in flight and awaits each before it
  returns [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.sessionWillEnd()`].
- The loader stands before the attachment cache in the session observers, so the cache's sweep is raced by no
  download of the ended account [`lily/App/AppDependencies+Groups.swift:GroupDependencies.sessionObservers`].
- `previewFile` makes no copy for a caller cancelled while the bytes came, and makes the copy off the main actor
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:AttachmentLoader.previewFile(for:in:progress:)`].
- A copy the file system refuses is `.attachmentUnavailable`, leaves the cached download in place and logs the
  error's domain and code only
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:AttachmentLoader.previewFile(for:in:progress:)`].
- `PreviewFiles.name(for:)` uses only the last path component of the sender's file name, falls back to the id (as
  `String.asFileName`) for a missing name, `.` or `..`, and appends the content type's extension only to a name
  that has none [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.name(for:)`].
- `PreviewFiles.named` keeps one folder per attachment id, removes a file already at the target and tries a hard link
  before a copy [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.named(_:for:linking:in:)`].
- `PreviewFiles.replaced(_:by:)` is `nil` while the same file stays or none is shown
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.replaced(_:by:)`].

### Catch-up

- `loadNewest` stores a stub `ChatRoomState` for a room the cache lacks before the request, so a live message
  arriving meanwhile has a room to land in [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.loadNewest(groupID:epoch:)`].
- `catchUp` answers `nil` for a room the cache lacks, and every read answers `nil` when the room left the cache
  while a page is in flight [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.catchUp(groupID:reviewing:)`].
- Every page is merged through `ChatHistoryCache.update` into the room as the cache holds it at that moment, never
  into a copy taken before the request [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.apply(to:_:)`].
- Reads of one room run one at a time, in the order they were asked for (a `SlotGate` of one per room, held
  from before the first request to after the last); a read that waits starts from the room as the read before
  it left it, and one cancelled while it waits throws `CancellationError` and asks nothing. Rooms do not wait
  for each other. A page asked for before another read put the room on its newest page (`applyLatest`) would
  otherwise bring rows back under that page, with a gap above them
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.read(_:reviewing:startingAfresh:)`;
  `lily/Core/Concurrency/SlotGate.swift:SlotGate`].
- A read is at most `maxCatchUpPasses` (2) passes; a further pass runs only when the room's hearing changed while a
  pass ran and the room is heard afterwards [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.read(_:reviewing:startingAfresh:)`;
  `lily/Config/AppConfig+Chat.swift:maxCatchUpPasses`].
- A pass over a room without a watermark, or the first pass of `loadNewest`, reads the newest page alone
  (`applyNewest`) [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.pass(over:reviewing:afresh:)`].
- Any other pass reads `newer` pages from the watermark, at most `maxCatchUpPages` (3), and stops early when a page
  has no more or the watermark did not advance [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.pageForward(_:from:)`;
  `lily/Config/AppConfig+Chat.swift:maxCatchUpPages`].
- After the forward pages the newest page is read (`applyLatest`) when they did not reach the room's end, when a
  page says `deletesTruncated`, or when the pass reviews and the pages did not name every delete after the room's
  last read [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.pass(over:reviewing:afresh:)`].
- A pass reviews only when the caller said `reviewing`, the room's hearing is not `.awaited`, the room does not
  follow the feed and no earlier pass of this read left its rows current
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.read(_:reviewing:startingAfresh:)`].
- The pages name every delete only when a backend that names deletes answered the room's last read
  (`deletesNamedSinceRead`), every forward page carries `deletedIds` and none is truncated
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.pass(over:reviewing:afresh:)`].
- On `deletesTruncated` the newest page takes the place of the rows before it, whoever looks
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.latestPage(of:after:)`].
- A room is marked following (`noteFollowing(true)`) only when its hearing stayed the same through the pass, it is
  heard, it did not follow already and a pass of this read left its rows current
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.read(_:reviewing:startingAfresh:)`].
- A read that ends with the room still cached tells `RoomFeed.roomCaughtUp`; one that throws tells nobody
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.read(_:reviewing:startingAfresh:)`].
- Polls are refreshed once per read, only when a page named a revision above the room's, for at most
  `refreshMaxIDs` (50) polls; a room holding no poll takes the revision without a request
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.refreshPollsIfBehind(groupID:revision:)`;
  `lily/Config/AppConfig+Polls.swift:refreshMaxIDs`].
- A failed poll refresh leaves the room's revision behind, so the next read asks again
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.refreshPollsIfBehind(groupID:revision:)`].
- `catchUpMovedRooms` never takes a room the cache lacks, always takes a cached open room, and otherwise takes a room
  whose `lastMessageId` is above its `restWatermark` by string comparison
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.hasMoved(_:isOpen:)`].
- `catchUpRooms` keeps at most `maxConcurrent` rooms in flight, reviews the open room alone and swallows each room's
  failure [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.catchUpRooms(_:openRoomID:maxConcurrent:)`].
- `preloadRooms` asks one `loadNewest` for each of the first `limit` rooms that are due, at most `maxConcurrent` in
  flight [`lily/Features/Chat/Services/ChatCatchUp+Preload.swift:ChatCatchUp.preloadRooms(_:limit:maxConcurrent:)`].
- A room is due for a warm-up when the cache holds no history of it, no warm-up of it runs and none failed within
  `preloadRetryInterval` (60 s) [`lily/Features/Chat/Services/ChatCatchUp+Preload.swift:ChatCatchUp.isDueForPreload(_:)`;
  `lily/Config/AppConfig+Chat.swift:preloadRetryInterval`].
- A cancelled warm-up stamps no failure; a failed one is a warning
  [`lily/Features/Chat/Services/ChatCatchUp+Preload.swift:ChatCatchUp.preloadQuietly(_:epoch:)`].

### Clearing a chat

- `clear` asks the backend first and changes nothing on the device when it throws
  [`lily/Features/Chat/Services/ChatHistoryClearer.swift:ChatHistoryClearer.clear(_:)`].
- A cancellation answers `nil` quietly; any other failure is logged at `AppError.chatLogLevel(for:)` and reported to
  `ErrorCenter` [`lily/Features/Chat/Services/ChatHistoryClearer.swift:ChatHistoryClearer.clear(_:)`].
- On success the room's unsent bubbles are discarded first (`ChatOutbox.discardAll(in:)`)
  [`lily/Features/Chat/Services/ChatHistoryClearer.swift:ChatHistoryClearer.clear(_:)`].
- The backend's `hidden`, not the group's kind, decides the room's fate: a hidden room leaves Mine, the cache and the
  subscription (`removeGroupLocally`); any other is seated at the floor and marked read
  [`lily/Features/Chat/Services/ChatHistoryClearer.swift:ChatHistoryClearer.clear(_:)`].
- A room the cache lacks is stored as a stub before `applyCleared(floor:epoch:)`, so its first open is a catch-up
  from the floor [`lily/Features/Chat/Services/ChatHistoryClearer.swift:ChatHistoryClearer.storeClearedRoom(for:_:)`].

### The read marker

- The id shown is the cached room's `displayMaxID`; a flush sends that id as it is at that moment
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.shownID`].
- `noteRead()` clears the dot at once, keeps at most one waiting task and schedules none when the shown id is the
  flushed one [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.noteRead()`].
- The waiting task sleeps `max(interval - time elapsed after the last request, 0)`; `interval` defaults to
  `readMarkFlushInterval` (60 s) [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.noteRead()`;
  `lily/Config/AppConfig+Chat.swift:readMarkFlushInterval`].
- A waiting task cancelled as its sleep ended sends nothing
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.noteRead()`].
- `flush()` cancels the waiting task, sends nothing for a missing or already flushed id, and marks the room read in
  `UnreadCenter` up to the id before the request [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.flush()`].
- `lastFlushAt` is stamped before the request and kept on a failure, so a refusing backend is asked once per
  interval [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.lastFlushAt`].
- A failed flush gives `lastFlushedID` back only when it still holds the id that flush sent; it is a warning, never
  the popup, and a cancellation is quiet [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.flush()`].
- `sendMovedMarker(to:)` moves `lastFlushedID` forward only, by string comparison
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.sendMovedMarker(to:)`].
- `ownMessageStored` with the room on screen is `noteRead()`; off screen it flushes at once, unless the room is
  unread or `UnreadCenter.followOwnMessage` refuses
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher.ownMessageStored(_:onScreen:)`].

### Sending without a transcript

- One `ChatRepository.send` runs inside a `WriteGate` under `.chat`, so a `TRY_AGAIN` is repeated once after
  `tryAgainDelay` under the same `clientMessageID` [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.send(_:to:)`;
  `lily/Core/Networking/WriteGate.swift:WriteGate`].
- The stored message is inserted into the cached room and `RoomActivityRecorder.noteMessage` is told, so the room
  moves up Mine also when the cache lacks it [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.store(_:in:)`].
- An epoch in the answer that `RealtimeSessionController.moveEpoch` accepts is followed by
  `reconcileSubscriptions()` [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.store(_:in:)`].
- A failure that leaves the outcome unknown (`leavesSendOutcomeUnknown`) is settled by a read of the room before
  anything is reported: `loadNewest` for a room the cache lacks, else `catchUp(reviewing: false)`
  [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.read(_:)`;
  `lily/Core/Networking/LostAnswer.swift:LostAnswer`].
- The sender's own message in the read room under the draft's `clientMessageID` is the one this send stored: the
  outcome is `.sent` and nothing is reported. Another member's row under the same id is theirs (a client id is
  deduplicated per sender) and settles nothing: the failure stands and is reported
  [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.landed(_:from:in:what:despite:)`].
- Every failure that stands reaches `ErrorCenter`; one with `endsRoomAccess` drops the room everywhere first
  (`removeGroupLocally`) [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.report(_:in:)`].
- A refusal a room expects (`isChatRefusal`) logs at warning, any other failure at error
  [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.send(_:to:)`].
- The sender keeps no state between sends, writes no `ChatOutbox` and sets no pause after a rate limit: the outcome
  names the failure for the screen [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender`].
- Whether the room held nothing unread is asked before the send (`!group.hasUnread` and the unread set holds
  nothing) [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.send(_:to:)`].
- The marker follows the message only after a send that went, into a room that held nothing unread, and only when
  `UnreadCenter.followOwnMessage` agrees [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.followWithReadMarker(_:in:toldBackend:)`].
- A send whose answer says the marker moved (`movedReadMarker`) sends no `markRead`; otherwise one `markRead` goes
  out in a task the send does not await
  [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.followWithReadMarker(_:in:toldBackend:)`].
- A refused marker request is a warning and changes no outcome
  [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender.followWithReadMarker(_:in:toldBackend:)`].

### Opening a room, links and booking sides

- `room(id:whenUnavailable:)` rethrows exactly `.groupNotFound` as the caller's `unavailable` error; every other
  failure passes through [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.room(id:whenUnavailable:)`].
- The place is taken before the fetch (`PlaceKeeping.stand()`) and asked after it (`isStillCaller(at:orDrop:)`): a
  room that answers after the caller's session is neither placed nor handed back
  [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.room(id:whenUnavailable:)`;
  `lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping`].
- Only a room that answers `isMember` and that Mine lacks is added to Mine; a held copy is never replaced
  [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.room(id:whenUnavailable:)`].
- `isMember(ofRoom:)` is a read alone: `.groupNotFound` answers `false` and nothing is placed in Mine
  [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.isMember(ofRoom:)`].
- `takes(_:)` asks in this order: an invite link `InviteLinkRouter.receive` keeps, then `coachLinks.receive`, then
  the browser [`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener.takes(_:)`].
- No line logs a tapped address: an invite link's token is a secret
  [`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener.takes(_:)`].
- `side(reading:among:)` asks in this order: the conversation's rows (`bookingSide(of:reading:)`); a row without a
  booking reads `.booker`; a booking among the caller's own reads `.booker`; a caller who is a coach reads `.coach`;
  anyone else `.booker` [`lily/Features/Chat/Services/BookingSideReader.swift:BookingSideReader.side(reading:among:)`;
  `lily/Features/Chat/Models/ChatMessage+BookingSide.swift:bookingSide(of:reading:)`].
- The side is settled from what the stores hold at that moment; nothing is loaded or asked of the backend
  [`lily/Features/Chat/Services/BookingSideReader.swift:BookingSideReader.side(ofUntold:)`].

### Log lines pinned by tests

Tests pin these by fragment; grep `lilyTests` before rewording.

- `ChatCatchUp`: "Catch-up for group <id> stopped after <n> pages with more pending", "too far behind", "More was
  deleted in group <id>", "Catch-up skipped for group <id> (nothing new)", "Catch-up failed for group <id>", "Warm-up
  failed for room <id>", "Poll refresh failed" [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp`].
- `ChatHistoryClearer`: "Chat history cleared for group <id> (hidden: <bool>)", "Clearing the chat failed for group
  <id>: <error>" [`lily/Features/Chat/Services/ChatHistoryClearer.swift:ChatHistoryClearer.clear(_:)`].
- `ReadMarkerFlusher`: "Read marker flushed for group <id>", "Read marker failed for group <id>: <error>", "Read
  marker kept for group <id>" [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher`].
- `RoomMessageSender`: "Message sent <id>", "Read marker of group <id> moved with the send", "Read marker of group
  <id> follows", "Read marker kept for group <id>", "Read marker failed for group <id>"
  [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender`].
- `AttachmentLoader`: "Preview copy failed for attachment <id>: "
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:AttachmentLoader.previewFile(for:in:progress:)`].
- `MessageLinkOpener`: "opened in the browser"; `BookingSideReader`: "names no side"
  [`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener.takes(_:)`].

## Side Effects

- Network through `ChatRepository`: `refreshAttachment`, `newest`, `newer`, `polls`, `clearHistory`, `markRead`,
  `send`; through `GroupRepository`: `group(id:)`; attachment bytes through `ProgressDataTask.run` on the loader's
  session [`lily/Core/Networking/ProgressDataTask.swift:ProgressDataTask`].
- Disk: downloaded bytes go to `AttachmentCache.store`; preview copies go under `PreviewFiles.directory` in the
  temporary directory and are removed by whoever showed them, and all of them by the disk cache's sign-out sweep
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles`].
- `ChatHistoryCache` is written by `ChatCatchUp` (stubs, pages, polls, following, named deletes), `ChatHistoryClearer`
  (the floor) and `RoomMessageSender` (the stored message)
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.apply(to:_:)`].
- `UnreadCenter` is told by `ReadMarkerFlusher` (`markRead(groupID:upTo:)`, `followOwnMessage`), `ChatHistoryClearer`
  (`markRead(groupID:)`) and `RoomMessageSender` (`followOwnMessage`)
  [`lily/Features/Chat/State/UnreadCenter.swift:UnreadCenter`].
- `RealtimeSessionController` is told by `ChatHistoryClearer` and `RoomMessageSender` (`removeGroupLocally`,
  `moveEpoch`, `reconcileSubscriptions`), and hears `roomCaughtUp` from `ChatCatchUp` as its `RoomFeed`
  [`lily/Core/Realtime/Interfaces/RoomFeed.swift:RoomFeed`].
- `MyGroupsStore.add` is called by `RoomChatOpener`; `RoomActivityRecorder.noteMessage` by `RoomMessageSender`;
  `ChatOutbox.discardAll(in:)` by `ChatHistoryClearer` [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener`].
- The popup (`ErrorCenter.report`) is reached by `ChatHistoryClearer` and `RoomMessageSender` alone
  [`lily/Features/Chat/Services/ChatHistoryClearer.swift:ChatHistoryClearer.clear(_:)`].
- Navigation: `MessageLinkOpener` hands a link to `InviteLinkRouter` or `CoachLinkOpening`; nothing here pushes a
  screen [`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener`].
- Logs: `.chat` for downloads, reads, clears, markers, sends and links; `.cache` for the sign-out's ended downloads,
  the warm-up's start and a skipped catch-up; `.coaches` for a booking side settled by the stores. Ids only.

## Verification

Unit tests (`lilyTests/`):

- `Chat/AttachmentLoaderTests.swift`, `Chat/AttachmentLoaderSessionTests.swift`, `Chat/PreviewFilesTests.swift`,
  `Chat/AttachmentImageLoadTests.swift`, `Chat/DiskAttachmentCacheFailureTests.swift`,
  `Networking/SessionsKeepNoResponsesTests.swift`, `Foundation/StringFileNameTests.swift`: the loader, its sign-out,
  its session and the preview copies.
- `Chat/ChatCatchUpTests.swift`, `Chat/ChatCatchUpFollowingTests.swift`, `Chat/ChatCatchUpNamedDeletesTests.swift`,
  `Chat/ChatCatchUpPollTests.swift`, `Chat/ChatCatchUpPreloadTests.swift`, `Chat/ChatCatchUpSerialReadsTests.swift`:
  the reads, following, named deletes, polls, warm-ups and one read of a room at a time.
- `Chat/ChatHistoryClearerTests.swift`, `Concurrency/ReleaseAfterCancelTests.swift`: clearing a chat.
- `Chat/ReadMarkerFlusherTests.swift`, `Chat/ChatViewModelReadMarkerTests.swift`: the read marker.
- `Chat/RoomMessageSenderTests.swift`, `Chat/RoomMessageSenderReadMarkerTests.swift`: sending without a transcript
  (another member's row under the draft's id settles nothing:
  `anotherMembersRowUnderTheDraftsIDIsNotThisSendsMessage`).
- `Chat/AttachmentHandOverTests.swift`: the loader and the disk cache, shut by a session's last word, are open
  for the session that follows, over a real `SessionController`.
- `Navigation/AwaitedAnswerCallerTests.swift`, `Events/EventDetailRoomTests.swift`,
  `Tournaments/TournamentDetailRoomTests.swift`: the room opener, through the detail view models that call it.
- `Chat/MessageLinkOpenerTests.swift`, `Navigation/LinkHostsRoutingTests.swift`: links in messages.
- `Chat/BookingSideReaderTests.swift`: booking sides.
- `Support/RealtimeHarness.swift` builds the loader, the catch-up and the clearer for the realtime suites.

UI tests (`lilyUITests/`): `LilyChatTests+Attachments.swift` (downloads and previews), `LilyChatTests+Links.swift`
(links in messages), `LilyChatTests+Rows.swift` and `LilyChatTests.swift` (clearing a room, deleting a conversation).
