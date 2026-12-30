# Chat: Implementations

Source: `lily/Features/Chat/Implementations/`

The concrete types behind the protocols of `lily/Features/Chat/Interfaces`: the chat repository over the Laurel
backend, the attachment uploader, the disk cache of attachment bytes, the in-memory cache of rooms, the preparers
that turn a picked picture, video or file into an upload draft, the viewer's frame clock, and the mock world (a
repository, a bucket, an uploader, a preparer and fixtures) that stands in for the backend in debug builds.

Only the composition root (`lily/App`) names these types; every caller depends on the protocol. The mock repository
must keep the backend's refusals and the order they are judged in: a rule changed in Laurel is changed here in the
same change. Nothing here reports to the popup, and no log line carries a message's text, a file name or a link.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### The backend

- `RemoteChatRepository`: the one `ChatRepository` over `APIClient`; one request per method
  [`lily/Features/Chat/Implementations/RemoteChatRepository.swift:RemoteChatRepository`].
- `URLSessionAttachmentUploader`: the `AttachmentUploader` that PUTs a draft's file and thumbnail to their presigned
  targets; `makeSession()` is its upload session
  [`lily/Features/Chat/Implementations/URLSessionAttachmentUploader.swift:URLSessionAttachmentUploader`].

### Caches

- `DiskAttachmentCache`: the `AttachmentCache` under `Caches/Attachments`, a `SessionObserver`: `fileURL(for:variant:)`,
  `store(_:for:variant:)`, `store(copying:for:variant:)`, `evict()`, `clear()`, `defaultDirectory`
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache`].
- `AttachmentCacheFiles`: the clearing of the cache folder and the preview copies, free of any actor
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:AttachmentCacheFiles.clear(_:previews:)`].
- `InMemoryChatHistoryCache`: the observable `ChatHistoryCache`, a `SessionObserver`: `room(for:)`, `store(_:for:)`,
  `drop(groupID:reason:)`, `compact(groupID:)`, `clear()`, `cachedGroupIDs`
  [`lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift:InMemoryChatHistoryCache`].

### Preparers

- `DeviceMediaPreparer`: the device's `MediaPreparer`, one worker per kind, all writing into the folder of unsent
  files [`lily/Features/Chat/Implementations/DeviceMediaPreparer.swift:DeviceMediaPreparer`].
- `ImagePreparer`, `ImagePreparer.Limits`: a picture as a JPEG with a thumbnail
  [`lily/Features/Chat/Implementations/ImagePreparer.swift:ImagePreparer.prepareImage(_:id:caps:)`].
- `ImageEncoding`: the picture work off the main actor; `writeThumbnail(_:id:limits:in:)` and `thumbnailNote(for:)`
  serve the video path too [`lily/Features/Chat/Implementations/ImagePreparer.swift:ImageEncoding`].
- `VideoPreparer`, `VideoPreparer.Limits`: a clip as an H.264 MP4 with a thumbnail and hints
  [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoPreparer.prepareVideo(at:id:caps:)`].
- `VideoEncoding`: the export work; `presetsWorthExporting`, `estimatedBytes(of:at:)`, `positiveDimension(_:)` and
  `wholeSeconds(_:)` are open to tests [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding`].
- `FilePreparer`, `FileCopying`: any file copied under the draft's id and typed
  [`lily/Features/Chat/Implementations/FilePreparer.swift:FilePreparer.prepareFile(at:id:caps:)`].
- `DisplayLinkFrameClock`: `FrameClock` on a `CADisplayLink`, built by the viewer's move driver
  [`lily/Features/Chat/Implementations/DisplayLinkFrameClock.swift:DisplayLinkFrameClock`].

### The mock world (debug builds only)

- `MockChatRepository`: `ChatRepository` without a backend; `room(_:)`, `visibleRoom(_:)`, `post(_:in:echoAfter:)`,
  `nextID(in:)` and `quotesAsTheyStand(_:in:)` serve its extension files
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository`].
- `MockChatRepository.addBookingRows(to:)`, `invitationClientID(for:)`: the rows of sessions and packs in a
  conversation [`lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift:addBookingRows(to:)`].
- `MockAttachmentStore`: the bucket's stand-in: `issueTicket`, `receive`, `stored`, `discardUpload`, `claim`, `link`,
  `data`, `url(of:variant:)` [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore`].
