# Chat

Source: `lily/Features/Chat/`

## Overview

The Chat feature of iskra: the Chats tab (conversation list and inbox entry), one open room (transcript, composer,
replies, polls, pins, attachments and the full-screen attachment viewer), and the data layer under them. The folder
holds no source files of its own; its seven subfolders follow the project's feature-and-layer layout. `Interfaces`
holds the eight protocols every other layer depends on (`ChatRepository`, `ChatHistoryCache`, `AttachmentCache`,
`MediaPreparer`, `AttachmentUploader`, `FrameClock`, `GalleryItem` and, since 2026-12-11 (Phase 2),
`RoomMessageSending`); `Implementations` the `Remote*` and `Mock*`
repositories, the in-memory room cache and on-disk attachment cache, and the attachment pipeline; `Models` the wire
types (`ChatMessage`, `MessagePage`, `Attachment`, polls, pins, `MessageKind`, `AttachmentKind` and, since
2026-12-11 (Phase 2), `BookingEvent` and, since 2026-12-12 (Phase 4), `PackEvent` tolerating unknown
kinds), the drafts, the per-room `ChatRoomState` and the pure presentation rules; `Services` the five main-actor
services between the screens, the realtime controller and the data layer (four until 2026-12-11, Phase 2, when
`RoomMessageSender` joined them), `ImageFile`, the one decode of a picture
file for a view (in `lily/Core/Media/Services` since 2026-12-22, when photos came to share it), `RoomChatOpener`, the event and tournament details' chat opener (2026-11-17; since 2026-12-18, the
fixes before the merge, built by the composition root with the shell's place check, so a room that answers after the
caller's session is neither placed in Mine nor opened), and, since
2026-12-12 (Phase 3), `BookingSideReader`, which says which side of a booking the caller reads one of its rows
from; `State` the observable objects that
outlive a room (`ChatOutbox`, `UnreadCenter`) or are shared between a chat and its viewer (`ViewerHero`,
`ViewerMoveDriver`); `ViewModels` the two `@Observable` classes (`ChatViewModel`, `AttachmentComposerModel`);
`Views` the SwiftUI screens and row primitives.

