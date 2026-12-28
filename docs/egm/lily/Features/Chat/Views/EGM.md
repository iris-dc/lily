# Chat: Views

Source: `lily/Features/Chat/Views/`

The chat's screens: the Chats root (a list on a compact width, a split view on a regular one), a room (`ChatView`)
with its transcript, pinned bar and composer, the bubbles, polls and the cards of sessions and packs, the galleries
and file cards of attachments, and the full-screen attachment viewer.

The views decide nothing about a room: `ChatViewModel` and the pure rules of `lily/Features/Chat/Models` decide
(`TranscriptScrollPolicy`, `ChatTimeline`, `MessageMenuItems`, `ViewerGeometry`, `ViewerMotion`), and the views
draw. No view calls a repository. Bubbles and cards are plain fills, never glass. No `ProgressView` stands
anywhere. A row arrives on a clock, never through an insertion transition. Motion that is not the reader's own drag
reads `\.motion`.

The directory's contract is in parts. Each part is whole by itself (Interface, Invariants, Side Effects,
Verification); read the part of the files you touch.

| Part | Files | What it holds |
|---|---|---|
| [`EGM-Screens.md`](EGM-Screens.md) | `ChatView`, `ChatsView`, `ChatsSplitView`, `ConversationList`, `ChatDestinations`, `ChatClearMenuItem`, `PinnedBar`, `MessageComposer`, `ReplyPreviewBar`, `AttachmentMenuButton`, `AttachmentStrip`, `PollComposerSheet` | The Chats root, a room's screen and where it is pushed, clearing a chat, the pinned bar, the composer and what it presents |
| [`EGM-Transcript.md`](EGM-Transcript.md) | `ChatTranscript*`, `ChatRowView`, `DaySeparator`, `SystemMessageRow`, `MessageArrival`, `RowReveal`, `RunTimeLine`, `ArrivalTracker`, `ScrollTracker`, `ComposerSlackSpace`, `TranscriptWidth` | The scrolling list: how the scroll policy's actions are applied, how a row arrives and leaves, what the transcript presents and logs |
| [`EGM-Bubbles.md`](EGM-Bubbles.md) | `MessageBubble`, `PendingMessageBubble`, `Bubble*`, `QuoteBlock`, `MessageContextMenu`, `MessageLinkOpening`, `Poll*` (but `PollComposerSheet`), `Booking*`, `Pack*` | Bubbles, quotes, the long-press menu, polls and their voters, the cards of sessions and packs |
| [`EGM-Attachments.md`](EGM-Attachments.md) | `Attachment*` (but `AttachmentMenuButton`, `AttachmentStrip`), `ImageAttachmentView`, `VideoAttachmentView`, `FileAttachmentCard`, `QuickLookPreview`, `ImageViewerPage`, `VideoPlayerPage`, `Viewer*` | Galleries, tiles and file cards, and the attachment viewer: two hierarchies drawing one picture |
