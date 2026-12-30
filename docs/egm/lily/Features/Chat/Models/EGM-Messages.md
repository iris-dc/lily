# Chat: Models, the wire

Source: `lily/Features/Chat/Models/` (`ChatMessage.swift`, `ChatMessage+BookingSide.swift`, `MessageKind.swift`,
`MessagePage.swift`, `MessageDraft.swift`, `MessageSendOutcome.swift`, `ReplyQuote.swift`, `PinnedMessage.swift`,
`Poll.swift`, `PollOptionDisplay.swift`, `BookingRef.swift`, `BookingRef+Update.swift`, `BookingEvent.swift`,
`PackRef.swift`, `PackRef+Update.swift`, `PackEvent.swift`). One part of the directory's contract; the index is
[`EGM.md`](EGM.md).

The messages, pages, answers and bodies of the chat routes as the backend sends and takes them, the composer's
draft, and what the cards of a session's and a pack's rows say. Every type is `nonisolated` and pure.

A wire type must never fail a whole page for a value it does not know: kinds and events are `WireNamedKind`s with
`unknown(String)`, and keys that arrived after the first rooms shipped are read as absent. A body never sends
`null`. Ids are server ULIDs: their string order is their time order, and every store compares them as strings.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### Messages and pages

- `ChatMessage`: the backend's `Message`; `isSystem`, `isLiveMemberMessage`, `isSent(by:)`, `rowID(isOwn:)`,
  `shownSenderName`, `hasAttachments`, `media`, `replacingPoll(_:)`, `withholdingQuotedWords()`, `markingDeleted()`
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage`].
- `MessageKind`: what a row is, with `known`, `wireName`, `isWrittenByMember`, `isTournamentNote`, `isBookingNote`,
  `isPackNote`, `isCoachingNote` [`lily/Features/Chat/Models/MessageKind.swift:MessageKind`].
- `MessagePage`: one page of a room's history, ascending by id, with the room's epoch, pins, poll revision and, on
  an `after` page, the deletes it names [`lily/Features/Chat/Models/MessagePage.swift:MessagePage`].
- `SentMessage` (with `movedReadMarker`), `ReadMarker`, `ClearedHistory`: the answers of a send, a read marker and a
  clear [`lily/Features/Chat/Models/MessagePage.swift:SentMessage`].
- `SendMessagePayload`, `ReadMarkerPayload`: the bodies of a send and a read marker
  [`lily/Features/Chat/Models/MessagePage.swift:SendMessagePayload`].
- `MessageDraft`: what the composer holds; `issues`, `isValid`, `remaining`, `showsCounter`, `uploadedRefs`,
  `payload`, `trimmedText` [`lily/Features/Chat/Models/MessageDraft.swift:MessageDraft`].
- `MessageSendOutcome`: how a send from a screen that is not the room's chat ended (`sent`, `failed`, `dropped`)
  [`lily/Features/Chat/Models/MessageSendOutcome.swift:MessageSendOutcome`].

### Quotes, pins and polls

- `ReplyQuote`: the compact quote a reply or a pin's note carries; `init(quoting:senderName:)`, `displayText`,
  `placeholder`, `isDeleted`, `withoutWords()` [`lily/Features/Chat/Models/ReplyQuote.swift:ReplyQuote`].
- `PinnedMessage` (with `quote` and `init(quote:pinnedAt:)`), `PinList`: a pin as every page lists it, and the
  answer of a pin or an unpin [`lily/Features/Chat/Models/PinnedMessage.swift:PinnedMessage`].
- `Poll`, `Poll.Option`: a poll as answered; `hasVoted`, `share(of:)`, `voting(_:)`, `Option.voterSlots(in:)`
  [`lily/Features/Chat/Models/Poll.swift:Poll`].
- `PollDraft`: a poll being written; `filledOptions`, `canAddOption`, `isValid`, `payload`, `preview`
  [`lily/Features/Chat/Models/Poll.swift:PollDraft`].
- `PollPayload`, `VotePayload`, `VoteResult`, `PollState`, `PollStates`, `PollVoters`: the bodies and answers of the
  poll routes [`lily/Features/Chat/Models/Poll.swift:PollVoters`].
- `PollOptionDisplay`: how one option is drawn (`isMarked`, `showsShare`, `share`)
  [`lily/Features/Chat/Models/PollOptionDisplay.swift:PollOptionDisplay`].

### Rows of sessions and packs

- `BookingRef`: the `booking` a session's row carries; `endsAt`, `proposedTime`, `place`
  [`lily/Features/Chat/Models/BookingRef.swift:BookingRef`].
- `BookingRef` as a card: `updateTitle`, `updateSentence(isOwn:person:offer:)`, `updateSentence(isOwn:sender:)`,
  `keepsTheSessionAsItWas`, `cardTime`, `timeLine(now:format:)`, `replacedTimeLine(format:)`, `placeLine`,
  `wayThere(at:)`, `calendarDraft(with:in:)` [`lily/Features/Chat/Models/BookingRef+Update.swift:updateSentence(isOwn:person:offer:)`].
- `BookingEvent`: what became of a booking, with `known`, `wireName`, `settlesTheSession`, `title`
  [`lily/Features/Chat/Models/BookingEvent.swift:BookingEvent`].
- `PackRef`: the `pack` a pack's row carries; `side(of:)`, and as a card `updateTitle`, `leadsToItsPane`,
  `offerLine`, `termsLine` [`lily/Features/Chat/Models/PackRef.swift:PackRef`;
  `lily/Features/Chat/Models/PackRef+Update.swift:leadsToItsPane`].
- `PackEvent`: what became of a pack, with `known`, `wireName`, `title`
  [`lily/Features/Chat/Models/PackEvent.swift:PackEvent`].
- `ChatMessage.bookingActor`, `isUnprompted`, `bookingSide(of:)`: which side posted a booking's row and which side a
  reader is on [`lily/Features/Chat/Models/ChatMessage+BookingSide.swift:bookingActor`].
- `Sequence<ChatMessage>.bookingSide(of:reading:)`, `supersede(_:)`: the same with the conversation's other rows to
  go by [`lily/Features/Chat/Models/ChatMessage+BookingSide.swift:bookingSide(of:reading:)`].

## Invariants

### Decoding and tolerant kinds

- `ChatMessage` decodes key for key with missing `attachments` read as none; every other optional may be absent
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.init(from:)`].
- `MessageKind`, `BookingEvent`, `PackEvent` are `WireNamedKind`s: a name this build does not know decodes as
  `.unknown(name)` and goes back out unchanged; `known` never holds it
  [`lily/Features/Chat/Models/MessageKind.swift:MessageKind.unknown`;
  `lily/Core/Networking/Models/WireNamedKind.swift:WireNamedKind`].
