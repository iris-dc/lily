> The contract of `lily/Features/Chat/Implementations` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Chat/Implementations/EGM.md`.

# Chat Implementations

Source: `lily/Features/Chat/Implementations/`

## Overview

The concrete types behind the protocols in [Interfaces](../Interfaces/EGM.md): two `ChatRepository`s (remote, one `APIRequest` per route against Laurel's `/api/groups/{id}` chat routes, and mock, in-memory rooms that mirror the backend's rules and echo writes over the mock realtime bus), the fixtures the mock rooms are built from, `MockBookingRows` (2026-12-12, Phase 3: the rows a booking has earned in the mock conversation of its two people, read off the mock coaches world, a new time proposed and what became of it and the coach's notes among them), the `ChatHistoryCache` kept in memory, the `AttachmentCache` kept under `Caches/Attachments`, the attachment pipeline (`DeviceMediaPreparer` delegating to the image, video and file preparers, the presigned `URLSessionAttachmentUploader`), their mock stand-ins (`MockMediaPreparer`, `MockAttachmentUploader`, `MockAttachmentStore` with the `URLProtocol` that serves `mock://` links), and the display-link `FrameClock`. The value types they produce are in [Models](../Models/EGM.md); the services that call them in [Services](../Services/EGM.md). Everything runs without AWS credentials: the mocks need no backend.

