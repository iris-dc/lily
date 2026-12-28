> The contract of `lily/Features/Chat/Models` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Chat/Models/EGM.md`.

# Chat Models

Source: `lily/Features/Chat/Models/`

## Overview

The Chat feature's value types, 55 files (58 since 2026-12-12, Phase 4, see the last paragraph) in two families. The wire and data types: the JSON shapes exchanged with Laurel's chat routes (messages, pages, the read marker, the cleared history, pins, polls, upload tickets, attachment links), the composer's drafts (`MessageDraft`, `AttachmentDraft`, `PollDraft`), the optimistic `PendingMessage`, and `ChatRoomState`, the per-room state the cache holds, which merges pages and live rows in id order with a REST watermark and a poll-revision cursor. The presentation rules: `ChatTimeline` turns a room's messages into `ChatRow`s, `TranscriptScrollPolicy` and its companions decide how the transcript follows and animates arrivals, `MessageLinks` (a class, the one memo in this folder) marks the web addresses in a message's words as links (2026-12-03), the gallery types size attachment tiles, the viewer types describe the media viewer's open, drag and close, and `SystemRowContent` words a system row and loads the game or tournament behind it. Since 2026-12-07 a direct conversation also carries `booking_requested` rows, a session asked of a coach, with the session in `BookingRef`, and since 2026-12-11 (Phase 2) `booking_update` rows, what became of that session (`BookingEvent`: approved, declined, cancelled, or an event a newer backend names), from which the card's words and the reader's side are read (`BookingRef+Update.swift`, `ChatMessage+BookingSide.swift`); since 2026-12-12 (Phase 3) `BookingEvent` also names a new time proposed, accepted, declined and withdrawn and the coach's notes, `BookingRef` carries the proposed time on a row about a new time that is not the session's, the card reads from the row which time it shows, and a row about a new time, which does not say which side posted it, is placed by the booking's other rows; `MessageSendOutcome` (2026-12-11, Phase 2) is how a send from a screen that is not the room's chat ended. Wire types keep the backend's key names, omit optionals and tolerate unknown kinds. Every top-level type is `nonisolated`, so it stays `Sendable` under the target's default main-actor isolation, except `SystemRowContent`, `SystemRowLinks` and `LinkedContent`. The protocols these types serve are in [Interfaces](../Interfaces/EGM.md); the repositories and caches that produce and hold them in [Implementations](../Implementations/EGM.md); the services that drive them in [Services](../Services/EGM.md).

Since 2026-12-12 (Phase 4, session packs) the directory holds 58 files (55 until then): `PackEvent.swift`,
`PackRef.swift` and `PackRef+Update.swift`. A conversation of two carries one more kind of system row,
`pack_update` (`MessageKind.packUpdate`): what became of a pack of sessions one of them asked of the other, a
coach. The row carries `pack`, a `PackRef` (which pack, whose, the offer, the size and the price as they stood
when the row was posted, what happened as a `PackEvent`, and on a close which side closed it), and it is drawn as
a card that lands on the pane the pack stands on for its reader ([Views](../Views/EGM.md), `PackRowView`,
`PackUpdateCard`). `MessageKind` gained two questions, `isPackNote` and `isCoachingNote` (a session's row or a
pack's), and `ChatTimeline`, `SystemRowContent` and `SystemRowLinks` now ask the second where they asked
`isBookingNote`. `ChatMessage` also gained `shownSenderName`, the sender as a card names them. The feature's
record is `docs/notes/coaches.md` ("Phase 4") and `docs/notes/chat.md`, both 2026-12-12; the wire is
`coaches-contact-plan.md`, 4.2 and 4.4.

Since 2026-12-13 (the corrections after the owner tried the round on a phone, "every status change tells both
sides") a `booking_update` row tells two more things: `BookingEvent.expired`, a request that reached its start
unanswered, and `BookingEvent.withdrawn`, a request the person who asked took back while it waited. Nobody did
the first, so its row stands in the booker's name and is nobody's post (`ChatMessage.isUnprompted`). No file was
added; three changed (`BookingEvent.swift`, `BookingRef+Update.swift`, `ChatMessage+BookingSide.swift`). The
record is `docs/notes/chat.md`, 2026-12-13.

Citations are `[file:symbol]`, files relative to the repository root.

## Interface

Wire types (`Codable` unless marked `Encodable`; property names are the backend's JSON keys, `?` marks an optional):

- `ChatMessage` (`Identifiable, Hashable, Codable, Sendable`): `id, groupId, senderUserId, senderName, deleted: Bool?` (the sender's account was deleted — the deletion contract's tombstone, mapped by `Tombstone`; absent unless true, distinct from `isDeleted`), `kind: MessageKind, sentAt: Date, isDeleted, attachments: [Attachment], text?, eventId?, tournamentId?, matchId?, clientMessageId?, replyTo: ReplyQuote?, poll: Poll?, booking: BookingRef?` (`booking`, 2026-12-07: the session a `booking_requested` row is about, since 2026-12-11 (Phase 2) a `booking_update` row's too, absent on every other row and on a tombstone; the last parameter of the memberwise `init`, default `nil`); `init(from:)` reads a missing `attachments` as `[]` and a missing `deleted` as `nil`; `isSystem`, `hasAttachments`, `isLiveMemberMessage` (`!isDeleted && !isSystem`: what Reply, Pin and Delete act on), `media: [Attachment]` (the pictures and videos in the gallery's order, through `GalleryLayout.partition`), `isSent(by:)`, `replacingPoll(_:)`, `markingDeleted()` [`lily/Features/Chat/Models/ChatMessage.swift`:`ChatMessage`].
- `MessageKind` (`WireNamedKind`): `text`, `event_created`, `tournament_started`, `match_result`, `match_disputed`, `tournament_completed`, `poll`, `message_pinned`, `booking_requested` (`.bookingRequested`, 2026-12-07: someone asked the other person of a direct conversation, a coach, for a session; posted as the booker), `booking_update` (`.bookingUpdate`, 2026-12-11, Phase 2: what became of a session asked for, a `BookingEvent`; posted as whoever acted), `unknown(String)`; `known` (eleven kinds since 2026-12-12, Phase 4, with `pack_update`, see the pack bullet below; ten since 2026-12-11, Phase 2; nine until then), `isTournamentNote`, `isBookingNote` (2026-12-11, Phase 2: `booking_requested` and `booking_update`, the notes that carry `booking` and open the session's own page), `isWrittenByMember` (text and poll only); `isUnknown` and `init(wireName:)` are `WireNamedKind`'s defaults [`lily/Features/Chat/Models/MessageKind.swift`:`MessageKind`]. `AttachmentKind` (`WireNamedKind`): `image`, `video`, `file`, `unknown(String)`; `isMedia` (image, video); `isUnknown` and `init(wireName:)` are `WireNamedKind`'s defaults [`lily/Features/Chat/Models/AttachmentKind.swift`:`AttachmentKind`].
- `MessagePage`: `items: [ChatMessage], hasMore, channelEpoch, pollRevision, pins: [PinnedMessage], nextBefore?, nextAfter?`; `init(from:)` defaults a missing `pollRevision` to 0 and `pins` to `[]`. Answers `SentMessage {message, channelEpoch}`, `ReadMarker {lastReadMessageId?, channelEpoch}`, `ClearedHistory {historyFloor, hidden, channelEpoch}`; bodies (`Encodable`) `SendMessagePayload {clientMessageId, text?, replyToMessageId?, attachments: [AttachmentRef]?, poll: PollPayload?}` and `ReadMarkerPayload {messageId}` [`lily/Features/Chat/Models/MessagePage.swift`:`MessagePage`, `SentMessage`, `ReadMarker`, `ClearedHistory`, `SendMessagePayload`, `ReadMarkerPayload`].
- `Attachment` (`GalleryItem`): `id, kind, contentType, sizeBytes, url: URL, urlExpiresAt: Date, fileName?, width?, height?, durationSeconds?, thumbnailUrl?`; `aspectRatio`, `url(for: AttachmentVariant)`, `refreshed(with: AttachmentLink)`. `AttachmentVariant`: `.full` (`fileSuffix` empty, `maxDecodedDimension` 2048), `.thumbnail` (`.thumb`, 512); `maxDecodedDimension` is the longest side a stored picture of the variant is decoded at, what this app's preparer uploads for it, following the variant a view asked for even when the loader hands over the full object for a picture stored without a thumbnail [`lily/Features/Chat/Models/Attachment.swift`:`Attachment`, `AttachmentVariant`, `AttachmentVariant.maxDecodedDimension`].
- Uploads: `UploadRequestPayload` (`Encodable`) `{clientAttachmentId, kind, contentType, sizeBytes, fileName?, width?, height?, durationSeconds?, thumbnail: Thumbnail? {contentType, sizeBytes}}`; `UploadTicket {attachmentId, upload: UploadTarget, thumbnailUpload?, expiresAt}`; `UploadTarget {url, headers: [String: String]}` (moved 2026-12-22, unchanged, to `lily/Core/Networking/Models/UploadTarget.swift`, since a photo's upload ticket names one too: [Networking Models](../../../Core/Networking/Models/EGM.md)); `AttachmentRef {attachmentId, kind, contentType, sizeBytes, fileName?, width?, height?, durationSeconds?, hasThumbnail}`; `AttachmentLink {url, thumbnailUrl?, urlExpiresAt}` [`lily/Features/Chat/Models/UploadTicket.swift`:`UploadRequestPayload`, `UploadTicket`, `AttachmentRef`, `AttachmentLink`].
- Pins: `PinnedMessage {messageId, senderUserId, senderName, kind, pinnedAt, excerpt?, attachmentKind?}` (`id == messageId`, `quote: ReplyQuote`, `init(quote:pinnedAt:)`); `PinList {pins, channelEpoch}` [`lily/Features/Chat/Models/PinnedMessage.swift`:`PinnedMessage`, `PinList`].
- Polls: `Poll {question, options: [Option {id, text, votes}], isAnonymous, allowsMultipleAnswers, totalVoters, myVotes}` with `hasVoted`, `share(of:)`, `voting(_:)`, and `Poll.Option.voterSlots(in: PollVoters?) -> [PollVoters.Voter?]` (2026-12-10: the rows under an option in the voters sheet); `PollPayload {question, options: [String], isAnonymous, allowsMultipleAnswers}` and `VotePayload {optionIds}` (`Encodable`); `VoteResult {messageId, poll, pollRevision}`; `PollState {messageId, poll}`; `PollStates {items, pollRevision}`; `PollVoters {options: [Option {id, voters: [Voter {userId, name}]}]}` with `voters(for: Poll.Option) -> [Voter]?` (`nil` for an option the answer left out) [`lily/Features/Chat/Models/Poll.swift`:`Poll`, `PollPayload`, `VotePayload`, `VoteResult`, `PollState`, `PollStates`, `PollVoters`].
- `ReplyQuote {messageId, senderUserId, senderName, kind, excerpt?, attachmentKind?}`; `init(quoting:senderName:)`, `placeholder`, `displayText` [`lily/Features/Chat/Models/ReplyQuote.swift`:`ReplyQuote`].
- `BookingRef {bookingId, offerName, minutes: Int, startsAt: Date}` (`Hashable, Codable, Sendable`, 2026-12-07): the
  `booking` of a booking's row, which session it is about; `endsAt` (`startsAt` plus `minutes`). On a
  `booking_requested` row it says no more: the booker's note, when there is one, is the row's `text`, and the two
  names are the conversation's own. Since 2026-12-11 (Phase 2) it also holds six optionals, which a
  `booking_update` row fills in: `event: BookingEvent?` (what happened), `locationName: String?`, `latitude:
  Double?`, `longitude: Double?`, `meetingPoint: String?` (where exactly the two meet at the place, in the coach's
  words) and `cancelledBy: BookingRole?` (`lily/Features/Coaches/Models/Booking.swift`); the memberwise `init`
  takes them after `startsAt`, each defaulting to `nil`; `place: EventLocation?` is the place of the session once
  the row names it with its spot, what Maps and the calendar are handed. Since 2026-12-12 (Phase 3) two more
  optionals, `proposedStartsAt: Date?` and `proposedEndsAt: Date?`: the time that was proposed, on a row about a
  new time that is not the session's (one proposed, declined or taken back). They are the last two parameters of
  the memberwise `init`, each defaulting to `nil`; `proposedTime: DateInterval?` is that time from its start to
  its end. `startsAt` is the session's start as the row's event left it: the new one on a row that says a new
  time was accepted [`lily/Features/Chat/Models/BookingRef.swift`:`BookingRef`, `place`, `proposedStartsAt`,
  `proposedEndsAt`, `proposedTime`].
- `BookingEvent` (`WireNamedKind`, 2026-12-11, Phase 2): `approved`, `declined`, `cancelled`, `unknown(String)`
  and, since 2026-12-12 (Phase 3), `timeProposed`, `timeAccepted`, `timeDeclined`, `timeWithdrawn` and `notes`,
  and, since 2026-12-13, `expired` (wire name `expired`) and `withdrawn` (`withdrawn`);
  `known` (the ten named cases since 2026-12-13; eight since 2026-12-12, Phase 3; the three until then), `wireName`; `isUnknown`,
  `init(wireName:)` and the coding as one string are `WireNamedKind`'s defaults. Since 2026-12-12 (Phase 3) also
  `settlesTheSession: Bool` (the session's time and place are settled by the event) and `title: String?` (what
  happened, as the caption of a conversation's card and of an inbox notice)
  [`lily/Features/Chat/Models/BookingEvent.swift`:`BookingEvent`, `known`, `settlesTheSession`, `title`].
- What an update's card reads from the row (`nonisolated extension BookingRef`, 2026-12-11, Phase 2):
  `updateTitle: String?` (the card's caption), `updateSentence(isOwn: Bool, person: String, offer: String) ->
  String` and `updateSentence(isOwn: Bool, sender: String) -> String` (the line under the caption; the second
  fills in the row's `offerName`), `placeLine: String?`, `wayThere(at now: Date) -> EventLocation?`,
  `calendarDraft(with counterpart: String?, in zone: TimeZone = .autoupdatingCurrent) -> CalendarDraft?`
  (`lily/Core/System/Models/CalendarDraft.swift`) and, since 2026-12-12 (Phase 3), `keepsTheSessionAsItWas: Bool`
  (a proposed time that came to nothing), `cardTime: DateInterval` (the time the card's clock line shows),
  `timeLine(now: Date, format: SessionTimeFormat = SessionTimeFormat()) -> String` (that clock line) and
  `replacedTimeLine(format: SessionTimeFormat = SessionTimeFormat()) -> String?` (the line under it on a
  proposal: the time the proposed one would replace; `SessionTimeFormat` is
  `lily/Features/Coaches/Models/SessionTimeFormat.swift`)
  [`lily/Features/Chat/Models/BookingRef+Update.swift`:`updateTitle`,
  `updateSentence(isOwn:person:offer:)`, `updateSentence(isOwn:sender:)`, `placeLine`, `wayThere(at:)`,
  `calendarDraft(with:in:)`, `keepsTheSessionAsItWas`, `cardTime`, `timeLine(now:format:)`,
  `replacedTimeLine(format:)`].
- The sides of a booking's row (`nonisolated extension ChatMessage`, 2026-12-11, Phase 2): `bookingActor:
  BookingRole?` (the side that posted the row, where the row itself says) and `bookingSide(of userID: String?) ->
  BookingRole?` (the side `userID` reads the row from; optional since 2026-12-12, Phase 3, a `BookingRole` until
  then). On `Sequence where Element == ChatMessage`, since 2026-12-12 (Phase 3): `bookingSide(of userID: String?,
  reading row: ChatMessage) -> BookingRole?` (the same, with the conversation's other rows to go by) and
  `supersede(_ confirmation: ChatMessage) -> Bool` (whether a later row called the confirmation's session off or
  moved it), which took the place of `holdCancellation(of bookingID: String) -> Bool` (removed 2026-12-12).
  Since 2026-12-13 also `isUnprompted: Bool` on `ChatMessage` (a row nobody posted), and `bookingActor` reads
  "the side the row was posted as"
  [`lily/Features/Chat/Models/ChatMessage+BookingSide.swift`:`bookingActor`, `bookingSide(of:)`,
  `bookingSide(of:reading:)`, `supersede(_:)`, `isUnprompted`].

Device-side data:

- `ChatRoomState` (`Hashable, Sendable`): `groupID`; `private(set)` `messages`, `channelEpoch`, `restWatermark`, `tombstonedIDs`, `hasOlder`, `olderCursor`, `hasHistory`, `pins`, `pollRevision`; `insert(_:) -> Bool`, `applyNewest(_:)`, `applyOlder(_:before:) -> Bool`, `applyNewer(_:)`, `applyCleared(floor:epoch:)`, `applyPolls(_:revision:)`, `applyPoll(messageID:poll:revision:)`, `applyPins(_:)`, `markDeleted(id:)`, `restore(_:)`, `noteEpoch(_:)`; `displayMaxID`, `oldestID`, `olderPageAnchor`, `pollIDs(limit:)`, `message(clientMessageID:)`, `contains(id:)`, `isDeleted(id:)`, `trimmed(toNewest:)` [`lily/Features/Chat/Models/ChatRoomState.swift`:`ChatRoomState`].
- `MessageDraft`: `clientMessageID` (a `let`, default a lower-cased UUID), `text`, `replyTo`, `attachments: [AttachmentDraft]`, `poll: PollDraft?`; `Issue {empty, tooLong, attachmentsPending}`, `trimmedText`, `uploadedRefs`, `issues`, `isValid`, `remaining`, `showsCounter`, `payload: SendMessagePayload` [`lily/Features/Chat/Models/MessageDraft.swift`:`MessageDraft`].
- `AttachmentDraft` (`GalleryItem`): `State {preparing, uploading(Double), uploaded(AttachmentRef), failed}`; `preparing(id:kind:fileName:)`, `isInFlight`, `hasFailed`, `uploadedRef`, `previewURL`, `localFiles`, `deleteLocalFiles()`, `uploadRequest`, `ref(attachmentID:)`, `updating(state:)` [`lily/Features/Chat/Models/AttachmentDraft.swift`:`AttachmentDraft`]. `PollDraft`: `question`, `options` (two blanks), `isAnonymous` (true), `allowsMultipleAnswers` (false); `filledOptions`, `canAddOption`, `isValid`, `payload`, `preview` [`lily/Features/Chat/Models/Poll.swift`:`PollDraft`]. `PendingMessage`: `State {sending, failed}`, `init(draft:sentAt:)`, `draft`, `droppingReply()`, `deleteLocalFiles()` [`lily/Features/Chat/Models/PendingMessage.swift`:`PendingMessage`].
- `AttachmentCaps {imageMaxBytes, videoMaxBytes, fileMaxBytes}`: `.group`, `.direct`, `caps(for: SportGroup)`, `maxBytes(for:)`, `require(sizeBytes:for:)` [`lily/Features/Chat/Models/AttachmentCaps.swift`:`AttachmentCaps`]; `UploadPolicy.check(_:caps:)`, `allows(_:for:)` [`lily/Features/Chat/Models/UploadPolicy.swift`:`UploadPolicy`]; `UploadProgress {fileBytes, thumbnailBytes}`, `share(fileSent:)`, `share(thumbnailSent:)` [`lily/Features/Chat/Models/UploadProgress.swift`:`UploadProgress`].
- `MessageSendOutcome` (`nonisolated enum`, `Equatable, Sendable`, 2026-12-11, Phase 2): `.sent`,
  `.failed(AppError)`, `.dropped`; `isSent: Bool`. What `RoomMessageSending.send(_:to:)`
  ([Interfaces](../Interfaces/EGM.md)) and `SessionMessaging.send(_:about:as:)`
  (`lily/Features/Coaches/Interfaces/SessionMessaging.swift`) answer
  [`lily/Features/Chat/Models/MessageSendOutcome.swift`:`MessageSendOutcome`].
- Selection and navigation: `ChatDestination {group}` [`lily/Features/Chat/Models/ChatDestination.swift`:`ChatDestination`]; `ConversationSelection {.inbox, .room(id:)}`, `isAvailable(in:)` [`lily/Features/Chat/Models/ConversationSelection.swift`:`ConversationSelection`]; `AttachmentSelection {message, media, start}`, `init?(message:tappedTile:)` [`lily/Features/Chat/Models/AttachmentSelection.swift`:`AttachmentSelection`]; `MediaSource {.image(Data), .video(URL), .file(URL)}`, `kind`, `fileName`, `ownedFile` [`lily/Features/Chat/Models/MediaSource.swift`:`MediaSource`]; `PickedMovie: Transferable {url}` [`lily/Features/Chat/Models/PickedMovie.swift`:`PickedMovie`].

Presentation rules (pure value types unless noted):

- `ChatTimeline.rows(_ input: Input) -> [ChatRow]`, `Input: Equatable {messages, pending, blockedUserIDs, members, currentUserID, groupingWindow, calendar, showsBookings}` (`showsBookings`, 2026-12-07: whether the build carries the coaches feature, default `AppConfig.FeatureFlags.coaches`), `Memo` (`mutating rows(for: Input) -> [ChatRow]` and `private(set) builds: Int`, 2026-11-13: answers the cached rows for an unchanged input, so a transcript body run per pinned frame rebuilds nothing) [`lily/Features/Chat/Models/ChatTimeline.swift`:`ChatTimeline`, `ChatTimeline.Memo`]; `ChatRow {.day(Date), .message(MessageRow), .system(ChatMessage), .pending(PendingMessage, isLastInRun: Bool = true)}`, `id`, `messageID`, `runsOn`, `isOwn`; `MessageRow {message, isOwn, senderName, isFirstInRun, isLastInRun}` (since 2026-12-22 also `var senderPhoto: RemotePhoto?` after `senderName`: the sender's photo while they are a member with one) [`lily/Features/Chat/Models/ChatRow.swift`:`ChatRow`, `MessageRow`]; `ChatDayLabel.text(for:now:calendar:)` and `ChatDayLabel.rowID(for:) -> String` (`day-<epoch seconds>`, the `.day` row's id in `ChatRow` and `InboxTimelineRow`) [`lily/Features/Chat/Models/ChatDayLabel.swift`:`ChatDayLabel`].
- Transcript motion: `TranscriptScrollPolicy` (`PendingRestore`, `Phase {touched, resting, moving}`, `Action {none, scrollToBottom, animateToBottom, glideToBottom, scrollTo(y:), loadOlder}`; `var isRowArriving` (false until the transcript sets it) and `var isScreenArriving` (2026-12-05, the same: whether the screen is not on yet, the push or the pop back that brings it on still running or another screen covering it); `willLoadOlder(at:oldestID:)`, `didNotLoadOlder()`, `rowArrived(_:at:)`, `leavesTheBottom()`, `scrollPhaseChanged(to:at:)`, `geometryChanged(from:to:hasRows:canLoadOlder:oldestID:)`, `reappeared()`, `landedAtOnce()`) [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift`:`TranscriptScrollPolicy`] and, in an extension file, its `Snapshot {offsetY, contentHeight, bottomInset, visibleHeight, isAtBottom, isNearTop}` (one geometry report as the policy reads it: `empty`, `fitsTheScreen`, `movesTheBottom(from:)`, `bottomFell(from:)`, `wasScrolledUp(from:)`) [`lily/Features/Chat/Models/TranscriptScrollPolicy+Snapshot.swift`:`TranscriptScrollPolicy.Snapshot`]; `TranscriptArrivals.update(to:at:history:lasting:)`, `start(of:)`, `isArriving(at:lasting:) -> Bool`, `retiringTimes(in rows: [ChatRow]) -> [String: Date]` [`lily/Features/Chat/Models/TranscriptArrivals.swift`:`TranscriptArrivals`]; `RowClock {arrivedAt: Date?, timeRetiresAt: Date?, curve: MessageArrivalCurve}` (the clock one row is drawn from: `frame(at:) -> MessageArrivalCurve.Frame`, `retiringTime(at:) -> Double?`, `restsAt: Date?`, `isMoving(at:) -> Bool`) [`lily/Features/Chat/Models/RowClock.swift`:`RowClock`]; `ComposerSlack {height: CGFloat, since: Date, rowArrivedAt: Date, curve: MessageArrivalCurve}` (the room the bottom gave back under a row still growing in: `height(at:) -> CGFloat`, `endsAt: Date`, `widened(by:at:underRowArrivedAt:) -> ComposerSlack`) [`lily/Features/Chat/Models/ComposerSlack.swift`:`ComposerSlack`]; `MessageArrivalCurve.standard`, `.still` (duration 0: no arrival, under Reduce Motion), `frame(elapsed:)`, `settlingDuration` [`lily/Features/Chat/Models/MessageArrivalCurve.swift`:`MessageArrivalCurve`]; `ArrivalMotion.record(offset:contentHeight:at:)`, `summary` [`lily/Features/Chat/Models/ArrivalMotion.swift`:`ArrivalMotion`].
- Bubbles and galleries: `GalleryLayout` (`maxTiles` 4, `columns` 2, `partition(_:)`, `init(count:)`, `rows`, `spansRow(_:)`, `showsOverflow(at:)`, `outerCorners(of:)`), `TileCorners` (`OptionSet`) [`lily/Features/Chat/Models/GalleryLayout.swift`:`GalleryLayout`, `TileCorners`]; `GalleryTileShape.radii(at:in:galleryRadius:)` [`lily/Features/Chat/Models/GalleryTileShape.swift`:`GalleryTileShape`]; `AspectRatio.of(width:height:)` [`lily/Features/Chat/Models/AspectRatio.swift`:`AspectRatio`]; `BubbleFill.standsAlone(kinds:hasText:hasQuote:)` [`lily/Features/Chat/Models/BubbleFill.swift`:`BubbleFill`]; `FileCardInfo {displayName, type, symbol, sizeText(locale:)}`, `VideoCaption.duration(_:)` [`lily/Features/Chat/Models/FileCardInfo.swift`:`FileCardInfo`, `VideoCaption`]; `MessageMenuItems.items(for:isOwn:canReply:canDelete:pinning:canRetractVote:)`, `Item {reply, copy, pin, unpin, retractVote, delete, report, block}` [`lily/Features/Chat/Models/MessageMenuItems.swift`:`MessageMenuItems`]; `PinnedBarPosition.shown`, `steppedBack`, `stripeWindow` [`lily/Features/Chat/Models/PinnedBarPosition.swift`:`PinnedBarPosition`]; `ReturnKeyPolicy.action(modifiers:canSend:)` [`lily/Features/Chat/Models/ReturnKeyPolicy.swift`:`ReturnKeyPolicy`]; `ChatClearPrompt(group:)` [`lily/Features/Chat/Models/ChatClearPrompt.swift`:`ChatClearPrompt`]; `PollOptionDisplay(_ option: Poll.Option, in poll: Poll, ticked: Set<String>)` with `isMarked`, `showsShare`, `share` [`lily/Features/Chat/Models/PollOptionDisplay.swift`:`PollOptionDisplay`].
- Links (2026-12-03): `nonisolated final class MessageLinks: @unchecked Sendable` — `static let shared` (the one the bubbles read; a test makes its own), `init(limit: Int = AppConfig.Chat.linkedTextCacheSize)`, `func attributed(_ text: String) -> AttributedString` (a message's words with the web addresses in them made tappable: a link match of `NSDataDetector` becomes a run carrying `link` and a single underline, and the rest stays the text as typed), `func holds(_ text: String) -> Bool` (whether the text is kept, so the next read costs nothing) and `func forget()` (drops every text kept) [`lily/Features/Chat/Models/MessageLinks.swift`:`MessageLinks`, `attributed(_:)`, `holds(_:)`, `forget()`].
- Viewer: `ViewerGeometry(page:aspectRatio:tile: TileGeometry,progress:drag:)` (`rect`, `radii`; the tile is required) with statics `clip`, `underComposer`, `shownPart`, `overComposer`, `backdropOpacity`, `chromeOpacity`, `fit`, `fill`, `mix`; `TileGeometry {frame, radii}` [`lily/Features/Chat/Models/ViewerGeometry.swift`:`ViewerGeometry`, `TileGeometry`]; `ViewerLayer {.overBars, .underComposer}`, `window(viewport:screen:progress:)`, `backdrop(viewport:screen:moving:) -> CGRect?` (the black's region: the cover's is the screen without a move and `overComposer` during one, the chat's `underComposer` during a move and `nil` without) [`lily/Features/Chat/Models/ViewerLayer.swift`:`ViewerLayer`]; `ViewerMotion` (`Phase {opening, open, dragging, settling, closing}`, `startOpening()`, `drag()`, `startSettling()`, `startClosing()`, `finish(_:)`, `static movesPicture(hasPicture:hasTile:motion: MotionPreference) -> Bool`) [`lily/Features/Chat/Models/ViewerMotion.swift`:`ViewerMotion`]; `ViewerDismissal.beginsDismissal(velocity:)`, `projected(drag:velocity:)`, `closes(drag:velocity:)` [`lily/Features/Chat/Models/ViewerDismissal.swift`:`ViewerDismissal`]; `MovingPicture {id, image: UIImage, page}` [`lily/Features/Chat/Models/MovingPicture.swift`:`MovingPicture`].
- System rows: `SystemRowContent` (`@Observable final class`, main actor): `init(links:groupID:logger:)`, `text(for:)`, `load(for:) async`, `destination(for:roomName:) async -> Result<SystemRowDestination?, any Error>`, `recordChange(for:)`, `linked: LinkedContent {events, tournaments, unavailableEventIDs, unavailableTournamentIDs}` [`lily/Features/Chat/Models/SystemRowContent.swift`:`SystemRowContent`, `LinkedContent`]; `SystemRowLinks {events: any EventRepository, tournaments: any TournamentRepository, eventChanges, tournamentChanges, coachChanges: ChangeTracker}` (`coachChanges`, 2026-12-07, the coach-changes counter; the memberwise `init` takes all five) [`lily/Features/Chat/Models/SystemRowLinks.swift`:`SystemRowLinks`]; `SystemRowDestination {.event(SportEvent), .eventRoom(EventDestination), .tournament(TournamentDestination)}`, `open(through:)` [`lily/Features/Chat/Models/SystemRowDestination.swift`:`SystemRowDestination`].
- A pack's row (2026-12-12, Phase 4). `ChatMessage` gained `pack: PackRef?` (the pack of sessions a
  `pack_update` row is about; absent on every other row and on a tombstone; a coding key of its own, the last
  parameter of the memberwise `init`, default `nil`) and `shownSenderName: String` (the sender as a row names
  them, through `Tombstone.displayName(senderName, deleted: deleted)`)
  [`lily/Features/Chat/Models/ChatMessage.swift`:`ChatMessage`, `pack`, `shownSenderName`]. `MessageKind` gained
  `pack_update` (`.packUpdate`: what became of a pack of sessions asked of a coach, a `PackEvent`; posted as
  whoever acted), `isPackNote: Bool` (`self == .packUpdate`) and `isCoachingNote: Bool` (`isBookingNote ||
  isPackNote`); `isBookingNote` still means the two session kinds alone, and `isWrittenByMember` and
  `isTournamentNote` are false for the new kind
  [`lily/Features/Chat/Models/MessageKind.swift`:`MessageKind`, `known`, `isPackNote`, `isCoachingNote`].
- `PackRef {packId: String, coachId: String?, offerName: String?, sessions: Int?, price: Price?, event:
  PackEvent?, closedBy: BookingRole?}` (`nonisolated struct`, `Hashable, Codable, Sendable`, 2026-12-12, Phase 4;
  a memberwise `init` whose every parameter but `packId` defaults to `nil`): the `pack` of a `pack_update` row.
  `sessions` is how many sessions the pack holds, `price` the whole pack's (`Price` and `BookingRole` are the
  Coaches models', [`../../Coaches/Models/EGM.md`](../../Coaches/Models/EGM.md)). `side(of userID: String?) ->
  BookingRole` [`lily/Features/Chat/Models/PackRef.swift`:`PackRef`, `side(of:)`]. In an extension file, what the
  card says: `updateTitle: String?`, `leadsToItsPane: Bool`, `offerLine: String?` (since 2026-12-13) and
  `termsLine: String?` [`lily/Features/Chat/Models/PackRef+Update.swift`:`updateTitle`, `leadsToItsPane`,
  `offerLine`, `termsLine`]. Removed 2026-12-13: `updateSentence(isOwn: Bool, person: String, offer: String) ->
  String?` and `updateSentence(isOwn: Bool, sender: String) -> String?`, the card's sentence about who did
  what, which the card no longer says.
- `PackEvent` (`nonisolated enum`, `WireNamedKind`, 2026-12-12, Phase 4): `requested`, `approved`, `declined`,
  `cancelled`, `closed`, `unknown(String)`; `known` (the five named cases), `wireName`, and `title: String?` (the
  caption of a conversation's card and of an inbox notice); `isUnknown`, `init(wireName:)` and the coding as one
  string are `WireNamedKind`'s defaults [`lily/Features/Chat/Models/PackEvent.swift`:`PackEvent`, `known`,
  `wireName`, `title`].
- **2026-12-23, an unsent message whose uploads are gone.** `PendingMessage.AttachmentLoss` (`.uploads`,
  `.files`); `private(set) var attachmentLoss: AttachmentLoss?`; `var canRetry: Bool`, `var needsUpload: Bool`;
  `mutating func fail(losing: AttachmentLoss? = nil)`, `mutating func adopt(_ uploaded: [AttachmentDraft])`;
  `attachments` is `private(set) var`
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.attachmentLoss`, `PendingMessage.fail`,
  `PendingMessage.adopt`]. `AttachmentDraft.readyToUploadAgain(fileManager:) throws -> AttachmentDraft`
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.readyToUploadAgain`].

- **2026-12-24.** `PendingMessage.DeadEnd` (`.roomClosed`, removed later the same day, the last polish below;
  `.refused`; `init?(_ refusal: AppError)`),
  `private(set) var deadEnd`, `private(set) var uploadShares: [String: Double]?`, `var isUploadingAgain`,
  `var shownAttachments`, `mutating func fail(losing:for:)`, `beginUpload()`, `noteUpload(of:share:)`
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage`]. `AttachmentDraft.uploadShare: Double?`
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.uploadShare`].
- Since 2026-12-25: `ReplyQuote.deleted: Bool?` with `isDeleted` and `withoutWords()`
  [`lily/Features/Chat/Models/ReplyQuote.swift:ReplyQuote`]; `ChatMessage.withholdingQuotedWords()`
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.withholdingQuotedWords`];
  `ChatRoomState.applyDeleted(id:)` [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyDeleted`].
- Since 2026-12-26: `ChatRoomState.isFollowing`, `noteFollowing(_:)`, `applyLatest(_:) -> Bool`
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState`].