- `MockAttachmentURLProtocol`: serves the store's `mock://attachments/...` URLs; `serve(_:)`, `makeSession()`
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentURLProtocol`].
- `MockAttachmentUploader`: uploads into the mock store at a paced progress
  [`lily/Features/Chat/Implementations/MockAttachmentUploader.swift:MockAttachmentUploader`].
- `MockMediaPreparer`: prepares like the device's preparer and hands over bundled fixtures in place of the system
  pickers (`photoWithoutPicker()`, `videoWithoutPicker()`, `fileWithoutPicker()`)
  [`lily/Features/Chat/Implementations/MockMediaPreparer.swift:MockMediaPreparer`].
- `MockChatFixtures`: the rows of the mock rooms and their ids; `senders` alone is built into every configuration
  [`lily/Features/Chat/Implementations/MockChatFixtures.swift:MockChatFixtures`].
- `MockBookingRows`, `MockBookingRow`, `MockBookingPosting`: the rows a booking has earned
  [`lily/Features/Chat/Implementations/MockBookingRows.swift:MockBookingRows`].
- `MockPackRows`, `MockPackPosting`, `MockCoachingPosting`: the rows a pack of sessions has earned, and the one order
  of both kinds [`lily/Features/Chat/Implementations/MockPackRows.swift:MockPackRows`].

## Invariants

### The remote repository

- Each method is one `client.send` with a fixed fallback: pages, `delete`, `markRead`, `clearHistory`, `polls` and
  `voters` fall back to `.chatUnavailable`; `send` to `.messageSendFailed`; `requestUpload` to
  `.attachmentUploadFailed`; `refreshAttachment` to `.attachmentUnavailable`; `vote` to `.voteFailed`; `pin` and
  `unpin` to `.pinFailed` [`lily/Features/Chat/Implementations/RemoteChatRepository.swift:RemoteChatRepository.send(groupID:_:)`].
- The repository retries nothing and keeps no state; `TRY_AGAIN` and lost answers are the callers' rules
  [`lily/Features/Chat/Implementations/RemoteChatRepository.swift:RemoteChatRepository`].
- `newest` and `older` ask for `historyPageSize` (50) messages, `newer` for `catchUpPageSize` (200)
  [`lily/Features/Chat/Implementations/RemoteChatRepository.swift:RemoteChatRepository.newer(groupID:after:)`;
  `lily/Config/AppConfig+Chat.swift:catchUpPageSize`].
- A send posts the draft's `payload`; the clear is `DELETE` on the room's messages; a pin is `PUT` and an unpin
  `DELETE` on the same path [`lily/Features/Chat/Implementations/RemoteChatRepository.swift:RemoteChatRepository.pin(groupID:messageID:)`].

### The uploader

- The file is PUT first, the thumbnail only when the ticket names a thumbnail target and the draft has one
  [`lily/Features/Chat/Implementations/URLSessionAttachmentUploader.swift:URLSessionAttachmentUploader.upload(_:with:progress:)`].
- Progress counts the file and its thumbnail as one total (`UploadProgress`) and ends with `1`
  [`lily/Features/Chat/Implementations/URLSessionAttachmentUploader.swift:URLSessionAttachmentUploader.upload(_:with:progress:)`;
  `lily/Features/Chat/Models/UploadProgress.swift:UploadProgress`].
- A failure before a response is `.network` (warning); a refused PUT is `.attachmentUploadFailed` (error, with the
  status) [`lily/Features/Chat/Implementations/URLSessionAttachmentUploader.swift:URLSessionAttachmentUploader.put(_:to:id:onBytesSent:)`].
- The upload session is `PresignedPut.makeSession()`; uploads run in the foreground only
  [`lily/Features/Chat/Implementations/URLSessionAttachmentUploader.swift:URLSessionAttachmentUploader.makeSession()`;
  `lily/Core/Networking/PresignedPut.swift:PresignedPut`].

### The disk cache

- Files are `<id>` and `<id>.thumb` under `Caches/Attachments`; an id that is not plainly an id is named by its
  digest (`String.asFileName`), so it cannot leave the folder
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache.location(of:variant:)`].
- The budget is `diskCacheBytes` (200 MiB), least recently used first out; a hit counts as a use, and every store is
  followed by the eviction (`LRUFileStore`) [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache.files`;
  `lily/Core/System/LRUFileStore.swift:LRUFileStore`; `lily/Config/AppConfig+Attachments.swift:diskCacheBytes`].
- The file work runs on detached tasks, never on the main actor
  [`lily/Core/System/LRUFileStore.swift:LRUFileStore.write(_:to:)`].
- `sessionWillEnd()` sets the ending flag first and then clears; from there to `sessionDidEnd()` every store throws
  `CancellationError`, so nothing of the ended account re-creates the folder
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache.refuseWhileEnding(_:)`].
- `clear()` empties the URL response cache, then removes the cache folder and the preview copies, each attempted
  whatever became of the other [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache.clear()`].
- A removal the file system refuses is a warning and no "cleared" line: a failed clear never claims a clean device
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache.clear()`].