Since 2026-12-12 (Phase 4, session packs) one more file, `MockPackRows.swift`: the rows a pack of sessions has
earned in the mock conversation of its two people, read off where the pack stands in the mock coaches world
(the request, the coach's approval or decline, the request taken back, a close). `MockChatRepository` adds them
on the read that adds the sessions' rows, each once, in one order with them. `RemoteChatRepository` did not
change: a `pack_update` row arrives as any other message of a page or of the live channel and decodes by
[Models](../Models/EGM.md) (`ChatMessage.pack`). The feature's record is `docs/notes/coaches.md` ("Phase 4") and
`docs/notes/chat.md`, both 2026-12-12.

Since 2026-12-13 the mock conversation tells two more things of a session, as the backend does since that date:
a request that reached its start unanswered (a row in the booker's name, earned from the start on) and a request
its author took back while it waited (a withdrawal, never a cancelled session); a row that settles a session
names a place only where the booking has a venue; and the rows are read on the coaches world's own clock. Two
files changed, `MockBookingRows.swift` and `MockChatRepository+Bookings.swift`; none was added. The record is
`docs/notes/chat.md`, 2026-12-13.

Citations are `[file:symbol]`, files relative to the repository root.

## Interface

- `RemoteChatRepository` (`final class`, `ChatRepository`): `init(client: any APIClient)`; every method is one `client.send(request, failingWith:)` [`lily/Features/Chat/Implementations/RemoteChatRepository.swift`:`RemoteChatRepository`]:
  - `newest`, `older(before:)`, `newer(after:)`: `GET /api/groups/{id}/messages` with `limit=50` (`historyPageSize`), `before={id}&limit=50`, `after={id}&limit=200` (`catchUpPageSize`), decoding `MessagePage` [`page(groupID:query:)`];
  - `send`: `POST /api/groups/{id}/messages`, body `draft.payload`, decoding `SentMessage`; `delete`: `DELETE /api/groups/{id}/messages/{mid}` decoding `ChatMessage`; `markRead`: `PUT /api/groups/{id}/read`, body `ReadMarkerPayload`, decoding `ReadMarker`; `clearHistory`: `DELETE /api/groups/{id}/messages` decoding `ClearedHistory`;
  - `requestUpload`: `POST /api/groups/{id}/uploads`, body `UploadRequestPayload`, decoding `UploadTicket`; `refreshAttachment`: `GET /api/groups/{id}/messages/{mid}/attachments/{aid}` decoding `AttachmentLink`;
  - `vote`: `PUT /api/groups/{id}/messages/{mid}/vote`, body `VotePayload`, decoding `VoteResult`; `polls`: `GET /api/groups/{id}/polls?ids={comma-joined}` decoding `PollStates`; `voters`: `GET /api/groups/{id}/messages/{mid}/votes` decoding `PollVoters`; `pin` / `unpin`: `PUT` / `DELETE /api/groups/{id}/pins/{mid}` decoding `PinList` [`lily/Config/AppConfig+Groups.swift`:`group(id:)`, `limit`; `lily/Config/AppConfig+Chat.swift`:`messages(id:)`, `message(id:messageID:)`, `read(id:)`, `before`, `after`; `lily/Config/AppConfig+Attachments.swift`:`uploads(id:)`, `attachment(id:messageID:attachmentID:)`; `lily/Config/AppConfig+Polls.swift`:`vote`, `voters`, `polls`, `pin`, `ids`].
- `MockChatRepository` (`final class`, `ChatRepository`): `init(groups: MockGroupRepository, transport: MockRealtimeTransport, identity: any IdentityProvider, logger: any Logging, attachments: MockAttachmentStore, autoReplies: Bool, deletedSender: Bool = false, bookings: MockCoachRepository? = nil, now: () -> Date = { .now }, sleep: Sleep = systemSleep)` (no defaults for the store and `autoReplies`; both callers pass them; `bookings`, 2026-12-07, is the mock coaches world when the run has one, kept as `let bookings`); internal state `rooms: [String: [ChatMessage]]`, `pins: [String: [PinnedMessage]]` (oldest first), `pollRevisions: [String: Int]`, `pollVoters`, `postedBookingRows: Set<String>` (2026-12-12, Phase 3: the once keys of the booking rows added to the conversations), and private `floors: [String: String]` (the caller's history floor per room) and `groups`; `callerID` (`identity.currentUserID ?? ""`) and `callerName` (`AppBranding.Groups.Create.mockOwnerName`), the one spelling of the caller for the fixtures and the stamps; helpers `room(_:)`, `visibleRoom(_:)`, `post(_:in:echoAfter:)`, `nextID(in:)`, `storedAttachments(_:in:by:)`, and in `+Polls.swift` the private `visibleMessage(_:in:)` (a non-deleted row by id, else `.messageNotFound`) and `visiblePoll(groupID:messageID:)` (the room, the message, then its poll, else `.notAPoll`: Laurel's `requirePoll`); the attachment routes are in `+Attachments.swift`, polls and pins in `+Polls.swift`, and in `+Bookings.swift` (split out under the type-body limit) the rows a conversation carries for the sessions asked between its two people: since 2026-12-11 (Phase 2) `addBookingRows(to: SportGroup)` (the requests, what became of them and the coach's invitation; `addRequestRows(to:)`, the requests alone, from 2026-12-07 until then) and `static func invitationClientID(for bookingID: String) -> String` (`invitation-<booking id>`); which rows a booking has earned is `MockBookingRows`, next bullet, since 2026-12-12 (Phase 3; until then the file's private `BookingRow`, a `nonisolated enum` of `.requested`, `.update(BookingEvent)` and `.invitation(String)`, removed 2026-12-12) [`lily/Features/Chat/Implementations/MockChatRepository.swift`:`MockChatRepository`, `postedBookingRows`; `lily/Features/Chat/Implementations/MockChatRepository+Attachments.swift`:`requestUpload(groupID:_:)`; `lily/Features/Chat/Implementations/MockChatRepository+Polls.swift`:`vote(groupID:messageID:optionIDs:)`; `lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`, `invitationClientID(for:)`].
- The rows a booking has earned in a mock conversation (2026-12-12, Phase 3), three `nonisolated` types in
  `MockBookingRows.swift`. `MockBookingRow` (`enum`), one row the backend would have posted for a booking:
  `.requested`, `.update(BookingEvent)` (the coach's approval or decline, a cancellation, the coach's notes and,
  since 2026-12-13, the request's lapse at its start and its withdrawal while it waited),
  `.invitation(String)`, `.proposed(BookingProposal, replacing: Date)` (a new time proposed, in place of the
  start the session had then) and `.answered(EndedProposal)` (what became of a proposed time); `kind:
  MessageKind`, `isInvitation: Bool`, `isAnswer: Bool` (the coach's approval or decline of the request), `name:
  String`, `onceKey(of: Booking) -> String`, `actor(of: Booking) -> BookingRole`, `moment(of: Booking) -> Date?`,
  `text(of: Booking) -> String?` and `payload(of: Booking, asked: Date) -> BookingRef?`. `MockBookingRows`
  (`struct`): `booking: Booking`, `invitation: String?` (what the coach sent with the approval), `ended:
  [EndedProposal]` (the booking's proposed times that no longer wait, oldest first); `earned(at now: Date) ->
  [MockBookingRow]` (since 2026-12-13; the property `earned: [MockBookingRow]` until then, which no clock could
  tell a lapse to), `askedStart: Date` and `postings(at now: Date) -> [MockBookingPosting]`. Same file, since
  2026-12-13: `nonisolated extension Booking { var isWithdrawnRequest: Bool }` (a request the person who asked
  took back while it still waited, as the mock world keeps it). `MockBookingPosting` (`struct`):
  `row`, `booking`, `key: String`, `payload: BookingRef?`, `at: Date`. `BookingProposal` and `EndedProposal` are
  the Coaches feature's (`lily/Features/Coaches/Models/BookingProposal.swift`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift`)
  [`lily/Features/Chat/Implementations/MockBookingRows.swift`:`MockBookingRow`, `MockBookingRows`,
  `MockBookingPosting`].
- The rows a pack of sessions has earned in a mock conversation (2026-12-12, Phase 4), three `nonisolated`
  types in `MockPackRows.swift`. `MockPackRows` (`struct`): `pack: SessionPack` (the pack as the coaches world
  keeps it and as the caller reads it), `earned: [PackEvent]` (every event the pack has earned, in the order
  they happened), `postings(at now: Date) -> [MockPackPosting]` and `static onceKey(of pack: SessionPack, _
  event: PackEvent) -> String`. `MockPackPosting` (`struct`): `pack`, `event`, `key: String`, `by: BookingRole`
  (the side that posted it), `payload: PackRef`, `at: Date`. `MockCoachingPosting` (`enum`): `.pack(MockPackPosting)`
  or `.booking(MockBookingPosting)`, with `key` and `at`, so a conversation's pack rows and booking rows are
  placed in one order. `SessionPack` is the Coaches feature's (`lily/Features/Coaches/Models/SessionPack.swift`),
  `PackRef` and `PackEvent` are [Models](../Models/EGM.md)'s
  [`lily/Features/Chat/Implementations/MockPackRows.swift`:`MockPackRows`, `MockPackPosting`,
  `MockCoachingPosting`]. `MockChatRepository` gained no public member for them: its `postedBookingRows` now
  holds the packs' once keys beside the bookings', and `addBookingRows(to:)` adds both
  [`lily/Features/Chat/Implementations/MockChatRepository.swift`:`postedBookingRows`;
  `lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`].
- `MockChatFixtures` (`nonisolated enum`): `senders` (Marta, Jonas, Ayşe), `replies` (the four auto-reply lines), `conversationLastMessageAge` (`2 * TimeInterval.hour`); `messageID(groupID:index:)` (`01J8MOCK` + a two-symbol group code + a 16-digit index), `sentMessageID(groupID:sequence:)` (index `1_000_000 + sequence`), `newestMessageID(for:)`, `lastMessageID(for:) -> String?` (nil for a room with no fixture rows: the badminton open's `rowCount` is 0 and its `messages` answer is empty whatever `count` asks — a just-announced room, 2026-11-15), `lastReadMessageID(for:)` (three rows before the newest); `messages(in: SportGroup,callerID:callerName:now:count: Int?)` (the last row's moment is the group's `lastMessageAt ?? createdAt`; `count` nil means the room's fixture size) builds a room: Marta's conversation (six lines 120 s apart: Marta, the caller twice, Marta three times), the table-tennis tournament room (nine rows including `tournamentStarted`, `matchResult`, `matchDisputed` notes; `MockChatFixtures+Tournament.swift`), the sunset event room's five lines (`MockChatFixtures+Events.swift`; the scripted-rooms dispatch is `scriptedMessages`, keyed on the room's kind for event rooms, so every room of kind `event` but the sunset thread — a run-created game's included — is empty, 2026-11-15), the fixture group chat's five lines (`MockChatFixtures+GroupChats.swift`, 2026-12-01: `groupChatLines`, voiced by Noor, Tom, the caller, Ines and Noor, and `groupChatMessages(groupID:callerID:callerName:lastMessageAt:)`, which answers rows for `MockGroupChatFixtures.fridayPadelID` alone — the dispatch is keyed on the kind here too, so a group chat made in the run starts empty; both scripted threads are built by `scriptedRows(_:in:caller:lastMessageAt:)` in `MockChatFixtures+Events.swift`, nine minutes apart and ending at the room's `lastMessageAt`, a line without a sender being the caller's and carrying a `mock-client-<index>` client id), or `mockMessagesPerRoom` (12) text rows 540 s apart with an `eventCreated` system row at index 5 for the Kickers, Padel and Runners groups and a reply quote at the Kickers room's line 7; `decorated(_:groupID:)` replaces two Padel rows with Marta's public poll and Jonas's pin note; `pins(in:)`, `pollVoters(in:)` [`lily/Features/Chat/Implementations/MockChatFixtures.swift`:`MockChatFixtures`; `lily/Features/Chat/Implementations/MockChatFixtures+Polls.swift`:`decorated(_:groupID:)`; `lily/Features/Chat/Implementations/MockChatFixtures+GroupChats.swift`:`groupChatMessages(groupID:callerID:callerName:lastMessageAt:)`; `lily/Features/Chat/Implementations/MockChatFixtures+Events.swift`:`scriptedRows(_:in:caller:lastMessageAt:)`].
- `InMemoryChatHistoryCache` (`@Observable final class`, `ChatHistoryCache`, `SessionObserver`): `init(limit: Int = roomCacheLimit, activity: (any RoomActivityRecorder)? = nil, linkedText: MessageLinks = .shared, logger:)` (`linkedText`, 2026-12-03, is the bubbles' linked-text memo, which goes with the rooms it was read from); `cachedGroupIDs`, `room(for:)`, `store(_:for:)`, `drop(groupID:reason:)`, `compact(groupID:)`, `clear()`, `sessionDidEnd()` [`lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift`:`InMemoryChatHistoryCache`].
- `DiskAttachmentCache` (`final class`, `AttachmentCache`, `SessionObserver`): `init(directory: URL = defaultDirectory, previewDirectory: URL = PreviewFiles.directory, limitBytes: Int = diskCacheBytes, logger:, now:)`; `static var defaultDirectory` (`Caches/Attachments`); `fileURL(for:variant:)`, `store(_:for:variant:)`, `store(copying:for:variant:)`, `evict()`, `clear()`, `sessionWillEnd()`, `sessionDidEnd()`. `AttachmentCacheFiles` (`nonisolated enum`): `write(_:to:usedAt:)`, `copy(_:to:usedAt:)`, `touch(_:usedAt:)`, `evict(in:limitBytes:)`, `evict(_ listing: [Entry], limitBytes:) -> Eviction`, `clear(_:previews:) -> Clearing`, `cachedFiles(in:) -> [Entry]` [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift`:`DiskAttachmentCache`, `AttachmentCacheFiles`]. Since 2026-12-22 `AttachmentCacheFiles` keeps the clearing alone, `Clearing` and `clear(_:previews:) -> Clearing`: the generic file work (`write`, `copy`, `touch`, the two `evict`s, `cachedFiles`, `Eviction`, `Entry`) moved, unchanged, to `LRUFiles` in `lily/Core/System/LRUFiles.swift` ([System](../../../Core/System/EGM.md)), which the photo cache shares, and `DiskAttachmentCache` calls it there.
- `DeviceMediaPreparer` (`final class`, `MediaPreparer`): `init(logger:)` builds its `ImagePreparer`, `VideoPreparer` and `FilePreparer` (no worker injection: there is one composition); delegates `prepareImage`, `prepareVideo`, `prepareFile` [`lily/Features/Chat/Implementations/DeviceMediaPreparer.swift`:`DeviceMediaPreparer`].
- `ImagePreparer` (`final class`): `Limits` (`nonisolated struct`: `maxDimension` 2048, `jpegQuality` 0.85, `thumbnailMaxDimension` 512, `thumbnailMaxBytes` 200 KiB, `thumbnailFallbackQuality` 0.6), `init(limits:directory:logger:)`, `prepareImage(_:id:caps:)`; `ImageEncoding` (`nonisolated enum`): `prepare(_:id:limits:caps:in:)`, `writeThumbnail(_:id:limits:in:)`, `thumbnailNote(for:)` [`lily/Features/Chat/Implementations/ImagePreparer.swift`:`ImagePreparer`, `ImageEncoding`].
- `VideoPreparer` (`final class`): `Limits` (`maxDurationSeconds` 180, `exportPreset` `AVAssetExportPreset1280x720`, `thumbnailTime` 0.5 s, `thumbnail: ImagePreparer.Limits`), `init(limits:directory:logger:)`, `prepareVideo(at:id:caps:)`; `VideoEncoding` (`nonisolated enum`): `prepare(at:id:limits:caps:in:)`, `positiveDimension(_:)`, `wholeSeconds(_:)` [`lily/Features/Chat/Implementations/VideoPreparer.swift`:`VideoPreparer`, `VideoEncoding`].
- `FilePreparer` (`final class`): `init(directory: URL = temporaryDirectory, logger:)`, `prepareFile(at:id:caps:)`; `FileCopying` (`nonisolated enum`): `prepare(at:id:caps:in:)`, `contentType(_:extension:)` [`lily/Features/Chat/Implementations/FilePreparer.swift`:`FilePreparer`, `FileCopying`].
- `MockMediaPreparer` (`final class`, `MediaPreparer`): `init(logger:)` wraps a `DeviceMediaPreparer`; the three `prepare*` methods delegate; `photoWithoutPicker()` answers the `MockAttachmentPhoto` data set, `videoWithoutPicker()` and `fileWithoutPicker()` write `MockAttachmentVideo` and `MockAttachmentFile` to the temporary directory as `clip.mp4` and `training-plan.pdf` [`lily/Features/Chat/Implementations/MockMediaPreparer.swift`:`MockMediaPreparer`; `lily/Config/AppConfig+Attachments.swift`:`mockPhotoAssetName`, `mockVideoFileName`, `mockFileName`].
- `URLSessionAttachmentUploader` (`final class`, `AttachmentUploader`): `init(session: URLSession = makeSession(), logger:)`; `static func makeSession()`; `upload(_:with:progress:)`; private `UploadProgressDelegate` (`nonisolated`, `Sendable`, `URLSessionTaskDelegate`) relays `totalBytesSent` [`lily/Features/Chat/Implementations/URLSessionAttachmentUploader.swift`:`URLSessionAttachmentUploader`, `UploadProgressDelegate`]. Since 2026-12-22 the PUT itself, the progress delegate and the session's making are `PresignedPut` in `lily/Core/Networking/PresignedPut.swift` ([Networking](../../../Core/Networking/EGM.md)), shared with the photo uploader: `makeSession()` here answers `PresignedPut.makeSession()`, the default `init` takes that session, and the file holds no delegate of its own.
- `MockAttachmentUploader` (`final class`, `AttachmentUploader`): `init(store: MockAttachmentStore, sleep: Sleep = systemSleep)`; `upload(_:with:progress:)` [`lily/Features/Chat/Implementations/MockAttachmentUploader.swift`:`MockAttachmentUploader`].
- `MockAttachmentStore` (`nonisolated final class`, `Sendable`): `issueTicket(groupID:_:uploader:now:caps:) throws -> UploadTicket`, `receive(_:for:variant:) throws`, `stored(_ refs:groupID:uploader:now:) throws -> [Attachment]`, `link(for:now:) -> AttachmentLink`, `data(for:variant:) -> Data?`, `url(of:variant:) -> URL` (`mock://attachments/<id>` and `/<id>/thumb`). `MockAttachmentURLProtocol` (`nonisolated final class`, `URLProtocol`): `static serve(_ store:)`, `static makeSession()` (ephemeral, this protocol only), `canInit` for the `mock` scheme [`lily/Features/Chat/Implementations/MockAttachmentStore.swift`: `MockAttachmentStore`, `MockAttachmentURLProtocol`].
- `DisplayLinkFrameClock` (`@MainActor final class`, `NSObject`, `FrameClock`): `start(_:)`, `stop()` [`lily/Features/Chat/Implementations/DisplayLinkFrameClock.swift`:`DisplayLinkFrameClock`].
- **2026-12-23.** `MockAttachmentStore.discardUpload(_ id: String)`
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.discardUpload`].

- **2026-12-24.** `MockAttachmentStore.claim(_ id: String, now: Date)`
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.claim`];
  `DeviceMediaPreparer.init(directory:logger:)` and `MockMediaPreparer.init(directory:logger:)`, the folder
  defaulting to `UnsentFiles.defaultDirectory` (no default since later the same day: the last polish below)
  [`lily/Features/Chat/Implementations/DeviceMediaPreparer.swift:DeviceMediaPreparer.init`].

- **2026-12-24, the last polish.** `DeviceMediaPreparer.init(directory:logger:)` and `MockMediaPreparer.init(directory:logger:)` take the
  folder with no default [`lily/Features/Chat/Implementations/DeviceMediaPreparer.swift:DeviceMediaPreparer`,
  `lily/Features/Chat/Implementations/MockMediaPreparer.swift:MockMediaPreparer`].
- `DiskAttachmentCache.init` since 2026-12-25: `responseCache: URLCache = .shared` after `previewDirectory`
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache`].

- **2026-12-25** (LH-01). `VideoPreparer.Limits.exportSteps: [VideoExportStep]` replaces `exportPreset`;
  `VideoEncoding.presetsWorthExporting(_:estimates:cap:)` (generic over what a preset is),
  `VideoEncoding.estimatedBytes(of:at:) async -> Int64?`
  (`lily/Features/Chat/Implementations/VideoPreparer.swift:VideoEncoding`). `VideoExportStep` is in
  `lily/Features/Chat/Models/VideoExportStep.swift` (`preset: String`, `frame: CGSize?`, `scalesDown(_:)`).

## Invariants

- `RemoteChatRepository` retries nothing itself: each route is a single `client.send`, and the fallback error is fixed per route (reads, `delete`, `markRead`, `clearHistory`, `polls`, `voters` fall back to `.chatUnavailable`; `send` to `.messageSendFailed`; `requestUpload` to `.attachmentUploadFailed`; `refreshAttachment` to `.attachmentUnavailable`; `vote` to `.voteFailed`; `pin` and `unpin` to `.pinFailed`); backend `{code, message}` bodies map through the shared `BackendErrorCode` [`lily/Features/Chat/Implementations/RemoteChatRepository.swift`:`RemoteChatRepository`].
- The mock mirrors the backend. Every route first needs `group.isMember` (`.notAMember`); a room's rows are built once per group id on first access for the caller of that moment, and under `autoReplies` with `mockLongRoomMessages` (300) rows. Under `deletedSender` (`-mock-deleted-user`, 2026-11-07) the Kickers room's seeding appends `MockChatFixtures.deletedSenderMessage(groupID:after:)`: sender `MockChatFixtures.deletedUserID` (`mock-user-deleted`, in no roster), `senderName` the backend placeholder with `deleted: true` — the by-sender scrub's shape — its id `messageID(index: rowCount)`, after every fixture row and below every id minted in the run [`lily/Features/Chat/Implementations/MockChatRepository.swift`:`room(_:)`; `lily/Features/Chat/Implementations/MockChatFixtures.swift`:`deletedSenderMessage(groupID:after:)`]. Pages are cut from the rows above the caller's floor in ascending id order: `newest` the last 50, `older` the 50 before the cursor, `newer` the first 200 after it, `hasMore` when more remain; every page carries the group's `channelEpoch`, the room's poll revision and pins [`lily/Features/Chat/Implementations/MockChatRepository.swift`:`room(_:)`, `visibleRoom(_:)`, `page(_:hasMore:in:)`; `lily/Config/AppConfig+Chat.swift`:`mockLongRoomMessages`].
- A session's rows in the mock (the request's row 2026-12-07; the updates and the invitation 2026-12-11, Phase 2;
  a new time and the notes 2026-12-12, Phase 3, in the next bullet; a pack's rows 2026-12-12, Phase 4, in the
  last bullet of this section).
  The backend posts a row into the conversation of the two when a session is asked for, as the booker with the
  note as its text, and one for what becomes of it, as whoever acted: the coach's approval, then the coach's
  invitation as an ordinary message when the approval carried one, the coach's decline, a cancellation by either
  side. The mock adds the rows when the conversation is read: `room(_:)` calls `addBookingRows(to:)`
  (`addRequestRows(to:)` until 2026-12-11, Phase 2) on every read, after the room's fixture rows exist. It does
  nothing without a coaches world (`bookings == nil`), for a room that is not a direct conversation, or for one
  without a counterpart. Otherwise it takes every session asked between the caller and the counterpart on either
  side (`MockCoachRepository.requests(with:)`), oldest first by `createdAt`, and for each the rows the booking has
  earned as it stands by then (`MockBookingRows.earned` since 2026-12-12, Phase 3; the private
  `BookingRow.rows(for:invitation:)` until then): always
  the request; the approval when the booking is `.approved`, or `.cancelled` with an `answeredAt` (an approval is
  told from its answer's stamp, which a later cancellation leaves in place), followed by the invitation when
  `MockCoachRepository.invitationMessage(for:)` holds words for the booking; the decline when it is `.declined`;
  the cancellation when it is `.cancelled` with a `cancelledBy` this build knows (one with no known side posts
  nothing, since nobody could be named as its sender; since 2026-12-13 a request taken back while it waited
  earns a withdrawal in the cancellation's place, and a request past its start a lapse, see the bullet of that
  date below). Each row is appended once. Since 2026-12-12 (Phase 3) once
  is kept by key, as the backend keeps one per booking and event: every earned row has a once key
  (`MockBookingRow.onceKey(of:)`: `<booking id>#<name>`, the name being `request`, `invitation` or the event's
  wire name), a row whose key `postedBookingRows` holds is left out, and the key joins the set as its row is
  appended. Until then the room's stored rows were searched: a request or an update was held already when a
  stored row of that kind named the booking (and, for an update, carried the same `event`), the invitation when
  a stored row carried `invitationClientID(for:)` as its `clientMessageId`; the invitation still carries that id
  (derived from the booking as the backend derives it). So the rows that stood are not written
  again however often the room is read, and a request, an answer or a cancellation made later in the run joins on
  the next read. Since 2026-12-12 (Phase 3) the rows one read adds stand in the order they happened across the
  bookings: sorted by their moment, two rows of one moment keeping the order they were earned in, the older
  booking's first (until then one booking's rows after another's, the oldest booking first; since 2026-12-12,
  Phase 4, the packs' rows are sorted in with them and a pack's row stands before a session's of the same
  moment, see the last bullet of this section). The sender is the
  side that acted (`MockBookingRow.actor(of:)`, the private `BookingRow.actor(of:)` until 2026-12-12: the booker
  for the request, the coach
  for an approval, a decline and the invitation, the booking's `cancelledBy` for a cancellation), named by the
  booking's `bookerId` and `bookerName` or `coachId` and `coachName`, and by the caller's own id and name where
  that side is the caller's marker (`MockCoachFixtures.callerMarker`). What a row carries: the request is
  `.bookingRequested` with the booking's note as `text` (`nil` without one) and a `BookingRef` of the booking's
  id, its offer's name and minutes, and a start; an update is `.bookingUpdate` with no `text` and the same four
  plus `event`, on an approval also `locationName`, `latitude`, `longitude` and `meetingPoint` as the booking
  holds them (since 2026-12-13 only where the booking has a venue), on a cancellation also `cancelledBy`; the invitation is `.text` with the coach's words, no
  `booking`, and the derived `clientMessageId`. The start is the booking's `startsAt` on a cancellation; on the
  request and the coach's answer it is, since 2026-12-12 (Phase 3), the start that was asked for
  (`MockBookingRows.askedStart`: the start the first accepted time replaced, or the one the booking still has),
  whatever time the session moved to since (the booking's `startsAt` until then, the same while no session
  could move). A row is always appended after every row the room holds, its id
  minted by `nextID(in:)`, and stamped `max(its moment, the last row's sentAt)`: never earlier than the row
  before it, since a room's rows run forward in time. Its moment is the booking's `createdAt` for the request,
  its `answeredAt` for the coach's answer and the invitation, and `now()` where the booking keeps none (a
  cancellation keeps no time, so its row is stamped as it is added; since 2026-12-13 the clock is the coaches
  world's, `bookings.now()`, not the chat mock's own). A row added this way is not posted
  (`post(_:in:echoAfter:)` is not called), so three things the backend's row does are not mirrored: it neither
  starts the conversation nor moves it up Mine (no `groups.noteMessage`, so the group's last message stays, and
  no `unhideConversation`), it marks nothing unread, and it does not arrive live in a chat that is open (no
  envelope on the mock realtime bus)
  [`lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`,
  `invitationClientID(for:)`, `append(_:to:)`; `lily/Features/Chat/Implementations/MockBookingRows.swift`:`earned`,
  `askedStart`, `postings(at:)`, `onceKey(of:)`, `actor(of:)`, `moment(of:)`, `payload(of:asked:)`;
  `lily/Features/Chat/Implementations/MockChatRepository.swift`:`room(_:)`, `postedBookingRows`,
  `post(_:in:echoAfter:)`; `lily/Features/Coaches/Implementations/MockCoachRepository.swift`:`requests(with:)`,
  `invitationMessage(for:)`].
- The rows of a new time and of the notes in the mock (2026-12-12, Phase 3). `MockBookingRows.earned` reads them
  off what the coaches world keeps of the booking, after the request and the coach's answer and in this order.
  For every proposed time that was taken, turned down or taken back (`ended`: the booking's entries of
  `MockCoachRepository.endedProposals`, oldest first), its proposal and then what became of it
  (`.proposed(past.proposal, replacing: past.replacedStartsAt)`, then `.answered(past)`: `time_accepted`,
  `time_declined` or `time_withdrawn`). Then the proposal the booking carries (`.proposed(standing, replacing:
  booking.startsAt)`), then the cancellation, then the notes (`.update(.notes)`) while the booking carries
  notes. A request that was confirmed by taking a proposed time has no approval of its own and no invitation:
  where one of the ended proposals `confirmedARequest`, its `time_accepted` row says it. Senders
  (`actor(of:)`): a proposal is its proposer's (`proposal.by`), what became of it is the row of the side the
  world names (`ended.by`: whoever accepted or declined, the proposer on a withdrawal), the notes are the
  coach's. Moments (`moment(of:)`): a proposal when it was made (`proposal.createdAt`), its answer when it was
  given (`ended.at`), the notes when they were first written (`notes.writtenAt`). Once keys: a row about a new
  time adds its proposal's id (`<booking id>#time_proposed#<proposal id>`, and the same form under the answer's
  event), so each proposal is told once, its own, a later proposal of the same time included, and a proposal's
  row keeps its key once the proposal is answered; the notes' key is `<booking id>#notes`, so an edit adds no
  row, and neither do notes written again after a removal. What the rows carry (`payload(of:asked:)`), with the
  session's start as the row's event left it: a proposal, and one turned down or taken back, the start it would
  have replaced as `startsAt` beside the proposed start and end (`proposedStartsAt`, `proposedEndsAt`); an
  accepted one the proposed start as `startsAt`, which is the session's by then, no proposed time, and the place
  and the meeting point as an approval's row has them (the two events that `settlesTheSession`); the notes the
  session as it stands, with no `text`: the row carries no word of them. So far a conversation tells the same
  whenever it is first read: a proposal that was answered or taken back before the first read brings both its
  rows, as its proposer's and as whoever acted, with the same `booking` payloads as a conversation that showed
  the proposal while it stood
  [`lily/Features/Chat/Implementations/MockBookingRows.swift`:`MockBookingRows`, `earned`, `postings(at:)`,
  `onceKey(of:)`, `actor(of:)`, `moment(of:)`, `payload(of:asked:)`;
  `lily/Features/Coaches/Implementations/MockCoachRepository.swift`:`endedProposals`;
  `lily/Features/Coaches/Implementations/MockCoachRepository+SessionChanges.swift`:`EndedProposal`;
  `lily/Features/Chat/Models/BookingEvent.swift`:`settlesTheSession`].
- Known gaps of the mock's booking rows (2026-12-12, Phase 3), as the comment on `MockBookingRows` admits them:
  two things the coaches world keeps no word of, which the backend's conversation tells whenever it is read and
  the mock's only where it was read in time. First, a proposal that went with its booking. The coach's approval
  or decline of the request and a cancellation drop the proposal from the booking and record no
  `EndedProposal`, so its `time_proposed` row is earned only while the proposal stands: a conversation read
  while it stood keeps that row, and the booking's own row (`approved`, `declined` or `cancelled`) is the only
  one that follows it; a conversation first read afterwards tells nothing of the proposal, where the backend
  keeps the `time_proposed` row it posted. Second, notes the coach took down again. The notes' row is earned
  only while the booking carries notes, so a conversation first read after the removal has no such row, where
  the backend's stays. A row that was added is not taken back, since nothing removes a row from `rooms`: in a
  conversation that showed the notes' row it stays when the notes are removed, as the backend's does
  [`lily/Features/Chat/Implementations/MockBookingRows.swift`:`MockBookingRows`, `earned`;
  `lily/Features/Coaches/Models/Booking.swift`:`cancelling(by:)`, `answering(_:at:)`, `removingNotes()`;
  `lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`].
- A lapse, a withdrawal and a place only with a venue (2026-12-13). `MockBookingRows.earned(at:)` adds, after
  the proposal that stands and before the notes: `.update(.expired)` when `booking.status(now: now) == .expired`,
  the request that reached its start unanswered, and what the booking earned by being called off, which is
  `.update(.withdrawn)` when `booking.isWithdrawnRequest` (`status == .cancelled`, `cancelledBy == .booker`,
  `answeredAt == nil`) and otherwise, as before, `.update(.cancelled)` for a cancellation by a side this build
  knows. So the booker's cancel of a request that still waited is told as a withdrawal and never as a cancelled
  session, while the coach's cancel and a confirmed session's cancel stay cancellations. The world runs no timer:
  a request reads expired from its start, and its row is earned by the first read of the conversation after
  that, however late. Both rows stand in the booker's name (`actor(of:)` answers `.booker` for `.requested`,
  `.update(.expired)` and `.update(.withdrawn)`), the lapse's though nobody acted, as the backend's does. A
  lapse's moment is the start the request reached (`booking.startsAt`); a withdrawal keeps no time and is
  stamped as it is added. Each is posted once under `<booking id>#expired` or `<booking id>#withdrawn`. Their
  `BookingRef` speaks of the session as it stands (`booking.startsAt`) and carries the event alone: no place,
  and on a withdrawal no `cancelledBy`. A row that settles the session (an approval, a new time accepted)
  carries `locationName`, `latitude`, `longitude` and `meetingPoint` only where `booking.venue != nil`, as the
  backend names a place only with a venue: the spot of a coach without one is the centre of an area.
  `addBookingRows(to:)` takes its moment from `bookings.now()`, the coaches world's clock, which is the one a
  request reads expired by, so a test that moves that clock past a start earns the row
  [`lily/Features/Chat/Implementations/MockBookingRows.swift`:`earned(at:)`, `calledOff`, `actor(of:)`,
  `moment(of:)`, `payload(of:asked:)`, `card(of:event:startsAt:proposed:)`, `Booking.isWithdrawnRequest`;
  `lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`].