## Invariants

- Ids are server ULIDs, so string order is time order. `ChatRoomState.insert` refuses a message of another group, inserts at the first index whose id is `>=` the newcomer's (ascending, deduplicated), keeps the stored copy on a duplicate unless the newcomer is deleted and the stored one is not, and inserts a newcomer whose id is already in `tombstonedIDs` in its deleted form (only `markDeleted(id:)` adds to that set, `restore(_:)` removes) [`lily/Features/Chat/Models/ChatMessage.swift`:`ChatMessage`; `lily/Features/Chat/Models/ChatRoomState.swift`:`insert(_:)`].
- `restWatermark` only moves forward, and only from `applyNewest` (to `items.last`), `applyNewer` (to `nextAfter ?? items.last`) and `applyCleared` (to the floor), never from `insert` or `applyOlder`; `applyOlder(_:before:)` returns false and changes nothing unless `olderPageAnchor == before`; `applyNewest` and `applyOlder` set `hasOlder = page.hasMore` and `olderCursor = hasMore ? nextBefore : nil`; every page replaces `pins` and `channelEpoch`; `applyNewest` sets `hasHistory` [`lily/Features/Chat/Models/ChatRoomState.swift`:`advanceWatermark(to:)`, `applyOlder(_:before:)`].
- Poll revision: a page's poll overwrites a held, non-deleted message's poll only when `revision >= pollRevision`; `applyPolls` takes the maximum; `applyPoll(messageID:poll:revision:)` advances only when `revision == pollRevision + 1`; `pollIDs(limit:)` lists non-deleted polls newest first [`lily/Features/Chat/Models/ChatRoomState.swift`:`take(_:revision:)`, `applyPoll(messageID:poll:revision:)`].
- `markDeleted(id:)` always records the id; `applyCleared(floor:epoch:)` removes messages with `id <= floor`, keeps only tombstones above it, sets `hasOlder = false`, `olderCursor = nil`, `hasHistory = true`; `trimmed(toNewest:)` keeps the newest `limit` with `hasOlder = true`, `olderCursor = nil` [`lily/Features/Chat/Models/ChatRoomState.swift`:`applyCleared(floor:epoch:)`, `trimmed(toNewest:)`].
- `ChatMessage.markingDeleted()` drops `text`, `replyTo`, `attachments`, `poll`, `booking` (2026-12-07) and sets `isDeleted`, keeping ids, `kind`, `deleted` (the sender's tombstone outlives the message's own deletion), `eventId`, `tournamentId`, `matchId`, `clientMessageId`, `sentAt`; `isSent(by: nil)` is false [`lily/Features/Chat/Models/ChatMessage.swift`:`markingDeleted()`]. Unknown wire names decode as `.unknown(name)` and round-trip; an unknown `AttachmentKind` is not media (drawn as a file card), an unknown `MessageKind` is neither written by a member nor a tournament note, so `ChatTimeline` leaves it out [`lily/Features/Chat/Models/AttachmentKind.swift`:`isMedia`; `lily/Features/Chat/Models/MessageKind.swift`:`isWrittenByMember`].
- A `booking_requested` row (2026-12-07) decodes with the backend's keys: `kind`, the sender (the booker), the
  optional `text` (the note; absent when none was written) and `booking`. Its kind is neither written by a member
  nor a tournament note, so the row is a system row (`isSystem`), is not a live member message (nothing to reply to,
  pin or delete from the menu) and never joins a run. `ChatTimeline` shows it only while it has its booking: a
  tombstone, which `markingDeleted()` leaves with neither text nor booking, and any other `booking_requested` row
  without a `booking`, is hidden like an unknown kind (a card about nothing), and so is one from a blocked sender.
  It is also shown only in a build that carries the coaches feature: `Input.showsBookings`, which defaults to
  `AppConfig.FeatureFlags.coaches`, must be true, so with the flag off every `booking_requested` row is hidden like
  a kind the build does not know (a card that would lead to a tab that is not there), and the day dividers and
  runs are judged without it
  [`lily/Features/Chat/Models/MessageKind.swift`:`isWrittenByMember`, `isTournamentNote`;
  `lily/Features/Chat/Models/ChatTimeline.swift`:`isShown`, `showsBookings`;
  `lily/Features/Chat/Models/ChatMessage.swift`:`booking`; `lily/Config/AppConfig+Coaches.swift`:`coaches`].