### The room cache

- Rooms live in memory only, keyed by group id; nothing is written to disk
  [`lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift:InMemoryChatHistoryCache.rooms`].
- `store` tells the `RoomActivityRecorder` only when the room's last message changed
  [`lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift:InMemoryChatHistoryCache.store(_:for:)`].
- `compact` trims only a room over `roomCacheLimit` (300) messages, to its newest
  [`lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift:InMemoryChatHistoryCache.compact(groupID:)`;
  `lily/Config/AppConfig+Chat.swift:roomCacheLimit`].
- `drop` logs only when a room stood there; `sessionDidEnd()` clears every room and forgets the linked text
  [`lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift:InMemoryChatHistoryCache.sessionDidEnd()`].

### Preparers

- Every preparer runs its work off the main actor and tied to the caller (`DetachedWork.run`), checks for a
  cancellation between steps, and hands back the draft alone
  [`lily/Features/Chat/Implementations/ImagePreparer.swift:ImagePreparer.prepareImage(_:id:caps:)`;
  `lily/Core/Concurrency/DetachedWork.swift:DetachedWork`].
- `DeviceMediaPreparer` makes the unsent-files folder again before each write (`UnsentFiles.make`)
  [`lily/Features/Chat/Implementations/DeviceMediaPreparer.swift:DeviceMediaPreparer.prepareImage(_:id:caps:)`].
- A picture is downsampled to `imageMaxDimension` (2048) through `ImageFile.downsampled`, never decoded whole, and
  written as a JPEG at `imageJPEGQuality` (0.85): every picture leaves as `image/jpeg`
  [`lily/Features/Chat/Implementations/ImagePreparer.swift:ImageEncoding.prepare(_:id:limits:caps:in:)`;
  `lily/Config/AppConfig+Attachments.swift:imageMaxDimension`].
- Bytes that are no picture are `.attachmentTypeNotAllowed`; a JPEG over the room's cap is refused by
  `AttachmentCaps.require` before it is written [`lily/Features/Chat/Implementations/ImagePreparer.swift:ImageEncoding.prepare(_:id:limits:caps:in:)`].
- A thumbnail is within `thumbnailMaxDimension` (512) and `thumbnailMaxBytes` (200 KiB): encoded again at the
  fallback quality when over, and left out when still over
  [`lily/Features/Chat/Implementations/ImagePreparer.swift:ImageEncoding.thumbnailData(_:limits:)`;
  `lily/Config/AppConfig+Attachments.swift:thumbnailMaxBytes`].
- Nothing that runs after the main file is written may refuse the attachment: a thumbnail that cannot be made or
  written is left out, for a picture and a video alike
  [`lily/Features/Chat/Implementations/ImagePreparer.swift:ImageEncoding.thumbnail(of:id:limits:in:)`].
- A clip longer than `videoMaxDurationSeconds` (180 s) is `.attachmentTooLarge` before any export; an asset
  AVFoundation cannot read or one without a video track is `.attachmentTypeNotAllowed`
  [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.prepare(at:id:limits:caps:in:)`;
  `lily/Config/AppConfig+Attachments.swift:videoMaxDurationSeconds`].
- A clip is exported at the best preset of `videoExportLadder` the room's byte cap takes: a preset that scales the
  picture down and is estimated over the cap is passed over; an export that comes out over the cap is made again at
  the next preset [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.exportWithinCap(_:to:steps:caps:)`;
  `lily/Config/AppConfig+Attachments.swift:videoExportLadder`].
