# Chat: Views, the screens and the composer

Source: `lily/Features/Chat/Views/` (`ChatView.swift`, `ChatsView.swift`, `ChatsSplitView.swift`,
`ConversationList.swift`, `ChatDestinations.swift`, `ChatClearMenuItem.swift`, `PinnedBar.swift`,
`MessageComposer.swift`, `ReplyPreviewBar.swift`, `AttachmentMenuButton.swift`, `AttachmentStrip.swift`,
`PollComposerSheet.swift`). One part of the directory's contract; the index is [`EGM.md`](EGM.md).

The Chats root on both widths, the list of conversations, a room's screen and how it is pushed in place, the
clearing of a chat, the pinned bar, and the composer with its attachment menu, strip and poll sheet.

A guest is asked to sign in and nothing is requested for them. The list never polls: it loads once per caller and
group change. A room opened from another screen is pushed on that screen's stack, never on the Chats tab. Clearing
is the list's: the room itself offers no menu for it.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

- `ChatsView`: the Chats root on a compact width
  [`lily/Features/Chat/Views/ChatsView.swift:ChatsView`].
- `View.conversationDestinations(dependencies:)`, `View.conversationLoads(dependencies:)`: the destinations and the
  loads of a Chats stack, shared by both roots [`lily/Features/Chat/Views/ChatsView.swift:conversationDestinations(dependencies:)`].
- `ChatsSplitView`: the Chats tab on a regular width, the list beside the selected conversation
  [`lily/Features/Chat/Views/ChatsSplitView.swift:ChatsSplitView`].
- `ConversationList`: the inbox row and the rooms; the container says what a tap does and which row is selected;
  `roomsState(of:)` is the list's state [`lily/Features/Chat/Views/ConversationList.swift:ConversationList`].
- `ChatView`: one room: the transcript, the composer pinned to the bottom, the title and the info button
  [`lily/Features/Chat/Views/ChatView.swift:ChatView`].
- `View.chatDestination(item:dependencies:)`: pushes a room's chat on the stack the opener stands on
  [`lily/Features/Chat/Views/ChatDestinations.swift:chatDestination(item:dependencies:)`].
- `ChatClearMenuItem`, `View.chatClearConfirmation(for:onConfirm:)`: the one destructive item of a Chats row and its
  confirmation [`lily/Features/Chat/Views/ChatClearMenuItem.swift:ChatClearMenuItem`].
- `PinnedBar`: the bar of pinned messages at the top of a chat
  [`lily/Features/Chat/Views/PinnedBar.swift:PinnedBar`].
- `MessageComposer`: the field and the send button, with the "+" menu, the reply preview and the strip
  [`lily/Features/Chat/Views/MessageComposer.swift:MessageComposer`].
- `ReplyPreviewBar`: what the composer shows while the draft answers a message
  [`lily/Features/Chat/Views/ReplyPreviewBar.swift:ReplyPreviewBar`].
- `AttachmentMenuButton`: the "+" menu (Photo library, Camera, File, Poll)
  [`lily/Features/Chat/Views/AttachmentMenuButton.swift:AttachmentMenuButton`].
- `AttachmentStrip`, `AttachmentDraftTile`, `ProgressRing`: the picked items above the field, one tile, and the ring
  of a transfer [`lily/Features/Chat/Views/AttachmentStrip.swift:AttachmentStrip`].
- `PollComposerSheet`: "New poll" [`lily/Features/Chat/Views/PollComposerSheet.swift:PollComposerSheet`].

## Invariants

### The Chats root

- A guest sees the sign-in prompt and no request goes out for them; the loads run again for whoever signs in
  [`lily/Features/Chat/Views/ChatsView.swift:ChatsView.body`].
- The loads run once per caller and group-changes version: the session's `restore()` first, then Mine and the inbox
  if stale, then the warm-up of the top rooms [`lily/Features/Chat/Views/ChatsView.swift:conversationLoads(dependencies:)`].
- Both roots register the same destinations: the group screens, the inbox, and the stack's one `SportEvent`
  destination [`lily/Features/Chat/Views/ChatsView.swift:conversationDestinations(dependencies:)`].
- On a regular width the detail is the one `NavigationStack` bound to `AppNavigation.chatPath`, with
  `pushesByValue(onto:)` on it [`lily/Features/Chat/Views/ChatsSplitView.swift:ChatsSplitView.body`].
- The profile's corner button belongs to the sidebar column; the detail column has none
  [`lily/Features/Chat/Views/ChatsSplitView.swift:ChatsSplitView.body`].