- A `booking_update` row (2026-12-11, Phase 2) decodes with the same keys: `kind`, the sender (whoever acted: the
  coach on an approval or a decline, the side that cancelled on a cancellation) and `booking`, whose `event` says
  what happened; an approval's `booking` also says where the two meet (`locationName`, `latitude`, `longitude`,
  `meetingPoint`) and a cancellation's which side called the session off (`cancelledBy`). Each of the six is
  absent on a request's row and on a row of a backend that does not send it, and then decodes as `nil`: a
  `booking_update` row that carries the four older keys alone has no `event`, so no caption (`updateTitle` is
  `nil`), no actor and no place. An absent optional is not written back (a request's `booking` encodes to its
  four keys). An `endsAt` on the wire is not read: the end is `startsAt` plus `minutes`. `place` needs a
  `locationName` that is not blank and both coordinates, else it is `nil`. An `event` or a `cancelledBy` this
  build does not know keeps its name (`.unknown`) and goes back out as it came. The kind is a booking note
  (`isBookingNote`: true for `.bookingRequested` and `.bookingUpdate` alone, false for an unknown kind), neither
  written by a member nor a tournament note, so the row is a system row, is no live member message and joins no
  run. `ChatTimeline` shows it by the request's rules, which since 2026-12-11 (Phase 2) ask `kind.isBookingNote`
  (`kind == .bookingRequested` until then): only with its `booking` (a tombstone has none), only from a sender who
  is not blocked, and only while `Input.showsBookings` is true; a row whose event this build cannot name is
  shown like any other [`lily/Features/Chat/Models/BookingRef.swift`:`BookingRef`, `place`;
  `lily/Features/Chat/Models/BookingEvent.swift`:`BookingEvent`;
  `lily/Features/Chat/Models/MessageKind.swift`:`isBookingNote`;
  `lily/Features/Chat/Models/ChatTimeline.swift`:`isShown`].