- What the mock cannot show of these (2026-12-13). A row added on a read is not posted, as before: it does not
  arrive live in a chat that is open, moves nothing up Mine and marks nothing unread, where the backend's
  lapse row is unread for both sides and arrives live (`ChatMessage.isUnprompted`,
  [`../../../Core/Realtime/EGM.md`](../../../Core/Realtime/EGM.md)); so no mock run shows a lapse's dot or the
  lists reading again on its arrival
  [`lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`].
- `MockChatRepository.send` is idempotent on `clientMessageID` (the stored row is answered when the sender matches, else `.messageSendFailed`); a text starting with `mockFailingPrefix` (`!fail`) is never stored and fails as `.network`; an empty payload is `.messageSendFailed`; a poll in a conversation is `.pollsNotAllowed`; a reply to a row below the floor, missing or deleted is `.replyTargetNotFound`, to a system row `.messageSendFailed`; every attachment named must be an object the caller uploaded into this room (`.attachmentNotFound`) [`lily/Features/Chat/Implementations/MockChatRepository.swift`:`send(groupID:_:)`, `replyQuote(for:in:_:)`; `lily/Features/Chat/Implementations/MockAttachmentStore.swift`:`stored(_:groupID:uploader:now:)`].
- `delete` needs the sender or an admin (`.insufficientRole`), answers an already deleted row unchanged before any pin removal, and removes the pin of a row it deletes; `clearHistory` mints a fresh id as the floor so every stored row leaves the caller's pages, parks the read marker at the floor and hides a conversation; ids minted in a run (`nextID`) come from one increasing sequence above `1_000_000`, so they sort after every fixture row and every earlier id, as the backend's ULIDs do [`lily/Features/Chat/Implementations/MockChatRepository.swift`:`delete(groupID:messageID:)`, `clearHistory(groupID:)`, `nextID(in:)`; `lily/Features/Chat/Implementations/MockChatFixtures.swift`:`sentMessageID(groupID:sequence:)`].
- Polls and pins in the mock: `vote` refuses a deleted or invisible row (`.messageNotFound`), a row without a poll (`.notAPoll`), duplicate or unknown option ids or several ids on a single-answer poll (`.voteFailed`); the same choice again changes nothing, a change bumps the room's `pollRevision`; `voters` of an anonymous poll is `.pollAnonymous`; `vote`, `voters` and `pin` judge a missing or deleted message through one lookup (`visibleMessage`, `.messageNotFound`), `vote` and `voters` then the poll (`visiblePoll`, `.notAPoll`), `pin` after the rights check; `pin` and `unpin` need an admin outside a conversation (`.insufficientRole`), a system row is `.notPinnable`, a pin past `Pins.maxPins` (50) is `.tooManyPins`, pinning a pinned row returns the list unchanged, a pin posts a `messagePinned` note and an unpin posts nothing; `polls` does not enforce `refreshMaxIDs` [`lily/Features/Chat/Implementations/MockChatRepository+Polls.swift`:`vote(groupID:messageID:optionIDs:)`, `voters(groupID:messageID:)`, `pin(groupID:messageID:)`, `requirePinRights(in:)`; `lily/Config/AppConfig+Polls.swift`:`maxPins`].
- `refreshAttachment` in the mock answers `.messageNotFound` below the floor and `.attachmentNotFound` for a tombstone or another message's attachment [`lily/Features/Chat/Implementations/MockChatRepository+Attachments.swift`:`refreshAttachment(groupID:messageID:attachmentID:)`].
- `MockChatFixtures` is pure: `now` is passed in, never read; the Padel poll and pin note replace existing rows, so the room's ids, size and last line stay [`lily/Features/Chat/Implementations/MockChatFixtures+Polls.swift`:`decorated(_:groupID:)`]. The fixture group chat's row count is `groupChatLines.count` (the private `rowCount(for:)`), so `newestMessageID(for:)`, which `MockGroupChatFixtures.fridayPadel(now:)` reads for the room's last message and the caller's read marker, names the thread's last line (2026-12-01) [`lily/Features/Chat/Implementations/MockChatFixtures.swift`:`newestMessageID(for:)`].
- `InMemoryChatHistoryCache` writes nothing to disk; `compact` trims only a room over `limit` (`roomCacheLimit`, 300); `drop` logs only when a room was there; `store` tells `activity` only when the room's last message id changed; `sessionDidEnd` clears every room and the linked-text memo (`MessageLinks.forget()`) [`lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift`:`store(_:for:)`, `compact(groupID:)`, `sessionDidEnd()`; `lily/Config/AppConfig+Chat.swift`:`roomCacheLimit`].
- `DiskAttachmentCache` keeps `<id>` and `<id>.thumb` under `Caches/Attachments`; "used" is the file's modification date, bumped on every hit; eviction runs after every store, oldest first until the total is within `diskCacheBytes` (200 MiB); a file that will not go counts as failed and keeps its bytes, a file already gone comes off the total; `clear` attempts the cache and the preview copies each whatever became of the other and logs "cleared" only when both succeeded; `sessionWillEnd` sets the private `isEnding` and awaits `clear()` so the device is clean before the next account signs in, and until `sessionDidEnd` clears the flag both `store` overloads throw `CancellationError` before any file work (`.cache` debug "Attachment <id> store refused: the session is ending"), so nothing of the ended account re-creates the folder after its sweep [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift`:`fileURL(for:variant:)`, `evict()`, `clear()`, `sessionWillEnd()`, `sessionDidEnd()`, `refuseWhileEnding(_:)`, `AttachmentCacheFiles.evict(_:limitBytes:)` (`LRUFiles.evict(_:limitBytes:)` in `lily/Core/System/LRUFiles.swift` since 2026-12-22, by the same rules); `lily/Config/AppConfig+Attachments.swift`:`diskCacheBytes`, `cacheDirectoryName`].
- The preparers run their work off the main actor and tied to the caller (`DetachedWork.run`), checking cancellation between steps; only the draft comes back. Images: no decodable frame is `.attachmentTypeNotAllowed`; the source is downsampled to 2048 px through `ImageFile.downsampled` (`lily/Core/Media/Services` since 2026-12-22, `lily/Features/Chat/Services` before; EXIF orientation applied, never upscaled) and written as `<id>.jpg` at quality 0.85 (the JPEG bytes through `ImageFile.jpegData(_:quality:)` since 2026-12-22, a `nil` there being `.attachmentTypeNotAllowed` as a failed write was); the JPEG over `caps.imageMaxBytes` is `.attachmentTooLarge(caps:)`; the 512 px thumbnail is re-encoded at 0.6 over 200 KiB and left out when still over, and a thumbnail failure never refuses the picture [`lily/Features/Chat/Implementations/ImagePreparer.swift`:`ImageEncoding.prepare(_:id:limits:caps:in:)`, `thumbnailData(_:limits:)`].
- Videos: an unreadable asset or one without a video track is `.attachmentTypeNotAllowed`; over 180 s is `.attachmentTooLarge(caps:)` before any export; the export is 720p H.264 in `<id>.mp4` with `shouldOptimizeForNetworkUse` and, since 2026-12-23, `metadataItemFilter = .forSharing()`, so the file every member of the room downloads carries no position, make, model or system of the recording (the system's sharing filter leaves the recording date, `uiso/date`; pinned by `lilyTests/Chat/VideoPreparerTests.theExportLeavesWhereAndOnWhatTheClipWasShotBehind` over a clip `lilyTests/Support/VideoFiles.cameraClip(in:)` writes with those four items) [`lily/Features/Chat/Implementations/VideoPreparer.swift`:`VideoEncoding.export(_:to:preset:)`]; a failed export, the byte cap or any later step deletes the file before the error leaves, so no clip stays in tmp; the thumbnail frame is taken at `min(0.5 s, duration / 2)` and cannot fail the clip; dimension hints drop a zero and the duration hint is at least 1 s, as the backend's `@Positive` demands [`lily/Features/Chat/Implementations/VideoPreparer.swift`:`VideoEncoding.prepare(at:id:limits:caps:in:)`, `finish(fileURL:seconds:id:limits:caps:)`, `positiveDimension(_:)`, `wholeSeconds(_:)`].
- Files: read under the importer's security scope; not a regular file (a folder, a package) or an empty file is `.attachmentTypeNotAllowed`; unreadable or uncopyable is `.attachmentUnavailable`; over `caps.fileMaxBytes` is refused before the copy; the type is the system's, else the extension's, else `application/octet-stream` [`lily/Features/Chat/Implementations/FilePreparer.swift`:`FileCopying.prepare(at:id:caps:in:)`, `contentType(_:extension:)`].
- `URLSessionAttachmentUploader` uses its own session (`waitsForConnectivity`, request and resource timeouts `uploadTimeout` 120 s, foreground only); the file is PUT first, the thumbnail only when the ticket and the draft both have one; headers are the ticket's, set verbatim; a 2xx is the only success, the bucket's error body is never read, so no signed URL reaches a log; a `URLError` other than cancellation is `.network`, a refused PUT `.attachmentUploadFailed`; the share reported is file and thumbnail as one total and ends with `report(1)` [`lily/Features/Chat/Implementations/URLSessionAttachmentUploader.swift`:`makeSession()`, `upload(_:with:progress:)`, `put(_:to:id:onBytesSent:)`; `lily/Config/AppConfig+Attachments.swift`:`uploadTimeout`]. Since 2026-12-22 the session, the verbatim headers, the 2xx rule and the unread error body are `PresignedPut`'s promises (`lily/Core/Networking/PresignedPut.swift`); the uploader maps `PresignedPut.Failure.connection` to `.network` and `.refused(status:)` to `.attachmentUploadFailed`, logs each in the attachment's name, and keeps the order of the two PUTs and the share.
- `MockAttachmentStore` is `nonisolated` with its state under a `Mutex`, because the URL protocol reads it from a `URLSession` queue; a ticket passes `UploadPolicy.check` first; `receive` for a ticket nobody issued is `.attachmentNotFound`; `stored` needs every ref uploaded in full (thumbnail included when requested) by the same uploader into the same group; tickets live `mockUploadTicketTTL` (900 s), links `mockLinkTTL` (3600 s); the protocol answers 200 with the bytes and a `Content-Length`, 404 otherwise, never caching [`lily/Features/Chat/Implementations/MockAttachmentStore.swift`:`issueTicket(groupID:_:uploader:now:caps:)`, `receive(_:for:variant:)`, `MockAttachmentURLProtocol.startLoading()`; `lily/Config/AppConfig+Attachments.swift`:`mockUploadTicketTTL`, `mockLinkTTL`].
- `DisplayLinkFrameClock.start` stops any earlier link first; `stop` invalidates the link and drops the callback [`lily/Features/Chat/Implementations/DisplayLinkFrameClock.swift`:`start(_:)`, `stop()`].
- A pack's rows in the mock (2026-12-12, Phase 4). The backend posts a `pack_update` row into the conversation
  of the two for what becomes of a pack of sessions, as whoever acted, once per pack and event
  (`coaches-contact-plan.md`, 4.2 and 4.4). `MockPackRows.earned` reads the events off where the pack stands:
  `.requested` alone while it is `.pending` (and for a status this build cannot name); `.requested`, `.approved`
  for an `.active` one; `.requested`, `.declined` for a `.declined` one; `.requested`, `.cancelled` for a
  `.cancelled` one (the request taken back); `.requested`, `.approved`, `.closed` for a `.closed` one whose
  `closedBy` is a side this build knows, and without the close otherwise. So a pack that finished, which the
  backend closes with no side named, posts no close, as the backend posts none, and neither does a close by a
  side a newer backend names, since nobody could be named as its sender. `postings(at:)` gives each earned
  event its once key (`onceKey(of:_:)`: `pack-<pack id>#<event's wire name>`, never a booking's key), the side
  that posted it (the person who asked for `.requested` and `.cancelled`, the coach for `.approved` and
  `.declined`, the closing side for `.closed`), its payload (a `PackRef` of the pack's id and coach, the offer's
  name, the size and the price as the pack holds them, the event, and `closedBy` on the close alone) and its
  moment: `createdAt` for the request, `answeredAt` for the coach's answer, `closedAt` for a withdrawal and a
  close, and the read's `now` where the pack keeps none. `addBookingRows(to:)` takes every pack between the
  caller and the counterpart on either side (`MockCoachRepository.packs(with:)`, oldest first), wraps its
  postings and the bookings' as `MockCoachingPosting`s, leaves out those whose key `postedBookingRows` holds,
  and appends the rest in one order by moment; the packs' postings are listed first, so of two rows of one
  moment the pack's stands first (a session is taken from a pack that stands). A pack's row is a `ChatMessage`
  of kind `.packUpdate` with the payload as its `pack`, no text and no `clientMessageId`, an id from `nextID(in:)`
  and a `sentAt` never earlier than the room's last row (the pack's `createdAt` for an empty room); its sender
  is the acting side's id and name off the pack (`coachId` and `coachName`, or `bookerId` and `bookerName`), and
  the caller's own name where that id is the caller's. As every row added on a read it is not posted: it neither
  starts the conversation nor moves it up Mine, marks nothing unread and does not arrive live. The guards are
  the booking rows': nothing without a coaches world, for a room that is not a direct conversation, or for one
  without a counterpart [`lily/Features/Chat/Implementations/MockPackRows.swift`:`earned`, `postings(at:)`,
  `onceKey(of:_:)`; `lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`,
  `append(_:to:)`; `lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift`:`packs(with:)`].
- What the mock conversations tell of packs as seeded (2026-12-12, Phase 4; the fixtures are
  `lily/Features/Coaches/Implementations/MockCoachFixtures+Packs.swift`,
  [`../../Coaches/Implementations/EGM.md`](../../Coaches/Implementations/EGM.md)): with Marta the caller's
  request and her approval of the running pack (`callerActivePackID`), above the sessions taken from it; with
  Aylin the request that waits (`callerPendingPackID`); under `-mock-coach`, with Piotr his waiting request
  (`piotrPackRequestID`) and with Mia her request and the caller's approval (`miaPackID`). A decline, a
  withdrawal and a close are rows only after the act in the same run, on the next read of the conversation
  [`lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`].
- **2026-12-23, the mock bucket keeps an unsent upload for a day.** `MockAttachmentStore.stored(_:groupID:uploader:now:)`
  refuses the whole send with `.attachmentNotFound`, changing nothing, unless every ref names an object that is
  uploaded, the caller's, the room's and kept: sent with a message before, or less than
  `AppConfig.Chat.Attachments.mockUploadRetention` old by its ticket. A send that passes marks its objects
  sent, and they stay for good. `discardUpload(_:)` removes an object no message was sent with and leaves a
  sent one [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.stored`]. A replay
  is answered by `MockChatRepository.send` before the store is asked, as before.

- **2026-12-24, the mock bucket's markers (adds to the entry of 2026-12-23).** `stored(_:groupID:uploader:now:)`
  judges in the backend's order: every ref found, uploaded, kept, the caller's and the room's, or
  `.attachmentNotFound`; then no object already sent with a message (`.messageSendFailed`, the backend's bare
  400) and none claimed (`claim(_:now:)` holds one for `AppConfig.Chat.Attachments.mockClaimLife`):
  `.tryAgainLater(retryAfter:)` with the whole seconds left, one at least. A refused send changes nothing
  [`lily/Features/Chat/Implementations/MockAttachmentStore.swift:MockAttachmentStore.stored`]. The clause "or a
  send taken back removes one on the backend" is withdrawn: no send removes an upload there.
  `DeviceMediaPreparer` makes its folder again before every prepare.
- `DiskAttachmentCache.clear()` (2026-12-25) first calls `responseCache.removeAllCachedResponses()`, then
  clears the two folders as before: what a build whose downloads ran on a default session left in the shared
  URL cache goes with the session. No log line of its own
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache.clear()`].
- The mock judges quotes at every page, like the backend (2026-12-25): a reply or a pin note whose original is
  tombstoned or no longer held is served with a wordless, `deleted` quote
  [`lily/Features/Chat/Implementations/MockChatRepository.swift:MockChatRepository.quotesAsTheyStand`].

- **2026-12-25.** A clip is exported at the first of `exportSteps` the asset can take whose export the room's
  video cap takes. A step is passed over without an export only when it `scalesDown` the clip's picture (the
  picture is at least the step's frame on both sides) and its `estimatedOutputFileLengthInBytes` is above the
  cap; every other step (a picture smaller than the frame, a step with no frame, no estimate or none above
  zero) is exported and judged by its file, and an export over the cap is replaced by the next step's (the
  file removed first). After the last step the file stands and `finish` applies the cap as before. The ladder
  in the config ends in a step with no frame, so it is always tried; a ladder whose every step is estimated
  over refuses (`.attachmentTooLarge`) before anything is written, and one with no step the asset takes is
  `.attachmentTypeNotAllowed` (`VideoPreparer.swift:VideoEncoding.exportWithinCap`).
