# Chat: Views, bubbles, polls and cards

Source: `lily/Features/Chat/Views/` (`MessageBubble.swift`, `PendingMessageBubble.swift`, `BubbleContent.swift`,
`BubbleInk.swift`, `QuoteBlock.swift`, `MessageContextMenu.swift`, `MessageLinkOpening.swift`, `PollBubble.swift`,
`PollOptionPill.swift`, `PollVotersSheet.swift`, `BookingRowView.swift`, `BookingRequestCard.swift`,
`BookingUpdateCard.swift`, `BookingCardSurface.swift`, `PackRowView.swift`, `PackUpdateCard.swift`). One part of the
directory's contract; the index is [`EGM.md`](EGM.md).

What stands in a row of the transcript: a member's bubble and the caller's unsent one, the quote and the words
inside, the long-press menu, a poll with its pills and voters, and the cards of a session's and a pack's rows.

Bubbles and cards are plain fills, never glass: a chat scrolls dozens at once. A stored bubble and the unsent one
it replaces share one layout, so a confirmation moves nothing. Every state of a poll has one height. The accent
colours marks, never text below the headline size.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### Bubbles

- `MessageBubble`: one member's message; taps go up through `onTapQuote`, `onTapAttachment`, `onOpenFile`,
  `onFileFailure`, `onVote`, `onShowVoters` [`lily/Features/Chat/Views/MessageBubble.swift:MessageBubble`].
- `PendingMessageBubble`: the caller's message before the backend confirmed it, or failed with its hint and menu
  [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble`].
- `BubbleContent`: the quote, the attachments and the words of a bubble; `View.bubbleFill(own:)`,
  `View.bubbleRow(side:)`, `MessageTimestamp` [`lily/Features/Chat/Views/BubbleContent.swift:BubbleContent`].
- `BubbleInk`: the colours inside a bubble by whose it is (`primary`, `accent`, `secondary`, `background`)
  [`lily/Features/Chat/Views/BubbleInk.swift:BubbleInk`].
- `QuoteBlock`, `QuoteBar`, `QuoteStack`: the quoted original, its bar, and the layout that lets a reply hug its
  words [`lily/Features/Chat/Views/QuoteBlock.swift:QuoteBlock`].
- `MessageContextMenu`: the long-press menu of a bubble
  [`lily/Features/Chat/Views/MessageContextMenu.swift:MessageContextMenu`].
- `View.messageLinkOpening(_:)`: the links in a transcript's messages open where the opener says
  [`lily/Features/Chat/Views/MessageLinkOpening.swift:messageLinkOpening(_:)`].

### Polls

- `PollBubble`: a poll in its bubble [`lily/Features/Chat/Views/PollBubble.swift:PollBubble`].
- `PollOptionPill`: one option as a pill [`lily/Features/Chat/Views/PollOptionPill.swift:PollOptionPill`].
- `PollVotersSheet`: who voted for what in a public poll
  [`lily/Features/Chat/Views/PollVotersSheet.swift:PollVotersSheet`].

### Cards of sessions and packs

- `BookingRowView`: a session's row as a request card, an update card or the plain line
  [`lily/Features/Chat/Views/BookingRowView.swift:BookingRowView`].
- `BookingRequestCard`, `BookingUpdateCard`, `BookingUpdateControls`: the two cards and the way-there and calendar
  controls [`lily/Features/Chat/Views/BookingUpdateCard.swift:BookingUpdateCard`;
  `lily/Features/Chat/Views/BookingRequestCard.swift:BookingRequestCard`].
- `BookingCardSurface`, `BookingCardHead`, `BookingCardSentence`: the surface every coaching card stands on, the
  lines a booking card begins with, and a sentence with the person and the offer in bold (also the inbox's)
  [`lily/Features/Chat/Views/BookingCardSurface.swift:BookingCardSurface`].
- `PackRowView`, `PackUpdateCard`: a pack's row as a card or the plain line
  [`lily/Features/Chat/Views/PackRowView.swift:PackRowView`; `lily/Features/Chat/Views/PackUpdateCard.swift:PackUpdateCard`].

## Invariants

### Bubbles

- The caller's bubble is trailing in the accent; another member's is leading on the surface, with the avatar and the
  name on the first bubble of a run and the time under the last
  [`lily/Features/Chat/Views/MessageBubble.swift:MessageBubble.body`].
- The avatar and the name both open the sender's profile by a value link; the avatar is hidden from VoiceOver
  because the name speaks for both [`lily/Features/Chat/Views/MessageBubble.swift:MessageBubble.avatarColumn`].
- A deleted sender shows the tombstone's glyph and localized name and opens nothing
  [`lily/Features/Chat/Views/MessageBubble.swift:MessageBubble.senderDeleted`].
- A deleted message draws its placeholder in italics; a poll draws `PollBubble`; anything else `BubbleContent`
  [`lily/Features/Chat/Views/MessageBubble.swift:MessageBubble.bubble`].
- A bubble is an accessibility container identified as its row is: the caller's own by its client id when the
  message has one, so it keeps its identity across the swap from unsent to stored, and anybody else's (and one
  of the caller's without a client id) by the server id, since two senders may use one client id
  [`lily/Features/Chat/Views/MessageBubble.swift:MessageBubble.identifier`].
- A row takes at most `bubbleMaxWidthFraction` of the transcript's width and hugs its side. Lifted under its
  context menu it keeps its whole rectangle (`contentShape(.contextMenuPreview, .rect)`, 2026-12-27): the system's
  rounded preview cut what stands in a corner of the row, the full stop of a failed bubble's hint
  [`lily/Features/Chat/Views/BubbleContent.swift:bubbleRow(side:)`].
- Pictures and videos alone are the bubble itself (no fill, no padding, the bubble's radius); with words, a quote or
  a file card they sit on the fill at the quote's radius (`BubbleFill.standsAlone`)
  [`lily/Features/Chat/Views/BubbleContent.swift:BubbleContent.isMediaOnly`].
- A link in a bubble is underlined in the bubble's own ink, never the accent
  [`lily/Features/Chat/Views/BubbleContent.swift:BubbleContent.body`].
- Every part of a bubble reads its colours from `BubbleInk`, never by `own` itself; captions on the accent use
  white at `secondaryOnAccent` [`lily/Features/Chat/Views/BubbleInk.swift:BubbleInk.secondary`].
- `QuoteStack` lays the quote and the words out at the wider of the two, each measured within the width offered, so
  a short reply under a short quote stays narrow [`lily/Features/Chat/Views/QuoteBlock.swift:QuoteStack.contentWidth(fitting:_:)`].
- A quote is one accessibility element (`message-quote-<id>`) whose label is the name and the text; it reads
  "Message deleted" once this device knows the original is gone
  [`lily/Features/Chat/Views/QuoteBlock.swift:QuoteBlock.text`].

### The unsent bubble

- An unsent bubble is drawn as the stored one will be: the same content, the time under the last of a run from the
  first frame [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble.body`].