- The rows about a new time and about the notes (2026-12-12, Phase 3) are `booking_update` rows by the same keys,
  with five more names of `event`: `time_proposed` (`.timeProposed`), `time_accepted` (`.timeAccepted`),
  `time_declined` (`.timeDeclined`), `time_withdrawn` (`.timeWithdrawn`) and `notes` (`.notes`). The sender is
  whoever acted: either side may propose a new time and answer one, the notes are the coach's, and no key says
  which side the sender is. `startsAt` is the session's start as the event left it: the one a proposal would
  replace, the one the session keeps where a proposal was declined or taken back, the new one where it was
  accepted. The three rows about a new time that is not the session's (`time_proposed`, `time_declined`,
  `time_withdrawn`) also carry `proposedStartsAt` and `proposedEndsAt`; `time_accepted` carries neither, and
  says where the two meet as an approval does (`locationName`, `latitude`, `longitude`, `meetingPoint`);
  `notes` carries nothing more, and the row has no `text`: no word of the notes is in it. `proposedTime` is
  `nil` on a row without a `proposedStartsAt`; otherwise it runs from that start to `proposedEndsAt`, or, where
  the row names the start alone, to the session's length (`minutes`) after it, and it never ends before it
  starts. A `time_proposed` row that names no proposed time at all is still a proposal, with its caption, shown
  at the session's own time. Each of the two keys is absent on every other row and then decodes as `nil`, and an
  absent one is not written back: each of the five rows goes back out as it came but for `endsAt`, which the app
  derives and does not send. `settlesTheSession` is true for `.approved` and `.timeAccepted` and for no other
  event; `title` is `nil` for an unknown event alone. A name this build does not know is still kept as it came
  (`.unknown(name)`, encoded under that name), as the five above were until 2026-12-12. `ChatTimeline` shows
  each of the five by the update's rules: a system row while it has its `booking`, hidden while
  `Input.showsBookings` is false [`lily/Features/Chat/Models/BookingEvent.swift`:`BookingEvent`, `wireName`,
  `settlesTheSession`, `title`; `lily/Features/Chat/Models/BookingRef.swift`:`startsAt`, `proposedStartsAt`,
  `proposedEndsAt`, `proposedTime`; `lily/Features/Chat/Models/ChatTimeline.swift`:`isShown`].
- The sides of a booking's row (2026-12-11, Phase 2). `bookingActor` is `nil` for a row that is no booking note or
  has no `booking`; `.booker` for a `booking_requested` row; for a `booking_update` row `.coach` when `event` is
  `.approved` or `.declined` or, since 2026-12-12 (Phase 3), `.notes` (the coach writes them), the row's
  `cancelledBy` when it is `.cancelled` (`nil` when that is absent or a side this build does not know) and `nil`
  for an unknown or absent event and, since 2026-12-12 (Phase 3), for the four events of a new time, which either
  side may propose and answer. Since 2026-12-13 it is `.booker` for `.expired` and for `.withdrawn` too: the
  booker takes a waiting request back, and a request that reached its start unanswered stands in the booker's
  name though nobody posted it. `isUnprompted` (2026-12-13) is true for a `booking_update` row whose `booking`
  names the event `.expired` and for no other row (a withdrawal is the booker's own doing, and a row that lost
  its booking, a tombstone, is not unprompted): the backend moves no read marker for such a row, so it is news
  to the person it is named for as to the other one, which `RealtimeSessionController.applyMessage` goes by
  ([`../../../Core/Realtime/EGM.md`](../../../Core/Realtime/EGM.md)). A lapse supersedes no confirmation
  (`supersede(_:)` is unchanged). `bookingSide(of:)` answers the actor's side for whoever sent the row
  (`isSent(by:)`, false for a `nil` user) and the other side for anyone else; where the row names no actor it
  answers `nil` since 2026-12-12 (Phase 3): such a row places nobody. Until then it answered `.booker`, the side
  whose pane everyone has; that last resort is now `BookingSideReader`'s ([Services](../Services/EGM.md)).
  `bookingSide(of:reading:)` (2026-12-12, Phase 3) answers the row's own word where it has one, whatever the
  other rows hold. Else it takes the first of the rows that names the same booking and has an actor (the
  request, the coach's answer, a cancellation that names its side, the notes) and answers that row's side for
  `userID`: a person is on one side of a booking in all of its rows. It is `nil` for a row without a `booking`
  and where the rows hold no such row (the request stands on an earlier page, went with a cleared chat, or was
  never posted); another booking's row says nothing. `supersede(_:)` (2026-12-12, Phase 3) is true when one of
  the rows is a `booking_update` whose id is greater than the confirmation's (ids are the rows' order in time)
  and whose `booking` names the same booking with `event == .cancelled` or `.timeAccepted`: a later row called
  the session off or moved it to another time. A request, a decline, a proposal, one declined or taken back,
  the notes, an unknown update, another booking's row, a row that lost its booking (a tombstone) and any row
  with a smaller id supersede nothing; no row supersedes itself, and a row without a `booking` is superseded by
  nothing. Until 2026-12-12 the rule was `holdCancellation(of:)` (removed 2026-12-12), true when any of the
  rows, earlier or later, was a `booking_update` naming that booking with `event == .cancelled`
  [`lily/Features/Chat/Models/ChatMessage+BookingSide.swift`:`bookingActor`, `bookingSide(of:)`,
  `bookingSide(of:reading:)`, `supersede(_:)`].