- An unknown `MessageKind` is no member's message (`isWrittenByMember` false), so it counts as a system note, which
  the timeline leaves out [`lily/Features/Chat/Models/MessageKind.swift:MessageKind.isWrittenByMember`].
- Only `text` and `poll` are written by a member; the tournament notes are `tournamentStarted`, `matchResult`,
  `matchDisputed`, `tournamentCompleted`; the coaching notes are `bookingRequested`, `bookingUpdate`, `packUpdate`
  [`lily/Features/Chat/Models/MessageKind.swift:MessageKind.isCoachingNote`].
- `MessagePage` reads a missing `pollRevision` as 0, missing `pins` as none, missing `deletesTruncated` as false, and
  keeps a missing `deletedIds` as `nil` (a backend that names no deletes, or a page that is no `after` page)
  [`lily/Features/Chat/Models/MessagePage.swift:MessagePage.init(from:)`].
- `nextBefore` and `nextAfter` may name a message the caller cannot see, so a page that shows nothing new still
  advances [`lily/Features/Chat/Models/MessagePage.swift:MessagePage.nextAfter`].
- `SentMessage.movedReadMarker` is true only when `lastReadMessageId` is the stored message's id
  [`lily/Features/Chat/Models/MessagePage.swift:SentMessage.movedReadMarker`].
- `PackRef` counts on `packId` alone; every other key is read where the row brings it
  [`lily/Features/Chat/Models/PackRef.swift:PackRef`].
- `BookingRef` needs `bookingId`, `offerName`, `minutes` and `startsAt`; the event, the place, the side and the
  proposed time are optional [`lily/Features/Chat/Models/BookingRef.swift:BookingRef`].

### Messages