- A failed bubble shows the glyph and its hint in place of the time; a tap on the bubble or the glyph retries only
  while `canRetry`, and it carries the button trait only then
  [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble.bubble`].
- A context menu is attached only to a failed bubble (Retry while `canRetry`, Copy with words, Delete) and to one
  whose files go up again (Stop, Delete) [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble.failedMenu`].
- Delete discards the bubble inside `withAnimation(.messageArrival(motion))`, so the removal plays, and is cut under
  Reduce Motion [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble.deleteButton`].
- Its attachments are drawn from their files on the device (`DraftGallery` over `shownAttachments`)
  [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble.bubble`].

### The menu

- The menu draws what `MessageMenuItems` decided, in its order; Block goes up to the transcript, which presents
  the confirmation. The menu has no report of a message [`lily/Features/Chat/Views/MessageContextMenu.swift:MessageContextMenu.body`].
- A vote is taken back from the menu, never from the poll's pills
  [`lily/Features/Chat/Views/MessageContextMenu.swift:MessageContextMenu.body`].
- A link the opener takes is `.handled`; any other goes to the system
  [`lily/Features/Chat/Views/MessageLinkOpening.swift:messageLinkOpening(_:)`].

### Polls

- Before the caller voted a tap on a pill votes; with several answers it ticks the pill and Vote sends the ticks in
  the options' order [`lily/Features/Chat/Views/PollBubble.swift:PollBubble.choose(_:)`].
- Once the caller voted the pills are disabled but keep their look: they are results, not greyed-out controls
  [`lily/Features/Chat/Views/PollOptionPill.swift:PollPillButtonStyle`].
- View votes stands only on a public poll the caller voted in; Vote only on a multiple-answer poll they did not
  [`lily/Features/Chat/Views/PollBubble.swift:PollBubble.footerAction`].
- The footer and each pill have one height in every state; the share's column is reserved before it shows and
  scales with the type [`lily/Features/Chat/Views/PollOptionPill.swift:PollOptionPill.shareWidth`].
- The voters' count rolls its digits above one voter and crossfades to and from "No votes yet"
  [`lily/Features/Chat/Views/PollBubble.swift:PollBubble.footer`].
- The ticks are cleared when the caller's votes change
  [`lily/Features/Chat/Views/PollBubble.swift:PollBubble.body`].
- The voters sheet stands whole from the first frame: a section per option and a blank row per counted vote
  (`voterSlots(in:)`), on which the voters fade in; nothing is rebuilt when they load
  [`lily/Features/Chat/Views/PollVotersSheet.swift:PollVotersSheet.rows(_:)`].