- A ladder whose every preset is estimated over the cap is `.attachmentTooLarge` before anything is written; one with
  no preset the asset takes is `.attachmentTypeNotAllowed`
  [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.exportWithinCap(_:to:steps:caps:)`].
- A preset without an estimate (none, or none above zero) is exported and judged by its file
  [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.presetsWorthExporting(_:estimates:cap:)`].
- The export is an MP4 optimised for network use, through the system's sharing metadata filter, so a clip's place and camera
  stay on the device [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.export(_:to:preset:)`].
- Any step that fails after the last export deletes the file before the error leaves, and a failed or cancelled
  export leaves no partial file [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.finish(fileURL:seconds:id:limits:caps:)`].
- The file's size is asked of the file system each time, never of a URL's kept resource values
  [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.fileSize(of:)`].
- The duration hint is at least one whole second, and a dimension hint is left out when it is not positive: the
  backend refuses a zero [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.wholeSeconds(_:)`].
- The video's thumbnail is the frame at `videoThumbnailTime`, clamped into a shorter clip, with the track's
  orientation applied [`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding.thumbnail(of:at:id:limits:in:)`].
- A file is read under its security scope; a folder, a package or an empty file is `.attachmentTypeNotAllowed`; a
  file the device cannot read or copy is `.attachmentUnavailable`; one over the cap is refused before the copy
  [`lily/Features/Chat/Implementations/FilePreparer.swift:FileCopying.prepare(at:id:caps:in:)`].
- A file's type is the system's (its metadata, else its extension), else `fallbackFileContentType`
  [`lily/Features/Chat/Implementations/FilePreparer.swift:FileCopying.contentType(_:extension:)`].
- `DisplayLinkFrameClock.start` stops an earlier link first; `stop` invalidates the link and drops the callback
  [`lily/Features/Chat/Implementations/DisplayLinkFrameClock.swift:DisplayLinkFrameClock.start(_:)`].

### The mock mirrors the backend: rooms and pages

- Every route reads the group through `MockGroupRepository` first and refuses a caller who is no member with
  `.notAMember` [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.room(_:)`].
- A room's rows are built once, on first access, for the caller of that moment
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.room(_:)`].
- Every id minted in a run (a send, a reply, a floor, a note) comes from `sentMessageID`, which sorts after every
  fixture row of the room and after every earlier id of the run, as the backend's ULIDs do; ids are compared as
  strings [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.nextID(in:)`;
  `lily/Features/Chat/Implementations/MockChatFixtures.swift:MockChatFixtures.sentMessageID(groupID:sequence:)`].
- Pages are cut from the rows above the caller's history floor: `newest` and `older` by `historyPageSize`, `newer`
  by `catchUpPageSize` [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.visibleRoom(_:)`].
- Every page carries the room's standing pins and poll revision; a `newer` page also names the visible messages
  deleted after its watermark, oldest delete first, at most `mockDeletedIDsPerPage`, and says when it left some out
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.page(_:hasMore:in:deletedSince:)`;
  `lily/Config/AppConfig+Chat.swift:mockDeletedIDsPerPage`].
- A quote is judged at every read: a reply or a pin's note keeps its words only while its original is stored and
  not deleted [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.quotesAsTheyStand(_:in:)`].
- A new line is echoed over the mock realtime bus after `mockEchoDelay`, to the room's channel at its epoch, as the
  backend publishes after its commit [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.post(_:in:echoAfter:)`].
- `clearHistory` moves the caller's floor past every stored row, parks the read marker at the floor, and hides a
  direct conversation from Mine; `hidden` is true for a direct conversation alone
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.clearHistory(groupID:)`].
- A new line from either side brings a hidden conversation back to Mine
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.post(_:in:echoAfter:)`].
- The read marker lives on the group mock's membership, so Mine reflects it on its next load
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.markRead(groupID:messageID:)`].

### The mock mirrors the backend: a send and a delete

- A send is judged in this order: membership; a text starting with `mockFailingPrefix` fails as `.network` and is
  never stored; a client id the caller already stored a message under answers that message again, and one
  another sender used is the caller's to use and stores a row of their own (a client id is deduplicated per
  sender); a payload with no text, attachment or poll is `.messageSendFailed`; a poll in a direct conversation is
  `.pollsNotAllowed`; then the reply's target; then the attachments
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.send(groupID:_:)`].
- A reply's target must be a row above the caller's floor that is not deleted (`.replyTargetNotFound`); a system row
  is `.messageSendFailed` [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.replyQuote(for:in:_:)`].
