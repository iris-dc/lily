# Chat: Models

Source: `lily/Features/Chat/Models/`

The value types of chat: the messages, pages, drafts, polls, pins and coaching rows as the backend sends and takes
them; the state of one cached room and the rows drawn from it; attachments on the wire and on their way up; and the
pure rules of the transcript's scrolling, arrivals and the attachment viewer. Every type is `nonisolated` and pure,
except `SystemRowContent` (main-actor, observable, fetches what a system row names) and `MessageLinks` (a
thread-safe cache of linked text).

Nothing here reaches the network or the disk, except `SystemRowContent` through the repositories it is handed,
`PickedMovie`'s import copy and `AttachmentDraft.deleteLocalFiles()`. Limits and numbers come from `lily/Config`.
Wire types keep the backend's key names, omit optionals instead of sending `null`, and tolerate a kind they do not
know.

The directory's contract is in parts. Each part is whole by itself (Interface, Invariants, Side Effects,
Verification); read the part of the files you touch.

| Part | Files | What it holds |
|---|---|---|
| [`EGM-Messages.md`](EGM-Messages.md) | `ChatMessage*`, `Message*` (but `MessageLinks`, `MessageMenuItems`, `MessageArrivalCurve`), `ReplyQuote`, `PinnedMessage`, `Poll*`, `BookingRef*`, `BookingEvent`, `PackRef*`, `PackEvent` | The wire: messages and their tolerant kinds, pages, send and read answers, the draft, quotes, pins, polls, the rows of sessions and packs |
| [`EGM-Room.md`](EGM-Room.md) | `ChatRoomState`, `PendingMessage`, `ChatTimeline`, `ChatRow`, `ChatDayLabel`, `SystemRow*`, `MessageLinks`, `MessageMenuItems`, `PinnedBarPosition`, `ReturnKeyPolicy`, `BubbleFill`, `ChatClearPrompt`, `ChatDestination`, `ConversationSelection` | The room cache's state (what a room's cache is known to hold), unsent messages, the timeline's rows, system rows, and the small rules of the chat screen |
| [`EGM-Attachments.md`](EGM-Attachments.md) | `Attachment*`, `Upload*`, `VideoExportStep`, `PickedMovie`, `MediaSource`, `FileCardInfo`, `Gallery*`, `AspectRatio` | Attachments on the wire and as drafts, caps and the upload policy, the gallery's layout, file cards |
| [`EGM-Transcript.md`](EGM-Transcript.md) | `TranscriptScrollPolicy*`, `TranscriptArrivals`, `ArrivalMotion`, `MessageArrivalCurve`, `RowClock`, `ComposerSlack`, `Viewer*`, `MovingPicture` | The transcript's scroll rules, the arrival clock of a row, and the attachment viewer's geometry and motion |