- A failed voters load closes the sheet; the sheet mounts the popup itself
  [`lily/Features/Chat/Views/PollVotersSheet.swift:PollVotersSheet.load()`].

### Cards of sessions and packs

- A request is its card; an update this build can name is its card; an update it cannot name is the plain centred
  line, which still opens the session [`lily/Features/Chat/Views/BookingRowView.swift:BookingRowView.content`].
- A card's tap opens the session's page over the pane of the side `BookingSideReader` answers, through the booking
  notices' opener [`lily/Features/Chat/Views/BookingRowView.swift:BookingRowView.open()`].
- The whole card is one button (`OpenableCard`) read by VoiceOver as one element ending in where the tap leads; its
  controls stand over it as buttons of their own, so a tap on one is never the card's
  [`lily/Features/Chat/Views/BookingCardSurface.swift:BookingCardSurface.body`].
- A card keeps to the readable column in a transcript wider than one
  [`lily/Features/Chat/Views/BookingCardSurface.swift:BookingCardSurface.body`].
- The way there and the calendar stand only on a row that settles the session, while the session has not ended
  (`wayThere(at:)`) and no later row called it off or moved it (`supersede`)
  [`lily/Features/Chat/Views/BookingUpdateCard.swift:BookingUpdateCard.body`].
- Whether a row is overridden is read from the room only for a row that settles the session, so no other row is
  redrawn when a message lands [`lily/Features/Chat/Views/BookingRowView.swift:BookingRowView.isSuperseded`].
- The row is drawn again as each minute starts, so a confirmed card's controls leave when its session ends
  [`lily/Features/Chat/Views/BookingRowView.swift:BookingRowView.body`].
- The calendar control raises the system's editor filled in from the row (`calendarDraft(with:)`), the row's one
  sheet [`lily/Features/Chat/Views/BookingRowView.swift:BookingRowView.body`].
- A card's sentence sets the person and the offer in bold wherever a language puts them; a proposed time that came
  to nothing reads in `.secondary` [`lily/Features/Chat/Views/BookingUpdateCard.swift:BookingUpdateCard.sentence`].
- A pack's card stands only for an update this build can name (`leadsToItsPane`) and lands on the pane of
  `PackRef.side(of:)`; any other is the plain line with no tap
  [`lily/Features/Chat/Views/PackRowView.swift:PackRowView.body`].

## Side Effects

- Through `ChatViewModel`: `retry`, `discard`, `stopUploadingAgain`, `copyWords(of:)`, `startReply(to:)`, `copy`,
  `pin`, `unpin`, `retractVote(in:)`, `delete`, `voters(of:)`, `quoteIsDeleted`
  [`lily/Features/Chat/Views/MessageContextMenu.swift:MessageContextMenu.body`].
- Navigation: value links to `UserProfileDestination`; `bookingNotices.openCard(for:bookingID:)` and
  `packNotices.openCard(of:readBy:)` leave for the Coaches tab
  [`lily/Features/Chat/Views/PackRowView.swift:PackRowView.open()`].
- System: Maps for the way there (`openInMaps()`); the system's calendar editor in a sheet
  [`lily/Features/Chat/Views/BookingUpdateCard.swift:BookingUpdateCard.body`].
- Memory: linked text is read through `MessageLinks.shared`
  [`lily/Features/Chat/Views/BubbleContent.swift:BubbleContent.body`].
- The views log nothing.

## Verification

Unit tests (`lilyTests/Chat/`): `BubbleFillTests.swift`, `PendingBubbleHintInkTests.swift`, `MessageMenuItemsTests.swift`,
`MessageLinksTests.swift`, `MessageLinkOpenerTests.swift`, `PollTests.swift`, `PollOptionDisplayTests.swift`,
`ChatViewModelPollTests.swift`, `ChatViewModelVotersRetryTests.swift`, `BookingRequestRowTests.swift`,
`BookingUpdateRowTests.swift`, `BookingUpdateCardTests.swift`, `BookingSessionChangeRowTests.swift`,
`BookingSideReaderTests.swift`, `PackUpdateRowTests.swift`, `PackUpdateCardTests.swift`.

UI tests (`lilyUITests/`): `LilyChatBubbleTests.swift`, `LilyChatTests.swift`, `LilyChatTests+Polls.swift`,
`LilyChatTests+DeletedQuote.swift`, `LilyChatTests+Links.swift`, `LilyCoachSessionsTests+ChatCards.swift`,
`LilyCoachingTests+ChatCards.swift`, `LilyCoachingTests+PackCards.swift`, `LilyCoachBookingTests+PackCards.swift`.

Every change here is checked as rendered on a simulator, by screenshot.