The room cache (`ChatHistoryCache`) is the truth that the realtime controller (`lily/Core/Realtime`) and
`ChatViewModel` both write; `RemoteChatRepository` performs no retry of its own (one `client.send` per route, the
caller's `LostRace.attemptTwice` repeats); in `Services` only `ChatHistoryClearer` and, since 2026-12-11 (Phase 2),
`RoomMessageSender` report to the shared `ErrorCenter`
(2026-11-08: the `GroupErrorReporter` seam went with the terms gate). Everything runs without a backend behind the mocks, and
the unit suites live under `lilyTests/Chat` (`./scripts/ci.sh unit`).

## Subdirectories & Boundaries

- Interfaces: [`./Interfaces/EGM.md`](./Interfaces/EGM.md) - the eight protocols with no concrete type among them:
  `ChatRepository` (fourteen async routes: newest/older/newer pages, send, delete, markRead, clearHistory, upload
  tickets, attachment refresh, vote, polls, voters, pin and unpin), `ChatHistoryCache`, `AttachmentCache`,
  `MediaPreparer`, `AttachmentUploader`, `FrameClock`, `GalleryItem` and `RoomMessageSending` (2026-12-11,
  Phase 2: a send into a room for a screen that is not the room's chat, answering a `MessageSendOutcome`); two
  extensions supply defaults.
- Models: [`./Models/EGM.md`](./Models/EGM.md) - 55 files of value types (58 since 2026-12-12, Phase 4): the wire shapes exchanged with Laurel's chat
  routes (since 2026-12-07 the `booking_requested` row of a direct conversation, a session asked of a coach, with
  its `BookingRef`, and since 2026-12-11 (Phase 2) the `booking_update` row, what became of it: a `BookingEvent`
  that tolerates new names, with the place and meeting point of an approval and the side of a cancellation as
  optionals of `BookingRef`; since 2026-12-12 (Phase 3) the event also names a new time proposed, accepted,
  declined or withdrawn and the coach's notes, `BookingRef` carries the proposed time of a row about a new time
  that is not the session's, a new time accepted says where the two meet as an approval does, and a row about a
  new time, which names no side, is placed by the booking's other rows; since 2026-12-13 the event also names a
  request that reached its start unanswered (`expired`, a row nobody posted, `ChatMessage.isUnprompted`) and one
  its author took back while it waited (`withdrawn`); a row that lost its booking is hidden,
  and so is every such row in a build without
  the coaches flag, `ChatTimeline.Input.showsBookings`; since 2026-12-12 (Phase 4) the `pack_update` row, what
  became of a pack of sessions: a `PackRef` with a `PackEvent` that tolerates new names, the reader's side read
  off the row's own `coachId`, hidden by the same two rules when it lost its pack or the build has no coaches,
  and `ChatMessage.shownSenderName`, the sender as a card names them), `AttachmentCaps` per room kind, drafts,
  `MessageSendOutcome` (2026-12-11, Phase 2),
  `ChatRoomState` merging pages and live rows in id order, and the
  presentation rules (`ChatTimeline`, `TranscriptScrollPolicy`, gallery layout, viewer geometry and motion, message
  menus, and `MessageLinks`, the memo that marks the `http` and `https` addresses in a message's words as links where
  the host they open is spelled out, forgotten with the session, 2026-12-03); `SystemRowContent`, `SystemRowLinks`
  (which bumps the events, tournaments or, since 2026-12-07, coaches change counter for a live system row, since
  2026-12-12, Phase 4, a pack's row among the coaches') and
  `LinkedContent` are main-actor, every other type is `nonisolated`, and all are `Sendable` but `MovingPicture`.
  Since 2026-12-22 a `MessageRow` carries its sender's photo, which `ChatTimeline` takes from the room's roster
  (a message carries none), and `UploadTarget` is in `lily/Core/Networking/Models`, shared with a photo's ticket.
- Implementations: [`./Implementations/EGM.md`](./Implementations/EGM.md) - `RemoteChatRepository` over
  `/api/groups/{id}` chat paths with a fixed fallback `AppError` per route; `MockChatRepository` (rooms above a
  per-caller history floor, echoing writes over the mock realtime bus) built from the pure `MockChatFixtures`
  (the fixture group chat's scripted thread in `MockChatFixtures+GroupChats`, 2026-12-01; one `booking_requested`
  row per session asked between the two of a conversation, added from the mock coaches world when the room is
  read, `MockChatRepository+Bookings`, 2026-12-07, and since 2026-12-11 (Phase 2) the `booking_update` rows of
  what became of each session and the coach's invitation, added the same way: on a read, so they move neither
  Mine's order nor the unread state and do not arrive on the live channel; since 2026-12-12 (Phase 3) which
  rows a booking has earned is `MockBookingRows`, which adds a new time proposed and what became of it and the
  coach's notes, each row once by its key and in the order things happened; a proposal that went with its
  booking's answer or cancellation, and notes taken down again, are told only where the conversation was read
  in time; since 2026-12-13 a request past its start earns its lapse's row and a request taken back while it
  waited a withdrawal in a cancellation's place, read on the coaches world's clock (`earned(at:)`), and a
  settling row names a place only with a venue; since 2026-12-12 (Phase 4) `MockPackRows` adds, on the same read and in one order with the sessions'
  rows, the rows a pack of sessions has earned where it stands: the request, the coach's answer, the request
  taken back, a close by a named side);
  `InMemoryChatHistoryCache` and `DiskAttachmentCache` (Caches/Attachments, LRU within 200 MiB, both cleared on
  sign-out); the attachment pipeline (`DeviceMediaPreparer` over image, video and file preparers,
  `URLSessionAttachmentUploader`) with its mocks; `DisplayLinkFrameClock`. Since 2026-12-22 the generic halves of
  two of them are Core's and shared with photos: the LRU file work (`LRUFiles`, `lily/Core/System`) and the
  presigned PUT (`PresignedPut`, `lily/Core/Networking`); the cache keeps its clearing and the uploader its order,
  its share and its log lines.
- Services: [`./Services/EGM.md`](./Services/EGM.md) - `AttachmentLoader` (bytes through the cache with presigned-link
  refresh and single-flight downloads, `PreviewFiles` for QuickLook copies), `ChatCatchUp` (pages cached rooms
  forward from their watermark, refreshes polls, and warms the Chats list's top rooms so they open on their rows),
  `ChatHistoryClearer` (the caller-only clear), `ReadMarkerFlusher`
  (coalesced read-marker pushes), `ImageFile` (a picture file decoded at the side a view needs, refused unread when
  its header declares more pixels than the cap; moved 2026-12-22 to `lily/Core/Media/Services`,
  [`../../Core/Media/Services/EGM.md`](../../Core/Media/Services/EGM.md)), `RoomChatOpener` (the room behind an event or a tournament fetched
  for its chat, a missing or unreadable one remapped to the surface's error, a member room placed in Mine;
  2026-11-17), `MessageLinkOpener` (where a link tapped in a message leads: the app's own invite link to its join
  sheet, since 2026-12-11 (Phase 2) a coach's share link to that coach's page, asked after the invite link, any
  other address to the browser with one `.chat` info line that never names it; 2026-12-03), `RoomMessageSender`
  (2026-12-11, Phase 2: the chat's send rules for a sender with no transcript on screen, the one repeat of a
  `TRY_AGAIN`, the cached room and Mine, the epoch, the read-back of a lost answer and the popup; it leaves the
  cooldown to the screen that sends, the outcome naming the failure, and does not move the read marker; superseded
  2026-12-18, the fixes before the merge: the marker follows the caller's own message into a room that held nothing
  unread, so their own line never counts as unread to them, and stays in a room with a line they have not seen),
  `BookingSideReader` (2026-12-12, Phase 3: the side the caller reads a booking's row from, for the tap that
  opens the session: the conversation's rows where one says, else the caller's own bookings and coach as the
  stores hold them, the booker's side last, with nothing asked of the backend).
- State: [`./State/EGM.md`](./State/EGM.md) - `ChatOutbox` (unsent and failed messages per room) and `UnreadCenter`
  (rooms with unseen messages, feeding the tab badge; since 2026-12-18, the fixes before the merge,
  `followOwnMessage(groupID:messageID:)` for a message sent from outside the room's chat), both `SessionObserver`s
  cleared on sign-out; `FirstPageReveal`,
  `ViewerHero` and `ViewerMoveDriver`, which runs the viewer's open and close move one frame at a time on one
  `FrameClock` so both hierarchies draw the same frame; `ComposerGiveBack`, what a room's composer tells its
  transcript a sent draft gives back.
- ViewModels: [`./ViewModels/EGM.md`](./ViewModels/EGM.md) - `ChatViewModel` (one open room: draft, composer, roster,
  read marker, system rows, history paging, live subscription; messages live in the shared cache and outbox;
  `appear()` starts with `resumeFromMine()`, which closes a chat whose room the caller ended on this device and
  adopts a name, size or epoch another screen changed, 2026-12-01) and
  `AttachmentComposerModel` (each picked attachment going from preparing to uploading to uploaded or failed on its own
  task), split into `+Area` extension files.
- Views: [`./Views/EGM.md`](./Views/EGM.md) - `ChatsView` and `ChatsSplitView` (compact and regular Chats tab roots,
  both wearing the compose button that starts a group chat, `newChatComposer` from `lily/Features/GroupChats`,
  2026-12-01),
  `ConversationList`, `ChatView` with `ChatTranscript` over `MessageComposer`, bubbles, quotes, polls, pins,
  galleries, `AttachmentViewerSheet` and `BookingRequestCard` (the session request's card, 2026-12-07, whose tap
  opens the session's own page over the reader's pane of the Coaches tab since 2026-12-11; the pane alone
  before) with, since 2026-12-11 (Phase 2), `BookingUpdateCard` (what became of the session; a confirmed one
  says where the two meet and offers the way there and the calendar; since 2026-12-12 (Phase 3) also the card
  of a new time proposed, accepted, declined or withdrawn and of the coach's notes, a proposal showing the
  proposed time over the one it would replace and a new time accepted standing as a confirmation does; since
  2026-12-13 also "Request expired" and "Request withdrawn", and the way there and the calendar as a card's
  capsules, `lilyCardButton()`, offered only where the row names a place; since 2026-12-14 those capsules are
  a plain fill inside a hairline and no glass, drawn by Core's `CardButtonStyle`) on one
  `BookingCardSurface`, whose whole
  surface is the tap with no button for it (since 2026-12-13 through the shared `OpenableCard`, which answers
  the finger), and `BookingRowView`, which hosts a booking's row, its tap (no
  change of the coaches' lists is recorded for it; the side read through `BookingSideReader` since 2026-12-12,
  Phase 3) and its calendar sheet; since 2026-12-12 (Phase 4) `PackRowView` and `PackUpdateCard` on the same
  surface, what became of a pack of sessions, whose tap lands on the pane the pack stands on for its reader
  (My sessions, or Coaching for the pack's coach; a pack has no page), an update this build cannot name being a
  centred line with no tap (`SystemMessageLine`); scroll decisions are delegated to
  `TranscriptScrollPolicy`
  through a
  reference-type `ScrollTracker`. A link tapped in a message is routed by the transcript (`messageLinkOpening`
  over Services' `MessageLinkOpener`, 2026-12-03). Since 2026-12-22 another sender's circle beside a bubble wears
  their photo, and `CameraPicker` is `lily/Core/Media/Views`' ([`../../Core/Media/Views/EGM.md`](../../Core/Media/Views/EGM.md)),
  presented by the attach menu as before.