- **2026-12-25** (LH-02). `URLSessionAttachmentUploader.makeSession()` is `PresignedPut.makeSession()` with its
  defaults: 30 s without a byte, 800 s in all (`URLSessionAttachmentUploader.swift:URLSessionAttachmentUploader.makeSession`).
- **2026-12-26.**
  `[lily/Features/Chat/Implementations/MockChatRepository+Polls.swift:MockChatRepository.standingPins]`: the mock
  answers and counts only pins whose message is younger than `AppConfig.Chat.Pins.messageLifetime`, as Laurel leaves
  an expired pin out; a voter no roster names is answered under `AppConfig.DisplayName.backendDefault`. `groups` is
  internal for the polls file.
- **2026-12-26 (part 11).** `MockChatRepository`: `newer` answers `deletedIds` (the visible messages deleted since the
  watermark, oldest delete first, at most `AppConfig.Chat.mockDeletedIDsPerPage`, `deletesTruncated` beyond it;
  never an id at or below the caller's floor) and `newest` / `older` answer neither; `send` moves the caller's
  marker through `MockGroupRepository.markRead` and answers `lastReadMessageId` when the room held nothing
  unread, and nothing on a replay [`lily/Features/Chat/Implementations/MockChatRepository.swift:newer`, `send`,
  `delete`]. `DiskAttachmentCache.fileURL` asks the file system by `url.path(percentEncoded: false)`
  (read through `URL.diskPath`, `lily/Core/System/URL+DiskPath.swift`, since the two steps were merged, 2026-12-26)
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:fileURL(for:variant:)`].

## Side Effects

- Network: `RemoteChatRepository` issues the fourteen requests listed under Interface (the three page reads share one `GET .../messages` path) and nothing else, with no logging and no local state [`lily/Features/Chat/Implementations/RemoteChatRepository.swift`:`RemoteChatRepository`]; `URLSessionAttachmentUploader` PUTs to the ticket's presigned URLs over its own `URLSession`, relaying progress to the main actor through a `Task`, and logs `.chat` at warning ("upload failed before a response") and error ("upload refused with status N"), ids only [`lily/Features/Chat/Implementations/URLSessionAttachmentUploader.swift`:`put(_:to:id:onBytesSent:)`].
- Mock state and bus: `MockChatRepository` appends to `rooms`, moves `floors`, `pins`, `pollRevisions`, calls `groups.noteMessage`, `groups.markRead`, `groups.hideConversation` and `unhideConversation`, and posts `RealtimeEnvelope`s (`.message`, `.messageDeleted`) to the room's channel on `MockRealtimeTransport` from a `Task` after `sleep(mockEchoDelay)` (200 ms); under `autoReplies` a second `Task` posts Marta's reply after `mockAutoReplyDelay` (1.5 s); it logs `.chat` at debug ("Mock send replayed", "Mock upload ticket ... issued", and since 2026-12-07 "Mock request row added to conversation <group id> for booking <booking id>", once per row `addBookingRows(to:)` appends to `rooms` (`addRequestRows(to:)` until 2026-12-11, Phase 2), which reads the coaches world and writes nothing to it; since 2026-12-11 (Phase 2) the line names the row, "Mock <request | approved | declined | cancelled | invitation> row added to conversation ...", and such a row reaches neither `groups` nor the bus; since 2026-12-12 (Phase 3) the name may also be `time_proposed`, `time_accepted`, `time_declined`, `time_withdrawn` or `notes`, `addBookingRows(to:)` reads the world's `endedProposals` too and `now()` once per read, and the once key of every row it appends joins `postedBookingRows`; since 2026-12-12 (Phase 4) it reads the world's packs with that person as well (`MockCoachRepository.packs(with:)`) and logs, once per pack row it appends, "Mock <requested | approved | declined | cancelled | closed> row added to conversation <group id> for pack <pack id>") and info ("Mock chat history cleared") [`lily/Features/Chat/Implementations/MockChatRepository.swift`:`post(_:in:echoAfter:)`, `publish(_:to:after:)`, `scheduleReply(in:)`; `lily/Features/Chat/Implementations/MockChatRepository+Bookings.swift`:`addBookingRows(to:)`, `append(_:to:)`; `lily/Config/AppConfig+Chat.swift`:`mockEchoDelay`, `mockAutoReplyDelay`].
- Disk: `DiskAttachmentCache` creates `Caches/Attachments`, writes (atomic) or copies files there, sets modification dates, removes files during eviction and removes the directory and `PreviewFiles` on `clear`, all on `Task.detached` (`.userInitiated` for stores and clears, `.utility` for eviction); it logs `.cache` at info ("evicted N files"), warning ("could not evict", "could not be cleared") and debug ("cleared", "store refused: the session is ending") [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift`:`store(_:for:variant:)`, `evict()`, `clear()`, `refuseWhileEnding(_:)`]. The preparers write `<id>.jpg`, `<id>.thumb.jpg`, `<id>.mp4` or `<id>.<ext>` into the temporary directory, removing an earlier file of that name, and log `.chat` at debug ("Attachment <id> prepared: ...") [`lily/Features/Chat/Implementations/ImagePreparer.swift`:`prepareImage(_:id:caps:)`; `lily/Features/Chat/Implementations/VideoPreparer.swift`:`prepareVideo(at:id:caps:)`; `lily/Features/Chat/Implementations/FilePreparer.swift`:`prepareFile(at:id:caps:)`]. `MockMediaPreparer` writes the bundled clip and file into the temporary directory and logs `.chat` at debug or, for a missing asset or failed write, error [`lily/Features/Chat/Implementations/MockMediaPreparer.swift`:`fixtureFile(asset:named:)`].
- Media frameworks: `ImageEncoding` uses ImageIO (`CGImageSourceCreateThumbnailAtIndex` through `ImageFile.downsampled` in `lily/Features/Chat/Services`, `CGImageDestination`; since 2026-12-22 both through `ImageFile` in `lily/Core/Media/Services`, `downsampled` and `jpegData`, and `ImagePreparer.swift` imports no `UniformTypeIdentifiers`); `VideoEncoding` loads `AVURLAsset` duration and tracks, runs `AVAssetExportSession.export(to:as: .mp4)` and `AVAssetImageGenerator` [`lily/Features/Chat/Implementations/ImagePreparer.swift`:`ImageEncoding.downsample(_:maxDimension:)`; `lily/Features/Chat/Implementations/VideoPreparer.swift`:`VideoEncoding.export(_:to:preset:)`].
- Memory and observation: `InMemoryChatHistoryCache` is `@Observable`, so the open chat redraws on a store; it logs `.cache` at info ("Room cache dropped") and debug ("compacted", "cleared on sign-out") and calls `RoomActivityRecorder.noteMessage` [`lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift`:`store(_:for:)`, `drop(groupID:reason:)`]. `MockAttachmentUploader` reads the draft's files and writes their bytes into `MockAttachmentStore` after four paced sleeps (600 ms in all) [`lily/Features/Chat/Implementations/MockAttachmentUploader.swift`:`upload(_:with:progress:)`; `lily/Config/AppConfig+Attachments.swift`:`mockUploadSteps`, `mockUploadDelay`]. `MockAttachmentURLProtocol.serve` holds the store in a static `Mutex` for the session its `makeSession()` builds [`lily/Features/Chat/Implementations/MockAttachmentStore.swift`:`serve(_:)`].
- Display: `DisplayLinkFrameClock` adds a `CADisplayLink` to the main run loop in `.common` modes at `DesignTokens.Duration.viewerFrameRateRange` and invalidates it on `stop` [`lily/Features/Chat/Implementations/DisplayLinkFrameClock.swift`:`start(_:)`].