- `isSent(by:)` is false for a `nil` user id
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.isSent(by:)`].
- `rowID(isOwn:)` is what the transcript draws the message under: the caller's own under its client id (its
  message id when it carries none), anybody else's under its message id, since a client id is its sender's
  alone and two senders may use the same one
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.rowID(isOwn:)`].
- `deleted` marks the sender's account as gone and `isDeleted` this message's own deletion; a row names its sender
  through `shownSenderName` (`Tombstone.displayName`), never the stored placeholder
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.shownSenderName`].
- `markingDeleted()` is spelt out field by field: it drops the text, the quote, the attachments, the poll, the
  booking and the pack, and a field added later is dropped unless someone decides a tombstone keeps it
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.markingDeleted()`].
- `withholdingQuotedWords()` keeps whose message the quote names and its kind, and drops what it said; it changes
  nothing for a message without a quote or with one already marked deleted
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.withholdingQuotedWords()`].
- `media` lists the pictures and videos in the gallery's order; files are cards
  [`lily/Features/Chat/Models/ChatMessage.swift:ChatMessage.media`].

### The draft and the send's body

- `clientMessageID` is chosen once per composed message, lower-case, and sent with every attempt
  [`lily/Features/Chat/Models/MessageDraft.swift:MessageDraft.clientMessageID`].
- A draft with a poll is judged by the poll alone and sends nothing else: no text, quote or attachment
  [`lily/Features/Chat/Models/MessageDraft.swift:MessageDraft.payload`].
- Otherwise a draft is `.empty` without trimmed text and without an uploaded attachment, `.tooLong` over
  `messageMaxLength` (2000) UTF-16 units of the trimmed text, and `.attachmentsPending` while any attachment is not
  uploaded [`lily/Features/Chat/Models/MessageDraft.swift:MessageDraft.issues`; `lily/Config/AppConfig+Chat.swift:messageMaxLength`].
- The counter shows from `counterThreshold` (1800) units
  [`lily/Features/Chat/Models/MessageDraft.swift:MessageDraft.showsCounter`].
- The body omits `text` for a blank text, `replyToMessageId` without a quote, and `attachments` when none is
  uploaded [`lily/Features/Chat/Models/MessagePage.swift:SendMessagePayload`].

### Quotes and pins

- `ReplyQuote.init(quoting:senderName:)` is the one place a message becomes a quote: the excerpt is the text (a
  poll's question) cut to `replyExcerptLength` (120) wire units, and the attachment kind is the first attachment's
  [`lily/Features/Chat/Models/ReplyQuote.swift:ReplyQuote.init(quoting:senderName:)`; `lily/Config/AppConfig+Chat.swift:replyExcerptLength`].
- `displayText` is "Message deleted" for a deleted quote, the marked question for a poll, else the excerpt, else the
  placeholder of the attachment kind; an unknown attachment kind reads as a file
  [`lily/Features/Chat/Models/ReplyQuote.swift:ReplyQuote.displayText`].
- `withoutWords()` keeps the message id, the sender and the kind, and sets `deleted`
  [`lily/Features/Chat/Models/ReplyQuote.swift:ReplyQuote.withoutWords()`].
- A page lists pins oldest first; a `PinnedMessage` carries the quote snapshotted at the pin, so the bar shows it
  without the message being held [`lily/Features/Chat/Models/PinnedMessage.swift:PinnedMessage.quote`].

### Polls

- Option ids are the options' indices as strings; `totalVoters` counts people, so the votes of a multiple-answer
  poll add up to more [`lily/Features/Chat/Models/Poll.swift:Poll.totalVoters`].
- `share(of:)` is the option's votes over the voters, 0 while nobody voted
  [`lily/Features/Chat/Models/Poll.swift:Poll.share(of:)`].
- `voting(_:)` takes a vote off the caller's old picks, adds one to the new ones, counts the caller once among the
  voters, and never goes below zero; an empty choice takes the vote back
  [`lily/Features/Chat/Models/Poll.swift:Poll.voting(_:)`].
- `voterSlots(in:)` answers a blank per counted vote before the voters answer, and the answer's voters (none for an
  option it left out) after [`lily/Features/Chat/Models/Poll.swift:Poll.Option.voterSlots(in:)`].
- A `PollDraft` is valid with a non-blank question within `questionMaxLength` (255), between `minOptions` (2) and
  `maxOptions` (10) filled options, each within `optionMaxLength` (100) and all different
  [`lily/Features/Chat/Models/Poll.swift:PollDraft.isValid`; `lily/Config/AppConfig+Polls.swift:maxOptions`].
- A poll's payload carries trimmed texts and leaves blank options out; a new draft is anonymous with one answer
  [`lily/Features/Chat/Models/Poll.swift:PollDraft.payload`].
- Before the caller voted an option's ring follows `ticked` and no share shows; after, their picks are marked and
  every option shows its share [`lily/Features/Chat/Models/PollOptionDisplay.swift:PollOptionDisplay.init(_:in:ticked:)`].

### Rows of sessions and packs

- `settlesTheSession` is true for `approved` and `timeAccepted` alone; only such a row names where the two meet
  [`lily/Features/Chat/Models/BookingEvent.swift:BookingEvent.settlesTheSession`].
- `proposedTime` ends at the row's proposed end, else the session's length after the proposed start, never before
  its start; it is `nil` without a proposed start [`lily/Features/Chat/Models/BookingRef.swift:BookingRef.proposedTime`].
- `place` needs a non-blank name and both coordinates
  [`lily/Features/Chat/Models/BookingRef.swift:BookingRef.place`].
- `updateSentence` names who acted for a cancellation, a proposal, the notes, a lapse and a withdrawal (one wording
  for the reader who acted, another for the other side), says the session keeps its time for a proposal declined or
  taken back, and the offer alone otherwise [`lily/Features/Chat/Models/BookingRef+Update.swift:updateSentence(isOwn:person:offer:)`].
- `cardTime` is the proposed time on a proposal that names one, the session's own on every other row; such a
  proposal spells its date and adds "Instead of" the time it would replace
  [`lily/Features/Chat/Models/BookingRef+Update.swift:replacedTimeLine(format:)`].
- `placeLine` and `wayThere(at:)` answer only on a row that settles the session; the way there ends when the session
  at the row's time has ended [`lily/Features/Chat/Models/BookingRef+Update.swift:wayThere(at:)`].
- `calendarDraft` is `nil` without a place and keeps the event in the device's zone
  [`lily/Features/Chat/Models/BookingRef+Update.swift:calendarDraft(with:in:)`].
- A booking's or a pack's update this build cannot name has no title and draws as a plain line; a pack's then leads
  nowhere [`lily/Features/Chat/Models/PackRef+Update.swift:leadsToItsPane`].
- `PackRef.side(of:)` is the coach's exactly when the user is the pack's coach, the booker's otherwise (a guest, a
  row that names no coach) [`lily/Features/Chat/Models/PackRef.swift:PackRef.side(of:)`].
- `bookingActor` is the booker for a request, a lapse and a withdrawal, the coach for an approval, a decline and
  the notes, the named side for a cancellation, and `nil` for a row about a new time, an unknown update, a
  cancellation without a known side and a row that is no booking's
  [`lily/Features/Chat/Models/ChatMessage+BookingSide.swift:bookingActor`].
- `isUnprompted` is true for a lapse's row alone: nobody posted it, so it is news to both sides
  [`lily/Features/Chat/Models/ChatMessage+BookingSide.swift:isUnprompted`].
- A reader's side is the actor's for whoever posted the row and the other side for the other person; a row that
  does not say takes the side of any row of the same booking that does
  [`lily/Features/Chat/Models/ChatMessage+BookingSide.swift:bookingSide(of:reading:)`].
- A later `booking_update` of the same booking that cancelled it or accepted a new time overrides a confirmation,
  compared by id [`lily/Features/Chat/Models/ChatMessage+BookingSide.swift:supersede(_:)`].

## Side Effects

- None: no network, disk, log, navigation or store.
- Copy is read through `AppBranding` at the call (`displayText`, `placeholder`, the events' titles, the cards'
  sentences) [`lily/Features/Chat/Models/BookingEvent.swift:BookingEvent.title`].
- `MessageDraft.init` mints a UUID [`lily/Features/Chat/Models/MessageDraft.swift:MessageDraft.init(clientMessageID:)`].

## Verification

Unit tests (`lilyTests/Chat/`):

- Kinds and coding: `MessageKindTests.swift`, `ReplyQuoteCodingTests.swift`, `AttachmentCodingTests.swift`,
  `RemoteChatRepositoryTests.swift`, `TournamentSystemMessageTests.swift`.
- The draft: `MessageDraftTests.swift`, `MessageDraftAttachmentTests.swift`.
- Quotes and pins: `DeletedQuoteTests.swift`, `ChatViewModelReplyTests.swift`, `ChatViewModelPinTests.swift`.
- Polls: `PollTests.swift`, `PollOptionDisplayTests.swift`, `ChatRoomStatePollTests.swift`.
- Rows of sessions and packs: `BookingRequestRowTests.swift`, `BookingUpdateRowTests.swift`,
  `BookingUpdateCardTests.swift`, `BookingSessionChangeRowTests.swift`, `BookingExpiredRowTests.swift`,
  `BookingWithdrawnRowTests.swift`, `BookingSideReaderTests.swift`, `PackUpdateRowTests.swift`,
  `PackUpdateCardTests.swift`.
- Sends from another screen: `RoomMessageSenderTests.swift`.

UI tests (`lilyUITests/`): `LilyChatTests.swift`, `LilyChatTests+Polls.swift`, `LilyChatTests+DeletedQuote.swift`,
`LilyCoachSessionsTests+ChatCards.swift`, `LilyCoachingTests+ChatCards.swift`, `LilyCoachingTests+PackCards.swift`.
