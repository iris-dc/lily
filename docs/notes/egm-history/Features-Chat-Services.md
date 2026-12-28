> The contract of `lily/Features/Chat/Services` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Chat/Services/EGM.md`.

# Chat Services

Source: `lily/Features/Chat/Services/`

## Overview

Five main-actor service classes (four until 2026-12-11, Phase 2) between the chat screens, the realtime controller and the data layer, each depending on the protocols in [Interfaces](../Interfaces/EGM.md) (`ChatRepository`, `ChatHistoryCache`, `AttachmentCache`) and a `Logging` facade, never on a concrete repository, and `ImageFile`, the `nonisolated` enum that is the one decode of a picture file for a view (the tiles, the viewer, the preload and a draft's local file) and the one ImageIO downsampling recipe the upload side (`ImageEncoding`, [Implementations](../Implementations/EGM.md)) shares. (`ImageFile` moved to `lily/Core/Media/Services` on 2026-12-22 and is contracted in [Media Services](../../../Core/Media/Services/EGM.md); no decode lives in this directory since.) `AttachmentLoader` turns a stored attachment into bytes on the device through the cache, refreshing expired presigned links and downloading each object once; `ChatCatchUp` brings cached rooms up to date over REST pages anchored on each room's `restWatermark` and refreshes polls when a page names a newer revision; `ChatHistoryClearer` runs the caller-only history clear and seats or drops the cached room on the backend's verdict; `ReadMarkerFlusher` pushes one room's read marker to the backend at a coalesced pace; `RoomMessageSender` (2026-12-11, Phase 2), the one `RoomMessageSending`, sends a message into a room for a screen that is not the room's chat, by the rules a chat on screen sends by. The types they move are in [Models](../Models/EGM.md); the repositories and caches they call in [Implementations](../Implementations/EGM.md). Only the clearer and, since 2026-12-11 (Phase 2), `RoomMessageSender` report a failure to the shared `ErrorCenter`; the others log. `RoomChatOpener` (2026-11-17) is the small value helper beside them, built inline by the event and tournament detail view models (superseded 2026-12-18, the fixes before the merge: built by the composition root, `AppDependencies.makeRoomChatOpener()`, with the shell's place check, and handed to both) to open the room behind their surface: it fetches the room, remaps a `.groupNotFound` to the surface's own error and places a member room Mine lacks into Mine (a concrete `MyGroupsStore`, like the clearer's concrete collaborators). `MessageLinkOpener` (2026-12-03) is a second value helper (the other one until 2026-12-12), built by the transcript: it says where a link tapped in a message leads, the app's own invite link to its join sheet through the concrete `InviteLinkRouter`, since 2026-12-11 (Phase 2) a coach's share link to that coach's page through `CoachLinkOpening` (`lily/Features/Coaches/Interfaces`), any other address to the browser. `BookingSideReader` (2026-12-12, Phase 3) is the third, built by the composition root on each asking (`AppDependencies.bookingSides`): it says which side of a booking the caller reads one of its rows from, for the tap that opens the session over that side's pane, by the conversation's rows where one of them says and otherwise by what the app already holds of the caller's own bookings and coach (the `BookingsStore` and `CoachProfileStore` protocols of `lily/Features/Coaches/Interfaces`), with nothing asked of the backend.

Citations are `[file:symbol]`, files relative to the repository root.

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/chat.md` and
`docs/notes/inbox-people-and-push.md`, the entries of that date; the entries above that the fixes changed say so with
the date). Two things were wrong. A message sent through `RoomMessageSender` (a first hello from "Request sent", a
line from a session's page) left an unread dot on its own sender's room and a badge on the Chats tab, since the
backend moves no marker for a sender's own send and flags the room for it: the read marker now follows the caller's
own message into a room that held nothing unread, and stays where it is in a room with a line they have not seen. And
`RoomChatOpener` placed the room it fetched into Mine for whoever was signed in by then: it is now built by the
composition root with the shell's place check (`PlaceKeeping`, `lily/Core/Navigation/Interfaces`), and a room that
answers after the caller's session is neither placed nor handed back. No file was added.

## Interface

- `AttachmentLoader` (`final class`): `init(repository: any ChatRepository, cache: any AttachmentCache, session: URLSession = .init(configuration: .default), logger: any Logging, previewDirectory: URL = PreviewFiles.directory, now: () -> Date = { .now })`; `typealias ProgressHandler = @MainActor @Sendable (Double) -> Void` (the share received so far, 1 once the bytes are on disk); `file(for attachment: Attachment, variant: AttachmentVariant, in message: ChatMessage, progress: ProgressHandler? = nil) async throws -> URL`; `cachedFile(for:variant: AttachmentVariant = .full) -> URL?` (a cache lookup, no download; 2026-12-10 it takes the variant, so `AttachmentImageLoad` in [Views](../Views/EGM.md) can ask whether a tile's picture has to be fetched) [`lily/Features/Chat/Services/AttachmentLoader.swift`:`AttachmentLoader`, `file(for:variant:in:progress:)`, `cachedFile(for:variant:)`].
- `AttachmentLoader: SessionObserver`: `sessionWillEnd() async` (sets the private `isEnding`, then cancels and awaits every in-flight download task), `sessionDidEnd()` (clears `isEnding`) [`lily/Features/Chat/Services/AttachmentLoader.swift`:`sessionWillEnd()`, `sessionDidEnd()`].
- `AttachmentLoader+Files`: `previewFile(for attachment:in message:progress:) async throws -> URL`, the full object as a named file under `previewDirectory/<id>/<name>` for QuickLook. `PreviewFiles` (`nonisolated enum`): `directory` (`temporaryDirectory/AttachmentPreviews`), `name(for:)`, `named(_:for:linking:in:) throws -> URL` and `removeAll(in:) throws` (both take a required directory; the loader and the disk cache pass theirs), `remove(_:)` [`lily/Features/Chat/Services/AttachmentLoader+Files.swift`:`previewFile(for:in:progress:)`, `PreviewFiles`; `lily/Config/AppConfig+Attachments.swift`:`previewDirectoryName`].
- `ChatCatchUp` (`final class`): `init(repository: any ChatRepository, cache: any ChatHistoryCache, logger: any Logging, now: @escaping () -> Date = { .now })`; `@discardableResult loadNewest(groupID:epoch:) async throws -> ChatRoomState?`; `@discardableResult catchUp(groupID:) async throws -> ChatRoomState?`; `catchUpMovedRooms(_ groups: [SportGroup], openRoomID: String?, maxConcurrent: Int) async`; `catchUpRooms(_ groupIDs: [String], maxConcurrent: Int) async`; `preloadRooms(_ groups: [SportGroup], limit: Int, maxConcurrent: Int) async` (the Chats list's room warm-up, 2026-11-13) [`lily/Features/Chat/Services/ChatCatchUp.swift`:`ChatCatchUp`, `loadNewest(groupID:epoch:)`, `catchUp(groupID:)`, `catchUpMovedRooms(_:openRoomID:maxConcurrent:)`, `catchUpRooms(_:maxConcurrent:)`, `preloadRooms(_:limit:maxConcurrent:)`].
- `ChatHistoryClearer` (`final class`): `init(repository: any ChatRepository, cache: any ChatHistoryCache, outbox: ChatOutbox, realtime: RealtimeSessionController, unread: UnreadCenter, errorCenter: ErrorCenter, logger: any Logging)` (outbox, realtime, unread and errorCenter are concrete types); `clear(_ group: SportGroup) async -> ClearedHistory?` (the backend's verdict, or `nil` on failure or cancellation) [`lily/Features/Chat/Services/ChatHistoryClearer.swift`:`ChatHistoryClearer`, `clear(_:)`].
- `ReadMarkerFlusher` (`final class`): `init(groupID: String, repository: any ChatRepository, cache: any ChatHistoryCache, unread: UnreadCenter, logger: any Logging, interval: TimeInterval = readMarkFlushInterval, now: () -> Date = { .now }, sleep: Sleep = systemSleep)`; `private(set) lastFlushedID: String?`, `private(set) lastFlushAt: Date?`, `onEpoch: ((Int) async -> Void)?`; `opened() async`, `noteRead()`, `flush() async`, `reset()` (removed 2026-12-26: no caller; `sendMovedMarker(to: String)` and `ownMessageStored(_:onScreen:)` are the later members) [`lily/Features/Chat/Services/ReadMarkerFlusher.swift`:`ReadMarkerFlusher`, `opened()`, `noteRead()`, `flush()`, `reset()`; `lily/Config/AppConfig+Chat.swift`:`readMarkFlushInterval`].
- `ImageFile` (`nonisolated enum`) left this directory on 2026-12-22 for `lily/Core/Media/Services/ImageFile.swift`, when photos began to decode and encode through it; its interface, its refusals and its side effects are contracted there ([Media Services](../../../Core/Media/Services/EGM.md)), with two additions (`load(_ data:maxDimension:)` and `jpegData(_:quality:)`). The chat's callers are unchanged: the tiles, the viewer, the preload and a draft's local file decode through `ImageFile.load`, and `ImageEncoding` downsamples and writes JPEG through it.
- `RoomChatOpener` (`struct`, 2026-11-17): `init(groupRepository: any GroupRepository, myGroups: MyGroupsStore)`; `room(id: String, whenUnavailable: AppError) async throws -> SportGroup` (superseded 2026-12-18, the fixes before the merge: the memberwise `init` is `RoomChatOpener(groupRepository:myGroups:places:)` and `room(id:whenUnavailable:)` answers `SportGroup?`; the entry of that date) [`lily/Features/Chat/Services/RoomChatOpener.swift`:`RoomChatOpener`].
- `MessageLinkOpener` (`struct`, 2026-12-03): `let inviteLinks: InviteLinkRouter`, `var coachLinks: (any CoachLinkOpening)?` (2026-12-11, Phase 2: where a coach's share link leads, `nil` unless handed over; the memberwise `init` is `MessageLinkOpener(inviteLinks:coachLinks:logger:)` with `coachLinks` defaulting to `nil`), `let logger: any Logging`; `func takes(_ url: URL) -> Bool`, whether the app took the URL itself, `false` leaving it to the system [`lily/Features/Chat/Services/MessageLinkOpener.swift`:`MessageLinkOpener`, `takes(_:)`; `lily/Features/Coaches/Interfaces/CoachLinkOpening.swift`:`CoachLinkOpening`].
- `RoomMessageSender` (`final class`, `RoomMessageSending`, 2026-12-11, Phase 2): `init(repository: any ChatRepository,
  cache: any ChatHistoryCache, activity: any RoomActivityRecorder, catchUp: ChatCatchUp, realtime:
  RealtimeSessionController, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration =
  AppConfig.API.tryAgainDelay)` (`catchUp`, `realtime` and `errorCenter` are concrete types; superseded 2026-12-18,
  the fixes before the merge: `unread: UnreadCenter`, concrete too, stands between `realtime` and `errorCenter`, the
  entry of that date); `send(_ draft:
  MessageDraft, to group: SportGroup) async -> MessageSendOutcome`. The composition root builds one per asking,
  `AppDependencies.makeRoomMessageSender()`, with `myGroups` as `activity`
  [`lily/Features/Chat/Services/RoomMessageSender.swift`:`RoomMessageSender`, `send(_:to:)`;
  `lily/App/AppDependencies+Sessions.swift`:`makeRoomMessageSender()`; `lily/Config/AppConfig.swift`:`tryAgainDelay`].
- `BookingSideReader` (`struct`, 2026-12-12, Phase 3): `let identity: any IdentityProvider`, `let bookings: any
  BookingsStore` (the caller's bookings as the person who booked), `let coach: any CoachProfileStore` (the
  caller's own coach, when there is one), `let logger: any Logging`; the memberwise `init` is
  `BookingSideReader(identity:bookings:coach:logger:)`; `func side(reading row: ChatMessage, among rows:
  [ChatMessage]) -> BookingRole`, the side the caller reads `row` from, never `nil`. The composition root builds
  one on each asking, `AppDependencies.bookingSides`, over `identity`, `myBookings` and `myCoach`
  [`lily/Features/Chat/Services/BookingSideReader.swift`:`BookingSideReader`, `side(reading:among:)`;
  `lily/App/AppDependencies+BookingSide.swift`:`bookingSides`;
  `lily/Features/Coaches/Interfaces/BookingsStore.swift`:`BookingsStore`;
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift`:`CoachProfileStore`].
- `RoomChatOpener` (2026-12-18, the fixes before the merge): `let groupRepository: any GroupRepository`, `let
  myGroups: MyGroupsStore`, `let places: any PlaceKeeping`; the memberwise `init` is
  `RoomChatOpener(groupRepository:myGroups:places:)`; `room(id: String, whenUnavailable: AppError) async throws ->
  SportGroup?`, `nil` for a room that is no longer the caller's to open. The composition root builds one on each
  asking, `AppDependencies.makeRoomChatOpener()`, over `groupRepository`, `myGroups` and `places`, and hands it to the
  event's and the tournament's detail view models as `roomOpener`; neither builds it itself any more
  [`lily/Features/Chat/Services/RoomChatOpener.swift`:`RoomChatOpener`, `room(id:whenUnavailable:)`;
  `lily/App/AppDependencies+Events.swift`:`makeRoomChatOpener()`;
  `lily/Core/Navigation/Interfaces/PlaceKeeping.swift`:`PlaceKeeping`].
- `RoomMessageSender` (2026-12-18, the fixes before the merge): `init(repository: any ChatRepository, cache: any
  ChatHistoryCache, activity: any RoomActivityRecorder, catchUp: ChatCatchUp, realtime: RealtimeSessionController,
  unread: UnreadCenter, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration =
  AppConfig.API.tryAgainDelay)`; `unread` is the app's one unread set, a concrete type ([State](../State/EGM.md)).
  `send(_:to:)` keeps its signature and its three outcomes. `AppDependencies.makeRoomMessageSender()` passes
  `unreadCenter` [`lily/Features/Chat/Services/RoomMessageSender.swift`:`RoomMessageSender`, `send(_:to:)`;
  `lily/App/AppDependencies+Sessions.swift`:`makeRoomMessageSender()`].
- `AttachmentLoader.makeSession() -> URLSession` (static, 2026-12-25, review findings LB1-05 and XE-02): the
  loader's own session, ephemeral, `urlCache = nil`, `requestCachePolicy = .reloadIgnoringLocalCacheData`; the
  default of `init(session:)` (a default-configuration session before)
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.makeSession()`].
- Since 2026-12-26: `ChatCatchUp.feed: (any RoomFeed)?` (weak), `catchUp(groupID:reviewing:)` (default `true`),
  `catchUpRooms(_:openRoomID:maxConcurrent:)`, `isCatchingUp(_:)` [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp`];
  `ReadMarkerFlusher.ownMessageStored(_:onScreen:)` [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher`].

## Invariants

- `ImageFile.load` reads the header first and decodes no pixel of a file whose declared size is not within `AppConfig.Chat.Attachments.imageMaxDeclaredPixels` (16 MP; a product that overflows `Int`, or an empty side, counts as over it), throwing `Refusal.overThePixelCap`, because ImageIO downsamples a JPEG or a PNG while reading but builds a GIF's whole canvas first; bytes that are no picture, or no file, throw `Refusal.notAPicture`. What passes is decoded straight to `maxDimension` on its longest side through `downsampled` (`kCGImageSourceThumbnailMaxPixelSize`, never upscaled, the EXIF orientation applied in the pixels) on `Task.detached(priority: .userInitiated)` [`lily/Core/Media/Services/ImageFile.swift`:`ImageFile.decoded`, `ImageFile.isWithinPixelCap`, `ImageFile.downsampled`; the file was `lily/Features/Chat/Services/ImageFile.swift` until 2026-12-22, and the rule is kept, word for word, in [Media Services](../../../Core/Media/Services/EGM.md)].
- `AttachmentLoader.file`: while `isEnding` (from `sessionWillEnd` to `sessionDidEnd`) it throws `CancellationError` before any cache or network work, with the `.chat` debug line "Attachment <id> not fetched: the session is ending"; otherwise a cache hit returns before any network or task work; an attachment without a `thumbnailUrl` is resolved as `.full` whatever variant is asked, so the same bytes are never stored twice, and `cachedFile(for:variant:)` resolves the variant by the same private rule (`keptVariant`), so it answers a file exactly when `file` would return without a download (the ending window aside, which `cachedFile` does not check); downloads are single-flight per attachment id and variant (a second caller awaits the running `Task` and gets only `progress(1)`), the slot cleared in `defer` once the task settles [`lily/Features/Chat/Services/AttachmentLoader.swift`:`file(for:variant:in:progress:)`, `cachedFile(for:variant:)`, `keptVariant`, `inFlight`, `isEnding`].
- The link is refreshed through `repository.refreshAttachment` before the fetch when `urlExpiresAt` is within `urlRefreshMargin` (60 s) of `now()`; a `forbiddenStatus` (403) answer earns exactly one refresh-and-refetch; any other non-2xx status is `.attachmentUnavailable`; a `URLError` other than cancellation is `.network`, a non-HTTP response `.attachmentUnavailable`, cancellation passes through; a cache that cannot store the bytes fails the download with `.attachmentUnavailable`, while a cache that refuses with a cancellation (its own session-ending window) passes it on unlogged; log lines carry the attachment id (the warning for a download that fails before any response carries only the `URLError` description), never the presigned link [`lily/Features/Chat/Services/AttachmentLoader.swift`:`download`, `fetch`, `stored`; `lily/Config/AppConfig+Attachments.swift`:`urlRefreshMargin`, `forbiddenStatus`].
- `sessionWillEnd` sets `isEnding` first, then cancels every in-flight download task and awaits each before returning, so the cache sweep that follows in observer order (`GroupDependencies.sessionObservers` lists the loader before the cache) is raced by no download of the ended account: none is in flight and none starts until `sessionDidEnd` (the cache refuses its own stores over the same window, see [Implementations](../Implementations/EGM.md)); callers get the cancellation, and a `cache.store` already running completes inside the await. What this does not cover: a store whose detached write passed the cache's check before the sweep began, and anything asked for after `sessionDidEnd`; the next sign-out's sweep removes those [`lily/Features/Chat/Services/AttachmentLoader.swift`:`sessionWillEnd()`, `sessionDidEnd()`].
- `PreviewFiles.name` uses only the last path component of the sender's file name, falls back to the id for a missing name, `.` or `..`, and appends the MIME type's extension only when the name has none; `named` keeps one folder per attachment id, removes an earlier file at the target, tries a hard link before a copy; a failed preview copy leaves the cached download in place and throws `.attachmentUnavailable` [`lily/Features/Chat/Services/AttachmentLoader+Files.swift`:`PreviewFiles.name(for:)`, `PreviewFiles.named(_:for:linking:in:)`, `previewFile(for:in:progress:)`].
- `ChatCatchUp.loadNewest` stores a stub `ChatRoomState(groupID:channelEpoch:)` for a room not yet cached before the request; every page is merged into the room as the cache holds it at that moment (`cache.update`), never into a copy taken before the request, and `nil` comes back when the room was dropped meanwhile [`lily/Features/Chat/Services/ChatCatchUp.swift`:`loadNewest(groupID:epoch:)`, `apply(to:_:)`].
- `ChatCatchUp.catchUp` is `nil` for an uncached room and takes `loadNewest` for a room without a `restWatermark`; otherwise it loops `repository.newer(after: watermark)` with `applyNewer` at most `maxCatchUpPages` (3) times, stopping early when `hasMore` is false, the watermark did not advance or the room lost its watermark; after three pages with more pending it logs and returns the cached room without a poll refresh [`lily/Features/Chat/Services/ChatCatchUp.swift`:`catchUp(groupID:)`; `lily/Config/AppConfig+Chat.swift`:`maxCatchUpPages`].
- Polls are refreshed only when a page's `pollRevision` is above the room's, for `room.pollIDs(limit: refreshMaxIDs)` (50); no ids applies `applyPolls([], revision:)` without a request; a failed refresh leaves the room's revision behind [`lily/Features/Chat/Services/ChatCatchUp.swift`:`refreshPollsIfBehind`; `lily/Config/AppConfig+Polls.swift`:`refreshMaxIDs`].
- `catchUpRooms` keeps at most `maxConcurrent` rooms in flight and swallows per-room errors; `catchUpMovedRooms` never includes an uncached room, open or not; a cached open room is always included, and otherwise a room whose `group.lastMessageId` is above its `restWatermark` by string comparison [`lily/Features/Chat/Services/ChatCatchUp.swift`:`catchUpRooms(_:maxConcurrent:)`, `hasMoved`].
- `preloadRooms` warms the first `limit` of the groups handed to it (callers pass Mine's order, most recently active first) whose cached room's `hasHistory` is not true, one `loadNewest` each, at most `maxConcurrent` in flight; a room in `preloading` is never asked twice at once, a cancellation stays quiet and earns no wait, and a failure is stamped in `failedPreloads` so the room is not re-asked before `AppConfig.Chat.preloadRetryInterval` has passed by `now()`; nothing ever polls, and a warmed or opened room costs nothing on a later call. `ChatCatchUp: SessionObserver` only for this bookkeeping: `sessionDidEnd()` clears `preloading` and `failedPreloads` (the rooms themselves are the cache's to clear), registered in `GroupDependencies.sessionObservers` [`lily/Features/Chat/Services/ChatCatchUp.swift`:`preloadRooms(_:limit:maxConcurrent:)`, `isDueForPreload`, `preloadQuietly`, `sessionDidEnd()`; `lily/Config/AppConfig+Chat.swift`:`preloadedRoomCount`, `preloadRetryInterval`].
- `ChatHistoryClearer.clear` calls the backend first and changes nothing locally when it throws (cancellation returns `nil` quietly, any other error is reported); on success it discards the room's outbox, then follows `cleared.hidden`: a hidden conversation is removed locally from realtime, any other room is seated at `historyFloor` and `channelEpoch` (a stub stored first when uncached) and marked read [`lily/Features/Chat/Services/ChatHistoryClearer.swift`:`clear(_:)`, `storeClearedRoom`].
- `ReadMarkerFlusher` keeps at most one waiting task; `noteRead` schedules nothing when the shown id equals `lastFlushedID` and waits `max(interval - (now - lastFlushAt), 0)` (no earlier flush waits 0); a flush sends only the cache's `displayMaxID` at that moment (ids read in between are dropped) and skips a nil or already flushed id; `lastFlushAt` is stamped before the request and kept on failure, so the interval runs from the last attempt, while `lastFlushedID` is restored so the next attempt carries the id; a refusal is a warning log, never a popup; the deferred task clears its own slot before flushing, so the flush does not cancel the task running it [`lily/Features/Chat/Services/ReadMarkerFlusher.swift`:`noteRead()`, `flush()`].
- `RoomChatOpener.room` rethrows exactly the fetch's `.groupNotFound` — the room gone, or private and the caller not in it — as the caller's `whenUnavailable` error; every other failure passes through unchanged; a room answered without membership is returned but never placed into Mine, and a member room enters Mine before the caller sees it only when Mine lacks it (its by-user index may still miss a room just entered; a held copy is never replaced and no change is recorded — opening a chat is a read, 2026-11-23; since 2026-12-18, the fixes before the merge, only for the caller who asked: a room that answers after their session is neither placed nor handed back, the entry of that date) [`lily/Features/Chat/Services/RoomChatOpener.swift`:`room(id:whenUnavailable:)`].
- `MessageLinkOpener.takes` answers `true` for two links of the app's own, asked in this order since 2026-12-11 (Phase 2; until then only for the first). First the invite link that the router keeps: `GroupChatInviteLink(url:)` reads the URL and `InviteLinkRouter.receive(_:)` answers `true` (the system never hands an app its own universal link back, it would open the browser, so the app takes the tap and the root presents the join sheet); a URL that does not read as an invite link never reaches that router. Then, when `coachLinks` was handed over, whatever the invite router did not take is offered to `coachLinks.receive(_:)`, which answers `true` for a coach's share link in a build with coaches and shows that coach's page on the Coaches tab (`CoachLinkRouter`, `lily/Features/Coaches/Services`); an invite link the router did not keep is offered there too and left alone, being no coach's link. Everything else answers `false` after one info line: any other address, an invite link the router does not keep (a build without group chats), a coach's link in a build without coaches or where no `coachLinks` were handed over. No line names the address: an invite link's token is a secret. Known and accepted: a kept link clears `navigation.isProfilePresented`, so an invite link tapped in a chat shown inside the profile sheet closes that sheet, the root's join sheet taking its place [`lily/Features/Chat/Services/MessageLinkOpener.swift`:`takes(_:)`; `lily/Core/Navigation/InviteLinkRouter.swift`:`receive(_:)`; `lily/Features/Coaches/Services/CoachLinkRouter.swift`:`receive(_:)`].
- `RoomMessageSender.send` (2026-12-11, Phase 2) carries the rules a chat on screen sends by (`ChatViewModel.perform`,
  `lily/Features/Chat/ViewModels/ChatViewModel+Send.swift`) for a sender with no transcript on screen. The two are
  separate code: the chat keeps its own send, built around its bubble. What the sender repeats from it:
  - one `repository.send(groupID:_:)` inside a `WriteGate` under `.chat`, so a `TRY_AGAIN` is repeated once after
    `tryAgainDelay` (`AppConfig.API.tryAgainDelay`), under the same `clientMessageID`;
  - the stored message goes into the cached room (`cache.update` with `insert`, which does nothing for a room
    that is not cached and leaves the watermark to the pages), and `activity.noteMessage(_:in:)` is told, so the
    room moves up Mine also when no room is cached; the room's first open then reads the message with its first
    page;
  - an epoch in the answer newer than the controller knows is followed: `realtime.moveEpoch(of:to:)`, and when
    that answers `true`, `realtime.reconcileSubscriptions()`;
  - an answer that never came (`AppError.leavesSendOutcomeUnknown`: `.network`, `.messageSendFailed`) is settled
    by a read of the room before anything is reported (`LostAnswer`): `catchUp.loadNewest(groupID:epoch:)` at the
    group's `channelEpoch` for a room the cache does not hold, else `catchUp.catchUp(groupID:)`; a message there
    under the draft's `clientMessageID` is the one this send stored, and the outcome is `.sent` with nothing
    reported; a read that does not show it, or that fails, leaves the failure standing. A refusal is an answer
    and is not read back;
  - every failure that stands reaches the popup (`errorCenter.report`), logged first, at warning when it is a
    refusal a room expects (`AppError.isChatRefusal`) and at error otherwise; one that says the room is no longer
    the caller's (`AppError.endsRoomAccess`: `.notAMember`, `.groupNotFound`) drops the room everywhere before
    the popup, `realtime.removeGroupLocally(_:reason:)`, as an open chat does
    [`lily/Features/Chat/Services/RoomMessageSender.swift`:`send(_:to:)`, `store(_:in:)`,
    `landed(_:in:what:despite:)`, `read(_:)`, `report(_:in:)`; `lily/Core/Networking/WriteGate.swift`:`WriteGate`;
    `lily/Core/Networking/LostAnswer.swift`:`LostAnswer`;
    `lily/Features/Chat/ViewModels/ChatViewModel+Send.swift`:`perform(_:)`].
- What `RoomMessageSender` leaves to the screen that sends through it (2026-12-11, Phase 2): the pause after a
  message refused as one too many (the chat sets its `cooldownUntil`; the sender keeps no state between sends,
  answers `.failed(.rateLimited(retryAfter:))` and takes the next send as any other, so the outcome names the
  failure and the screen keeps its controls off for it), and the read marker, which it does not move, because
  the caller has not seen the room (the chat's send calls `noteRead()`; the sender calls no `markRead` and writes no
  `UnreadCenter`) (superseded 2026-12-18, the fixes before the merge: the marker follows the caller's own message into
  a room that held nothing unread, where the sender writes `UnreadCenter` and asks one `markRead`; it stays where it
  is in a room with a line the caller has not seen; the entry of that date). No bubble stands for the message
  meanwhile: it writes no `ChatOutbox`. Outcomes: `.sent`
  when the gate's work went through or the read-back found the message; `.failed(AppError.wrapping(error))` when
  a failure was reported; `.dropped` when the gate ended on a cancellation, which is neither logged nor reported
  [`lily/Features/Chat/Services/RoomMessageSender.swift`:`RoomMessageSender`, `send(_:to:)`;
  `lily/Features/Chat/Models/MessageSendOutcome.swift`:`MessageSendOutcome`].
- `BookingSideReader.side(reading:among:)` (2026-12-12, Phase 3) always answers a side, asking in this order.
  First the conversation: `rows.bookingSide(of: identity.currentUserID, reading: row)`
  ([Models](../Models/EGM.md)), the row's own word where it names its side, else that of another row of the
  same booking. That word stands whatever the stores hold: the coach of the conversation is read as the coach
  even with the booking among "their own", and the booker as the booker while a coach themselves. Where the
  rows place nobody (a row about a new time, or a cancellation that names no side, whose request stands on an
  earlier page, went with a cleared chat or was never posted), a row without a `booking` reads `.booker` with
  nothing more asked and nothing logged. For any other, what the app already holds settles it, with nothing
  asked of the backend: `.booker` when `bookings.booking(id:)` holds the booking, since a booking among the
  caller's own is read as the person who booked, also by a caller who is a coach (a coach books with other
  coaches too); else `.coach` when `coach.isCoach`, since the coach's bookings are kept by the Coaching pane
  alone and by no store, so a booking that is not among the caller's own is a client's; else `.booker`, the
  side whose pane everyone has, a signed-out reader included. The stores are read as they stand at that
  moment; nothing is loaded for the answer. Each side settled this way logs one `.coaches` debug line,
  "Booking <booking id> names no side in its conversation; read as the <booker | coach>". The answer serves the
  tap alone: the session's page takes the booking's own word once it is read
  [`lily/Features/Chat/Services/BookingSideReader.swift`:`side(reading:among:)`, `side(ofUntold:)`;
  `lily/Features/Chat/Models/ChatMessage+BookingSide.swift`:`bookingSide(of:reading:)`;
  `lily/Features/Coaches/Interfaces/BookingsStore.swift`:`booking(id:)`;
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift`:`isCoach`].
- `RoomMessageSender` and the read marker (2026-12-18, the fixes before the merge). The sender's own message never
  counts as unread to them. Before the send, `hadNothingUnread` is asked: the group as handed in is not flagged
  (`!group.hasUnread`) and the unread set holds nothing for it (`!unread.hasUnread(groupID:)`). It is asked before,
  since once the message is stored a list read meanwhile flags the room for it. After a send that went, and only then,
  the message's id is the stored answer's, or, for a send settled by a read of the room, that of the cached room's
  message under the draft's `clientMessageID`. With `hadNothingUnread` and an id, `followWithReadMarker(_:in:)` asks
  `unread.followOwnMessage(groupID:messageID:)` ([State](../State/EGM.md)): on `true` the room reads as read up to the
  message at once, and one `repository.markRead(groupID:messageID:)` goes out in a `Task` of its own, which the send
  does not wait for, so the screen that sent is held no longer than its message; on `false` (a line reached the room
  live while the message was on its way) the dot and the backend's marker stay where they are. A room with a line the
  caller has not seen, by the list's flag or by the unread set, keeps its marker: they have not seen the room. A
  marker request the backend refuses is a warning, never the popup, and changes no outcome; a cancelled one is quiet.
  The backend's marker then stays behind and its list goes on flagging the room for the caller's own line, a flag this
  device does not take while it remembers the message as read (`readIDs` in `UnreadCenter`, in memory, until the
  session ends or the app is started again). (Since the last review of the same day the comment over
  `followWithReadMarker` says the same: the room still reads as read here, by what the unread set noted, and only a
  later launch's list flags it for the caller's own line. It said the next answer of the list would flag the room.) A
  send that did not go moves no marker [`lily/Features/Chat/Services/RoomMessageSender.swift`:`send(_:to:)`,
  `followWithReadMarker(_:in:)`; `lily/Features/Chat/State/UnreadCenter.swift`:`followOwnMessage(groupID:messageID:)`,
  `isUnread`].
- Open, and not built (2026-12-18, the fixes before the merge): the marker is moved by a plain `markRead` on the
  device's word. `hadNothingUnread` knows only what this device was told, by its last list and by the live lines it
  heard; a line that reached the room unseen by the device (realtime down, no list read since) is marked read by the
  caller's next message from such a screen. The durable rule is the backend's: it follows an own post with the marker
  only for a sender who had read up to the message before it. That is Laurel's to build; until then this stands. Not
  confirmed on a device: it needs realtime to miss a line
  [`lily/Features/Chat/Services/RoomMessageSender.swift`:`send(_:to:)`, `followWithReadMarker(_:in:)`].
- `RoomChatOpener.room` (2026-12-18, the fixes before the merge) takes the place before the fetch (`places.stand()`)
  and asks `places.isStillCaller(at:orDrop:)` after it, naming "Room <id>" as what is dropped: a room that answers
  after the caller's session (a sign-out, another account, the same person in a new session) is nobody's here, Mine
  being by then the next person's, so nothing is placed and `nil` is answered, for which both callers push nothing
  (`openedRoom` stays `nil`). Only the caller is asked, not where they stand: what is pushed is the detail page's own
  item, which goes with the page. The check stands after the fetch alone: a fetch that fails is thrown to the caller's
  gate as before, `.groupNotFound` as `whenUnavailable`, whoever is signed in by then
  [`lily/Features/Chat/Services/RoomChatOpener.swift`:`room(id:whenUnavailable:)`;
  `lily/Core/Navigation/Interfaces/PlaceKeeping.swift`:`stand()`, `isStillCaller(at:orDrop:)`;
  `lily/Features/Events/ViewModels/EventDetailViewModel.swift`:`openChat()`;
  `lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Actions.swift`:`openChat()`].
- Nothing the loader downloads is kept outside `AttachmentCache` (2026-12-25): its session has no URL cache, no
  cookie store and no credential store on disk, and never reads a cached answer, so a presigned link's answer
  (which carries no caching rule) leaves no second copy under `Library/Caches`
  [`lily/Features/Chat/Services/AttachmentLoader.swift:AttachmentLoader.makeSession()`].
- A read (2026-12-26) is at most `AppConfig.Chat.maxCatchUpPasses` passes. A pass reads the newest page alone
  for a room without a watermark (and for `loadNewest`), else the `newer` pages (at most `maxCatchUpPages`) and
  then the newest page through `applyLatest` when they did not reach the end or the pass reviews. A pass reviews
  when the caller said `reviewing`, the room's hearing is not `awaited`, the room does not follow and no newest
  page was read in this read. The hearing is asked before and after each pass: unchanged and heard, a room that
  did not follow and whose newest page was read here is marked following; changed to heard, one more pass runs.
  A read that ended with the room still cached tells `feed.roomCaughtUp`; one that threw tells nobody
  [`lily/Features/Chat/Services/ChatCatchUp.swift:ChatCatchUp.catchUp(groupID:reviewing:)`].
- `catchUpMovedRooms` and `catchUpRooms` review the open room alone; `RoomMessageSender` reads with
  `reviewing: false` [`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender`].
- `ReadMarkerFlusher.flush()` marks the room read in `UnreadCenter` up to the id it sends, before the request.
  `ownMessageStored(_:onScreen:)`: on screen it is `noteRead()`; otherwise it flushes at once unless the room is
  unread or `UnreadCenter.followOwnMessage` refuses (debug "Read marker kept for group <id>: a line arrived
  before message <id> was stored") [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:ReadMarkerFlusher`].
- **2026-12-26 (part 11): named deletes, the send's marker, a cancelled preview.** `ChatCatchUp` reads a room's newest page
  again for its reader only when the pages after the watermark could not say what was deleted: a page without
  `deletedIds`, or a room whose last read was not yet answered by a backend that names deletes
  (`backendNamesDeletes`, true once any `after` page carried the key). On `deletesTruncated` the newest page is
  read whoever looks and takes the place of the rows before it; one INFO line "More was deleted in group <id>
  than a page names; its room holds the newest page now". A heard room read to its end by pages that named
  every delete follows the feed without its newest page [`lily/Features/Chat/Services/ChatCatchUp.swift:pass`,
  `latestPage`, `pageForward`]. `ReadMarkerFlusher.sendMovedMarker(to:)` takes the id as told (forward only; a
  flush failing afterwards gives back its own id alone); `reset()` is removed, it had no caller
  [`lily/Features/Chat/Services/ReadMarkerFlusher.swift:sendMovedMarker(to:)`]. A timer of the flusher that
  was cancelled as its sleep ended does nothing. `RoomMessageSender` sends no `PUT .../read` of its own when the
  send's answer says the marker moved (debug: "Read marker of group <id> moved with the send of message <id>")
  [`lily/Features/Chat/Services/RoomMessageSender.swift:followWithReadMarker`]. `AttachmentLoader.previewFile`
  makes no copy for a caller cancelled while the bytes came (`CancellationError`), and its failed copy logs
  the error's domain and code, never its text; `PreviewFiles.replaced(_:by:)` names the copy to remove when the
  QuickLook sheet's file changes [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:previewFile`,
  `PreviewFiles`].

## Side Effects

- `AttachmentLoader`: `repository.refreshAttachment(groupID:messageID:attachmentID:)`; `cache.fileURL(for:variant:)` and `cache.store(_:for:variant:)`; downloads through `ProgressDataTask.run` on the injected `URLSession`; one `Task` per in-flight key; reads `now()` once per download; logs `.chat` at debug ("downloaded", "link refreshed"), warning ("download failed before a response") and error ("download refused with status", "could not be cached") [`lily/Features/Chat/Services/AttachmentLoader.swift`:`download`, `fetch`, `refreshed`, `stored`].
- `AttachmentLoader.sessionWillEnd`: cancels the in-flight `Task`s (the `URLSessionTask` through `ProgressDataTask`'s handler) and logs `.cache` at debug ("attachment downloads ended for the sign-out") when there were any; a `file` call refused while ending logs `.chat` at debug ("not fetched: the session is ending") [`lily/Features/Chat/Services/AttachmentLoader.swift`:`sessionWillEnd()`, `file(for:variant:in:progress:)`].
- `AttachmentLoader.previewFile` runs `PreviewFiles.named` on `Task.detached(priority: .userInitiated)` and logs `.chat` at error on a failed copy; `PreviewFiles` creates `temporaryDirectory/AttachmentPreviews/<id>/`, removes, hard-links or copies files there, and `removeAll` deletes the whole directory [`lily/Features/Chat/Services/AttachmentLoader+Files.swift`: `previewFile(for:in:progress:)`, `PreviewFiles.named(_:for:linking:in:)`, `PreviewFiles.removeAll(in:)`].
- `ChatCatchUp`: `repository.newest`, `newer`, `polls`; `cache.room(for:)`, `store(_:for:)` (the stub), `update(groupID:_:)` with `applyNewest`, `applyNewer`, `applyPolls`; a `withTaskGroup` of at most `maxConcurrent` children; logs `.chat` at info ("stopped after 3 pages with more pending"), debug ("Caught up", "Polls refreshed", "Warmed room"), warning ("Catch-up failed", "Poll refresh failed", "Warm-up failed for room") and `.cache` at debug ("Catch-up skipped for group ... (nothing new)", "Warming <n> rooms for the Chats list") [`lily/Features/Chat/Services/ChatCatchUp.swift`:`catchUp(groupID:)`, `catchUpRooms(_:maxConcurrent:)`, `hasMoved`].
- `ChatHistoryClearer`: `repository.clearHistory(groupID:)`; `outbox.discardAll(in:)`; `realtime.removeGroupLocally(_:reason:)` when hidden, else `cache.store` and `cache.update` with `applyCleared(floor:epoch:)` and `unread.markRead(groupID:)`; logs `.chat` at info ("Chat history cleared for group <id> (hidden: <bool>)") and a failure at `AppError.chatLogLevel(for:)`, which it also hands to `errorCenter.report(error)` [`lily/Features/Chat/Services/ChatHistoryClearer.swift`:`clear(_:)`].
- `ReadMarkerFlusher`: `repository.markRead(groupID:messageID:)`, then `onEpoch?(marker.channelEpoch)`; `unread.markRead(groupID:upTo:)` on `opened()` and every `noteRead()`; reads `cache.room(for:)?.displayMaxID` and `now()`; spawns one `Task` that awaits `sleep(.seconds(wait))`, cancelled by `flush()`; logs `.chat` at debug ("Read marker flushed") and warning ("Read marker failed") [`lily/Features/Chat/Services/ReadMarkerFlusher.swift`:`flush()`, `noteRead()`, `shownID`].
- `ImageFile` (in `lily/Core/Media/Services` since 2026-12-22): reads the file at `url` through `CGImageSourceCreateWithURL` (`kCGImageSourceShouldCache: false`) on a detached task; no logging of its own (the caller, `AttachmentImageLoad` in [Views](../Views/EGM.md), logs a header refused over the cap) [`lily/Core/Media/Services/ImageFile.swift`:`ImageFile.load`].
- `RoomChatOpener`: `groupRepository.group(id:)` and `myGroups.add(_:)`; no logging of its own (the callers' gates log and report; since 2026-12-18, the fixes before the merge, also `places.stand()` before the fetch and `places.isStillCaller(at:orDrop:)` after it, whose keeper logs a drop) [`lily/Features/Chat/Services/RoomChatOpener.swift`:`room(id:whenUnavailable:)`].
- `MessageLinkOpener`: `inviteLinks.receive(_:)` for an invite link (the router's own state, its `.groups` lines and the profile sheet's flag); since 2026-12-11 (Phase 2) `coachLinks.receive(_:)` for whatever the invite router did not take (the coach router's own: `AppNavigation.showCoaches(.find, pushing: CoachDestination(id:))` and a `.coaches` info line, "Link to coach <id> opened their page", or "... ignored: coaches are switched off in this build"); and for everything it does not take one `.chat` info line, "A link in a message was opened in the browser"; the opening itself is the caller's (`messageLinkOpening` answers `.systemAction`) [`lily/Features/Chat/Services/MessageLinkOpener.swift`:`takes(_:)`; `lily/Features/Coaches/Services/CoachLinkRouter.swift`:`receive(_:)`].
- `RoomMessageSender` (2026-12-11, Phase 2): `repository.send(groupID:_:)` (`POST /api/groups/{id}/messages` behind
  the remote repository; a second time only after a `TRY_AGAIN`); `cache.update(groupID:_:)` with `insert` and
  `cache.room(for:)`; `activity.noteMessage(_:in:)`; `realtime.moveEpoch(of:to:)`, `reconcileSubscriptions()` and
  `removeGroupLocally(_:reason:)`; for the read-back `catchUp.loadNewest(groupID:epoch:)` or
  `catchUp.catchUp(groupID:)` (their requests, cache writes and lines are `ChatCatchUp`'s);
  `errorCenter.report(_:)`. It logs under `.chat`: info "Message sent <message id> in group <group id>"; through
  `WriteGate`, "Sending message <client message id> in group <group id> failed: <error>" at warning for a chat
  refusal, else at error; through `LostAnswer`, warning "... outcome unknown (<error>); reading back", info
  "... landed despite <error>; nothing to report" and warning "Could not read back after ...". Ids only: no
  line carries the message's words. It holds no task and no state between sends (superseded 2026-12-18, the fixes
  before the merge: it starts one unstructured `Task` for the read marker's request, which no send waits for, and
  three more lines under `.chat`; still no state between sends; the entry of that date)
  [`lily/Features/Chat/Services/RoomMessageSender.swift`:`send(_:to:)`, `store(_:in:)`, `landed(_:in:what:despite:)`,
  `report(_:in:)`].
- `BookingSideReader` (2026-12-12, Phase 3): reads `identity.currentUserID`, and for a row the conversation does
  not place `bookings.booking(id:)` and `coach.isCoach`; no request, no navigation (the tap's opening is the
  caller's, `BookingRowView` in [Views](../Views/EGM.md)), no state of its own. It logs under `.coaches` at
  debug, once per side settled past the room: "Booking <booking id> names no side in its conversation; read as
  the <booker | coach>", the booking's id and the side only
  [`lily/Features/Chat/Services/BookingSideReader.swift`:`side(reading:among:)`, `side(ofUntold:)`].
- `RoomMessageSender` (2026-12-18, the fixes before the merge): beside what it did, it reads `group.hasUnread` and
  `unread.hasUnread(groupID:)` before the send and `cache.room(for:)` after a send settled by a read;
  `unread.followOwnMessage(groupID:messageID:)`, which writes the observed unread set the badge and the row dots read;
  and `repository.markRead(groupID:messageID:)` (`PUT /api/groups/{id}/read` behind the remote repository) from one
  unstructured `Task` that captures the repository and the logger, not the sender. Three more lines under `.chat`, ids
  only: debug "Read marker of group <group id> follows the caller's own message <message id>", debug "Read marker kept
  for group <group id>: a line arrived while message <message id> was sent", and warning "Read marker failed for group
  <group id>: <error>". Nothing of the marker reaches `errorCenter`
  [`lily/Features/Chat/Services/RoomMessageSender.swift`:`send(_:to:)`, `followWithReadMarker(_:in:)`].
- `RoomChatOpener` (2026-12-18, the fixes before the merge): `places.stand()` and `places.isStillCaller(at:orDrop:)`;
  the drop's line is the keeper's (`lily/Core/Navigation/Implementations/ShellPlaceKeeper.swift`), the opener still
  logs nothing itself [`lily/Features/Chat/Services/RoomChatOpener.swift`:`room(id:whenUnavailable:)`].
- Log lines since 2026-12-26: info "Group <id> was too far behind; its room holds the newest page now", debug
  "Subscription confirmed while group <id> was read; reading what it missed".

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Chat`, `ImageFileTests` and `AttachmentLoaderSessionTests` included; `RoomChatOpener` is pinned through its callers in `lilyTests/Events/EventDetailRoomTests.swift` and `lilyTests/Tournaments/TournamentDetailLoadTests.swift` (and since 2026-12-18, the fixes before the merge, by itself in `lilyTests/Navigation/AwaitedAnswerCallerTests.swift`, the entry of that date); `MessageLinkOpener` by `lilyTests/Chat/MessageLinkOpenerTests.swift`, 2026-12-03: `aWebAddressIsLeftToTheBrowserAndLoggedWithoutIt` (one `.chat` info line holding "opened in the browser", no line naming the address), `theAppsInviteLinkOpensItsJoinSheet` (the link pending, no `.chat` line, the token in no line) and `anInviteLinkInABuildWithoutGroupChatsGoesToTheBrowser`)
- `MessageLinkOpener`'s coach links (2026-12-11, Phase 2), same suite, with a `CoachLinkRouter` handed over:
  `aCoachsShareLinkOpensTheirPageInTheApp` (from the Chats tab: the Coaches tab on Find with the coach's page as
  its path, nothing pending on the invite router, no `.chat` line, one `.coaches` info line naming the coach),
  `theCoachLinksLeaveEveryOtherLinkWhereItWent` (an invite link is still the invite router's; a web address whose
  path reads like a coach's goes to the browser with its one line and moves no path) and
  `aCoachLinkNobodyTakesGoesToTheBrowser` (a build without the Coaches tab, and an opener with no coach links:
  `false` twice, two browser lines, no path moved).
- `RoomMessageSender` (2026-12-11, Phase 2): `lilyTests/Chat/RoomMessageSenderTests.swift`, suite
  `RoomMessageSenderTests`, over `RealtimeHarness` with `tryAgainDelay: .zero`.
  `aMessageIntoARoomNeverOpenedMovesItUpMineAndMovesNoReadMarker` (one send under the draft's id; no room cached
  afterwards, Mine's `lastMessageId` moved; no `markRead` and nothing unread; one info line holding "Message
  sent" and the group; no popup, the words in no line; superseded 2026-12-18, the fixes before the merge: the test is
  `aMessageIntoARoomNeverOpenedMovesItUpMineAndTheReadMarkerFollowsIt` and expects one `markRead`, for the stored
  message, and nothing unread), `aMessageIntoACachedRoomStandsInItsRows` (the row after
  the room's own, the watermark where it was), `aLostRaceIsRepeatedOnce` (two sends under one id, no popup),
  `anAnswerThatNeverCameIsSettledByTheFirstPageOfARoomNeverOpened` (`.network`, then one `newest`, the message
  found under the draft's id, one send, no popup, one info line holding "landed despite"),
  `anAnswerThatNeverCameIsSettledByACatchUpOfACachedRoom` (`.messageSendFailed`, then `newer` after the
  watermark and no `newest`), `anAnswerThatNeverCameForAMessageThatIsNotThereIsReported` (the popup shows
  `.network`, one error line holding "Sending message c-1 in group c failed"),
  `aRefusalReachesThePopupAndIsNoFault` (`.contentRejected`: the popup, nothing read back, one warning line, no
  error line, the room still in Mine and not moved), `aSendThatFailedAnswersWhatFailedIt` (`.rateLimited`:
  `.failed` with the backend's wait, the popup, nothing read back or repeated, and the next send goes),
  `aRoomTheCallerLostIsDroppedEverywhere` (`.notAMember`: gone from Mine and the cache, the popup) and
  `aNewerEpochInTheAnswerIsFollowed` (the room's subscription moves from epoch 1 to 2, with the controller's
  line). Not pinned by a test: `.dropped` for a send that was cancelled. Through the composition root, on the mock
  world: `lilyTests/App/AppDependenciesRequestSentTests.swift`,
  `aFirstMessageFromARequestThatWasSentStandsInTheConversationWithItsCoach` (two messages sent through
  `makeSessionMessenger()` stand in the conversation with the coach, and Mine's `lastMessageId` is the second's
  without a reload).
- `BookingSideReader` (2026-12-12, Phase 3): `lilyTests/Chat/BookingSideReaderTests.swift`, suite
  `BookingSideReaderTests`, over `FakeIdentityProvider`, `SpyBookingsStore`, `SpyCoachProfileStore` and
  `SpyLogger`, with the contract's rows that name no side (`lilyTests/Support/BookingUpdateSamples.swift`: the
  four about a new time, the proposal from either sender, and a cancellation that does not say whose it was).
  `theRoomsWordStandsWhateverTheStoresHold` (with the request in the room each reads `.coach` for the coach
  though the store holds the booking, and `.booker` for the booker who is a coach themselves; a request among
  no rows is told by itself; no line says a side was settled), `aRowAloneInTheRoomIsAClientsToACoachWhoDidNotBookIt`
  (a coach whose store holds another booking: `.coach` for the row alone and beside another booking's request;
  one `.coaches` debug line per settling, holding the booking's id and "names no side"),
  `aBookingAmongTheCallersOwnIsReadAsItsBookerByACoachToo`, `whoeverIsNoCoachReadsAsTheBooker` (no coach:
  `.booker`; a signed-out reader: `.booker`; a row that is no booking's reads `.booker` for a coach too and logs
  nothing) and `aCoachWhoTapsANewTimeThatStandsAloneLandsOverCoaching` (the answer handed to a
  `BookingNoticeOpener`: the Coaches tab on the Coaching pane with `SessionDestination(bookingID:role:)` for the
  coach's side as its path). Not pinned by a test: the composition root's `bookingSides` (no unit test builds
  the reader through `AppDependencies`), and the log line's wording past that fragment. On screen the reader is
  walked only where a room's rows already say the side ([Views](../Views/EGM.md)).
- `RoomMessageSender` and the read marker (2026-12-18, the fixes before the merge):
  `lilyTests/Chat/RoomMessageSenderReadMarkerTests.swift`, suite `RoomMessageSenderReadMarkerTests`, over
  `RealtimeHarness` with `tryAgainDelay: .zero` and the harness's unread set. `theSendersOwnMessageLeavesNoUnreadDot`
  (one `markRead`, for the one message; one debug line holding "Read marker of group c follows"; a list read that
  still flags the room for that line puts no dot on it and nothing in the unread set; no popup),
  `aRoomWithALineTheCallerHasNotSeenKeepsItsMarkerAndItsDot` (by the word of the unread set, and, with no list read
  yet, by the word of the conversation handed in: no `markRead`),
  `aLineThatArrivedWhileTheMessageWasOnItsWayKeepsTheRoomUnread` (no `markRead`, the room unread, one debug line
  holding "Read marker kept for group c"), `aListReadWhileTheMessageWasOnItsWayFlagsNothing` (the snapshot's flag goes
  with the caller's own line), `theMarkerFollowsAMessageSettledByAReadOfTheRoom` (`.network`, then the room read: the
  marker names the message found under the draft's id), `aRefusedMarkerIsAWarningAndTheMessageStillWent` (`.sent`, no
  popup, one warning line holding "Read marker failed for group c") and `aMessageThatDidNotGoMovesNoMarker`. In
  `RoomMessageSenderTests` the first case is re-pinned as
  `aMessageIntoARoomNeverOpenedMovesItUpMineAndTheReadMarkerFollowsIt`. What the backend's flag is in the mock world:
  `lilyTests/Chat/MockChatRepositoryRoomTests.swift`, `aSendLeavesTheRoomUnreadToItsSenderUntilTheirMarkerReachesIt`.
  Not pinned by a test: the open point above (a line the device never heard of), and a cancelled marker request.
- `RoomChatOpener` (2026-12-18, the fixes before the merge): `lilyTests/Navigation/AwaitedAnswerCallerTests.swift`,
  `aRoomAnsweredAfterTheCallersSessionIsNotKept` and `aRoomAnsweredForTheCallerWhoAskedIsPlacedAndHandedBack`; the
  callers' suites named in the first entry build it with a place keeper. The gate: the merge gate of 2026-12-18.
- The loader's session (2026-12-25): `lilyTests/Networking/SessionsKeepNoResponsesTests.swift`,
  `noSessionTheAppBuildsHasAURLCache`, `theRootDownloadsAttachmentsWithoutAURLCache`,
  `theLoadersOwnSessionAndTheAPIsNeverReadACachedAnswer`. That a default session did keep such an answer was
  seen once on the simulator with a scratch test (`docs/notes/chat.md`, same date); no suite repeats it.
- 2026-12-26: `ChatCatchUpFollowingTests`; `ReadMarkerFlusherTests` (`leavingClearsTheDotForWhatWasShown` and the
  three own-message cases).
- 2026-12-26 (part 11): `ChatCatchUpNamedDeletesTests`; `ReadMarkerFlusherTests` (three send-marker cases; `resetMakesTheNextReadFlushAtOnce` removed with `reset()`); `RoomMessageSenderReadMarkerTests.aSendThatMovedTheMarkerAsksForNoMarkerOfItsOwn`; `PreviewFilesTests`, `PreviewFileCancelledCallerTests`; `AttachmentLoaderTests.aFailedPreviewCopyIsLoggedAndSurfacesAsUnavailable` (no name, no path).

### The follow-up after the merge, 2026-12-26 (part 11)

- `PreviewFiles.name(for:)` falls back to `attachment.id.asFileName` and `PreviewFiles.named` puts the copy in
  the folder `id.asFileName`: an id read off the wire is one path component or its digest
  [`lily/Features/Chat/Services/AttachmentLoader+Files.swift:PreviewFiles.name(for:)`]. Tests (unrun):
  `lilyTests/Foundation/StringFileNameTests.swift` (3).

### The room of a started tournament, 2026-12-26 (part 11)

- `RoomChatOpener.isMember(ofRoom:) async throws -> Bool`: the room read as the backend holds it, `true` when it
  carries the caller's membership; a room without one and a private room's `.groupNotFound` are both `false`;
  every other failure is thrown. A read alone: nothing is placed in Mine
  [`lily/Features/Chat/Services/RoomChatOpener.swift:RoomChatOpener.isMember(ofRoom:)`]. Read by
  `TournamentDetailViewModel+Room` for a player of a tournament past registration. Tests (unrun):
  `TournamentDetailRoomTests`.