## Verification

- The moves of 2026-12-22 (`LRUFiles`, `PresignedPut`, `ImageFile.jpegData`) changed no behaviour of this directory: `lilyTests/Chat/DiskAttachmentCacheFailureTests` now drives the listing, the sweep and the write through `LRUFiles`, and `lilyTests/Chat/URLSessionAttachmentUploaderTests` and the image-preparer suites pin the uploader and the encoder as before.
- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Chat`; the fixture group chat's thread and a run-made chat's empty one are read through the mock in `lilyTests/GroupChats/MockGroupChatRepositoryTests.aChatMadeInTheRunStartsEmpty`; the session's end forgetting the linked text with the rooms in `lilyTests/Chat/ChatHistoryCacheSessionTests.theSessionsEndForgetsTheLinkedTextWithTheRooms`, 2026-12-03)
- The request rows (2026-12-07), through the composition root's one mock world:
  `lilyTests/App/AppDependenciesCoachNoticeTests.swift`,
  `AppDependenciesCoachNoticeTests.aConversationCarriesTheRequestAndANotificationOpensItsPane`: the conversation
  with Marta runs forward in time (`sentAt` ascending) and carries nine rows with a booking since 2026-12-12
  (Phase 3): three confirmed sessions' requests and confirmations, the notes on one, a new time proposed for
  another, and the request that waits (three rows from 2026-12-11, Phase 2, the finished session's request and
  its confirmation and the request that waits; the two requests before that), the last sent as the caller with
  the note as its text and the pending booking's id; a
  request made in the run is the last row of the conversation with that coach, and reading the room again keeps
  it at one row.
- The rows of what became of a session (2026-12-11, Phase 2):
  `lilyTests/Chat/MockChatRepositoryBookingRowsTests.swift`, suite `MockChatRepositoryBookingRowsTests`, which builds `MockChatRepository` with a `MockCoachRepository` as
  `bookings` (no unit test did until then) and reads a conversation through `room(_:)`.
  `aConfirmedSessionsConversationCarriesTheRequestTheApprovalAndTheInvitation` (with Aylin: the request as the
  caller with no `event`, the approval as the coach with the booking's id, offer, minutes, start, place and
  meeting point and no `text`, then the invitation as the coach's `.text` message with the mock world's words,
  no `booking` and `invitationClientID(for:)`; `sentAt` and ids ascending over the whole room; the same rows on
  a second read), `aCancellationIsARowFromWhoeverCancelled` (a request withdrawn and a confirmed session called
  off each add one `cancelled` row from the caller with `cancelledBy` `.booker`, the withdrawn request's with
  no place and no meeting point; the rows that stood are not written again and the approval stays; since
  2026-12-12 (Phase 3) also the order of the caller's four bookings with Marta before the cancellations: two
  finished sessions with the notes on the first, the session Marta would move with her `time_proposed`, then
  the request that waits, as they happened and not booking by booking),
  `theCoachsAnswersAreRowsFromTheCoach` (as the mock coach: an approval with words adds the confirmation and then
  the words as the coaches world keeps them, both as the caller, the confirmation's id below the invitation's;
  a decline adds `declined`; the coach's own cancellation adds
  `cancelled` with `cancelledBy` `.coach`) and `aConversationWithoutSessionsCarriesNoBookingRow` (no coaches
  world, or someone no session was asked of). Not pinned by a test: that a row added on a read leaves the
  group's last message, Mine's order and the unread state where they were and posts nothing on the mock bus
  (read from `addBookingRows(to:)`, which never calls `post(_:in:echoAfter:)`), the stamp of a cancellation's
  row (`now()`), and the debug line.
- The rows of a new time and of the notes (2026-12-12, Phase 3), read through `MockConversations`
  (`lilyTests/Support/MockConversations.swift`: the mock chat over a `MockCoachWorld` on a held clock; `rows(with:)`
  answers a conversation's rows that carry a `booking`).
  `lilyTests/Chat/MockChatRepositorySessionChangeRowsTests.swift`, suite
  `MockChatRepositorySessionChangeRowsTests`: `aStandingProposalAndTheNotesAreRowsOfTheConversation` (with
  Marta: her `time_proposed` after the approval of the session it would move, as her row, with the session's
  time and the proposed start and end and no place; her notes between the bookings where she wrote them, with
  no text; `sentAt` and ids ascending; the same rows on a second read),
  `aBookingsRowsArePlacedWhenTheyHappenedAndSpeakOfTheStartTheyKnew` (`MockBookingRows.postings(at:)` alone: the
  names, the moments and the once keys of a session with a standing proposal and of one with notes; after an
  accepted time the request, the approval and the proposal still speak of the start that was asked for, the
  `time_accepted` row of the new one, and the first three keys are unchanged),
  `theCoachReadsAClientsProposalAndWritesTheNotesRow` (as the mock coach: Felix's proposal is his row and the
  caller reads it as the coach through `bookingSide(of:reading:)`; notes saved in the run add one `notes` row
  from the caller, stamped at the clock; an edit adds none), `aNotesRowThatStoodStaysWhenTheNotesAreTakenDown`
  (a `notes` row the conversation showed is still there, unchanged, after `removeNotes`),
  `anAcceptedTimeIsARowFromWhoeverTookIt` (the caller's `time_accepted` at the new time with the place and no
  proposed time, stamped at the clock; the approval before it is superseded, `supersede(_:)`; once),
  `anAcceptedTimeTheConversationNeverShowedGetsBothRows` (first read after the move: `time_proposed` from Marta
  with the hour it would replace, then `time_accepted` from the caller; the request and its approval keep the
  hour that was asked for; the same `booking` payloads in the same order as a conversation that showed the
  proposal) and `aDeclinedTimeIsToldInFullWheneverTheConversationIsFirstRead` (the caller's `time_declined` with
  the session's start and the proposed one, the approval not superseded; a conversation first read after the
  decline carries both rows with the same payloads). `lilyTests/Chat/MockProposalEndingRowsTests.swift`, suite
  `MockProposalEndingRowsTests`: `aProposalTheCallerMakesAndTakesBackIsTwoRowsOfTheirs` (the coach proposes for
  Mia's session and withdraws: `time_proposed`, then `time_withdrawn` with the proposed start, both the
  caller's; the same time proposed again is told again), `aWithdrawnTimeTheConversationNeverShowedGetsBothRows`
  (first read after the withdrawal; a second proposal of the same time that went the same way adds its own two
  rows), `aProposalThatEndedWithTheBookingsOwnRowHasNoRowOfItsOwn` (read while the proposal stood: a
  cancellation, and the coach's approval of a request at its own time, are the only rows that follow it),
  `aProposalThatWentWithTheBookingBeforeTheFirstReadIsNotTold` (the first known gap, pinned as it is: after a
  cancellation the booking's rows are `request`, `approved`, `cancelled`, after an approval `request`,
  `approved`; the test's comment says a world that remembers such a proposal changes it),
  `aRequestConfirmedByTakingTheProposedTimeHasNoApprovalRow` (Marta's proposal on the caller's request, taken by
  the caller: `time_accepted` with the place and no `approved` row, on this read or a later one) and
  `aRequestConfirmedBeforeTheConversationWasReadTellsTheSame` (`request`, `time_proposed`, `time_accepted`, the
  first two at the hour that was asked for). Not pinned by a test: the second known gap's other half, a
  conversation first read after the notes were removed (no row); notes written again after a removal (no
  second row, by the once key); and the debug line's new names.
- A pack's rows in the mock (2026-12-12, Phase 4), under `./scripts/ci.sh unit`:
  `lilyTests/Chat/MockChatRepositoryPackRowsTests.swift`, suite `MockChatRepositoryPackRowsTests`, seven tests
  over `MockConversations` (`lilyTests/Support/MockConversations.swift`: the mock chat over the mock coaches
  world) and `MockCoachWorld`. `anApprovedPacksConversationCarriesTheRequestAndTheApprovalBeforeItsSessions`
  (with Marta: `requested` from the caller and `approved` from her, the first two cards of the conversation,
  stamps and ids running forward, the payload's pack, coach, offer, size 5 and price, read as the booker's; a
  second read adds nothing), `aRequestTakenBackAndAPackClosedEachAddTheirRowOnce` (with Aylin the waiting
  request is the conversation's newest row; after the mock's `cancel` and `close` the rows that stood are not
  written again and the new row is the caller's, the close with `closedBy == .booker`),
  `theCoachsAnswersAreRowsFromTheCoach` (as the mock coach: Piotr's request names the caller as the pack's
  coach, the approval and the close of Mia's pack are the caller's rows, the close with `closedBy == .coach`),
  `aDeclineIsARowFromTheCoach`, `aPacksRowsFollowWhereItStands` (`MockPackRows.earned` for each status, a
  finished pack and one closed by an unknown side without a close; `postings(at:)`: who posted each, the
  moments the pack names and never the read's, `closedBy` on the close alone, three keys under `pack-<id>#`),
  `aPackThatFinishedAddsNoRowToItsConversation` and `aConversationWithoutPacksCarriesNoPackRow`. Through the
  composition root: `AppDependenciesPackNoticeTests.aConversationCarriesThePacksRowsAndATappedNotificationOpensItsPane`
  (`lilyTests/App/AppDependenciesPackNoticeTests.swift`). As rendered (`./scripts/ci.sh ui`): the "Pack
  confirmed" card in the conversation with Marta
  (`LilyCoachBookingTests.testAPackConfirmedStandsInTheConversationAndItsCardLandsOnMySessions`,
  `lilyUITests/LilyCoachBookingTests+PackCards.swift`) and in the mock coach's with Mia
  (`LilyCoachingTests.testThePacksCardInAClientsConversationLandsOnTheCoachingPane`,
  `lilyUITests/LilyCoachingTests+PackCards.swift`). Not pinned by a test: the debug line of a pack's row, and
  the order of a pack's row and a session's that share one moment. After the review's fixes of the evening of
  2026-12-12 nothing could be run on a simulator: the tree compiles for all three targets and lints, and the
  unit and UI numbers are owed (`docs/notes/coaches.md`, "Phase 4", Verification).