- A send moves its sender's read marker onto the message when the room held nothing unread, asked before the
  message is stored, and answers it as `lastReadMessageId`; a replay answers none
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.send(groupID:_:)`].
- `delete` answers `.messageNotFound` for an unknown id, needs the sender or an admin (`.insufficientRole`), answers
  an already deleted row unchanged, and removes the pin of the row it deletes
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.delete(groupID:messageID:)`].
- Each delete is recorded beside the newest row the room held then, which is how a catch-up page tells the deletes
  made after its watermark [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.deletions`].

### The mock mirrors the backend: attachments

- A ticket is issued only after `UploadPolicy.check` passes for the room's caps
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.issueTicket(groupID:_:uploader:now:caps:)`;
  `lily/Features/Chat/Models/UploadPolicy.swift:UploadPolicy`].
- Bytes for a ticket nobody issued are `.attachmentNotFound`
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.receive(_:for:variant:)`].
- A send's attachments are judged in the backend's order: every ref must name an object the caller uploaded into
  this group that is still kept, or the whole send is `.attachmentNotFound`; then none may be a message's already
  (`.messageSendFailed`) or held by another request (`.tryAgainLater` with the whole seconds left, one at least)
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.stored(_:groupID:uploader:now:)`].
- A refused send changes nothing in the store; one that passes keeps its objects for good
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.stored(_:groupID:uploader:now:)`].
- An upload that no message carries is kept for `mockUploadRetention` (a day) from its ticket; a claim holds an
  upload for `mockClaimLife` (90 s) [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.claim(_:now:)`;
  `lily/Config/AppConfig+Attachments.swift:mockUploadRetention`].
- A mock ticket lives `mockUploadTicketTTL` (900 s) and a mock link `mockLinkTTL` (an hour)
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.link(for:now:)`;
  `lily/Config/AppConfig+Attachments.swift:mockLinkTTL`].
- A link refresh answers `.messageNotFound` for a message below the caller's floor and `.attachmentNotFound` for a
  tombstone or another message's attachment
  [`lily/Features/Chat/Implementations/MockChatRepository+Attachments.swift:refreshAttachment(groupID:messageID:attachmentID:)`].
- The store is `nonisolated` with its state under a `Mutex`: the URL protocol reads it from a `URLSession` queue
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.state`].
- The URL protocol answers 200 with the bytes and their length, 404 for anything else, and allows no cache storage
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentURLProtocol.startLoading()`].
- The mock uploader moves the progress in `mockUploadSteps` steps over `mockUploadDelay`, paced by an injected
  `Sleep`, then stores the bytes [`lily/Features/Chat/Implementations/MockAttachmentUploader.swift:MockAttachmentUploader.upload(_:with:progress:)`].

### The mock mirrors the backend: polls and pins

- A vote looks up the message first (`.messageNotFound` for a missing or deleted row), then its poll (`.notAPoll`)
  [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:visiblePoll(groupID:messageID:)`].
- Duplicate or unknown option ids, or several on a single-answer poll, are `.voteFailed`
  [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:vote(groupID:messageID:optionIDs:)`].
- A vote replaces the caller's choice and moves the room's poll revision by one; the same choice again changes
  nothing and answers the current state
  [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:vote(groupID:messageID:optionIDs:)`].
- An anonymous poll keeps its voters (`.pollAnonymous`); a voter no roster names is answered under the placeholder
  name, never the one they voted with [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:voters(groupID:messageID:)`].
- A pin is judged in Laurel's order: the pinner's rights first (an admin, or anyone in a direct conversation; else
  `.insufficientRole`), then the row (`.messageNotFound` for a missing or deleted one), then `.notPinnable` for a
  system row [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:pinTarget(groupID:messageID:)`].
- A message already pinned answers the current list and posts nothing; a room at `maxPins` (50) is `.tooManyPins`
  [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:pin(groupID:messageID:)`;
  `lily/Config/AppConfig+Polls.swift:maxPins`].
- A pin posts the `messagePinned` note with the quote of its target; an unpin posts nothing
  [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:unpin(groupID:messageID:)`].