- The detail's room is looked up in `MyGroupsStore.heldRoom(id:)` when drawn and re-created per room (`.id`), so the
  chat's appear and cancel run for each [`lily/Features/Chat/Views/ChatsSplitView.swift:ConversationDetail.body`].
- A selection that became unavailable is cleared, checked from the first frame, so a room the caller lost
  does not come back into the detail when Mine lists it again
  [`lily/Features/Chat/Views/ChatsSplitView.swift:ChatsSplitView.selectionIsAvailable`].

### The list

- The inbox row is pinned first, then the rooms as Mine orders them; pull-to-refresh reloads Mine and the inbox
  [`lily/Features/Chat/Views/ConversationList.swift:ConversationList.body`].
- The rooms' state is `ListState` over all of Mine: rooms kept from the last run show from the first frame, a first
  load over nothing is `LoadingSpace`, a failure is one line, and an empty list needs no words
  [`lily/Features/Chat/Views/ConversationList.swift:ConversationList.roomsState(of:)`].
- A long press offers Clear chat or Delete chat only to a caller who may chat (`GroupAccess.canChat`)
  [`lily/Features/Chat/Views/ConversationList.swift:ConversationList.rowMenu(for:)`].
- The clear asks first, in an alert in the middle of the screen (never a confirmation dialog), worded by
  `ChatClearPrompt`; the alert hangs off a helper tinted white, so Cancel reads white and the destructive button red
  [`lily/Features/Chat/Views/ChatClearMenuItem.swift:ChatClearConfirmation`].
- A confirmed clear runs `ChatHistoryClearer.clear` in a task; the row waits for no answer
  [`lily/Features/Chat/Views/ConversationList.swift:ConversationList.body`].

### A room

- The room hides the tab bar on compact and pins its composer with `pinnedBottomBar`
  [`lily/Features/Chat/Views/ChatView.swift:ChatView.body`].
- The composer fades with the viewer's move (`ViewerGeometry.chromeOpacity`), and `ViewerStage` lies over the
  transcript under the composer [`lily/Features/Chat/Views/ChatView.swift:ChatView.body`].
- `appear()` runs from the screen's task, `cancel()` when it disappears, and the scene's background and return are
  told to the view model [`lily/Features/Chat/Views/ChatView.swift:ChatView.body`].
- The screen dismisses itself when the view model says the room is gone
  [`lily/Features/Chat/Views/ChatView.swift:ChatView.body`].
- A change of `landedBubbleIDs` retires the failed bubbles a catch-up brought the messages of
  [`lily/Features/Chat/Views/ChatView.swift:ChatView.body`].
- The info button leads to the other person's profile, the tournament, the event or the group's info, each with the
  `.fromChat` context where it has one, under one identifier
  [`lily/Features/Chat/Views/ChatView.swift:ChatView.infoButton`].
- The placeholder stands only over an empty transcript whose history is not awaited: Try again after a failed load,
  else the empty state [`lily/Features/Chat/Views/ChatView.swift:ChatView.placeholder`].

### A chat pushed in place

- With a stack push at hand (`\.stackPush`), the room goes onto the opener's path as a `ChatDestination` and the item
  is cleared at once; the chat's own value links then resolve on that stack
  [`lily/Features/Chat/Views/ChatDestinations.swift:InPlaceChatPush.body(content:)`].
- Without one, the room is pushed by the item binding; the chat registers its tab-bar hide under the presenter's
  token and the cleared item releases it [`lily/Features/Chat/Views/ChatDestinations.swift:ItemChatPush.body(content:)`].

### The pinned bar

- The stripe has one segment per pin, at most `pinStripeMaxSegments`, the shown one lit; its height scales with the
  type [`lily/Features/Chat/Views/PinnedBar.swift:PinnedBar.stripe`].
- The unpin button stands only while `canUnpin`; the bar is on glass and its identifier is on the tap area alone
  [`lily/Features/Chat/Views/PinnedBar.swift:PinnedBar.body`].

### The composer

- The "+" stands only while the backend takes attachments or the chat takes polls
  [`lily/Features/Chat/Views/MessageComposer.swift:MessageComposer.body`].
- Send is disabled while `!canSend`; a send that can go tells `ComposerGiveBack.draftSent()` before it starts
  [`lily/Features/Chat/Views/MessageComposer.swift:MessageComposer.send()`].