- A lapse, a withdrawal and a venue-less settling row in the mock (2026-12-13), under `./scripts/ci.sh unit`.
  `lilyTests/Chat/MockChatRepositoryLapseRowTests.swift`, suite `MockChatRepositoryLapseRowTests`:
  `aRequestThatReachesItsStartUnansweredEarnsItsRowOnce`,
  `aClientsRequestThatLapsedStandsInTheClientsNameForTheCoach` and `onlyARequestThatStillWaitsEarnsTheRow`.
  `lilyTests/Chat/MockWithdrawnRequestTests.swift`, suite `MockWithdrawnRequestTests`:
  `theBookersWithdrawalPostsTheWithdrawnRowAndTellsTheCoach`,
  `aClientsWithdrawalStandsInTheClientsNameAndIsToldToTheCoach`,
  `theCoachsCancelAndAConfirmedSessionsCancelStayCancellations`, `theWithdrawalIsPostedOnceUnderItsOwnKey` and
  `aSettlingRowNamesAPlaceOnlyWithAVenue`. The older suites were re-pinned, not dropped:
  `MockChatRepositoryBookingRowsTests` now expects `["request", "withdrawn"]` for a request the caller took back
  (it expected a cancellation), with no `cancelledBy`, no place and `isUnprompted` false, and reads a row's place
  against the booking's `venue`. As rendered (`./scripts/ci.sh ui`):
  `LilyCoachBookingTests.testAWithdrawnRequestLeavesItsCardInTheConversationWithTheCoach`
  (`lilyUITests/LilyCoachBookingTests+Withdrawal.swift`). Not walked by a UI test: a lapse's row (no walk moves
  the world's clock past a request's start). No run of these is recorded here.