- What an update's card reads from the row (2026-12-11, Phase 2). `updateTitle` is
  `AppBranding.Coaches.Notice.approvedTitle` ("Session confirmed"), `declinedTitle` ("Request declined") or
  `cancelledTitle` ("Session cancelled") by `event`, and `nil` for an unknown or absent event, whose row is a
  plain line, not a card. Since 2026-12-12 (Phase 3) it is the event's own `title` (`BookingEvent.title`), which
  adds `AppBranding.Coaches.BookingUpdate.timeProposedTitle` ("New time proposed"), `timeAcceptedTitle` ("New
  time confirmed"), `timeDeclinedTitle` ("New time declined"), `timeWithdrawnTitle` ("New time withdrawn") and
  `notesTitle` ("Session notes"). `updateSentence(isOwn:person:offer:)` is the offer alone on an approval, a
  decline, an unknown or absent event and, since 2026-12-12 (Phase 3), a new time accepted (until then: unless
  the event is `.cancelled`). On a cancellation it is `AppBranding.Coaches.BookingUpdate.youCancelled(offer:)`
  ("You cancelled Lesson") for whoever posted the row and `AppBranding.Coaches.Notice.cancelled(by:offer:)`
  ("Marta cancels Lesson") for the other side. Since 2026-12-12 (Phase 3): on a proposal `youProposedTime(offer:)`
  ("You proposed a new time for Lesson") for whoever posted the row and `timeProposed(by:offer:)` ("Marta
  proposes a new time for Lesson") for the other side; on a proposal declined or taken back
  `keepsItsTime(offer:)` ("Lesson keeps its time"), the same to both; on the notes `youLeftNotes(offer:)` ("You
  left notes on Lesson") for the coach who posted the row and `notesLeft(by:offer:)` ("Marta leaves notes on
  Lesson") for the other side, all of `AppBranding.Coaches.BookingUpdate`. Since 2026-12-13 `title` also answers
  `expiredTitle` ("Request expired") and `withdrawnTitle` ("Request withdrawn", the pack card's caption,
  `AppBranding.Coaches.PackUpdate.withdrawnTitle`), and the sentence two more pairs: on a lapse
  `yourRequestExpired(offer:)` ("Your request for Lesson was not answered in time") for the person the row is
  named for and `requestExpired(of:offer:)` ("Piotr's request for Lesson was not answered in time") for the
  coach, neither saying who did what, since nobody did; on a withdrawal `youWithdrewRequest(offer:)` ("You
  withdrew your request for Lesson") for the person who asked and `requestWithdrawn(by:offer:)` ("Piotr
  withdraws the request for Lesson") for the coach, neither speaking of a cancellation, since no session was
  called off. Neither event settles the session or keeps it as it was (`settlesTheSession` and
  `keepsTheSessionAsItWas` are false), so such a card names no place, offers no way there and shows the time
  that was asked for. `person` and `offer` may be
  stand-ins, which come back whole, so a card can set the two in bold wherever a language puts them.
  `keepsTheSessionAsItWas` (2026-12-12, Phase 3) is true for `.timeDeclined` and `.timeWithdrawn` alone: a
  proposed time that came to nothing, which the card says in a lower voice ([Views](../Views/EGM.md)).
  `cardTime` (2026-12-12, Phase 3) is `proposedTime` on a `.timeProposed` row that names one, and on every
  other row the session's own time, `startsAt` to `endsAt` (never ending before it starts): the new time where
  one was accepted, the time the session keeps where one was not, and the session's time on a proposal that
  names none. `timeLine(now:format:)` (2026-12-12, Phase 3) is `cardTime` through
  `SessionTimeFormat.session(from:to:relativeTo:)`, relative to `now`, so the day reads as an agenda names it
  ("Tomorrow, 18:00 – 19:00"); on a proposal that names its time (`event == .timeProposed` with a
  `proposedStartsAt`) no `now` is handed over and the date is spelled ("Sun 20 Dec, 13:00 – 14:00"), because
  that card sets the proposed time over the one it would replace and the two lines name their days the same
  way. `replacedTimeLine(format:)` (2026-12-12, Phase 3) exists on such a proposal alone:
  `AppBranding.Coaches.SessionProposals.insteadOf(_:)` round the session's own time with its date spelled
  ("Instead of Sat 19 Dec, 12:00 – 13:00"; never "Tomorrow", it stands inside a sentence); it is `nil` on every
  other row, a proposal that names no time included. `placeLine` exists on a row that settles the session
  (`event?.settlesTheSession`: an approval and, since 2026-12-12 (Phase 3), a new time accepted; an approval
  alone until then): `locationName` and
  `meetingPoint`, each only when not blank, joined by `AppBranding.Groups.caption(_:)` ("Park Tennis Club ·
  clubhouse door, court 3"), and `nil` when the row names neither; it needs no coordinates. `wayThere(at:)`
  answers `place` only on a row that settles the session (the same rule and history) whose `endsAt` is after
  `now`: a session under way still has a way there, one that has ended has none, and for a new time accepted
  the end is the new time's, so the hour the session had may be over while the way there still stands.
  `calendarDraft(with:in:)` is `nil` without `place`; otherwise its title is
  `AppBranding.Coaches.Notice.session(offer:with:)` with the counterpart's name, or the offer's name alone when
  the counterpart is `nil` or blank, its location the place's name and spot, its start and end `startsAt` and
  `endsAt`, and its zone the one handed in, by default the device's (`TimeZone.autoupdatingCurrent`): the row
  names no zone, and the instants are the session's whatever the zone. The draft does not carry the meeting
  point (`CalendarDraft` has no field for it). On a new time accepted (2026-12-12, Phase 3) the draft's start
  and end are the new time's, the row's `startsAt` being the session's by then. The session's own page builds
  its draft from the booking instead,
  in the booking's `zone` (`lily/Features/Coaches/Models/SessionCalendarDraft.swift`)
  [`lily/Features/Chat/Models/BookingRef+Update.swift`:`updateTitle`, `updateSentence(isOwn:person:offer:)`,
  `keepsTheSessionAsItWas`, `cardTime`, `timeLine(now:format:)`, `replacedTimeLine(format:)`, `setsTwoTimes`,
  `placeLine`, `wayThere(at:)`, `calendarDraft(with:in:)`;
  `lily/Features/Chat/Models/BookingEvent.swift`:`title`, `settlesTheSession`;
  `lily/Config/AppBranding+BookingUpdates.swift`:`BookingUpdate`;
  `lily/Config/AppBranding+SessionProposals.swift`:`insteadOf`;
  `lily/Features/Coaches/Models/SessionTimeFormat.swift`:`session(from:to:relativeTo:)`].
- `MessageSendOutcome` (2026-12-11, Phase 2): `.sent` means the room holds the message, stored by this send or by
  an earlier one under the draft's id; `.failed(AppError)` that the send failed and the failure was reported, the
  screen that sent pacing itself by it (the pause after one message too many is the screen's to keep);
  `.dropped` that nothing was sent and nothing reported: a cancellation, or a send that never started. `isSent`
  is `self == .sent` [`lily/Features/Chat/Models/MessageSendOutcome.swift`:`MessageSendOutcome`, `isSent`].
- `MessageDraft.clientMessageID` is chosen once and reused by every retry (the backend replays instead of duplicating); `issues` is `.empty` (no trimmed text and no uploaded ref; a poll draft judged by `poll.isValid` alone), `.tooLong` (UTF-16 `wireLength` over `AppConfig.Chat.messageMaxLength`, 2000) or `.attachmentsPending`; `showsCounter` from `counterThreshold` (1800); `payload` omits optionals, and a poll payload carries no text, reply or attachments [`lily/Features/Chat/Models/MessageDraft.swift`:`issues`, `payload`; `lily/Config/AppConfig+Chat.swift`:`messageMaxLength`].
- `AttachmentCaps.require` throws `AppError.attachmentTooLarge(caps:)` over `maxBytes(for:)`; `.unknown` is capped as a file; `.group` is image 10 MiB, video 50 MiB, file 40 MiB; `.direct` (for `group.isDirect`) image 10 MiB, video 40 MiB, file 40 MiB [`lily/Features/Chat/Models/AttachmentCaps.swift`:`require(sizeBytes:for:)`; `lily/Config/AppConfig+Attachments.swift`:`imageMaxBytes`, `videoMaxBytes`, `fileMaxBytes`, `directVideoMaxBytes`].
- `UploadPolicy.check` in order: `sizeBytes > 0` else `.attachmentUploadFailed`; the caps; a thumbnail on a non-media kind is `.attachmentUploadFailed`, one over `thumbnailMaxBytes` (200 KiB) is `.attachmentTooLarge`; the content type allowlist (`image/jpeg`, `image/png`, `image/webp`, `image/gif`; `video/mp4`, `video/quicktime`; any type for a file; nothing for `.unknown`) else `.attachmentTypeNotAllowed` [`lily/Features/Chat/Models/UploadPolicy.swift`:`check(_:caps:)`, `allows(_:for:)`; `lily/Config/AppConfig+Attachments.swift`:`imageContentTypes`, `videoContentTypes`, `thumbnailMaxBytes`].
- `AttachmentDraft` cuts `fileName` to `fileNameMaxLength` (255 UTF-16 units); `preparing(id:kind:fileName:)` is a placeholder of `sizeBytes` 0 and `application/octet-stream` under the temporary directory; `uploadRequest.thumbnail` is present iff `thumbnailSizeBytes` is, typed `image/jpeg`; `Hashable` includes `state` [`lily/Features/Chat/Models/AttachmentDraft.swift`:`init`, `preparing(id:kind:fileName:)`]. `UploadProgress.total` is file plus thumbnail bytes, both shares clamp to 1, and the thumbnail share counts the file as sent, so the ring never runs backwards [`lily/Features/Chat/Models/UploadProgress.swift`:`share(fileSent:)`]. `UploadTarget.headers` are exactly the headers the presigned signature covers and go out unchanged [`lily/Features/Chat/Models/UploadTicket.swift`:`UploadTarget`].
- `Poll.voting(_:)` adjusts option counts and `totalVoters` clamped at 0 and sets `myVotes` to the chosen ids that exist, in option order (`[]` retracts); `share(of:)` is 0 without voters. `Poll.Option.voterSlots(in:)` answers, while the voters are unknown (`nil`), one `nil` per vote the message counts (`max(0, votes)`), so the sheet's section stands at its size before the answer; once they are known, the answer's voters for the option in its order, whatever the message counted, and none for an option the answer left out. `PollDraft.isValid` needs a trimmed question of at most `questionMaxLength` (255), between `minOptions` (2) and `maxOptions` (10) distinct filled options of at most `optionMaxLength` (100) each [`lily/Features/Chat/Models/Poll.swift`:`voting(_:)`, `Option.voterSlots(in:)`, `PollDraft.isValid`; `lily/Config/AppConfig+Polls.swift`:`questionMaxLength`, `optionMaxLength`, `minOptions`, `maxOptions`].
- `ReplyQuote(quoting:senderName:)` excerpts the text or the poll question to `replyExcerptLength` (120 UTF-16 units) and takes the first attachment's kind; the server never rewrites a stored quote [`lily/Features/Chat/Models/ReplyQuote.swift`:`init(quoting:senderName:)`; `lily/Config/AppConfig+Chat.swift`:`replyExcerptLength`]. `PinnedMessage.id == messageId`; pages list pins oldest first [`lily/Features/Chat/Models/PinnedMessage.swift`:`PinnedMessage`].
- `AttachmentSelection.init?` is nil without media or for a tile outside the shown range, and starts at `GalleryLayout.maxTiles` on the overflow tile [`lily/Features/Chat/Models/AttachmentSelection.swift`:`init(message:tappedTile:)`]; `MediaSource.ownedFile` is set only for `.video`, so the composer deletes that copy and never a security-scoped file URL [`lily/Features/Chat/Models/MediaSource.swift`:`ownedFile`]; `ConversationSelection.room` is available only while the group list holds the id [`lily/Features/Chat/Models/ConversationSelection.swift`:`isAvailable(in:)`].
- `ChatTimeline.rows` hides blocked senders, unknown kinds, a `booking_requested` row without its booking and, while `Input.showsBookings` is false, every `booking_requested` row (2026-12-07, `isShown`; since 2026-12-11 (Phase 2) a `booking_update` row by the same two rules), drops a pending message whose `clientMessageID` a visible message carries, puts a `.day` row before the first visible message and each calendar-day change, the unsent messages included (an unsent message that starts a day, or the first in an empty room, has its divider before it, so the stored message brings the same rows; an unsent message only opens a day later than the row before it, so one the device's clock stamps on an earlier day than the last stored message stays under that day and no `.day` id repeats; the day an earlier-stamped send leaves open stays the reference, so a later send never reopens a day already shown), never joins a system row to a run, appends pending rows last; a run is the same sender within `AppConfig.Chat.groupingWindow` (300 s) on one calendar day; the caller's newest message runs into their first unsent one only while it has not failed, and the unsent messages form a run of their own by the same window and day (`.pending(_, isLastInRun:)`, so only the last of a run shows the time), which a failed one breaks on both sides: it shows its hint instead of a time, so it neither takes over the time of the unsent message before it nor gives one up to the next. `ChatRow.runsOn` is `!isLastInRun` for a message or an unsent row and false for a day or a system row. `ChatRow.id` of a message is `clientMessageId ?? id`, so the sent row keeps the unsent bubble's identity [`lily/Features/Chat/Models/ChatTimeline.swift`:`rows(_:)`, `unsentRows`, `startsLaterDay`, `continuesRun`; `lily/Features/Chat/Models/ChatRow.swift`:`id`, `runsOn`; `lily/Config/AppConfig+Chat.swift`:`groupingWindow`].
- `TranscriptScrollPolicy`: the first report with `hasRows` and a positive content height settles and follows (`.scrollToBottom`); `hasRows` is the caller's word that the first page is laid out, which the transcript also gives for a loaded room that holds nothing, so such a room settles on its empty page and its first row brings no first pin; a reader who does not follow is fetched back without a rest in two cases (`fetchingTheReader`): rows that come to fit the screen (`Snapshot.fitsTheScreen`, `contentHeight <= visibleHeight`, true on this report and false on the one before: a message deleted, the keyboard gone) follow and pin (`.scrollToBottom`) on that report only, so a drag in a room that fits is never fought, and `followsNextGrowth` plus growth is `.animateToBottom`, which sets the slide flag; following plus a moved bottom (`bottomMoved`) is `.none` while the rows fit the screen (the scroll view's own bottom alignment keeps them on the composer once the first pin has bound the position to the end marker; a pin for every frame of a row growing in fought it, and a ride there has no rest to end it); for rows taller than the screen it is, in this order, `.glideToBottom` while a ride runs (mid-ride content motion re-aims the glide instead of pinning: a deep lazy room re-estimates unmeasured rows during the keyboard's resize, and a pin there cut the ride to a jump); `.scrollToBottom` when the content height changed; `.scrollToBottom` with no ride started when the bottom fell while a row arrives (`isRowArriving`, which the transcript sets before every report and phase; `Snapshot.bottomFell(from:)`: the inset shrank or the visible height grew, the two of which may come a report apart — the composer giving a sent draft's lines back, the keyboard leaving — where the scroll view has dropped the rows already and a ride begun there was re-aimed by every frame of the row, which sat at the composer's edge until the ride ended); else — the bottom inset or the visible height alone: the keyboard (one that comes up while a row arrives included), the composer growing a line, a window resized — `.glideToBottom` (2026-11-13), which sets the slide flag so the ride's own falling-offset frames are exempt from `wasScrolledUp`, its rest lands the exact pin, the reader's touch takes over, and a glide or a slide the view applied with no animation (Reduce Motion) is told back through `landedAtOnce()`, which drops the flag, follows as the motion's rest would, and exempts the landing like a pin's; near the top with older history is `.loadOlder`; `.touched` ends following, the slide and `followsNextGrowth`, and a rest decides (`rested(at:)`): a slide's or a ride's rest follows and pins (`.scrollToBottom`); before the first settle (`hasSettled`) a rest ends following; once settled, rows that fit the screen, or a follower while a row arrives (a rest reported between one of its frames and the pin), follow and pin (`.scrollToBottom`, which binds the position to the end marker again after a drag took it); otherwise a rest at the bottom follows and one away from it ends following, both `.none`; `rowArrived(_:at:)` takes the geometry as it stands and does nothing before the first settle; for a follower it drops the slide flag only when that snapshot `isAtBottom`, ending a ride that has brought the end onto the composer and is only running out (the keyboard's spring trails on for seconds after the keyboard has landed, with no rest reported, and a row re-aimed on it crept in instead of being pinned frame by frame), so the row's growth is pinned, while a ride still on its way (the keyboard rising) goes on and the row's growth re-aims it, since pins there would put the rows ahead of the keyboard; for a reader who does not follow it arms `followsNextGrowth` only when `row.isOwn`; `leavesTheBottom()` is for a scroll the reader asked for (a tapped quote, a pin): it ends following, the slide and `followsNextGrowth` before the scroll starts and answers whether the reader followed, since a scroll the transcript makes reports no touch and one begun while a row arrives would be pinned back, its rest counted as the bottom; a report whose offset fell while the content did not shrink and neither inset nor visible height changed (`Snapshot.wasScrolledUp`: UIKit's scroll to the top on a status-bar tap, which SwiftUI reports no phase for) ends following before the pin rule is judged (`wasScrolledUp(from:to:)`), except while a row arrives (the falling offset is the layout's own then: the alignment giving way to the first pins as the rows outgrow the screen, a lazy stack's estimate corrected), while the screen arrives (`isScreenArriving`, 2026-12-05, which the transcript sets before every report: the screen is not on yet, the push that brings it on or the pop back to it still running, or another screen covering it; the bars settle then and UIKit places the scroll view as their insets arrive, so an offset that falls meanwhile, with the content, the bottom inset and the visible height unchanged, is never a scroll up; read as one, it ended following about 100 ms into a room's push, and the keyboard then rose over the newest rows instead of carrying them up; the reader's touch and a rest still decide as before, and the same fall once the screen is on ends following), while the rows fit the screen (they cannot be scrolled, and an offset falling there is the alignment settling after a pin), and on the report right after a pin of ours (`lastActionWasPin`, set by every answer and by `reappeared()`, the pin the transcript asks for when it is back on screen while following) when its content height is unchanged or it ends on the bottom (a row still growing in as the pin lands), which is the pin landing (a pin that moved nothing sends no report, so a later report that also grows the content is judged as a scroll); the restore after an older page is `.scrollTo(y: offset + content growth)`, and until a report moves the offset after it (`isRestoreLanding`, cleared by `.touched` too) no `.loadOlder` is answered [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift`: `geometryChanged(from:to:hasRows:canLoadOlder:oldestID:)`, `scrollPhaseChanged(to:at:)`, `rowArrived(_:at:)`, `leavesTheBottom()`, `landedAtOnce()`, `isRowArriving`, `isScreenArriving`, `rested(at:)`, `fetchingTheReader`, `bottomMoved`, `wasScrolledUp(from:to:)`, `restoring`; `lily/Features/Chat/Models/TranscriptScrollPolicy+Snapshot.swift`:`fitsTheScreen`, `bottomFell(from:)`, `wasScrolledUp(from:)`].
- `TranscriptArrivals.update` records `seenLoads` on every call and otherwise does nothing for unchanged ids, drops starts older than `lasting`, records only after the first update and while history loads are quiet, and counts as arrivals exactly the ids after the last id still held; `isArriving(at:lasting:)` is true while any recorded start is younger than `lasting`; `retiringTimes(in:)` maps a row that `runsOn` to the start of the row after it when that row has a recorded start other than the row's own (a bubble, stored or unsent, that was the last of its run until a later arrival took the run over), so rows that arrived together retire nothing, and it answers nothing while no start is recorded [`lily/Features/Chat/Models/TranscriptArrivals.swift`:`update(to:at:history:lasting:)`, `isArriving(at:lasting:)`, `retiringTimes(in:)`]. `RowClock.frame(at:)` is the curve's frame for the time since `arrivedAt`, `.resting` without one; `retiringTime(at:)` is how much of the row's time line is left while the next row takes its run over, `1 - reveal` of the curve's frame for the time since `timeRetiresAt` (all of it, 1, at that instant), and `nil` without a `timeRetiresAt` or once `curve.duration` has passed since it (the spring's own duration, not its settling); `restsAt` is the later of `arrivedAt + curve.settlingDuration` and `timeRetiresAt + curve.duration`, `nil` with neither; `isMoving(at:)` is `date < restsAt`, so under the `.still` curve, whose two spans are 0, a clock rests at its own dates [`lily/Features/Chat/Models/RowClock.swift`:`frame(at:)`, `retiringTime(at:)`, `restsAt`, `isMoving(at:)`]. `ComposerSlack` is the room the bottom gave back under a row still growing in (a sent draft's lines leave the composer in one frame, and a scroll view cannot rest past the end of its content), kept as content so the rows only ever move up: `height(at:)` is `height` times `(1 - reveal now) / (1 - reveal when the room opened)`, both the curve's reveal for the time since `rowArrivedAt`, clamped to [0, 1], so the room is whole when it opened (`since`) and at any reading before, goes as the row comes, is 0 once the row has settled, and is 0 throughout when it opened after the row was in; `endsAt` is `rowArrivedAt + curve.settlingDuration`; `widened(by:at:underRowArrivedAt:)` answers the room left at `date` plus the new fall, opened at `date` on the later row's clock (a send gives back once, so a second fall is the next send's), so the room ends when that row has settled, not the first [`lily/Features/Chat/Models/ComposerSlack.swift`:`height(at:)`, `endsAt`, `widened(by:at:underRowArrivedAt:)`]. `ArrivalMotion` folds reports within `AppConfig.Chat.transcriptFrameWindow` (0.004 s) into one frame [`lily/Features/Chat/Models/ArrivalMotion.swift`:`record(offset:contentHeight:at:)`]. `MessageArrivalCurve.frame` starts at opacity 0 and `startScale`, rests after `settlingDuration`, and clamps opacity and reveal to [0, 1] while scale keeps its overshoot; a curve with `duration == 0` (`.still`) answers `.resting` at every instant and a `settlingDuration` of 0 before any `Spring` is built (`Spring(duration: 0)` is undefined) [`lily/Features/Chat/Models/MessageArrivalCurve.swift`:`frame(elapsed:)`, `settlingDuration`].
- `GalleryLayout`: `shownCount = min(count, 4)`, `hiddenCount = max(count - 4, 0)`; only the lone tile of a last row spans it; only the last shown tile shows the overflow; `partition` splits by `isMedia` keeping order [`lily/Features/Chat/Models/GalleryLayout.swift`:`spansRow(_:)`, `showsOverflow(at:)`, `partition(_:)`]. `BubbleFill.standsAlone` iff there is at least one attachment, every one is media, and there is no text and no quote [`lily/Features/Chat/Models/BubbleFill.swift`:`standsAlone`]; `AspectRatio.of` is nil unless both sides are positive [`lily/Features/Chat/Models/AspectRatio.swift`:`of(width:height:)`].
- `MessageMenuItems` keeps the order reply, copy, pin or unpin, retractVote, delete, report, block; copy needs text; report and block are for another member's undeleted message [`lily/Features/Chat/Models/MessageMenuItems.swift`:`items(for:isOwn:canReply:canDelete:pinning:canRetractVote:)`]. `ReturnKeyPolicy`: shift is `.newline`, otherwise `.send` iff `canSend` [`lily/Features/Chat/Models/ReturnKeyPolicy.swift`:`action(modifiers:canSend:)`]. `PinnedBarPosition.shown` clamps into the list with nil meaning newest, `steppedBack` wraps [`lily/Features/Chat/Models/PinnedBarPosition.swift`:`shown(_:count:)`, `steppedBack(from:count:)`].
- Viewer: every `ViewerGeometry` value is linear in `progress` (a page without a tile builds no geometry: `movesPicture` decides and the sheet fades the pager itself); a drag is the viewer's iff its vertical velocity dominates, and it closes iff the projected travel reaches `DesignTokens.Layout.viewerDismissDistance`; `ViewerMotion` takes a drag only while opening, open or dragging, settles only from dragging, refuses a second close, and `finish` is true only for the latest move; `movesPicture` is `hasPicture && hasTile && motion.allowsMovement`, so under Reduce Motion the viewer fades as a zoomed picture does [`lily/Features/Chat/Models/ViewerGeometry.swift`:`init(page:aspectRatio:tile:progress:drag:)`; `lily/Features/Chat/Models/ViewerDismissal.swift`:`closes(drag:velocity:)`; `lily/Features/Chat/Models/ViewerMotion.swift`:`finish(_:)`].
- `SystemRowContent` fetches each event or tournament id once, records `.eventNotFound` and `.tournamentNotFound` as unavailable so `load(for:)` never asks again for a 404'd id while transient failures are retried (`destination(for:roomName:)`: a game not yet held is fetched on every tap, a held one is answered from `linked`), neither logs nor records cancellations, never fetches for a tournament note's destination (the room's name stands in until the tournament loads) nor for a note about the room's own game (`eventId == groupID`, 2026-11-23: answered as `.eventRoom` — the info button's `EventDestination` with `.fromChat`, so the pushed detail offers no chat back into the room; the pushed `EventLoaderView` fetches on arrival, as behind the info button) and answers `.success(nil)` for a row without an `eventId` [`lily/Features/Chat/Models/SystemRowContent.swift`:`load(for:)`, `destination(for:roomName:)`].
- `SystemRowContent.text(for:)` words a booking's row, `booking_requested` or `booking_update`, as
  `AppBranding.Coaches.BookingUpdate.updated` ("Session updated") since 2026-12-11 (Phase 2), whatever the row
  carries and also without its booking: a session's rows are cards (`BookingRowView`, [Views](../Views/EGM.md)),
  and the one drawn as a line is an update this build cannot name, which says only that the session changed.
  Until then it worded a `booking_requested` row in one line (2026-12-07),
  `AppBranding.Coaches.Notice.requested(by:offer:)` with the row's `senderName` and its booking's `offerName`
  ("Piotr asks for Private lesson"), which the request's card still words itself.
  The row has no `eventId` or `tournamentId`, so `load(for:)` fetches nothing for it. `recordChange(for:)`
  bumps exactly one counter per kind: `eventChanges` for `.eventCreated`, `tournamentChanges` for a tournament
  note, `coachChanges` for a booking note (`.bookingRequested`, and since 2026-12-11 (Phase 2) `.bookingUpdate`
  too, by `isBookingNote`: the coaches lists behind the screen read again; since 2026-12-12, Phase 4, by
  `isCoachingNote`, so for a `pack_update` row as well, see the pack bullets below), none for any
  other kind [`lily/Features/Chat/Models/SystemRowContent.swift`:`text(for:)`;
  `lily/Features/Chat/Models/SystemRowLinks.swift`:`recordChange(for:)`].
- `MessageLinks`: the characters of the answer are the text as typed, whatever links. A match is linked only when it opens what it shows: its scheme is in `AppConfig.Chat.linkSchemes` (`http`, `https`; compared lower-cased) and the host the URL opens stands in the words themselves, right after the scheme or at the start of a bare domain (both lower-cased, so capitals still link). So other schemes (mail, phone, sms, an app's own) stay plain text and a tap never dials or mails; an address whose host the system rewrites — a look-alike name in another script, which opens as `xn--…` — stays plain text, also when the rewritten host is spelled further down the path; no markdown is read, so a link always shows the address it leads to (`[free tickets](https://evil.example)` links its address, not its label). A bare domain (`www.example.com`) links as the detector reads it, to `http`. An empty text, or a detector that could not be built, answers the text unmarked. The app's own invite link keeps its fragment, so `GroupChatInviteLink(url:)` still reads the token from the run's `link`. A text is marked once and kept, so a second read answers the same value [`lily/Features/Chat/Models/MessageLinks.swift`:`mark(_:)`, `matches(in:)`, `opensWhatItShows(_:shown:)`; `lily/Config/AppConfig+Chat.swift`:`linkSchemes`].
- Isolation: every top-level type is `nonisolated` except `SystemRowContent` (main-actor `@Observable`), `SystemRowLinks` and `LinkedContent`; `MovingPicture` is `nonisolated` but not `Sendable`, since it holds a `UIImage`; `MessageLinks` is a `nonisolated` class, `@unchecked Sendable` over its `NSCache` [`lily/Features/Chat/Models/SystemRowContent.swift`:`SystemRowContent`; `lily/Features/Chat/Models/MovingPicture.swift`:`MovingPicture`].
- The `pack_update` row (2026-12-12, Phase 4; the wire: `coaches-contact-plan.md`, 4.2 and 4.4). The backend
  posts it into the conversation of the two as whoever acted: `requested` and `cancelled` as the person who
  asked, `approved` and `declined` as the coach, `closed` as whoever closed the pack, with `closedBy`. Of `pack`
  only `packId` is required: every other key is read where the row brings it and decodes as `nil` where it does
  not, and an absent one is not written back, so a row goes back out key for key as it came, also one whose
  `event` or `closedBy` a newer backend names (`PackEvent.unknown(name)`, `BookingRole`'s unknown, each encoded
  under the name it came with). A row of the kind without its `pack` decodes too. The row has no `text`, no
  `clientMessageId` and no `booking`; it says neither how the pack stands now nor what is left of it.
  `markingDeleted()` drops `pack` with the rest, and `replacingPoll(_:)` carries it through
  [`lily/Features/Chat/Models/ChatMessage.swift`:`init(from:)`, `markingDeleted()`, `replacingPoll(_:)`;
  `lily/Features/Chat/Models/PackRef.swift`:`PackRef`; `lily/Features/Chat/Models/PackEvent.swift`:`wireName`].
- `MessageKind.packUpdate` is a system note (`isWrittenByMember` false, so `ChatMessage.isSystem`), no
  tournament note and no booking note; `isPackNote` is true for it alone, `isCoachingNote` for it and the two
  booking kinds [`lily/Features/Chat/Models/MessageKind.swift`:`isPackNote`, `isCoachingNote`,
  `isWrittenByMember`].
- `ChatTimeline` and a row of the coaches feature (2026-12-12, Phase 4; it asked `isBookingNote` and `booking !=
  nil` until then): a row whose kind `isCoachingNote` is shown only while `Input.showsBookings` and while it
  carries its own subject, a session's row its `booking`, a pack's its `pack`. So a `pack_update` that came
  with a booking and no pack is hidden, as is a pack's tombstone, a pack's row in a build without coaches and
  one from a blocked sender; a pack's row with its pack is a `.system` row between its neighbours whatever its
  event, one this build cannot name and one that names no event included
  [`lily/Features/Chat/Models/ChatTimeline.swift`:`isShown`, `carriesItsSubject`].
- `PackRef.side(of:)` (2026-12-12, Phase 4): `.coach` exactly when `userID` is the row's `coachId`, whoever
  posted the row and whatever happened; `.booker` for anyone else, for a guest (`nil`) and for a row that names
  no coach, which is also the side whose pane everyone has. Unlike a session's row it never needs the room's
  other rows or a store: the row names the pack's coach itself
  [`lily/Features/Chat/Models/PackRef.swift`:`side(of:)`].
- What a pack's card says (2026-12-12, Phase 4). `PackEvent.title` is `AppBranding.Coaches.PackUpdate`'s
  caption for each named event ("Pack requested", "Pack confirmed", "Pack declined", "Request withdrawn" for
  `.cancelled`, "Pack closed") and `nil` for `.unknown`; `PackRef.updateTitle` is the event's title, `nil` also
  for a row that names no event. `leadsToItsPane` is `updateTitle != nil`: only an update this build can name is
  a card with a tap, an ended pack's too, since the build cannot tell where a pack stands after something it
  cannot name. Since 2026-12-13 the card says no sentence: `offerLine` is the row's `offerName.nonBlankTrimmed`,
  the offer by its name alone under the caption, `nil` on a row that names none, and the card reads the same
  to whoever posted the row and to the other side. `termsLine` is
  `OfferPack.termsLine(sessions:price:)` ([`../../Coaches/Models/EGM.md`](../../Coaches/Models/EGM.md)): "5
  sessions for €210", the words every screen says a pack's terms in, where the row names the size and the
  price; "5 sessions" or the price alone where it names one; `nil` with neither
  [`lily/Features/Chat/Models/PackEvent.swift`:`title`;
  `lily/Features/Chat/Models/PackRef+Update.swift`:`updateTitle`, `leadsToItsPane`, `offerLine`, `termsLine`].
  Until 2026-12-13 `updateSentence(isOwn:person:offer:)` worded each of the five events twice, for whoever
  posted the row ("You asked for a pack of Lesson") and for the other side ("Piotr asks for a pack of
  Lesson"), `updateSentence(isOwn:sender:)` was the same with the row's own `offerName`, and `termsLine` was
  `AppBranding.Coaches.PackUpdate.terms(sessions:price:)`, the size and the whole price joined as a caption
  ("5 sessions · €210"); the two functions, that copy and the ten sentences behind them are gone. The side
  that did not act is still told in a sentence by the inbox's notice, whose four sentences are the payload's
  own ([`../../Inbox/Models/EGM.md`](../../Inbox/Models/EGM.md)).
- `ChatMessage.shownSenderName` (2026-12-12, Phase 4) is `Tombstone.displayName(senderName, deleted: deleted)`:
  the localized "Deleted user" once the account behind the row is gone, never the placeholder the backend
  stored in the name's place. A pack's card and the session's two cards name the sender by it
  [`lily/Features/Chat/Models/ChatMessage.swift`:`shownSenderName`].
- `SystemRowContent.text(for:)` words a `pack_update` row as `AppBranding.Coaches.PackUpdate.updated` ("Pack
  updated") whatever it carries, also without its pack (2026-12-12, Phase 4); a session's two kinds keep
  "Session updated". The line is drawn only for an update this build cannot name or a row that names no event,
  every other pack row being a card. `SystemRowLinks.recordChange(for:)` bumps `coachChanges` for a kind that
  `isCoachingNote`, so for a pack's row as for a session's, whatever its event
  [`lily/Features/Chat/Models/SystemRowContent.swift`:`text(for:)`;
  `lily/Features/Chat/Models/SystemRowLinks.swift`:`recordChange(for:)`].
- A bubble's photo comes from the roster (2026-12-22). A message carries no photo on the wire: `ChatTimeline.rows` reads `Input.members` once per build into a table of the members who have an `avatar`, and gives each `.message` row the photo of its sender's user id from it, as it gives the row the member's current name. A sender who is no member any more, or a member without a photo, leaves `senderPhoto` `nil` and the bubble draws the initials; a member listed twice counts once, by the first entry. `Input` is unchanged, so a roster that answers with a new photo is a new input and the memo rebuilds; system, day and pending rows carry none [`lily/Features/Chat/Models/ChatTimeline.swift`:`rows`; `lily/Features/Chat/Models/ChatRow.swift`:`MessageRow.senderPhoto`; `lily/Features/Groups/Models/GroupMember.swift`:`GroupMember.avatar`].
- **2026-12-23.** `fail(losing:)` sets `.failed` and keeps the loss an earlier failure named when it names none;
  `adopt(_:)` replaces the attachments and clears the loss. `canRetry` is `hasFailed && attachmentLoss != .files`;
  `needsUpload` is `attachmentLoss == .uploads` [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage`].
  `readyToUploadAgain` throws `AppError.attachmentFilesGone` when `fileURL` is not on the device, answers the
  draft itself when its files are, and a copy without `thumbnailURL` and `thumbnailSizeBytes` when the
  thumbnail alone is gone [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.readyToUploadAgain`].

- **2026-12-24.** `canRetry` is `hasFailed && attachmentLoss != .files && deadEnd == nil`. `DeadEnd(_:)` answers
  `.roomClosed` for `.notAMember` and `.groupNotFound` (no longer: `nil`, the last polish below), `.refused`
  for `.contentRejected`,
  `.attachmentTypeNotAllowed`, `.attachmentTooLarge` and `.pollsNotAllowed`, `nil` for every other error; a dead
  end, once set, stays. `uploadShares` is non-nil from `beginUpload()` to the next `fail` or `adopt`, and a
  share told outside that span is dropped; `shownAttachments` draws each draft as `.uploading(share)` in that
  span and `attachments` is untouched by it [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage`].
  `PickedMovie` copies into `UnsentFiles.defaultDirectory`.

- **2026-12-24, the last polish.** `PendingMessage.DeadEnd` has the one case `.refused`; `DeadEnd(_:)` is `nil` for `.notAMember` and
  `.groupNotFound`, whose room is removed with its bubbles instead
  [`lily/Features/Chat/Models/PendingMessage.swift:PendingMessage.DeadEnd`].
- A quote of a message that is gone (2026-12-25). The wire's `deleted` is present (`true`) only then, with neither
  `excerpt` nor `attachmentKind`; `displayText` is then `AppBranding.Chat.quotedDeleted`, and `withoutWords()` is
  the quote as the backend would now send it. `applyDeleted(id:)` is the backend's word that a message is gone:
  it tombstones as `markDeleted(id:)` does, takes the words out of every held row that quotes the id (replies
  and pin notes) and removes the pin of that id, whether or not the message is held. `insert` does the same when
  a wire tombstone arrives, and `take` gives a row already held the wordless quote a page answers for it.
  `markDeleted(id:)` alone (the delete shown ahead of its answer) changes no quote and no pin, so
  `restoreDeleted(id:)` brings everything back [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState`].
- What a room holds (2026-12-26). `applyLatest(page)` merges a newest page that reaches the rows held (the page
  has no older rows, the room has no watermark, or `page.nextBefore ?? page.items.first?.id` is at or before
  `restWatermark`) and answers `true`; otherwise it removes every row older than the page's first, takes the
  page's `hasMore` and cursor as the room's, raises `pollRevision` to the page's and answers `false`. Either way
  the items go through `take`, the pins are the page's, the watermark advances to the page's last row and the
  epoch never falls. `isFollowing` starts false, is set only through `noteFollowing` and survives `trimmed`
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState.applyLatest`].
- **2026-12-26 (part 11): what a catch-up page says of deletes, the send's marker, the floor.** `MessagePage` carries
  `deletedIds: [String]?` (`nil`: a history page, or a backend that names no deletes) and `deletesTruncated: Bool`,
  both read with `decodeIfPresent` [`lily/Features/Chat/Models/MessagePage.swift:MessagePage`]; `SentMessage`
  carries `lastReadMessageId: String?` and answers `movedReadMarker` only when it is the stored message's id
  [`lily/Features/Chat/Models/MessagePage.swift:SentMessage`]. `ChatRoomState.applyNewer` deletes every id the page names, held or not
  (`applyDeleted`); `applyLatest(_:replacingRowsBefore:)` with `true` drops the rows before the page even where
  the page reaches them; `deletesNamedSinceRead` / `noteDeletesNamed(_:)` is `ChatCatchUp`'s word that the
  room's last read was answered by a backend that names deletes; `historyFloor` is set by `applyCleared` (never
  lowered), `insert` refuses an id at or below it and `applyPins` leaves out a pin at or below it
  [`lily/Features/Chat/Models/ChatRoomState.swift:ChatRoomState`]. `ChatMessage.replacingPoll` and
  `withholdingQuotedWords` copy the value (`replyTo`, `poll` are `private(set) var`); `markingDeleted` stays a
  field-by-field list on purpose [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage`].
  `SystemRowContent.text(for:)` names the sender of an `event_created` and a `message_pinned` row by
  `shownSenderName` [`lily/Features/Chat/Models/SystemRowContent.swift:text(for:)`].

## Side Effects

- `AttachmentDraft.deleteLocalFiles()` removes `fileURL` and `thumbnailURL` with `try?`; `PendingMessage.deleteLocalFiles()` forwards to every attachment; `AttachmentDraft.preparing` reads the temporary directory path and creates no file [`lily/Features/Chat/Models/AttachmentDraft.swift`:`deleteLocalFiles()`; `lily/Features/Chat/Models/PendingMessage.swift`:`deleteLocalFiles()`].
- `MessageDraft.init` generates a UUID by default; `PickedMovie.transferRepresentation` imports by copying the received file into the temporary directory as `picked-<uuid>.<extension>` and exports `SentTransferredFile(url)` [`lily/Features/Chat/Models/MessageDraft.swift`:`init(clientMessageID:)`; `lily/Features/Chat/Models/PickedMovie.swift`:`transferRepresentation`].
- `SystemRowContent.load` and `destination` call `links.events.event(id:)` and `links.tournaments.tournament(id:)`, mutate the observed `linked`, and log a `.chat` warning on a non-cancellation failure; `recordChange(for:)` calls `ChangeTracker.recordChange()` on `eventChanges` (event rows), `tournamentChanges` (tournament notes) or `coachChanges` (a `booking_requested` row, 2026-12-07, since 2026-12-11 (Phase 2) a `booking_update` row, and since 2026-12-12 (Phase 4) a `pack_update` row: the packs' stores read that counter too); `SystemRowDestination.open(through:)` calls `AppNavigation.openInChat(_:)` [`lily/Features/Chat/Models/SystemRowContent.swift`:`load(for:)`; `lily/Features/Chat/Models/SystemRowLinks.swift`:`recordChange(for:)`; `lily/Features/Chat/Models/SystemRowDestination.swift`:`open(through:)`].
- `ChatDayLabel.text` and `FileCardInfo.sizeText` read `AppLocale.locale`; `ChatTimeline.Input` and `ChatDayLabel` default to `Calendar.autoupdatingCurrent`, and `ChatTimeline.Input.showsBookings` to the compile-time flag `AppConfig.FeatureFlags.coaches` (2026-12-07); `BookingRef.calendarDraft(with:in:)` defaults its zone to `TimeZone.autoupdatingCurrent`, the device's, and `BookingRef`'s card words (`updateTitle`, `updateSentence`, `placeLine`) and the draft's title are read from `AppBranding`, in the app's language (2026-12-11, Phase 2); since 2026-12-12 (Phase 3) `BookingEvent.title` is read from `AppBranding` too, and `BookingRef.timeLine(now:format:)` and `replacedTimeLine(format:)` default their format to `SessionTimeFormat()`, which reads `AppLocale.locale` and `Calendar.current`; no type reads `Date()`, times are passed in (`BookingRef.wayThere(at:)` and `timeLine(now:format:)` are handed their `now`) [`lily/Features/Chat/Models/ChatDayLabel.swift`:`text(for:now:calendar:)`; `lily/Features/Chat/Models/ChatTimeline.swift`:`Input`; `lily/Features/Chat/Models/BookingRef+Update.swift`:`calendarDraft(with:in:)`, `wayThere(at:)`, `timeLine(now:format:)`, `replacedTimeLine(format:)`; `lily/Features/Chat/Models/BookingEvent.swift`:`title`; `lily/Features/Coaches/Models/SessionTimeFormat.swift`:`SessionTimeFormat`].
- `MessageLinks` keeps an `NSCache` keyed by the message text, capped at `limit` entries (`AppConfig.Chat.linkedTextCacheSize`, 500, by default; a transcript redraws its rows often, so each text is read once): in memory only, evicted by the count limit or by the system. `MessageLinks.shared` is process-wide and shared by every room, and the words of one account's chats do not outlive its session: `InMemoryChatHistoryCache.sessionDidEnd()` calls `forget()` on the memo it was given (the shared one by default). The class is `@unchecked Sendable` on `NSCache`'s own thread safety; it runs `NSDataDetector` on a miss and logs nothing [`lily/Features/Chat/Models/MessageLinks.swift`:`cache`, `attributed(_:)`, `forget()`; `lily/Features/Chat/Implementations/InMemoryChatHistoryCache.swift`:`sessionDidEnd()`; `lily/Config/AppConfig+Chat.swift`:`linkedTextCacheSize`].
- The pack types (2026-12-12, Phase 4) are pure values: `PackRef`, `PackEvent` and the card's wording make no
  request, read no store and log nothing. `PackEvent.title` reads the string catalog through
  `AppBranding.Coaches.PackUpdate`; `termsLine` reads it through `OfferPack.termsLine(sessions:price:)`
  (`AppBranding.Coaches.PlayerPacks.sessionsFor(_:price:)`, `AppBranding.Coaches.Dashboard.sessions(_:)`
  since 2026-12-13) and formats the price by `Price.text`
  [`lily/Features/Chat/Models/PackRef+Update.swift`:`termsLine`; `lily/Features/Chat/Models/PackEvent.swift`:`title`].
- Everything else is a pure value computation with no I/O.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Chat`). The transcript's rules are pinned by `TranscriptScrollPolicyTests` (2026-12-05: `anOffsetThatFallsWhileTheScreenArrivesIsNoScrollUp`, the fall while the screen arrives keeps following and the keyboard that comes next is ridden, and `theSameFallOnceTheScreenIsOnEndsFollowing`, the rule's other side; with the `!isScreenArriving` clause removed the first fails with two issues) and its `+Appends`, `+Pages`, `+ShortRooms` (`theAlignmentSettlingAfterAPinInAShortRoomIsNoScrollUp`, `rowsThatFitAreLeftToTheAlignmentUntilTheyOutgrowTheScreen`, `anEmptyLoadedRoomSettlesBeforeItsFirstRow`, `aRowArrivingDuringARideIsPinnedNotRidden`, `anOffsetThatFallsWhileARowArrivesIsNoScrollUp`) and `+Arrivals` (`aBottomThatFallsWhileARowArrivesStartsNoRide`, `aVisibleAreaThatGrowsWhileARowArrivesStartsNoRideEither`, `aRideStillOnItsWayIsNotEndedByARow`, `anAskedForScrollEndsFollowingEvenWhileARowArrives`, `aSlideThatLandsAtOnceFollowsAgain`, `aBottomThatRisesWhileARowArrivesIsRidden`, `aRestAwayFromTheBottomWhileARowArrivesKeepsFollowing`, `aRestInARoomThatFitsFollowsAndBindsThePositionAgain`, `aRoomThatComesToFitIsFollowedAgain`) files; by `TranscriptArrivalsTests` (`theRowBeforeAnArrivingOneGivesItsTimeUpOnThatClock`, `anUnsentBubbleGivesItsTimeUpToTheNextOne`, `nothingRetiresWithoutARunHandedToALaterArrival`, `aRowIsArrivingUntilItsClockRunsOut`); by `RowClockTests` (`aRetiringTimeLeavesOverTheSpringsDuration`, `aRetirementThatOutlastsTheArrivalKeepsTheClockRunning`, `anArrivalThatOutlastsTheRetirementEndsTheClock`, `aStillCurveNeverMoves`); by `ComposerSlackTests` (`theRoomGoesAsTheRowComes`, `theRowOutgrowsTheRoomItFills`, `theRoomIsBoundedByItsOwnHeight`, `aSecondSendsFallAddsToWhatIsLeftOnItsOwnRowsClock`); and by `ChatTimelineTests` (`unsentMessagesFormARunOfTheirOwn`). The links are pinned by `MessageLinksTests`, over an instance of its own (2026-12-03: `aWebAddressBecomesALinkAndTheWordsStayAsTyped`, `everyAddressInAMessageLinks`, `aBareDomainLinksToTheWeb`, `otherSchemesStayPlainText`, `markdownIsNotRead`, `plainWordsCarryNoLink`, `theAppsInviteLinkKeepsItsToken`, `anAddressThatOpensElsewhereThanItReadsStaysPlainText`, `aHostSpelledInThePathDoesNotMakeALink`, `theSchemeAndHostMayBeTypedInCapitals`, `wordsAroundAnEmojiKeepTheirLinkInPlace`, `aTextIsKeptOnceReadAndForgottenWithTheSession`, `noMoreTextsAreKeptThanTheLimit`), and the forgetting at the session's end by `ChatHistoryCacheSessionTests.theSessionsEndForgetsTheLinkedTextWithTheRooms`.
- The voters sheet's rows (2026-12-10): `lilyTests/Chat/PollTests.swift`, suite `PollTests`: `anOptionHoldsARowPerCountedVoteUntilItsVotersAreKnown` (three blanks for three votes, none for no vote, none for a negative count) and `anOptionsRowsAreItsVotersOnceTheyAreKnown` (the answer's voters in its order where the message counted more, none for an option the answer left out). The fade itself is seen on a simulator only.
- The `booking_requested` row (2026-12-07): `lilyTests/Chat/BookingRequestRowTests.swift`, suite
  `BookingRequestRowTests`, over Laurel's row in `lilyTests/Support/CoachNoticeSamples.swift`.
  `theRowDecodesLaurelsJsonAndGoesBackOutAsItCame` (the kind, the sender, the note as `text`, the `booking` keys and
  `endsAt`; the same `booking` object and `kind` encoded; a row without a note decodes with `text == nil`),
  `theTimelineShowsItAsASystemRowAndHidesItsTombstone` (a `.system` row between its neighbours, not written by a
  member, no tournament note, in `known`; the tombstone has neither text nor booking and the timeline shows nothing
  for it, nor for a blocked sender's row), `theRowMarksTheCoachesListsStale` (a
  `.bookingRequested` change bumps `coachChanges` alone, `.text` nothing, `.eventCreated` `eventChanges`; named
  `theRowReadsAsOneLineAndMarksTheCoachesListsStale` until 2026-12-11 (Phase 2), when it also pinned the request's
  one line, which went).
  `SystemRowContentTests` builds its links with the fifth counter. The flag's side is
  `CoachesFlagTests.aConversationShowsNoRequestCard` (`lilyTests/Coaches/CoachesFlagTests.swift`): with
  `showsBookings: false` the request's row is gone and the day and the message after it remain, with `true` it is
  the `.system` row.
- The `booking_update` row (2026-12-11, Phase 2), over the contract's rows in
  `lilyTests/Support/BookingUpdateSamples.swift` (the approval, the decline, the cancellation by either side, by
  a side a newer backend names and by nobody named, and an event a newer backend names).
  `lilyTests/Chat/BookingUpdateRowTests.swift`, suite `BookingUpdateRowTests`: `eachEventDecodesWithWhatItCarries`
  (the kind, the sender, no text; the approval's place, meeting point and `place`; the decline with neither; the
  cancellation's sender and `cancelledBy` for each side), `theKindAndTheEventsRoundTripThroughTheirWireNames`
  (`booking_update` in `known`; `isBookingNote` true for the two booking kinds, false for `.text`, `.eventCreated`
  and an unknown kind; `BookingEvent`'s names coded as strings, the ten of `known` in its order since
  2026-12-13, eight since 2026-12-12 (Phase 3), three until then), `anEventOrASideANewerBackendNamesIsKeptByName`
  (`pack_approved` decodes as `.unknown`, with no `title` and settling nothing, and is encoded as it came; the
  sample's event was `time_proposed` until 2026-12-12 (Phase 3), when that name became a case; `cancelledBy`
  `operator` is `.unknown`),
  `aRowWithoutTheNewFieldsDecodesAsBefore` (a request's `booking` has none of the six and, since 2026-12-12
  (Phase 3), no proposed time; its end is the start plus
  the minutes, and it encodes to its four keys; a `booking_update` row with those four alone has no `event` and no
  `updateTitle`), `theTimelineShowsItOnlyWithItsBookingAndInABuildWithCoaches` (a `.system` row between its
  neighbours for an approval, a cancellation and an unknown event, joining no run; gone with `showsBookings:
  false`, from a blocked sender and as a tombstone) and
  `anUpdateThisBuildCannotNameReadsAsOneLineAndAnyMarksTheCoachesListsStale` ("Session updated", also for the
  row without its booking; `.bookingUpdate` and `.bookingRequested` each bump `coachChanges` alone, `.text`
  nothing). `lilyTests/Chat/BookingUpdateCardTests.swift`, suite `BookingUpdateCardTests`:
  `theReadersSideFollowsFromWhoPostedTheRowAndWhatHappened` (`bookingActor` and `bookingSide(of:)` for the
  request, both answers and, since 2026-12-12 (Phase 3), the notes, and a cancellation by each side) and
  `aRowThatDoesNotSayWhoActedPlacesNobody` (named `aRowThatDoesNotSayWhoActedReadsAsTheBookers` until 2026-12-12
  (Phase 3), when it pinned `.booker`: `bookingActor` and `bookingSide(of:)` are `nil`, and
  `bookingSide(of:reading:)` among the row alone is `nil`, for an unknown event, a cancellation by an unknown
  or unnamed side and a tombstone; a plain message has no actor and no side; an approval read by a `nil` reader
  is the booker's side, a guest having posted nothing),
  `theCardSaysWhatHappenedAndOnACancellationWhoCalledItOff` (the three captions, the sentences for both
  readers, stand-ins kept whole, no caption for an unknown event), `aConfirmedSessionSaysWhereTheTwoMeet`
  (`placeLine` with and without a meeting point, a blank one adding no dot, `nil` on a decline and on a
  cancellation even with a place), `theWayThereAndTheCalendarAreOfferedUntilTheSessionEnds` (`wayThere(at:)`
  before the session, one second before its end and at its end; without the spot there is no `place`, no way
  there and no draft, while the place is still named), `aLaterCancellationCallsTheConfirmedSessionOff`
  (`supersede(_:)`; named `aCancellationAmongTheRowsCallsTheConfirmedSessionOff`, over `holdCancellation(of:)`,
  until 2026-12-12 (Phase 3): a cancellation after the approval supersedes it; the approval alone, an empty
  room, a request, a decline, an unknown update, another booking's cancellation and a cancellation that lost
  its booking do not; the cancellation does not supersede itself, and nothing supersedes a plain message)
  and `theCalendarDraftIsTheSessionAsTheRowTellsIt` (title, place, spot, start, end and
  the zone handed in; the offer alone for a `nil` or blank counterpart). Not pinned by a test: that the default
  zone is the device's (the test hands one in), and that an `endsAt` on the wire is ignored (the samples' value
  equals the computed one).
- The rows about a new time and about the notes (2026-12-12, Phase 3), over the Phase 3 contract's rows in the
  same file, `lilyTests/Support/BookingUpdateSamples.swift` (a time proposed by the booker and the same row
  posted by the coach, accepted, declined, withdrawn, the notes, a proposal without its end and one without any
  proposed time). `lilyTests/Chat/BookingSessionChangeRowTests.swift`, suite `BookingSessionChangeRowTests`:
  `eachEventDecodesWithWhatItCarries` (the proposal: the kind, a system row, no text, the sender, the session's
  start and end, the proposed start and end and `proposedTime`, no place, meeting point or `cancelledBy`; the
  declined and the withdrawn rows with the session's start beside the proposed one and no place; the accepted
  row at the new time with no proposed time, its place and meeting point; the notes with no text, no proposed
  time and no place), `eachRowGoesBackOutAsItCame` (each of the five encodes the `booking` it came with, but for
  `endsAt`, which is not sent), `aProposalReadsWithoutItsEndAndWithoutItsTime` (the start alone: `proposedTime`
  of the session's length, `cardTime` at the proposed start; no proposed time: still "New time proposed",
  `cardTime` the session's own, no `replacedTimeLine`),
  `theReadersSideOfANewTimeFollowsFromTheBookingsOtherRows` (the four events, the proposal from either sender:
  no `bookingActor` and no `bookingSide(of:)`; with the request before it, the approval after it or another
  booking's request among them, `bookingSide(of:reading:)` is `.booker` for the booker and `.coach` for the
  coach; alone, or beside another booking's row only, `nil`), `aRowThatNamesItsSideIsReadByItself` (the notes
  are the coach's; a row that names its side is read by itself whatever the rows hold, a request among no rows
  included; a row that is no booking's is `nil`), `theCardSaysWhatHappenedFromTheReadersSide` (the five
  captions, the sentences for both readers, stand-ins kept whole, `keepsTheSessionAsItWas` for the declined and
  the withdrawn alone), `aProposalShowsTheProposedTimeOverTheOneItWouldReplace` (`cardTime` and
  `replacedTimeLine(format:)` of a proposal, "Instead of" before the session's date and hours; the other four
  rows show their own `startsAt` and have no such line), `aProposalsCardNamesBothItsDaysByTheDate` (a proposal's
  `timeLine(now:format:)` spells the date and holds no "Tomorrow", its replaced line no "Today"; a proposal
  that names no time, an accepted time, a declined one and a request each read "Tomorrow," and the hours),
  `aSessionMovedToANewTimeOffersTheWayThereUntilThatTimeEnds` (`placeLine`; `wayThere(at:)` once the hour the
  session had is over, one second before the new end, `nil` at it; the calendar draft's start and end are the
  new time's; none of the other four has a place line or a way there),
  `aLaterMoveTakesTheControlsOffTheCardBeforeIt` (`supersede(_:)`: an accepted time after it supersedes the
  approval and not itself; a proposal, one declined, one withdrawn and the notes supersede nothing; a second
  accepted time, or a cancellation after it, supersedes the first accepted row; a cancellation with a smaller
  id does not) and `theTimelineShowsEachAsASystemRow` (each of the five has a caption and is the `.system` row
  after its day; gone with `showsBookings: false`). Not pinned by a test: a `proposedEndsAt` earlier than its
  start (the clamp in `proposedTime`), and the default format of `timeLine(now:format:)` and
  `replacedTimeLine(format:)` (the tests hand one in, in a fixed locale and zone).
- `MessageSendOutcome` (2026-12-11, Phase 2) is pinned through what answers it:
  `lilyTests/Chat/RoomMessageSenderTests.swift` ([Services](../Services/EGM.md);
  `aSendThatFailedAnswersWhatFailedIt`: `.failed(.rateLimited(retryAfter: 30))`, then `.sent`) and
  `lilyTests/Coaches/SessionMessengerTests.swift` (`aMessageThatFailedAnswersWhatFailedIt`: `.failed`, `.dropped`
  for a conversation that did not open, `.sent`).
- The `pack_update` row (2026-12-12, Phase 4), under `./scripts/ci.sh unit`, over the Phase 4 contract's rows in
  `lilyTests/Support/PackUpdateSamples.swift` (an extension of `ContractSamples`: five private lessons for 200
  euros, Piotr asks and Marta coaches; `packNewerUpdateRow` carries the event `paused`, `packBareRow` the pack's
  id alone). `lilyTests/Chat/PackUpdateRowTests.swift`, suite `PackUpdateRowTests`:
  `eachEventDecodesWithWhatItCarries` (the kind and its wire name, a system row with no text, no client id and
  no booking; the pack's id, coach, offer, size and price; the request and the withdrawal from the person who
  asked, both answers from the coach, a close from each side with its `closedBy`),
  `theKindAndTheEventsRoundTripThroughTheirWireNames`, `aRowsPackGoesBackOutAsItCameAndANewerEventIsKeptByName`,
  `aRowThatNamesThePackAloneAndOneWithoutItsPayloadStillDecode`,
  `theTimelineShowsItOnlyWithItsPackAndInABuildWithCoaches` (a `.system` row after its day that joins no run,
  for a request, a close, the unnamed event and the bare row; gone with `showsBookings: false`, from a blocked
  sender and as a tombstone, which has lost its pack), `aPacksRowIsNotShownForABookingItCarries`,
  `anUpdateThisBuildCannotNameReadsAsOneLine` (`SystemRowContent.text(for:)` says "Pack", never the wire name,
  the same without the pack; a session's line stays its own) and
  `aRowThatArrivesInTheOpenConversationMarksTheCoachesListsStale` (through `ChatViewModel.handle`, seven rows
  bump the coach-changes counter seven times and the other two counters never; words bump nothing).
  `lilyTests/Chat/PackUpdateCardTests.swift`, suite `PackUpdateCardTests`:
  `theReaderIsThePacksCoachExactlyWhenTheirIdIsTheCoachs` (`side(of:)`, a guest included),
  `theCardSaysWhatHappenedOverTheOffersName` (since 2026-12-13, in place of
  `theCardSaysWhatHappenedAsTheReaderSeesIt`: the five captions, `offerLine` the offer's name, and a caption
  that names neither the sender nor the offer),
  `aDeletedSendersCardSaysWhatAnyCardSaysAndNeverThePlaceholder` (since 2026-12-13, in place of
  `aDeletedSendersCardNamesThemAsADeletedUser`: `shownSenderName`, and that none of the card's three lines
  holds the stored placeholder or "Deleted user"),
  `anUnknownEventIsNoCardAndARowWithoutItsOfferSaysNoLine` (`updateTitle` and `leadsToItsPane` for the
  unnamed event and the bare row; a blank offer has no `offerLine` and keeps the caption and "5 sessions"),
  `theCardSaysThePacksTermsAsEveryScreenDoes` (since 2026-12-13, in place of
  `theCardNamesThePacksSizeAndPrice`: `termsLine` equal to `OfferPack.termsLine`, with both parts, with either,
  with neither) and `everyNamedUpdateIsACardThatLeadsToItsReadersPane`. Not pinned by a test: that `replacingPoll(_:)` carries the
  pack through. After the review's fixes of the evening of 2026-12-12 nothing could be run on a simulator: the
  tree compiles for all three targets and lints, and the unit and UI numbers are owed
  (`docs/notes/coaches.md`, "Phase 4", Verification).
- A request that lapsed and one taken back (2026-12-13), under the same command. The samples are
  `bookingExpiredRow` (`lilyTests/Support/UntoldChangeSamples.swift`) and `bookingWithdrawnRow`
  (`lilyTests/Support/WithdrawnRequestSamples.swift`), hand-written to the wire the backend's brief fixes.
  `lilyTests/Chat/BookingExpiredRowTests.swift`, suite `BookingExpiredRowTests`:
  `theRowDecodesAndGoesBackOutAsItCame`, `theRowReadsWithoutItsEndAndANewerEventIsStillTolerated`,
  `theCardIsWordedForEachSideAndBlamesNobody` (the caption; "Your request … was not answered in time" without
  the sender's name for the person it is named for, the sender's name and no "You" for the coach; stand-ins
  kept whole; no place line, no way there, no replaced time; the card's time is the one asked for),
  `theRowStandsInTheBookersNameAndIsNobodysPost` (`bookingActor == .booker`, `isUnprompted`, the side for each
  reader; none of a request, an approval, a decline, a cancellation, a time taken back, the notes or a
  withdrawal is unprompted, nor a plain message or the lapse's tombstone; a lapse supersedes no confirmation) and
  `theCardIsARowOfTheTranscriptAndItsArrivalMarksTheCoachesListsStale`.
  `lilyTests/Chat/BookingWithdrawnRowTests.swift`, suite `BookingWithdrawnRowTests`:
  `theRowDecodesAndGoesBackOutAsItCame`, `theRowReadsWithoutItsEndAndWithASideItNeedNotName`,
  `theCardSaysAWithdrawalToEachSideAndNoCancellation`, `theRowIsTheBookersOwnPostAndNotNobodys` and
  `theCardIsARowOfTheTranscriptAndItsArrivalMarksTheCoachesListsStale`. No run of either suite is recorded here.
- The sender's photo (2026-12-22): `lilyTests/Media/PhotoWireTests.aBubbleWearsItsSendersPhotoFromTheRoster` (a member with a photo and one without; a sender who left the roster is not in it). `UploadTarget`'s move changed no behaviour; the suites that decode a ticket under `lilyTests/Chat` pin it as before.
- **2026-12-23.** `lilyTests/Chat/AttachmentUploadAgainTests` (`aBubbleRemembersWhatARefusalLeftOfItsAttachments`,
  `adoptingNewUploadsClearsWhatTheBubbleOwed`, the three cases of a draft's files).

- **2026-12-24.** `ChatViewModelDeadEndTests`; `AttachmentUploadAgainTests.aBubbleShowsItsFilesSharesOnlyWhileTheyGoUp`.

- **2026-12-24, the last polish.** `ChatViewModelDeadEndTests` (4 tests); `ProgressRingInkTests.aBubblesRingIsHandedTheShareOfItsOwnFile`.
- 2026-12-25: `lilyTests/Chat/DeletedQuoteTests.swift` (the wire both ways and the room's rules).
- 2026-12-26: `lilyTests/Chat/ChatRoomStateLatestPageTests.swift`.
- 2026-12-26 (part 11): `ChatCatchUpNamedDeletesTests.swift` (`NamedDeletesTests`), `ChatRoomStateFloorTests`, `SystemRowSenderNameTests`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `ConversationSelection.isAvailable(in:)` takes the rooms to look among (its parameter is `rooms`); the split
  view hands it `MyGroupsStore.heldRooms`
  [`lily/Features/Chat/Models/ConversationSelection.swift:ConversationSelection.isAvailable(in:)`].
- `FileCardInfo.type(contentType:fileName:)` answers the type the name's extension stands for when the system
  declares it (`UTType.isDeclared`), else the content type's (never the generic octet stream); an extension the
  system does not know says nothing. `shownName(_:)` drops control characters and
  `AppConfig.Chat.Attachments.fileNameDroppedScalars` from the name the card shows; a name that is empty after
  that reads as the fallback [`lily/Features/Chat/Models/FileCardInfo.swift:FileCardInfo.shownName`].
  Tests (unrun): `FileAttachmentCardTests.aNameWhoseExtensionDisagreesWithTheTypeDecidesTheGlyph`,
  `.aShownNameCarriesNoDirectionControl`.