- The composer reports its height and whether it is at rest to `ComposerGiveBack`
  [`lily/Features/Chat/Views/MessageComposer.swift:MessageComposer.isAtRest`].
- The caption under the field is the cooldown's countdown, else the characters left; the cooldown wins
  [`lily/Features/Chat/Views/MessageComposer.swift:MessageComposer.caption(tick:)`].
- A hardware Return follows `ReturnKeyPolicy`: a newline is left to the field, a send and a swallowed Return are
  handled [`lily/Features/Chat/Views/MessageComposer.swift:MessageComposer.handleReturn(modifiers:)`].
- A reply target focuses the field
  [`lily/Features/Chat/Views/MessageComposer.swift:MessageComposer.body`].
- The reply preview and the strip are containers (`.contain` before the identifier), so their buttons keep their own
  identifiers [`lily/Features/Chat/Views/ReplyPreviewBar.swift:ReplyPreviewBar.body`].
- The attachment items are disabled once the message is full and left out while the backend takes none; Camera shows
  only with a camera or in a run without pickers [`lily/Features/Chat/Views/AttachmentMenuButton.swift:AttachmentMenuButton.body`].
- In a run without pickers each item adds its bundled fixture at once
  [`lily/Features/Chat/Views/AttachmentMenuButton.swift:AttachmentMenuButton.pickPhotos()`].
- The photo picker takes at most the remaining slots, and its selection is taken once and cleared
  [`lily/Features/Chat/Views/AttachmentMenuButton.swift:AttachmentMenuButton.takePickedItems()`].
- A strip tile shows its upload ring, a failed glyph that retries on tap, and an X that removes it
  [`lily/Features/Chat/Views/AttachmentStrip.swift:AttachmentDraftTile.stateOverlay`].
- The poll sheet sends only a valid `PollDraft`, closes on Send, and offers a remove button only past the minimum
  number of options [`lily/Features/Chat/Views/PollComposerSheet.swift:PollComposerSheet.send()`].
- Removing an option hands its focus to the field before it, so the keyboard stays
  [`lily/Features/Chat/Views/PollComposerSheet.swift:PollComposerSheet.remove(_:at:)`].

## Side Effects

- Loads: `SessionController.restore()`, `MyGroupsStore.loadIfStale()` and `reload()`, `InboxStore.loadIfStale()` and
  `reload()`, `AppDependencies.preloadTopRooms()` [`lily/Features/Chat/Views/ChatsView.swift:conversationLoads(dependencies:)`].
- Navigation: `AppNavigation.openInbox()`, `open(chat:)`, `selectedConversation`, `chatPath`; value links for the
  info button; `\.stackPush` for a chat pushed in place [`lily/Features/Chat/Views/ChatsSplitView.swift:ChatsSplitView.body`].
- Writes through `ChatViewModel` (`appear`, `cancel`, `send`, `sendPoll`, `loadHistory`, `retireLandedBubbles`) and
  `ChatHistoryClearer.clear` [`lily/Features/Chat/Views/ChatView.swift:ChatView.body`].
- Presentations: the composer's poll sheet, the system photo picker, the camera cover and the files importer
  [`lily/Features/Chat/Views/AttachmentMenuButton.swift:AttachmentMenuButton.body`].
- An event edited on a pushed detail records `eventChanges.recordChange()`
  [`lily/Features/Chat/Views/ChatsView.swift:conversationDestinations(dependencies:)`].
- The views log nothing; errors reach the root's popup through the view model and the clearer.

## Verification

Unit tests (`lilyTests/`): `Chat/ConversationListStateTests.swift`, `Chat/ComposerGiveBackTests.swift`,
`Chat/ReturnKeyPolicyTests.swift`, `Chat/PinnedBarPositionTests.swift`, `Chat/ChatClearPromptTests.swift`,
`Chat/ConversationSelectionTests.swift`, `Chat/ProgressRingInkTests.swift`, `UI/TabBarHidingTests.swift`.

UI tests (`lilyUITests/`): `LilyChatTests.swift`, `LilyChatTests+Composer.swift`, `LilyChatTests+Rows.swift`,
`LilyChatTests+TabBar.swift`, `LilyChatTests+Inbox.swift`, `LilyChatTests+Polls.swift`,
`LilyChatTests+Attachments.swift`, `LilyGroupsTests+InPlaceChat.swift`, `LilyGroupChatTests.swift`,
`LilyIPadTests.swift`.

Every change here is checked as rendered on a simulator, by screenshot.