- The mock world's unread flag after a send (2026-12-18, the fixes before the merge; no file of this directory
  changed): `lilyTests/Chat/MockChatRepositoryRoomTests.swift`,
  `aSendLeavesTheRoomUnreadToItsSenderUntilTheirMarkerReachesIt`. `MockChatRepository.send` tells the mock groups of
  the line (`groups.noteMessage`), and the group then reads unread to the caller until `markRead(groupID:messageID:)`
  reaches the line, whoever sent it, in a new conversation and in a room they had read: the backend judges the flag by
  the two ids alone and moves no marker for a sender's own plain send
  [`lily/Features/Chat/Implementations/MockChatRepository.swift`:`send(groupID:_:)`, `markRead(groupID:messageID:)`;
  `lily/Features/Groups/Implementations/MockGroupRepository.swift`:`noteMessage(_:in:)`]. It is what
  `RoomMessageSender`'s read marker rule is tested against ([Services](../Services/EGM.md)).
- **2026-12-23.** `lilyTests/Chat/MockChatRepositoryUploadExpiryTests` (five cases).

- **2026-12-24.** `MockChatRepositoryTests` (`anUploadAMessageCarriesIsRefusedToAnotherMessage`,
  `anUploadHeldByAnotherRequestAsksForTheSecondsLeft`, `aGoneUploadIsSaidBeforeAHeldOne`,
  `theMocksTimesAreTheBackends`); `UnsentFilesTests.thePreparersWriteIntoTheFolderAndMakeItAgain`;
  `MockMediaPreparerTests` in a folder of its own.