- A pin does not outlive its message: one whose message is older than `messageLifetime` is answered to nobody and
  counts for nothing against the cap [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:standingPins(in:)`;
  `lily/Config/AppConfig+Polls.swift:messageLifetime`].

### The mock mirrors the backend: rows of sessions and packs

- The rows are added when a direct conversation is read, for every booking and pack between its two people as the
  coaches world holds them by then, on that world's clock
  [`lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift:addBookingRows(to:)`].
- Each row is added once, under its once key: one per booking and event, one per proposal for a row about a new
  time, one per pack and event [`lily/Features/Chat/Implementations/MockBookingRows.swift:MockBookingRow.onceKey(of:)`;
  `lily/Features/Chat/Implementations/MockPackRows.swift:MockPackRows.onceKey(of:_:)`].
- Missing rows are added in the order they happened; two of one moment keep their earned order, a pack's
  before a session's; no row is stamped earlier than the row before it
  [`lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift:addBookingRows(to:)`].
- A row is sent as the side that acted (`actor(of:)`); a request that reached its start unanswered stands in the
  booker's name [`lily/Features/Chat/Implementations/MockBookingRows.swift:MockBookingRow.actor(of:)`].
- A booking earns, in this order: the request; the approval and then its invitation, or the decline; each ended
  proposal and what became of it; the proposal that stands; the lapse; a withdrawal or else a cancellation; the
  notes [`lily/Features/Chat/Implementations/MockBookingRows.swift:MockBookingRows.earned(at:)`].
- A request confirmed by taking a proposed time has no approval row; a request taken back while it waited is told as
  a withdrawal, never a cancelled session; a cancellation with no known side posts nothing
  [`lily/Features/Chat/Implementations/MockBookingRows.swift:MockBookingRows.calledOff`].
- The request and the coach's answer carry the start the booker asked for; a row that settles the session names the
  place only when the booking has a venue; a cancellation names which side called it off
  [`lily/Features/Chat/Implementations/MockBookingRows.swift:MockBookingRow.payload(of:asked:)`].
- The invitation is an ordinary text message stored under `invitation-<booking id>`, so a repeat stores nothing new
  [`lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift:invitationClientID(for:)`].
- A pack earns the request, then by its status the approval, the decline, the withdrawal, or the approval and the
  close; a close with no known side posts no close row
  [`lily/Features/Chat/Implementations/MockPackRows.swift:MockPackRows.earned`].
- Three things the backend's row does are not mirrored, because a row added on a read is not posted: it neither
  starts the conversation nor moves it up Mine, it marks nothing unread, and it does not arrive live in an open chat
  [`lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift:addBookingRows(to:)`].
- A proposal dropped with the coach's answer or a cancellation, and notes the coach took down again, are told only
  in a conversation read in time: the coaches world keeps no word of them
  [`lily/Features/Chat/Implementations/MockBookingRows.swift:MockBookingRows`].

### Fixtures

- `MockChatFixtures` is pure: `now` is passed in, never read
  [`lily/Features/Chat/Implementations/MockChatFixtures.swift:MockChatFixtures.messages(in:callerID:callerName:now:count:)`].
- Fixture ids sort like ULIDs and are shared with the group fixtures, so a group's `lastMessageId` and the caller's
  read marker name real rows [`lily/Features/Chat/Implementations/MockChatFixtures.swift:MockChatFixtures.messageID(groupID:index:)`].
- A room's last row is at the moment its group says (`lastMessageAt`), so opening it never moves it in Mine
  [`lily/Features/Chat/Implementations/MockChatFixtures.swift:MockChatFixtures.messages(in:callerID:callerName:now:count:)`].
- An event room or a group chat made in a run starts empty; only the scripted rooms (Marta's conversation, the
  table-tennis tournament, the sunset event, the fixture group chat) carry scripted lines
  [`lily/Features/Chat/Implementations/MockChatFixtures.swift:MockChatFixtures.scriptedMessages(in:callerID:callerName:now:lastMessageAt:)`].
- The Padel room's poll and pin note replace rows the room already has, so every id, the room's size and its last
  line stay [`lily/Features/Chat/Implementations/MockChatFixtures+Polls.swift:decorated(_:groupID:)`].
- The bundled fixtures of `MockMediaPreparer` are data sets in `Assets.xcassets`, so `lily/` stays Swift and assets
  only [`lily/Features/Chat/Implementations/MockMediaPreparer.swift:MockMediaPreparer.asset(named:)`].

## Side Effects

- Network: `RemoteChatRepository` through `APIClient` (the messages, read, uploads, attachment, vote, polls, voters
  and pin paths of `AppConfig.API.Paths`); `URLSessionAttachmentUploader` PUTs to presigned targets on its own
  session [`lily/Config/AppConfig+Chat.swift:messages(id:)`].
- Disk: `DiskAttachmentCache` under `Caches/Attachments` (and the preview copies it sweeps); the preparers write
  `<id>.jpg`, `<id>` + the thumbnail suffix, `<id>.mp4` and copied files into the folder they are handed;
  `MockMediaPreparer` writes its fixtures to the temporary directory
  [`lily/Features/Chat/Implementations/ImagePreparer.swift:ImageEncoding.write(_:id:suffix:in:)`].
- The shared `URLCache` is emptied at a session's end
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache.clear()`].
- Other stores: `InMemoryChatHistoryCache` tells `RoomActivityRecorder.noteMessage` and `MessageLinks.forget()`;
  `MockChatRepository` writes `MockGroupRepository` (`noteMessage`, `markRead`, `hideConversation`,
  `unhideConversation`) and posts to `MockRealtimeTransport`
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.post(_:in:echoAfter:)`].
- Logs: `.chat` for prepared drafts (sizes and types only), upload failures and the mock's sends, tickets, clears
  and added rows; `.cache` for the room cache's drops, compactions and sign-out clear, and the disk cache's
  eviction, refusals and clear. Ids only.

## Verification

Unit tests (`lilyTests/Chat/` unless a folder is named):

- The backend: `RemoteChatRepositoryTests.swift`, `URLSessionAttachmentUploaderTests.swift`, `UploadProgressTests.swift`,
  `Networking/SessionsKeepNoResponsesTests.swift`.
- Caches: `DiskAttachmentCacheTests.swift`, `DiskAttachmentCacheFailureTests.swift`, `DiskAttachmentCachePathTests.swift`,
  `ChatHistoryCacheActivityTests.swift`, `ChatHistoryCacheSessionTests.swift`.
- Preparers: `ImagePreparerTests.swift`, `ImagePreparerPrivacyTests.swift`, `VideoPreparerTests.swift`,
  `FilePreparerTests.swift`, `MockMediaPreparerTests.swift`, `UnsentFilesTests.swift`.
- The mock repository: `MockChatRepositoryTests.swift`, `MockChatRepositoryRoomTests.swift` (a client id per
  sender: `aClientIDAnotherSenderUsedStoresTheCallersOwnRow`),
  `MockChatRepositoryCatchUpTests.swift`, `MockChatRepositoryReplyTests.swift`, `MockChatRepositoryPollTests.swift`,
  `MockChatRepositoryPinExpiryTests.swift`, `MockChatRepositoryAttachmentTests.swift`,
  `MockChatRepositoryUploadExpiryTests.swift`, `ChatViewModelOverMockTests.swift`.
- Rows of sessions and packs: `MockChatRepositoryBookingRowsTests.swift`, `MockChatRepositorySessionChangeRowsTests.swift`,
  `MockChatRepositoryLapseRowTests.swift`, `MockChatRepositoryPackRowsTests.swift`, `MockProposalEndingRowsTests.swift`,
  `MockWithdrawnRequestTests.swift`, `Coaches/MockLapseRulesTests.swift`, `Coaches/MockPackBackendRulesTests.swift`.
- Wiring: `App/AppDependenciesChatTests.swift`; `Support/RealtimeHarness.swift` builds the mock world for the
  realtime suites.

UI tests (`lilyUITests/`) run over the mock world: `LilyChatTests.swift` and its `+Attachments`, `+Video`,
`+Polls`, `+Rows`, `+DeletedQuote` files; `LilyCoachSessionsTests+ChatCards.swift`, `LilyCoachingTests+ChatCards.swift`,
`LilyCoachingTests+PackCards.swift`, `LilyCoachBookingTests+PackCards.swift` for the rows of sessions and packs.