- The URL cache's sweep (2026-12-25): `DiskAttachmentCacheTests.theSessionsEndEmptiesTheURLCacheToo`, over a
  URL cache of the test's own; `DiskAttachmentCacheTests` and `DiskAttachmentCacheFailureTests` never hand the
  cache the shared one.
- 2026-12-25: `MockChatRepositoryReplyTests.aDeletedOriginalTakesItsWordsOutOfEveryQuoteServed`.


- **2026-12-25.** `VideoPreparerTests.aClipOverTheCapAtOnePresetIsSentAtTheNext`,
  `.aPresetEstimatedOverTheCapIsPassedOverWithoutAnExport`, `.anEstimateIsBelievedOnlyWhereThePresetScalesThePictureDown`,
  `.theLadderStartsAtTheSharpestPresetAndEndsAtOneThatIsAlwaysTried`;
  `URLSessionAttachmentUploaderTests.theSessionGivesUpAStalledUploadEarlyAndGivesTheLargestFileItsTime`.
- **2026-12-26** (compiled, not run). `MockChatRepositoryPinExpiryTests` (3).
- 2026-12-26 (part 11): `MockChatRepositoryCatchUpTests` (an extension of `MockChatRepositoryTests`), `MockChatRepositoryRoomTests.aSendMovesItsSendersMarkerOnlyWhereNothingWasUnread`, `DiskAttachmentCachePathTests`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `DiskAttachmentCache` names a file by `id.asFileName + variant.fileSuffix` (an id that is not plainly an id
  stands as its digest, so no id leaves the directory) and holds its files through `LRUFileStore` (name
  "Attachment cache"): hits, stores, the eviction and its two log lines are the shared store's; the refusal
  while the session ends, the sweep and the naming stay here
  [`lily/Features/Chat/Implementations/DiskAttachmentCache.swift:DiskAttachmentCache.location(of:variant:)`].
  Tests (unrun): `DiskAttachmentCachePathTests.anIdThatWouldLeaveTheFolderIsStoredInsideIt`.
- The 14 `Mock*.swift` files of this directory are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one. `MockChatFixtures` keeps `senders` in every build
  (the landing's `IntroFixtures` reads it); the rest of the type is debug-only
  [`lily/Features/Chat/Implementations/MockChatFixtures.swift:MockChatFixtures.senders`].
