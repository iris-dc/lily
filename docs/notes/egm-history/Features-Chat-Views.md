> The contract of `lily/Features/Chat/Views` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Chat/Views/EGM.md`.

# Chat Views

Source: `lily/Features/Chat/Views/`

## Overview

The SwiftUI screens and row primitives of the Chats tab and of one open room: 56 files (58 since 2026-12-12,
Phase 4, see the last paragraph), no subdirectory. The tab is
`ChatsView` (compact widths) or `ChatsSplitView` (regular widths), both hosting one `ConversationList`, one
destination set and one load task. A room is `ChatView`: a `ChatTranscript` (a bottom-anchored `ScrollView` whose
scroll decisions are delegated to `TranscriptScrollPolicy` through a reference-type `ScrollTracker`) over a
`MessageComposer`. Rows are `ChatRowView` drawing `MessageBubble`, `PendingMessageBubble`, `SystemMessageRow`,
`BookingRowView` (a session's row in the conversation of the two, 2026-12-11, Phase 2: `BookingRequestCard`, a
session asked of a coach, 2026-12-07, `BookingUpdateCard`, what became of it, or a plain line, the two cards on
one `BookingCardSurface`; since 2026-12-12 (Phase 3) `BookingUpdateCard` also draws a new time proposed,
accepted, declined or withdrawn and the coach's notes, and the tap's side is read by `BookingSideReader`) or
`DaySeparator`; bubbles are plain colour fills from `BubbleInk`, never glass, and a web address in a message's words
is a link whose tap the transcript routes (`messageLinkOpening`, 2026-12-03). Polls, quotes, pins and attachments (the
`+` menu and strip while composing, galleries on bubbles, the full-screen viewer whose open and close move two
hierarchies draw from one shared `ViewerHero`) complete the set. Views read `ChatViewModel` and
`AttachmentComposerModel` (`../ViewModels/EGM.md`) and the objects in `../State/EGM.md`; strings come from
`AppBranding`, numbers from `DesignTokens` and `AppConfig.Chat`, identifiers from `AccessibilityIdentifiers`.
Explicit isolation is rare: `@MainActor` on `AttachmentImageLoad`, `ScrollTracker`, `ArrivalTracker` and the
viewer's private `LoadedPictures`; `nonisolated` on `TranscriptScrollPolicy.Snapshot.init` and on the static
`MessageRemovalTransition.leavingScale(motion:)` and `Animation.messageArrival(_:)`;
everything else takes the app target's default `@MainActor`.

Since 2026-12-12 (Phase 4, session packs) two more files, `PackRowView.swift` and `PackUpdateCard.swift`: what
became of a pack of sessions (`pack_update`, [`../Models/EGM.md`](../Models/EGM.md)) is a card on the booking
cards' surface, and its tap lands on the pane the pack stands on for its reader, not on a page: a pack has
none. An update this build cannot name is a centred line with no tap, drawn by `SystemMessageLine`, the line
split out of `SystemMessageRow` for it. `BookingCardSurface` gained `openLabel`, what the chevron says the tap
opens, since a pack's card leads elsewhere than a session's; the session's two cards name their sender by
`ChatMessage.shownSenderName`, and `BookingRowView` opens through the opener's `openCard(for:bookingID:)`. The
feature's record is `docs/notes/coaches.md` ("Phase 4") and `docs/notes/chat.md`, both 2026-12-12. Since
2026-12-13 the pack's card reads as a session's card does (the caption, the offer's name in bold, the pack's
terms beside the pack's mark) and has no sentence about who did what, so it no longer takes `isOwn`
(`docs/notes/coaches.md`, "Phase 4, the look after the screenshots", and `docs/notes/chat.md`, same date).

Since 2026-12-13 (the corrections after the owner tried the round on a phone) `BookingCardSurface` stands on the
shared `OpenableCard` and answers the finger, a confirmed card's Directions and Calendar are a card's quiet
capsules (`lilyCardButton()` in a `CardButtonsRow`), and `BookingUpdateCard` draws two more captions, "Request
expired" and "Request withdrawn". No file was added; `BookingCardSurface.swift` and `BookingUpdateCard.swift`
changed. The record is `docs/notes/chat.md`, 2026-12-13.

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/chat.md`, the entry of that date)
`SystemMessageRow` takes the place check (`places: any PlaceKeeping`, `lily/Core/Navigation/Interfaces`) and its tap
asks the view model's `destination(for:heldBy:)`, so the page a row leads to opens only for the caller who tapped, on
the chat they tapped in. `ChatRowView` and `BookingRowView` hand it `dependencies.places`. No file was added;
`SystemMessageRow.swift`, `ChatRowView.swift` and `BookingRowView.swift` changed.

Since 2026-12-22 (photos, `docs/notes/photos.md`) another sender's circle beside a bubble wears their photo, and
`CameraPicker.swift` left the directory for `lily/Core/Media/Views`
([Media Views](../../../Core/Media/Views/EGM.md)), where the photo pages push it too; the attach menu presents it
from there as before. `MessageBubble.swift` changed; no file was added.

## Interface

Every symbol is `internal` unless marked private; paths are under `lily/Features/Chat/Views/`.

### Screens, transcript and composer

- `[ChatsView.swift:ChatsView]` compact tab root over `AppDependencies`; carries the shared `ProfileCornerButton` in
  its toolbar (a stack root; 2026-11-07) and, since 2026-12-01, `.newChatComposer(dependencies:)`
  (`lily/Features/GroupChats/Views/NewChatComposer.swift`: the compose button that starts a group chat, and its
  sheet); same file: `View.conversationDestinations
  (dependencies:)` (`groupDestinations`, `InboxDestination`, `SportEvent`) and `View.conversationLoads(dependencies:)`.
- `[ChatsSplitView.swift:ChatsSplitView]` a `NavigationSplitView`: the list in the sidebar (whose column carries the
  shared `ProfileCornerButton`; the detail column gets none, 2026-11-07; the same column wears
  `.newChatComposer(dependencies:)` since 2026-12-01), a detail stack bound to
  `navigation.chatPath` showing `InboxView`, a `ChatView` or an `EmptyStateView` for `navigation.selectedConversation`.
- `[ConversationList.swift:ConversationList]` `dependencies`, `selection: ConversationSelection?`, `onOpenInbox`,
  `onOpenRoom: (SportGroup) -> Void`; `InboxRow` over `GroupRowList`, Clear/Delete long-press item, pull-to-refresh.
- `[ChatDestinations.swift:View.chatDestination(item:dependencies:)]` (2026-11-15): the shared in-place room push of
  the group, tournament, event and profile details (the event detail joined 2026-11-15) and, since 2026-12-06, of
  a coach's page (`CoachPageView`, the conversation with the coach) —
  `navigationDestination(item: Binding<SportGroup?>)` building `ChatView` through
  `dependencies.makeChatViewModel(for:)`. The chat registers its tab-bar hide with the stack's `TabBarHiding` under
  the push's own token (handed down as `\.tabBarHideToken`); an item push never moves the bound path, so the helper
  releases that token when its item binding clears — the pop, which SwiftUI signals there alone, never on a tab
  switch, never under a cover (2026-11-19, closing the nil-override follow-up; the rule lives in
  `lily/Core/UI/Layout`'s EGM).
- `[ChatView.swift:ChatView]` `init(viewModel: ChatViewModel, dependencies:)` (no `onGone`: the split view's
  watcher is the one mechanism); owns the view model, a `ViewerHero` and a `ComposerGiveBack` (`../State/EGM.md`,
  handed to the transcript and to the composer) as `@State`; transcript, `ViewerStage`
  overlay, the composer pinned under the transcript with `pinnedBottomBar { MessageComposer(…) }`
  (`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`, 2026-12-05; a plain
  `safeAreaInset(edge: .bottom)` before), toolbar info link (the room offers no menu), empty and failed
  placeholders through
  `FadingPresence` (`lily/Core/UI/Components/FadingPresence.swift`) on `Animation.firstPageFade`.
- `[ChatTranscript.swift:ChatTranscript]` `init(viewModel:dependencies:hero:giveBack:)`; `static let endMarkerID`;
  `let giveBack: ComposerGiveBack`; `@State`
  `ScrollPosition`, `ScrollTracker`, `ArrivalTracker` (`arrivals`), `slack: ComposerSlack?`, `FirstPageReveal`, the
  presented items, `shownPinIndex`, `highlightedMessageID`,
  `revealing: Task<Void, Never>?`; `reveal(_ quote:)` (in `+Scrolling.swift`), `loadOlderPage()`. Same file:
  `nonisolated TranscriptScrollPolicy.Snapshot.init(_: ScrollGeometry)`. Its body applies
  `.messageLinkOpening(MessageLinkOpener(inviteLinks: dependencies.inviteLinks, coachLinks:
  dependencies.coachLinks, logger: dependencies.logger))` (2026-12-03; `coachLinks`, the composition root's
  `CoachLinkOpening`, since 2026-12-11, Phase 2).
- `[MessageLinkOpening.swift:View.messageLinkOpening]` (2026-12-03) `func messageLinkOpening(_ opener:
  MessageLinkOpener) -> some View`: on a transcript, the links in its messages open where `opener` says, by replacing
  `\.openURL` in its environment with an `OpenURLAction` that answers `.handled` when `opener.takes(_:)` is true and
  `.systemAction` otherwise. The decision and its log line are the opener's
  (`lily/Features/Chat/Services/MessageLinkOpener.swift`, `../Services/EGM.md`); the file holds nothing else.
- `[ScrollTracker.swift:ScrollTracker]` `@MainActor final class`: `policy`, `geometry`, `endMarkerY`, `composerLine`,
  `endIsOnComposer`, `endHasLanded`, `motions` (read-only), `logsThisReport`, `watch(_: String) -> Bool`, `record`,
  `finishWatching`, `logsEveryReport(for:)`; the scroll state every geometry report mutates, held by reference.
- `[ArrivalTracker.swift:ArrivalTracker]` `@MainActor final class`: `update(to rows: [ChatRow], history:
  TranscriptArrivals.HistoryLoads) -> TranscriptArrivals`, `latestStart: Date?`, `isArriving: Bool`; the
  transcript's `TranscriptArrivals` log, held by reference.
- `[ComposerSlackSpace.swift:ComposerSlackSpace]` `slack: ComposerSlack?`; the room the slack still holds, an empty
  space under the rows and above the end marker.
- `[ChatTranscript+Scrolling.swift:ChatTranscript]` `geometryChanged(to:laidOutRows:)`, `scrollPhaseChanged(from:to:)`,
  `apply(_: TranscriptScrollPolicy.Action)`, `historyEnded()`, `isRowArriving: Bool`, `closeSlack() async`,
  `screenArrived()`, `screenDeparted()` (2026-12-05), `showFirstPage()`, `firstPageWait` (a `LoadingSpace`
  while `FirstPageReveal.isWaiting`; `spinner`, a `ProgressView` in a `FadingPresence`, until 2026-12-10),
  `summarizeArrival(of:)`, `log(_:)`; private `keepRoomGivenBack(from:to:)`;
  `TranscriptScrollPolicy.Phase.init(_: ScrollPhase)`.
  `[ChatTranscript+Pins.swift:ChatTranscript.pinnedBar]` the `PinnedBar` in the top safe-area bar.
- `[ChatRowView.swift:ChatRowView]` `row: ChatRow`, `viewModel`, `dependencies`, `highlightedMessageID`, tap
  callbacks, `arrivedAt: Date?`, `timeRetiresAt: Date?` (when the row after this one arrived and took over its run);
  one row drawn from a `RowClock` (its own arrival, and its time line leaving), with its `MessageContextMenu`.
  `Equatable` on `row`, `highlightedMessageID`, `arrivedAt`, `timeRetiresAt` and the identity of `viewModel` and
  `dependencies`; `ChatTranscript` wraps it in
  `equatable()`, so the body run a pin causes leaves unchanged rows as drawn. Accepted limit: a `.day` row reads
  `viewModel.now()` only when its body runs, so a divider on screen across midnight keeps "Today" until the row is
  rebuilt (the room reopened, the row scrolled out of the lazy stack and back); there is no midnight trigger.
- `[MessageComposer.swift:MessageComposer]` `@Bindable viewModel`, `giveBack: ComposerGiveBack`; `ReplyPreviewBar`,
  `AttachmentStrip`, `AttachmentMenuButton`, a `GrowingTextView` on `draft.text`, send, caption,
  `PollComposerSheet`.
- `[ReplyPreviewBar.swift:ReplyPreviewBar]` `quote: ReplyQuote`, `onCancel`; an accent `QuoteBar` with a "Replying to"
  caption in `.primary` and a cancel button, an accessibility container `chatReplyPreview`.
- `[PinnedBar.swift:PinnedBar]` `pins`, `shownIndex`, `canUnpin`, `onTap`, `onUnpin`; the accent stripe, the title in
  `.primary`, the quote in `.secondary`.
  `[DaySeparator.swift:DaySeparator]` `day`, `now` (`ChatDayLabel`). `[ChatClearMenuItem.swift:ChatClearMenuItem]`
  `group`, `action`; `View.chatClearConfirmation(for: Binding<SportGroup?>,
  onConfirm:)`, an `.alert(item:)` worded by `ChatClearPrompt`.
- `[TranscriptWidth.swift:EnvironmentValues.transcriptWidth]` `@Entry CGFloat?`; `View.transcriptFraction
  (_:alignment:)`, `View.measuringTranscriptWidth(_:)`. `[MessageArrival.swift:MessageRemovalTransition]`
  `init(for row:, motion: MotionPreference)`, `nonisolated static func leavingScale(motion:) -> CGFloat`;
  `ChatRow.arrivalCorner`; `nonisolated static func Animation.messageArrival(_ motion: MotionPreference) -> Animation?`;
  `nonisolated static func Animation.keyboardGlide(_ motion: MotionPreference) -> Animation?` (the keyboard's spring,
  `nil` under Reduce Motion, 2026-11-13).
  `[RowReveal.swift:RowReveal]` a `Layout`.

### Bubbles, quotes and polls

- `[MessageBubble.swift:MessageBubble]` `row: MessageRow`, `profile: UserProfileDestination`, `loader`,
  `isQuoteDeleted`, `retiringTime: Double?` (how much of the time line is left, 1 to 0, while the row arriving after
  this one takes the run over), `onTapQuote`, `onTapAttachment: (AttachmentSelection) -> Void`, `onOpenFile`, `onVote:
  ([String]) -> Void`, `onShowVoters`; avatar and name are `NavigationLink(value: profile)` — unless the sender's
  account was deleted (`message.deleted == true`, 2026-11-07): then the avatar is `Tombstone.symbol`, the name is
  `Tombstone.displayName` (the localized "Deleted user") and neither links. Since 2026-12-22 the avatar is
  `AvatarCircle(initials:size:tint:photo: row.senderPhoto)`: the sender's photo over their initials.
- `[BubbleContent.swift:BubbleContent<Media>]` `text`, `quote`, `isQuoteDeleted`, `own`, `attachmentKinds`,
  `onTapQuote`, `media`; the words are `Text(MessageLinks.shared.attributed(text))` under
  `.tint(BubbleInk(own: own).primary)` (2026-12-03; `Text(verbatim:)` before; `MessageLinks` and its shared
  memo are in `../Models/EGM.md`); `View.bubbleFill(own:)`, `View.bubbleRow(side:)`, `MessageTimestamp(date:)`
  (the time under the last bubble of a sender's run, an unsent bubble's included).
  `[BubbleInk.swift:BubbleInk]` `own` to `primary`, `accent`, `secondary`, `background`.
- `[RunTimeLine.swift:RunTimeLine]` `date`, `isLastInRun`, `retiringTime: Double?`, `side: Alignment`; the time line
  under a bubble, stored or unsent, shared by `MessageBubble` and `PendingMessageBubble`.
- `[PendingMessageBubble.swift:PendingMessageBubble]` `message: PendingMessage`, `viewModel`, `isLastInRun = true`,
  `retiringTime: Double?`, `onTapQuote`.
  `[SystemMessageRow.swift:SystemMessageRow]` `message`, `viewModel`, `onTap`, `onOpen: (SystemRowDestination) ->
  Void` (since 2026-12-18, the fixes before the merge, also `places: any PlaceKeeping`, before `onOpen`; the entry of
  that date). `[BookingRequestCard.swift:BookingRequestCard]` (2026-12-07) `message: ChatMessage`, `booking:
  BookingRef`,
  `isOwn: Bool` (the reader is the one who asked), `now: Date`, `onOpen: () -> Void`: a `booking_requested` row as a
  system card: the caption `AppBranding.Coaches.Notice.requestedTitle`, the sentence, a `Label` of the session's
  day and hours, and the booker's note in quotation marks when the row has a `text`. Since 2026-12-11 (Phase 2)
  these are the lines of a `BookingCardSurface` (`BookingCardHead`, then the note), which is the one plain
  `Button` on the inbox's card fill with the coaches mark and the chevron; until then the card drew that button
  itself. `[MessageContextMenu.swift:MessageContextMenu]` `items: MessageMenuItems`, `row`, `viewModel`, `onReport`,
  `onBlock`. `[QuoteBlock.swift:QuoteBlock]` `quote`, `isDeleted`, `own`; the bar in `BubbleInk.accent`, the sender's
  name in `BubbleInk.primary`; `QuoteBar(color:)`; `QuoteStack: Layout` (its spacing a private constant,
  `DesignTokens.Spacing.xs`).
- `[BookingRowView.swift:BookingRowView]` (2026-12-11, Phase 2, as is the rest of this bullet) `message:
  ChatMessage`, `booking: BookingRef`, `viewModel: ChatViewModel`, `dependencies: AppDependencies`; `@State`
  `isAddingToCalendar`: what `ChatRowView` draws for a booking's row, the request's card, an update's card or
  the plain line, with the row's tap and its calendar sheet.
  `[BookingUpdateCard.swift:BookingUpdateCard]` `message`, `booking`, `isOwn:
  Bool` (the reader is whoever posted the row: the one who answered, cancelled, proposed or wrote; "approved,
  declined or cancelled" until 2026-12-12), `isSuperseded = false` (2026-12-12, Phase 3: the conversation holds
  a later row that called this session off or moved it; `isCalledOff`, a later cancellation alone, until then),
  `now: Date`, `onOpen: () -> Void`, `onCalendar:
  () -> Void`. `[BookingUpdateCard.swift:BookingUpdateControls]` `messageID: String`, `onDirections`, `onCalendar`:
  the way there and the calendar, the two controls of a confirmed session's card and, since 2026-12-12
  (Phase 3), of the card of a new time accepted.
  `[BookingCardSurface.swift:BookingCardSurface]` `struct BookingCardSurface<Lines: View, Controls: View>`:
  `identifier: String`, `onOpen: () -> Void`; `init(identifier:onOpen:lines:controls:)` (two `@ViewBuilder`
  closures) and, where `Controls == EmptyView`, `init(identifier:onOpen:lines:)` for a card that is its lines
  alone (since 2026-12-12, Phase 4, also `openLabel: String`, what the chevron says the tap opens: both inits
  take `openLabel:` after `identifier:`, default `AppBranding.Coaches.SessionPage.open`; since 2026-12-13 the
  stored `controls` closure is no longer optional, and the lines-only init hands the full one an `EmptyView`). Same file: `[BookingCardSurface.swift:BookingCardHead]` `title: String`, `sentence: Text`, `booking`,
  `now` (the lines every booking card begins with: the caption, the sentence, and the day and hours the card is
  about, since 2026-12-12 (Phase 3) the proposed ones on a proposal and the session's on every other card; they
  join the card's column one by one, so a card adds its own lines after them) and
  `[BookingCardSurface.swift:BookingCardSentence]` (`enum`) `static func text(person: String, offer: String, copy:
  (_ person: String, _ offer: String) -> String) -> Text` (a card's sentence with the person and the offer in
  bold; since 2026-12-12 (Phase 3) the inbox's notice of a booking sets its sentence through it too,
  `lily/Features/Inbox/Views/InboxItemRow+Bookings.swift`).
- `[PackRowView.swift:PackRowView]` (2026-12-12, Phase 4, as is the rest of this bullet) `message: ChatMessage`,
  `pack: PackRef`, `viewModel: ChatViewModel`, `dependencies: AppDependencies`: what `ChatRowView` draws for a
  pack's row, the card or the plain line, with the card's tap. `[PackUpdateCard.swift:PackUpdateCard]` `message`,
  `pack`, `openLabel: String` (where the tap lands, in words), `onOpen: () -> Void` (until 2026-12-13 also
  `isOwn: Bool`, whether the reader posted the row, which chose between the card's two sentences; the card
  has none since).
  `[SystemMessageRow.swift:SystemMessageLine]` `message`, `viewModel`: the centred line of a system note, its
  mark and its words, in the room a tappable note takes; `SystemMessageRow`'s label, and by itself a note that
  leads nowhere.
- `[PollBubble.swift:PollBubble]` `poll`, `own`, `isEnabled`, `onVote`, `onShowVoters`; Vote and View votes are
  `lilyTextButton(font: .footnote.weight(.semibold), color: ink.primary, minHeight: DesignTokens.Layout.pollFooterHeight)`.
  `[PollOptionPill.swift:PollOptionPill]` `option`, `display: PollOptionDisplay`, `own`, `onTap`.
  `[PollComposerSheet.swift:PollComposerSheet]` `onSend: (PollDraft) -> Void`; Cancel and Send are
  `lilyToolbarTextButton()`. `[PollVotersSheet.swift:PollVotersSheet]` `message`, `viewModel`, `errorCenter`; Done is
  `lilyToolbarTextButton()`.

### Attachments: composing, galleries and the viewer

- `[AttachmentMenuButton.swift:AttachmentMenuButton]` `attachments: AttachmentComposerModel`, `offersAttachments`,
  `onPoll`; Photo library (`PhotosPicker`), Camera (`CameraPicker` cover), File (`fileImporter`), Poll.
  `[AttachmentStrip.swift:AttachmentStrip]` `attachments`; `AttachmentDraftTile(draft:onRemove:onRetry:)`;
  `ProgressRing(progress:size:)`.
- `CameraPicker`, the `UIViewControllerRepresentable` over a `UIImagePickerController` camera (`onPick: (UIImage)
  -> Void`, `static isAvailable`), is `lily/Core/Media/Views/CameraPicker.swift` since 2026-12-22 and is
  contracted there ([Media Views](../../../Core/Media/Views/EGM.md)); the attach menu passes it no `onCancel`, so
  under the menu's cover it dismisses itself after a shot or a cancel, as it always did.
  `[QuickLookPreview.swift:View.attachmentQuickLook(_:)]`.
- `[FileAttachmentCard.swift:FileAttachmentCard]` `attachment`, `message`, `loader`, `own`, `onOpen: (URL) -> Void`;
  `FileCard<Trailing>(info: FileCardInfo, own:, isPreparing:, trailing:)`.
  `[ImageAttachmentView.swift:ImageAttachmentView]`, `[VideoAttachmentView.swift:VideoAttachmentView]` `attachment`,
  `message`, `loader`, `onTap`; `PlayBadge`, `DurationBadge`.
- `[AttachmentGallery.swift:AttachmentGallery]` `message`, `loader`, `own`, `alignment`, `onTap: (AttachmentSelection)
  -> Void`, `onOpenFile`; `DraftGallery(drafts:alignment:)`; `AttachmentColumn<Item: GalleryItem, Tile, Card>`;
  `DraftMediaTile`; `GalleryGrid<Tile>(layout: GalleryLayout, ...)`; `EnvironmentValues.galleryCornerRadius`;
  `View.galleryWidth(alignment:)`.
- `[AttachmentImageLoad.swift:AttachmentImageLoad]` `@Observable @MainActor`; `image`, `failed`, `isLoading`,
  `wasFetched` (2026-12-10); `load(_:variant:in:through:available:) async -> UIImage?`.
  `[AttachmentTile.swift:AttachmentTile]` `image`, `isLoading`, `fades` (2026-12-10: required, the caller says
  whether what the tile waits for arrives or was on the device), `placeholderSymbol`; `LocalImage(url:isPreparing:)`
  (decoding through `ImageFile.load(_:maxDimension:)`, `../Services/EGM.md` until 2026-12-22 and
  `../../../Core/Media/Services/EGM.md` since, at the thumbnail's bound).
- `[AttachmentViewerSheet.swift:AttachmentViewerSheet]` `init(selection: AttachmentSelection, loader:, hero:
  ViewerHero)`; a `TabView` pager of `ImageViewerPage` and `VideoPlayerPage`, Close, position and share controls, a
  `ViewerDismissPan`; `@State` `ViewerMotion`, `ViewerMoveDriver`, `zoomedIDs`, `ViewerPageLayout` (`frames`, `previews`;
  not observable) and the observable `LoadedPictures` (`byID`, the one store of the full pictures the pages loaded,
  read by `ShareControl`'s body and by `stage()` outside any body).
  `[AttachmentViewerSheet+Motion.swift:AttachmentViewerSheet]` `open()`, `dragged(_:)`,
  `letGo(at:velocity:wasCancelled:)`, `settle()`, `close()`, `curve(fromDrag:) -> UnitCurve`; private
  `followTileThenLeave()`, `handOver()`, `leave()`.
- `[ImageViewerPage.swift:ImageViewerPage]` `attachment`, `message`, `loader`, `preloaded`, `thumbnail`, `onPreview`,
  `onLoaded`, `onZoomed`. `[VideoPlayerPage.swift:VideoPlayerPage]` `attachment`, `message`, `loader`, `isCurrent`,
  `poster` (an `AVPlayer` in a `VideoPlayer`).
- `[ViewerDismissPan.swift:ViewerDismissPan]` `UIGestureRecognizerRepresentable`: `isEnabled`, `onChanged`,
  `onEnded(translation, velocity, wasCancelled)`. `[ViewerHeroSource.swift:View.viewerHeroSource(for:radii:)]`.
  `[ViewerMovingPicture.swift:ViewerMovingPicture]` `hero`, `layer: ViewerLayer`. `[ViewerBackdrop.swift:ViewerBackdrop]`
  `hero`, `layer` (the black of one layer where `ViewerLayer.backdrop` puts it, at `ViewerGeometry.backdropOpacity`).
  `[ViewerStage.swift:ViewerStage]` `hero`.
- `[SystemMessageRow.swift:SystemMessageRow]` (2026-12-18, the fixes before the merge) `message: ChatMessage`,
  `viewModel: ChatViewModel`, `var onTap: (() -> Void)?`, `places: any PlaceKeeping`, `onOpen: (SystemRowDestination)
  -> Void`: `places` is required and has no default, so a row built without it does not compile. Its two builders pass
  `dependencies.places`: `[ChatRowView.swift:ChatRowView.systemRow]`, whose `onOpen` is `$0.open(through:
  dependencies.navigation)`, and `[BookingRowView.swift:BookingRowView]` for a booking's row this build cannot name,
  whose `onTap` is the row's own tap and whose `onOpen` does nothing
  [`lily/App/AppDependencies+Places.swift`:`places`].

## Invariants

- `[ChatsView.swift:View.conversationLoads]` `sessionController.restore()` first; loads only when not cancelled and
  `HomeContent(for:) == .overview`, `myGroups.loadIfStale()` before `inbox.loadIfStale()`, then
  `AppDependencies.preloadTopRooms()` (2026-11-13: the top rooms' first pages, so a room opens on its rows; budget and
  debounce in `ChatCatchUp.preloadRooms`, `../Services/EGM.md`).
- `[ChatsSplitView.swift:ChatsSplitView]` A selected room not `isAvailable(in: myGroups.groups)` clears
  `navigation.selectedConversation`; each room's `ChatView` is `.id(id)`, so `appear()` and `cancel()` run per room.
- `[ConversationList.swift:ConversationList]` Clear/Delete only from a Chats row's context menu, only when
  `GroupAccess(group:userID:).canChat`, and only after the alert's destructive button; the room has no menu.
  What stands under the inbox row follows `[ConversationList.swift:ConversationList.roomsState(of:)]`
  (2026-12-10; a static, so the rule is tested without the view), a
  `ListState` of `myGroups.isInitialLoad`, `myGroups.groups.isEmpty` and `myGroups.loadFailed`: the rows whenever
  Mine holds a room (the snapshot of the last run included, from the first frame); a `LoadingSpace` only before
  the first answer with no snapshot; else the "no rooms" lines, which say the load failed when it did (until
  2026-12-20; since the owner's rework an empty list draws nothing under the inbox row, which is then the whole
  list and needs no words: the line "No group chats yet. Join a group to start one." and its Explore button are
  gone, with `AppBranding.Chats.noRooms` and `noRoomsAction`; a failed load still says so, the private
  `loadFailed`, one line of `AppBranding.Home.groupsLoadFailed` in `.subheadline`, `.secondary`, and a pull
  reloads). A reload
  over an empty or failed answer changes nothing on screen (until 2026-12-10 the place followed
  `myGroups.isLoading` and drew a `ProgressView` through every load over an empty list). The three cross with
  `arrivalFade(on: roomsState)` (`lily/Core/UI/Layout/ArrivalFade.swift`), keyed by the state, never the rooms.
- `[ChatView.swift:ChatView]` The placeholder shows only when `rows.isEmpty && !isAwaitingHistory`, Try again only
  when `historyLoadFailed`; `isGone` calls `dismiss()`; the info link is the counterpart's profile, else the
  tournament, else the event (`EventDestination`, for a room of kind `event`; 2026-11-15), else the group, one
  `chat-title` identifier on the `Group` around the four; both room destinations carry `context: .fromChat`
  (2026-11-23), so the pushed detail offers no Open chat back into the room it came from. A group chat takes the
  group's branch (2026-12-01): the same `GroupInfoDestination(group:)`, which `groupDestinations` resolves to
  `GroupChatInfoView` with `.fromChat`, under the label `AppBranding.GroupChats.kind` ("Group chat") where a group's
  reads `AppBranding.Groups.title`. The composer is a bottom safe-area inset of the transcript, mounted by
  `pinnedBottomBar` (2026-12-05) on the transcript inside `ContentScreen`, where the plain
  `safeAreaInset(edge: .bottom)` stood. On a compact width of a stack whose root animates the tab bar (Home,
  Explore, Chats) the transcript and the composer stand on the window's own bottom inset from the first frame of
  the push, or on the keyboard under a keyboard: the tab bar holds its room in the bottom safe area until its
  hide lands, a moment into the push, and a composer pinned to that safe area stood that room higher and dropped.
  The inset at the page's foot is read in the same layout pass and under the keyboard's own animation. With a
  keyboard up it is the keyboard's whole height, which reaches the screen's edge and so holds the window's inset
  within it, and nothing is added; with none, the window's inset is added. So the composer rides the keyboard
  with no gap over it. In the split view's detail (a regular width) and in the profile sheet the safe area is
  left as it is. The rule is `StandsOnTheWindow`'s, over `WindowFoot` (the `lily/Core/UI/Layout` contract;
  `pinnedBottomBar` is the composer as a bottom `safeAreaInset` under `standsOnTheWindow()`). What it changed
  for the transcript: a pushed room's bottom inset is now constant from the first frame, where it used to change
  during the push with the tab bar's room and start a glide whose rest ended in following. Without that glide
  the policy saw the bars settle: the offset falls as the navigation bar's top inset arrives, with nothing else
  changed, and that read as a scroll up, so following ended before the room was on and the keyboard then rose
  over the newest rows. The transcript therefore tells the policy while the screen arrives (`isScreenArriving`,
  the `geometryChanged` rule below; `docs/notes/chat.md`, 2026-12-05).
- `[lily/Features/GroupChats/Views/NewChatComposer.swift:NewChatComposer]` The compose button on both Chats roots
  shows only while `HomeContent(for:) == .overview` (a signed-in caller), the rule `ChatsView` picks its content by;
  the created chat opens through `navigation.open(chat:)` (2026-12-01; the contract is
  `docs/egm/lily/Features/GroupChats/Views/EGM.md`).
- `[ChatTranscript.swift:ChatTranscript]` The end marker is a zero-height view outside the `LazyVStack`, never lazy;
  `ComposerSlackSpace(slack:)` sits between the padded rows and the marker in the same spacing-less stack, so the
  marker stays the content's end; `.task(id: slack)` runs `closeSlack()`, which sleeps until `slack.endsAt` and
  then sets `slack` to `nil` (a widened slack restarts the task, and a cancelled sleep clears nothing);
  the position and both default anchors are `.bottom`; rows are invisible until `firstPageReveal.isShown`, true from
  the start only when `room.hasHistory`; each row's `arrivedAt` is the arrivals' `start(of:)` and its
  `timeRetiresAt` comes from `retiringTimes(in: rows)`, both read from the log that run of `body` has just brought
  up to date; the scroll view carries `scrollDismissesKeyboard(.interactively)` and a tap
  anywhere on it runs `KeyboardDismissal.dismiss()` (2026-11-13: the rows' own controls are descendants and win the
  tap, long-press menus and the composer are untouched). A last row that arrived and is new to the tracker's watch
  is told to the policy as `rowArrived(last, at:)`, with a copy of the tracker's geometry whose `isAtBottom` is
  `tracker.endHasLanded`, so a row ends only a ride that has landed.
- `[ScrollTracker.swift:ScrollTracker]` A reference type so geometry
  reports never re-run `body`; `endIsOnComposer` is `endMarkerY <= composerLine +
  DesignTokens.Layout.atBottomThreshold`; `endHasLanded` is `endMarkerY <= geometry.visibleHeight +
  DesignTokens.Layout.atBottomThreshold`: the marker is read from the top of the visible area, so its resting place
  is that area's height; it is stricter than `endIsOnComposer`, which also counts an end still under the composer
  (a ride with that far to go is not over); `watch` accepts only a new, non-nil row id.
- `[ArrivalTracker.swift:ArrivalTracker]` Brought up to date while `body` runs (`update` at `.now`, lasting
  `MessageArrivalCurve.standard.settlingDuration`), so the first frame that draws an appended row already knows when
  it arrived (an `onChange` would run only after that frame); unchanged rows leave the log as it is, so a second run
  of `body` changes nothing; `isArriving` asks the log at `.now` over the same span; `latestStart` is the latest
  start the log still holds (the newest row on its way), `nil` with none.
- `[ComposerSlackSpace.swift:ComposerSlackSpace]` Always in the content, at no height while `slack` is `nil` (its
  `TimelineView` paused), so its coming and going changes no structure; it draws nothing (`Color.clear`) and takes
  `slack.height(at:)` of the timeline's date, frame by frame on the arriving row's clock.
- `[ChatTranscript.swift:ChatTranscript.body]` The lazy stack holds the rows alone (2026-12-10): the 28 pt slot
  that stood above the oldest row while `hasOlder`, for the older page's spinner, is gone with the spinner, so a
  room with a page before is that slot and one row gap shorter, and its body no longer reads `hasOlder` or
  `isLoadingOlder`. An older page lands above the reader as before (`../Models/EGM.md`, the pending restore).
  `[ChatTranscript+Scrolling.swift:ChatTranscript.firstPageWait]`, the scroll view's overlay, is a `LoadingSpace`
  while `firstPageReveal.isWaiting(hasRows:isAwaitingHistory:)` and nothing else: no spinner is drawn for a
  first page, the rows fade in on `Animation.firstPageFade` and `ChatView`'s empty or failed state on the same.
- `[ChatTranscript.swift:TranscriptScrollPolicy.Snapshot.init]` `isAtBottom` is always false from raw geometry
  (`geometryChanged` overwrites it with `endIsOnComposer`); `isNearTop` is `offset + top inset <=
  DesignTokens.Layout.olderPageTriggerDistance`.
- `[ChatTranscript+Scrolling.swift:ChatTranscript.geometryChanged]` Compares against the last report the policy saw;
  the policy's `hasRows` is `hasFirstPage`: rows laid out (`laidOutRows > 0`), or an empty room the cache holds
  (`viewModel.rows.isEmpty && viewModel.room.hasHistory`), so a loaded room that holds nothing settles, its position
  bound to the end marker, before its first row arrives; `policy.isRowArriving` is set from
  `[ChatTranscript+Scrolling.swift:ChatTranscript.isRowArriving]` (`motion.allowsMovement && arrivals.isArriving`,
  false under Reduce Motion, where a row is whole from its first frame) before every report and, in
  `scrollPhaseChanged`, before every phase; `policy.isScreenArriving` is set from `firstPageReveal.isArriving`
  before every report (2026-12-05): true until `onArrival` reports that the push, or the pop back to the room,
  has ended (`screenArrived` calls `firstPageReveal.arrived()`), and true again once the screen has left its
  window (`onDeparture: screenDeparted`, which calls `firstPageReveal.departed()`), so also while another screen
  covers the room; an offset that falls while the bars settle is therefore not taken for the reader scrolling
  up, and a room just opened still follows its bottom. A back swipe cancelled on the screen above the room is no
  arrival (`onArrival`'s rule, the `lily/Core/UI/Layout` contract). A room that comes on with no push animation
  (joined from an invite link at launch) has its arrival reported before its insets: the insets' own change then
  starts a glide and the room stays following
  `[ChatTranscript.swift:ChatTranscript.body]`, `[ChatTranscript+Scrolling.swift:ChatTranscript.screenArrived]`,
  `[ChatTranscript+Scrolling.swift:ChatTranscript.screenDeparted]`;
  `canLoadOlder = hasOlder && !isLoadingOlder`; `.loadOlder` calls `policy.willLoadOlder` before loading;
  `.animateToBottom` defers the scroll into a task under `withAnimation(.messageArrival(motion))`;
  `.glideToBottom` (2026-11-13) the same a turn later under
  `withAnimation(.keyboardGlide(motion))`, the keyboard's own spring (`DesignTokens.KeyboardSpring`), so the rows
  travel with the keyboard — except under Reduce Motion, where either animation is `nil`: the slide and the glide
  alike then tell the policy (`landedAtOnce`) and land as an instant pin, since a motion that never moves earns no
  rest. `Phase.init`:
  `.interacting` is `.touched`, `.idle` is `.resting`, else `.moving`.
- `[ChatTranscript+Scrolling.swift:ChatTranscript.keepRoomGivenBack]` Runs in `geometryChanged` before the policy
  judges the report. It keeps room only when the bottom inset fell, the policy follows, a row is arriving
  (`isRowArriving`, with `arrivals.latestStart` as its clock) and `giveBack.claims` the fall within
  `MessageArrivalCurve.standard.settlingDuration` of the send, so the keyboard's going is never taken for the
  composer's; the claim is asked last, so a fall that fails an earlier condition leaves the composer's word
  unclaimed. The room kept is the fall, or, when the fall brought the rows to fit the screen, only what still fits
  (`min(fall, visibleHeight - contentHeight)`, nothing when that is not positive), so the scroll view's own
  alignment goes on placing the rows. It becomes `slack` (`ComposerSlack` on the `.standard` curve, opened now; a
  slack already held is `widened(by:at:underRowArrivedAt:)` with the latest arrival, so what is left of it goes on
  the later row's clock), which the next layout of the same frame lays out and the policy's pin answers.
- `[ChatTranscript+Scrolling.swift:ChatTranscript.historyEnded]` Runs on every change of
  `viewModel.isAwaitingHistory` and does nothing while it is still true; hands `firstPageReveal.historyEnded`
  `hasRows: !viewModel.rows.isEmpty` and `loaded: viewModel.holdsHistory`; when the room has no rows it also reports
  the last geometry to the policy (`geometryChanged(to: tracker.geometry, laidOutRows: 0)`), since a page that
  brought nothing changes no layout and no report follows it.
- `[ChatTranscript+Scrolling.swift:ChatTranscript.reveal]` Keeps its task in `revealing` (an earlier one cancelled),
  scrolls and highlights only when `viewModel.revealQuoted(id:)` answers true and the task was not cancelled while the
  lookup ran (`Task.isCancelled` checked after the answer); the reader is taken off the bottom before the scroll,
  following or not (`policy.leavesTheBottom()`, which answers whether the reader followed, logged when so), since the transcript's own scroll
  reports no touch: a row still growing in would pin it back, and a slide fetching the reader would read its rest
  as its own; the scroll runs under `.smooth` or, with
  `!motion.allowsMovement`, no animation; `onDisappear` cancels `opening` and `revealing`, so a lookup still paging
  asks for nothing more; `openViewer` cancels an earlier opening task and sets `viewing` only if not cancelled. Each
  row's removal is `MessageRemovalTransition(for: row, motion: motion)` (`\.motion`).
- `[ChatRowView.swift:ChatRowView]` The curve is `MessageArrivalCurve.standard` while `motion.allowsMovement`, else
  `.still`, whose `settlingDuration` is 0, so under Reduce Motion no row is ever arriving and the reveal is whole from
  the first frame; the row is drawn from `RowClock(arrivedAt:timeRetiresAt:curve:)` (`../Models/EGM.md`): its
  `TimelineView` runs only while `clock.isMoving(at: .now)` and the row has not rested, the rest being noted by a
  task keyed on `clock.restsAt` that sleeps until then and writes `restedAt`, so a later clock (a row arriving after
  this one) starts the timeline anew; a rested row is drawn at `.resting` with no retiring time, whatever the paused
  timeline's last date says; `clock.retiringTime(at:)` goes to `MessageBubble` and `PendingMessageBubble` alone (the
  latter with the row's `isLastInRun`); a context menu only when `MessageMenuItems.items(...).hasEnabledItems`; a
  system row gets a tap only for `.messagePinned` with a `replyTo`.
- `[ChatRowView.swift:ChatRowView.systemRow]` (2026-12-07) A `.system` row of a booking note
  (`message.kind.isBookingNote`: `.bookingRequested`, and since 2026-12-11 (Phase 2) `.bookingUpdate`) that has
  its `booking` is handed to `BookingRowView` with the room's view model and the dependencies (since 2026-12-11,
  Phase 2; until then `ChatRowView` drew `BookingRequestCard` itself and opened the session from here); since
  2026-12-12 (Phase 4) a pack's row (`message.kind.isPackNote`) that has its `pack` is handed to `PackRowView`
  the same way; every other system row is the centred `SystemMessageRow` as before
  (`ChatTimeline` never hands over a booking's row without its booking, nor any such row in a build
  without the coaches flag, `ChatTimeline.Input.showsBookings`, `../Models/EGM.md`).
- `[BookingRowView.swift:BookingRowView]` (2026-12-11, Phase 2) One of three drawings, by the row: a
  `booking_requested` row is `BookingRequestCard`; a `booking_update` row whose event this build can name
  (`booking.updateTitle != nil`: approved, declined, cancelled and, since 2026-12-12 (Phase 3), a new time
  proposed, accepted, declined or withdrawn and the notes) is `BookingUpdateCard`; any other `booking_update`
  row (an event a newer backend names, or none at all) is the centred `SystemMessageRow`, which reads "Session
  updated" (`SystemRowContent.text(for:)`, `../Models/EGM.md`) under the coaches mark, with the row's tap as its
  `onTap` and an `onOpen` that does nothing. `isOwn` is
  `message.isSent(by: dependencies.identity.currentUserID)`: a request is posted as the booker, so it is true for
  the one who asked and false for the coach; an update is posted as whoever acted. Both cards are handed
  `viewModel.now()`, never the wall clock. The body is a `TimelineView(.everyMinute)`, so the row is drawn again
  as each minute starts and a confirmed card's controls leave when its session ends. Since 2026-12-12 (Phase 3)
  `isSuperseded` is read only for a row that settled the session (`booking.event?.settlesTheSession == true`:
  an approval or a new time accepted), from `viewModel.room.messages.supersede(message)` (`../Models/EGM.md`: a
  later row of the room called the session off or moved it), so no other row reads the room's rows and is
  redrawn when a message lands. Until then it was `isCalledOff`, read only for a confirmation
  (`booking.event == .approved`) from `holdCancellation(of:)` (removed 2026-12-12).
- `[BookingRowView.swift:BookingRowView.open]` (2026-12-11, Phase 2) Every one of the three opens the session's
  own page on the Coaches tab, over the pane of the reader's side, with one tap (the session's page since
  2026-12-11; the pane alone before): the whole card is the tap, for the cards of a new time and of the notes
  as for the others. Since 2026-12-12 (Phase 3) the side is
  `dependencies.bookingSides.side(reading: message, among: viewModel.room.messages)` (`BookingSideReader`,
  `../Services/EGM.md`), read at the tap, before the `Task`: the row's own word where it names its side, else
  that of another row of the same booking the room holds, else what the app holds of the caller's own bookings
  and coach, and `.booker` last. A row about a new time names no side, since either side may propose and
  answer. Until then the side was `message.bookingSide(of: dependencies.identity.currentUserID)`
  (`../Models/EGM.md`), which followed from who posted the row and what happened and was `.booker` where the
  row did not say (until 2026-12-11 (Phase 2) the request's card passed `.booker` when `isOwn`, else `.coach`,
  the same answer for a request). A `Task` calls
  `dependencies.bookingNotices.open(for:bookingID:from:tellingTheLists:)`
  (`BookingNoticeOpening`, `lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift`) with that side, the
  booking's id, the source `"a conversation"` and `tellingTheLists: false`: a card that stands in a conversation
  is no news of its booking, so the opener records no change of the coaches' lists for it (a notice goes through
  the protocol's three-argument form, which passes `true`, as the request's card did until 2026-12-11, Phase 2).
  Since 2026-12-12 (Phase 4) the row calls the protocol's `openCard(for:bookingID:)`, which passes that source
  and `tellingTheLists: false` itself; what reaches the opener is unchanged.
  Which pane the role lands on, and the page over it, are the opener's rule
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift`: a
  `.coach` notice lands on Coaching only for a caller who is a coach, on My sessions otherwise, with
  `SessionDestination(bookingID:role:)` the one page over the pane, `AppNavigation.showCoaches(_:pushing:)`; in a
  build without the Coaches tab it opens nothing and logs a warning; the timeline shows no card there to tap).
- `[BookingRowView.swift:BookingRowView]` (2026-12-11, Phase 2) The calendar sheet is the row's: one
  `.sheet(isPresented:)` on `isAddingToCalendar`, which the update card's calendar control sets, presenting
  `dependencies.calendarEditor.editor(for:)` (`CalendarEditing`, `lily/Core/System/Interfaces/CalendarEditing.swift`:
  the system's editor for a new event, which lowers the sheet itself once the user saves or cancels) filled in
  from `booking.calendarDraft(with: viewModel.group.counterpart?.displayName)`. The draft is read from the row
  alone (`../Models/EGM.md`): the offer and the other person of the conversation as its title, the place and its
  spot, the session's start and end, kept in the device's zone (no zone is handed in, and the row names none);
  it omits the meeting point. On the card of a new time accepted (2026-12-12, Phase 3) the start and end are
  the new time's, which the row carries as the session's. Without a place there is no draft and the sheet would
  be empty; the control that
  raises it is offered only on a card that has its place. It is the row's one sheet, beside the transcript's
  own (the voters and the report sheets): in a chat shown inside the profile sheet it is a sheet over that sheet,
  as those two are.
- `[BookingCardSurface.swift:BookingCardSurface]` (2026-12-11, Phase 2) The surface both booking cards stand on,
  so the two read as one family. The whole surface is one plain `Button` whose action is `onOpen`: no "Open"
  button stands on a card, and VoiceOver reads the card as one element (since 2026-12-13 that button is the
  shared `OpenableCard`'s, which also answers the finger; see the bullet of that date below, which is the
  truth where it differs from this one). Its label is the coaches mark
  (`AvatarCircle`, `DesignTokens.Symbols.coaches`, `DesignTokens.Layout.avatarMedium`), the card's lines in a
  leading column and a chevron, on the inbox's card fill (`inboxCard()`, with `lilyHoverable()`): a plain
  fill, never glass, like every row of a transcript. The chevron's accessibility label says what the tap opens,
  the same for both sides since 2026-12-11: `AppBranding.Coaches.SessionPage.open` ("Open session";
  `Notice.openSessions` and `openCoaching`, which named the pane, are gone). Since 2026-12-12 (Phase 4) the
  label is the surface's `openLabel`, which a session's two cards leave at that default and a pack's card sets
  to the pane its tap lands on (`PackUpdateCard`, below). The identifier is on the button. A
  card with controls builds them twice: once inside the label, hidden and hidden from accessibility, which keeps
  their room under the lines, and once as an overlay at the bottom leading corner, inset by
  `DesignTokens.Layout.bookingCardInset` and outside the button, so each control is a hit target of its own and
  a tap on one is never the card's. The surface takes `readableColumn()` (slice Y6b, the request's card since
  2026-12-07): in a transcript wider than `DesignTokens.Layout.readableWidth` (a conversation pushed on the Coaches stack of a
  regular width, which is as wide as the window) it is a centred column of that width, and everywhere else,
  every compact width and the split view's detail column included, it spans the transcript as before.
- `[BookingCardSurface.swift:BookingCardSurface]` (2026-12-13) The surface is drawn through `OpenableCard`
  (`lily/Core/UI/Components/OpenableCard.swift`, the one mechanism of a card that opens something and carries
  controls, which the Coaches lists' session cards use too): `OpenableCard(identifier:inset:
  DesignTokens.Layout.bookingCardInset, onOpen:)` whose card closure draws the mark, the lines and the chevron
  on `inboxCard()` and, as the last of the column, the `CardControlsRoom` it is handed (the controls drawn
  hidden and hidden from accessibility), and whose `controls` closure is the card's own. What that changed for
  a reader: the card answers the finger as a card of the lists does (`pressFeedback(isPressed:motion:)`, the
  controls dimming and shrinking with it as one surface; the modifier is handed the environment's `\.motion`),
  where until then it was a `.plain` button that gave no sign of a press. What it kept: the
  identifier on the button, `lilyHoverable()` (now `OpenableCard`'s), the controls laid over their room at the
  bottom leading corner and outside the button, `readableColumn()` on the whole. A card without controls keeps
  no room: its `Controls` is `EmptyView`, drawn hidden and overlaid as nothing.
- `[BookingCardSurface.swift:BookingCardHead]`, `[BookingCardSurface.swift:BookingCardSentence]` (2026-12-11,
  Phase 2) The head is the caption in `LilyTheme.Fonts.caption` and `.secondary`, the sentence in `.body`, and a
  `Label` under `DesignTokens.Symbols.time`, in `.subheadline` and `.secondary`, of `booking.timeLine(now: now)`
  since 2026-12-12 (Phase 3; `../Models/EGM.md`): the proposed time on a proposal that names one, its date
  spelled, and on every other card the session's time as the row has it, its day as an agenda names it
  ("Tomorrow, 18:00 – 19:00"), the new time where one was accepted and the time the session keeps where one was
  declined or taken back. Until then the label was
  `SessionTimeFormat().session(from: booking.startsAt, to: booking.endsAt, relativeTo: now)`, which is what
  `timeLine` still answers for a request, an approval, a decline and a cancellation. The sentence is
  worded by the card's `copy` round two object-replacement markers, which the
  inbox's `SentenceEmphasis` swaps for the person's name and the offer's name in bold, wherever a language puts
  them; a sentence that names no person carries the offer alone in bold.
- `[BookingRequestCard.swift:BookingRequestCard]` (2026-12-07) Since 2026-12-11 (Phase 2) the card is its lines on
  `BookingCardSurface`: `BookingCardHead` with the caption `AppBranding.Coaches.Notice.requestedTitle`, then the
  note. The sentence is
  `AppBranding.Coaches.Notice.youRequested(offer:)` ("You asked for **Private lesson**") when `isOwn`, else
  `requested(by:offer:)` ("**Piotr** asks for **Lesson**"), through `BookingCardSentence` with the row's
  `senderName` (since 2026-12-12, Phase 4, `shownSenderName`: "Deleted user" for a sender whose account is
  gone) and the booking's `offerName`. The note line is shown only when
  `message.text` is not `nil`, through `AppBranding.Coaches.Dashboard.quoted(_:)`. The identifier is
  `AccessibilityIdentifiers.bookingRequestCard(message.id)` (`booking-request-<message id>`), on the surface's
  button. It carries no controls.
- `[BookingUpdateCard.swift:BookingUpdateCard]` (2026-12-11, Phase 2) What became of a session, on the request
  card's surface. Its lines: `BookingCardHead` with the caption `booking.updateTitle` ("Session confirmed",
  "Request declined" or "Session cancelled"; `AppBranding.Coaches.BookingUpdate.updated` stands in for a row
  without one, which `BookingRowView` never hands over) and the sentence
  `booking.updateSentence(isOwn:person:offer:)` through `BookingCardSentence`, with the row's `senderName`
  (`shownSenderName` since 2026-12-12, Phase 4) and
  the booking's `offerName`: the offer alone, and on a cancellation who called the session off as the reader
  sees it ("You cancelled **Lesson**" for whoever did, "**Marta** cancels **Lesson**" for the other side); then,
  where `booking.placeLine` is not `nil` (a confirmed session that names its place or its meeting point), a
  `Label` of it under `DesignTokens.Symbols.location`. Controls stand on the card only while `!isSuperseded`
  (`!isCalledOff` until 2026-12-12) and `booking.wayThere(at: now)` answers the place: a confirmed session with
  its place that has neither ended nor been called off, or since 2026-12-12 (Phase 3) moved, by a later row of
  the room. Then the surface carries `BookingUpdateControls`; in every other
  case the card is its lines alone. A tap anywhere else opens the session's page. The identifier is
  `AccessibilityIdentifiers.bookingUpdateCard(message.id)` (`booking-update-<message id>`).
- `[BookingUpdateCard.swift:BookingUpdateCard]` (2026-12-12, Phase 3) The cards of a new time and of the notes
  are the same card, by what the row tells (`../Models/EGM.md`). The caption: "New time proposed", "New time
  confirmed", "New time declined", "New time withdrawn" or "Session notes". The sentence, the person and the
  offer in bold: on a proposal "You proposed a new time for **Lesson**" for whoever posted the row and
  "**Marta** proposes a new time for **Lesson**" for the other side; on a new time accepted the offer alone;
  on one declined or taken back "**Lesson** keeps its time", the same to both; on the notes "You left notes on
  **Lesson**" for the coach and "**Marta** leaves notes on **Lesson**" for the other side. The card carries no
  word of the notes. A proposed time that came to nothing (`booking.keepsTheSessionAsItWas`: declined or
  withdrawn) is said in a lower voice: its sentence takes `.secondary` as its foreground, where every other
  card's sentence keeps the default one. Which times are shown: the head's clock line is
  `booking.timeLine(now:)`, and on a proposal that names its time a second line follows it,
  `booking.replacedTimeLine()` ("Instead of Sat 19 Dec, 12:00 – 13:00") in `.subheadline` and `.secondary`:
  the proposed time over the one it would replace, both days by their date. A proposal that names no time, a
  new time accepted, one declined or taken back and the notes show one clock line and no such second line: the
  session's time as the row has it, which is the new time once one was accepted and the time the session keeps
  where one was not. A new time accepted settles the
  session as an approval does: the card says where the two meet (`booking.placeLine`) and carries
  `BookingUpdateControls` while `booking.wayThere(at: now)` answers the place and no later row superseded it,
  that is until the session at the new time has ended, a later row moved it again or one called it off. Its
  arrival takes the controls off the approval before it (and off an earlier accepted time), whose card stays
  with its lines. A proposal, one declined or withdrawn and the notes never carry controls, and take none off
  another card. The whole card opens the session's page, as every booking card does; no button on it stands
  for accepting, declining or withdrawing a proposal or for reading the notes, which are the session's page's
  (`docs/egm/lily/Features/Coaches/Views/EGM.md`)
  `[BookingUpdateCard.swift:BookingUpdateCard.lines]`, `[BookingUpdateCard.swift:BookingUpdateCard.sentence]`.
- `[BookingUpdateCard.swift:BookingUpdateCard]` (2026-12-13) Two more cards are the same card: "Request
  expired", a request that reached its start unanswered, and "Request withdrawn", one the person who asked took
  back while it waited (`../Models/EGM.md`). The sentence, the person and the offer in bold: on a lapse "Your
  request for **Lesson** was not answered in time" for the person the row is named for and "**Piotr**'s request
  for **Lesson** was not answered in time" for the coach; on a withdrawal "You withdrew your request for
  **Lesson**" and "**Piotr** withdraws the request for **Lesson**". `isOwn` is "whoever the row was posted as":
  on a lapse that is the person who asked, though nobody posted the row. Both are said in the card's own voice
  (neither is `keepsTheSessionAsItWas`), show one clock line, the time that was asked for, name no place and
  never carry controls; the whole card opens the session's page. A confirmed card of a session whose coach
  named no venue carries no controls either and names no place: its row brings no `locationName`, so
  `placeLine` and `wayThere(at:)` answer nothing (the rule is the row's, unchanged; the mock's rows follow it
  since this date, `../Implementations/EGM.md`). The file's preview draws a lapse and a withdrawal beside the
  three it had.
- `[BookingUpdateCard.swift:BookingUpdateControls]` (2026-12-11, Phase 2) Two buttons through
  `lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)`, side by side while both fit
  on one line and under each other otherwise (`ViewThatFits(in: .horizontal)`: a longer language, a large type
  size). Since 2026-12-13 the two are a card's quiet capsules, `lilyCardButton()`
  (`lily/Core/UI/Components/CardButtonStyle.swift`), in a `CardButtonsRow`
  (`lily/Core/UI/Components/CardButtonsRow.swift`: side by side while they fit, under each other otherwise, kept
  apart by the row's own gap, `DesignTokens.Layout.cardControlGap` and `cardControlStackGap`), as the same
  session's card on My sessions has for its way there: the owner's point 4 of that date ("standarize buttons";
  the body-size regular capsule was what "Rate" had been when it was called too big). A capsule takes a 44 pt
  tap room round it that takes no room in the layout, so a tap just beside one presses it and is not the
  card's. (2026-12-14, after the judges looked: the quiet capsule is not glass. `CardButtonStyle` draws it
  itself, black at `DesignTokens.Opacity.cardControlFill` under an ink label inside a 1 pt hairline
  (`cardControlRim`), outlined by `LineCapsule`, 32 pt high at the default type size with a glyph or without
  (`cardControlVerticalPadding` over and under a line of `LilyTheme.Fonts.cardButton`); glass inside a glass
  card lost its rim on the lists, and the fill and the hairline say "button" on this card's plain fill as on
  glass. Nothing of this file changed for it:
  `[lily/Core/UI/Components/CardButtonStyle.swift:CardButtonStyle]`,
  `[lily/Core/UI/Components/LineCapsule.swift:LineCapsule]`,
  `[lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Opacity.cardControlFill]`.) Directions (`AppBranding.Coaches.SessionPage.directions`, `DesignTokens.Symbols.directions`,
  `AccessibilityIdentifiers.bookingUpdateDirections(_:)`, `booking-directions-<message id>`) hands the place to
  Maps under its name (`EventLocation.openInMaps()`, `lily/Features/Events/Services/EventLocation+Maps.swift`).
  Calendar (`AppBranding.Coaches.BookingUpdate.calendar`, "Calendar", `DesignTokens.Symbols.addEvent`, read
  aloud as `AppBranding.Coaches.SessionPage.addToCalendar`, "Add to calendar";
  `AccessibilityIdentifiers.bookingUpdateCalendar(_:)`, `booking-calendar-<message id>`) calls `onCalendar`.
  Neither identifier begins as the card's does, so a query for the cards finds the cards alone.
- `[SystemMessageRow.swift:SystemMessageRow]` The row's mark is `DesignTokens.Symbols.disputed` for a disputed
  match, `pin` for a pin's note, `coaches` for a booking note (2026-12-11, Phase 2: the one such row drawn as a
  line is an update this build cannot name; since 2026-12-12, Phase 4, for any note of the coaches feature,
  `isCoachingNote`, a pack's included), `tournament` for any other tournament note and `game` otherwise.
  Since 2026-12-12 (Phase 4) the mark and the words are `SystemMessageLine`, which the row's button takes as
  its label under `contentShape(.rect)` (see `SystemMessageLine` below).
- `[SystemMessageRow.swift:SystemMessageLine]` (2026-12-12, Phase 4) A `Label` of
  `viewModel.systemText(for: message)` under the note's mark, in `LilyTheme.Fonts.caption` and `.secondary`,
  centred over the full width, at least `DesignTokens.Layout.controlHeight` high: what `SystemMessageRow` drew
  itself until then (through `tappableLabel()`, whose two parts are now the line's minimum height and the row's
  `contentShape(.rect)`), so a tappable note looks and hits as before. By itself it is no button, has no
  identifier and loads nothing: a note that leads nowhere promises no destination.
- `[PackRowView.swift:PackRowView]` (2026-12-12, Phase 4) One of two drawings, by the row. While
  `pack.leadsToItsPane` (an event this build can name, `../Models/EGM.md`) it is `PackUpdateCard`, with `openLabel` from
  `dependencies.packNotices.openLabel(for: pack.side(of: reader))`, `reader` being
  `dependencies.identity.currentUserID` (until 2026-12-13 also with `isOwn` from `message.isSent(by:)`): the pane the opener would land the reader
  on as the caller's coach stands when the row is drawn (`PackNoticeOpening.pane(for:)`,
  `lily/Features/Inbox/Interfaces/PackNoticeOpening.swift`), in words. Otherwise (an event a newer backend
  names, or none at all) it is `SystemMessageLine` alone, combined into one accessibility element under
  `AccessibilityIdentifiers.message(id:)`: the line reads "Pack updated", and nothing on it can be tapped, where
  a session's unnamed update still opens its session (`BookingRowView`). A pack has no page of its own, and
  where a pack stands after something the build cannot name is not its to say. No calendar sheet, no controls
  and no `.task`: the row loads nothing.
- `[PackRowView.swift:PackRowView.open]` (2026-12-12, Phase 4) The card's tap spawns a `Task` into
  `dependencies.packNotices.openCard(of: pack, readBy: reader)`, which reads the side off the row
  (`PackRef.side(of:)`: the coach's exactly when the reader is the row's `coachId`) and calls the opener with
  the pack's id, the source `"a conversation"` and `tellingTheLists: false`: a card that stands in a
  conversation is no news of its pack. The landing is the opener's rule
  (`docs/egm/lily/Features/Coaches/Services/EGM.md`, `BookingNoticeOpener`): the Coaching pane for the coach's
  side of a caller who is a coach, My sessions for everyone else, at the pane's root. It is not "at the pack":
  no pane scrolls to or marks the pack, and a pack that ended is listed on neither pane.
- `[PackUpdateCard.swift:PackUpdateCard]` (2026-12-12, Phase 4) What became of a pack, on the booking cards'
  surface (`BookingCardSurface`, its lines-only form: no controls). Its lines: the caption `pack.updateTitle`
  ("Pack requested", "Pack confirmed", "Pack declined", "Request withdrawn", "Pack closed";
  `AppBranding.Coaches.PackUpdate.updated` stands in for a row without one, which `PackRowView` never hands
  over) in `LilyTheme.Fonts.caption` and `.secondary`; where the row names an offer (`pack.offerLine`, the
  row's `offerName.nonBlankTrimmed`), the offer's name alone in `.body` and in bold, set through
  `BookingCardSentence` as a session's card sets its own offer (the private `title(_:)`); where
  `pack.termsLine` is not `nil`, a `Label` of it under `DesignTokens.Symbols.playerPack` in `.subheadline` and
  `.secondary` ("5 sessions for €210", the words every screen says a pack's terms in). So the card reads the
  same to whoever posted the row and to the other side and names nobody. Until 2026-12-13 the line under
  the caption was a sentence, `pack.updateSentence(isOwn:person:offer:)` with `message.shownSenderName` and
  the offer in bold ("You asked for a pack of **Lesson**", "**Piotr** asks for a pack of **Lesson**"), which
  said the caption a second time, and the terms stood under `DesignTokens.Symbols.price` as "5 sessions ·
  €210". It has no `BookingCardHead` and no clock line: a pack has no time. The identifier is
  `AccessibilityIdentifiers.packUpdateCard(message.id)` (`pack-update-<message id>`), on the surface's button,
  and the chevron's accessibility label is `openLabel` ("Open my sessions" or "Open my coaching"), so
  VoiceOver reads the caption, the offer, the terms and where the tap leads as one element.
- `[MessageComposer.swift:MessageComposer]` The menu button only when `attachmentsEnabled || canCreatePolls`
  (`onPoll` nil unless `canCreatePolls`); send `.disabled(!canSend)`; the cooldown caption wins over the counter;
  Return goes through `ReturnKeyPolicy.action(modifiers:canSend:)`; a new `replyTarget` focuses the field. Its
  height, padding included, goes to `giveBack.measured(_:isAtRest:)` on every change, `isAtRest` meaning no draft
  text, no `replyTarget`, no attachments and no caption; `send()` (the button and a hardware Return) calls
  `giveBack.draftSent()` before the send, and only when `viewModel.canSend`; a poll, sent from its sheet, announces
  nothing.
- `[PinnedBar.swift:PinnedBar]`, `[ChatTranscript+Pins.swift:ChatTranscript.pinnedBar]` The bar exists only with
  pins; the index is normalised by `PinnedBarPosition.shown`; unpin only when `canChangePins`; a tap reveals then
  steps back; the index resets when the pin ids change (`[ChatTranscript.swift:ChatTranscript]`, the `onChange` on
  the pin ids).
- `[MessageBubble.swift:MessageBubble]` Order: `isDeleted`, else `poll`, else content; the tombstone is italic in
  `BubbleInk(own:).secondary` (white at `DesignTokens.Opacity.secondaryOnAccent` on the caller's bubble, never
  `.secondary`, which turns grey on the accent); avatar column only for others,
  avatar and name only on the first bubble of a run, the time (`RunTimeLine`) under the last; the identifier
  prefers `clientMessageId`.
  A deleted sender (the account tombstone, distinct from `isDeleted`) draws the glyph avatar, the localized name and
  no profile link (2026-11-07). The photo beside a bubble (2026-12-22) is the row's `senderPhoto`, which the
  timeline takes from the room's roster (`../Models/EGM.md`), so it shows for a sender who is a member with a
  photo, on the first bubble of a run as the initials do; the initials stand until it arrives and for everyone
  else, a deleted sender's glyph circle is given no photo, and the caller's own bubbles have no avatar column.
- `[BubbleContent.swift:BubbleContent]`, `[MessageLinkOpening.swift:View.messageLinkOpening]` Links (2026-12-03): the
  `http` and `https` addresses in a message's words are underlined link runs in the bubble's own ink (the tint is
  `BubbleInk.primary`, since the accent would vanish on the caller's fill), in stored and unsent bubbles alike; an
  address that would open another host than the one its words show (a look-alike name in another script) is left plain
  text by `MessageLinks`; quotes and the pinned bar stay plain text. A tap asks `MessageLinkOpener.takes(_:)`: only a
  URL that reads as the app's invite link reaches `InviteLinkRouter.receive(_:)`, and an answer of `true` there (the
  link kept) is `.handled`, so its join sheet opens in the app — the system never hands an app its own universal link
  back, it would open the browser; since 2026-12-11 (Phase 2) a coach's share link is `.handled` too, in a build
  with coaches: what the invite router did not take is offered to `dependencies.coachLinks`, which shows that
  coach's page on the Coaches tab (`../Services/EGM.md`); anything else, an invite link in a build without group
  chats and a coach's link in a build without coaches included, is
  `.systemAction`, the browser. The replaced `\.openURL` is the environment's for the whole transcript, so it answers
  every `openURL` raised under it. Known and accepted: an invite link tapped in a chat shown inside the profile sheet
  closes that sheet, the root's join sheet taking its place (`receive(_:)` clears `navigation.isProfilePresented`).
- `[BubbleContent.swift:View.bubbleFill]` A plain `BubbleInk.background` colour in a rounded rect; a media-only
  bubble (`BubbleFill.standsAlone`) has no fill and no padding. `[QuoteBlock.swift:QuoteStack]` width is the widest
  subview measured as `min(unconstrained, at the offered width)`; subviews stack top to bottom.
- `[RunTimeLine.swift:RunTimeLine]` The last bubble of a run shows `MessageTimestamp` under it; a bubble that runs on
  shows it only while `retiringTime > 0`, inside `RowReveal(fraction: retiringTime)` on its `side` at opacity
  `retiringTime` squared, so the line gives its room and its strength up together on the arriving row's clock and
  the rows above never step down in one frame; otherwise nothing. The line carries its own top padding
  (`DesignTokens.Spacing.xs`; the two bubbles' stacks have no spacing), so its room goes with it.
- `[PendingMessageBubble.swift:PendingMessageBubble]` Retry, Delete, the failed glyph and the tap gate on `hasFailed`;
  a failed bubble shows the hint where the time would be, any other its time from the first frame through
  `RunTimeLine` (`message.sentAt`, the device's clock until the stored message brings the backend's; `isLastInRun`,
  `retiringTime`), drawn as the stored bubble will be, so the confirmation changes nothing a reader sees;
  a pending poll is `poll.preview`, disabled. `[MessageContextMenu.swift:MessageContextMenu]` renders only
  `items.offers(...)`; role rules live in `MessageMenuItems`.
- `[PollBubble.swift:PollBubble]` Pills disable once `hasVoted`; single-answer votes on tap, multiple-answer toggles
  `ticked` and sends from Vote (disabled while empty), so `onVote` never gets `[]`; View votes only when `hasVoted &&
  !isAnonymous`. `[PollComposerSheet.swift:PollComposerSheet]` two options to start, anonymous on; remove only above
  `AppConfig.Chat.Polls.minOptions`; Add only while `draft.canAddOption`; Send gated and re-checked on
  `draft.isValid`. `[PollVotersSheet.swift:PollVotersSheet]` dismisses when `voters(of:)` answers `nil`. It is one
  `List` from the first frame (2026-12-10; a `ProgressView` lay over the list until then): each option's section
  draws `option.voterSlots(in: voters)` (`../Models/EGM.md`), so before the answer it holds the header with the
  message's count and one blank row per counted vote ("Nobody yet" for none), drawn unseen and hidden from
  accessibility (its name is `AppBranding.lineHolder`, `lily/Config/AppBranding+LineHolder.swift`, the one
  constant for text that only holds a line's height; a private constant of the sheet until the second review
  of 2026-12-10), and the answer puts each voter on the row at their position, fading in over `Animation.arrival`
  (`lily/Core/UI/Layout/ArrivalFade.swift`). Rows are identified by position, so nothing is removed or inserted
  unless the answer counts differently from the message, and the list keeps its scroll offset and VoiceOver's
  focus; the header's count is the slots' count, so it never disagrees with the rows. A `LoadingSpace` lies over
  the list while `voters == nil`, so VoiceOver hears the wait.
- `[AttachmentMenuButton.swift:AttachmentMenuButton]` Media items only when `offersAttachments`, disabled when
  `isFull`; Camera only when `CameraPicker.isAvailable || picksWithoutPicker`; `maxSelectionCount =
  max(remainingSlots, 1)`. `[AttachmentStrip.swift:AttachmentDraftTile]` preview by `draft.kind`, overlay by
  `draft.state`. `[QuickLookPreview.swift:QuickLookPreview]` removes the preview file only on a non-nil to nil change.
- No spinner stands for an attachment in flight (2026-12-10). `[AttachmentTile.swift:AttachmentTile]` draws the
  bare `Color.lilySurface` tile while `isLoading`, with a `LoadingSpace` on it for VoiceOver (a strip tile's is
  reachable; a stored tile's button keeps its own label), and brings the picture, or the faint glyph of one that
  failed, in by its `fades` input, a fact the caller knows before the wait ends, never a guess from how long the
  wait took: at once when `false` (`.animation(nil, value: phase)`, which also strips an animation the update came
  with), over `Animation.arrival` when `true`. `[ImageAttachmentView.swift:ImageAttachmentView]` and
  `[VideoAttachmentView.swift:VideoAttachmentView]` pass `picture.wasFetched`: a thumbnail the cache held is
  drawn at once (a room of pictures seen before, the stored bubble taking the unsent one's place, since
  `confirmPending` seeds the cache first), one that had to be fetched fades in, and so does the glyph of a fetch
  that failed, while a video without a thumbnail shows its stand-in at once. `[AttachmentTile.swift:LocalImage]`
  passes its private `awaitedPreparer`, set by its task while `isPreparing`: a file that was there when the tile
  first stood is drawn at once (the unsent bubble), one the tile waited on the preparer for fades in (a
  just-picked item in the strip). The fade is keyed by the tile's phase (waiting, picture, unavailable), so one
  picture replacing another fades nothing.
  `[FileAttachmentCard.swift:FileCard]` always draws the size line: unseen and hidden from accessibility while
  `isPreparing` (the line keeps its room, the name never moves; a `LoadingSpace` over it tells VoiceOver), fading
  to `DesignTokens.Opacity.fileCaption` over `Animation.arrival` when the preparer answers. Neither dims: the unsent bubble draws as the
  stored one. An upload and a file's or clip's download keep their `ProgressRing`, which shows a share, not a wait.
- `[AttachmentGallery.swift:AttachmentGallery]` Only `.image` and `.video` become tiles, files become cards, split by
  `GalleryLayout.partition`; the overflow tile stands for every hidden picture. `[AttachmentGallery.swift:GalleryGrid]`
  a single tile fits its aspect capped at `DesignTokens.Layout.galleryMaxHeight`; the "+N" scrim only where
  `layout.showsOverflow(at:)`.
- `[AttachmentImageLoad.swift:AttachmentImageLoad]` `available == false` fails without a download; `wasFetched`
  is set at the start of each `load`, before its first suspension: `loader.cachedFile(for:variant:) == nil`, so
  `false` for what the cache held (the full object standing in for a missing thumbnail included) and for
  `available == false`, `true` for a download whatever it ends in; a cancellation leaves `image` and `failed`
  untouched; undecodable bytes count as failed, as does a picture whose header declares
  more pixels than the cap, which alone logs one `.chat` warning naming the id and the declared size; the picture is
  decoded at `variant.maxDecodedDimension` (512 for a tile, even when the loader hands over the full object, 2048 for
  the viewer). `[VideoAttachmentView.swift:VideoAttachmentView]` passes
  `available: thumbnailUrl != nil`.
- `[AttachmentViewerSheet.swift:AttachmentViewerSheet]` The pan is taken only while `motion.takesDrag` and the
  picture is not zoomed; `stage()` sets `hero.moving` only when `ViewerMotion.movesPicture(hasPicture:hasTile:motion:)`
  holds (a picture, a tile and `\.motion.allowsMovement`), else the pager fades in place and a drag offsets it;
  picture priority `hero.preloaded`, `pictures.byID` (the observable `LoadedPictures`, read by `stage()` outside any body), `hero.thumbnail`, `layout.previews`; the backdrop covers the
  screen unless a picture moves (then `ViewerGeometry.overComposer` only); `presentationBackground(.clear)`.
- `[AttachmentViewerSheet+Motion.swift:AttachmentViewerSheet]` Every move is gated by `ViewerMotion`; `letGo` closes
  only when not cancelled and `ViewerDismissal.closes(drag:velocity:)`; `open()` drives `hero.progress` 1 to 0 on the
  next turn; `close()` drives it to 1 (and `drag` to 0 after a drag); `followTileThenLeave` re-targets `landing`
  only for a tile that moved more than 1 pt; `leave()` dismisses with `disablesAnimations`.
- `[ImageViewerPage.swift:ImageViewerPage]` Zoom settles within `1...DesignTokens.Layout.viewerMaxZoom`; `preloaded`
  skips the load; the stand-in is fetched only without a thumbnail or preload. The page's content follows a
  private phase (2026-12-10): `picture` once a full picture or a stand-in is on hand (the full one still
  sharpens over the stand-in inside that phase, over `viewerSharpen`), `failed` the glyph, `waiting` a
  `LoadingSpace` on the black page; the three cross under `arrivalFade(on: phase)`, so a page that had nothing
  fades its first picture in. Nothing is drawn over a stand-in while the full picture loads (a `ProgressView`
  was until then). A page opened from a tile starts in `picture`, so the viewer's open and close are untouched.
  `[VideoPlayerPage.swift:VideoPlayerPage]` plays only while `isCurrent`; a cancelled load creates no player.
  `[ViewerDismissPan.swift:ViewerDismissPan]` single touch, begins only on `ViewerDismissal.beginsDismissal`, the
  pager's scroll view waits for it to fail.
- `[ViewerMovingPicture.swift:ViewerMovingPicture]`, `[ViewerStage.swift:ViewerStage]` Two hierarchies, one
  animation: each draws its half of the same picture from `hero.progress`, `hero.drag`, `hero.landing ?? tile` in a
  `Canvas` sized to its `ViewerLayer` window; non-interactive, hidden from accessibility; the stage is a `ZStack` of
  the `.underComposer` `ViewerBackdrop` and `ViewerMovingPicture`, and draws nothing unless `hero.moving` is set; the
  sheet draws the `.overBars` backdrop the same way (`ViewerLayer.backdrop` holds the side-of-the-line rule).
- `[SystemMessageRow.swift:SystemMessageRow]` (2026-12-18, the fixes before the merge) A tap with an `onTap` is that
  closure alone, as before. Any other tap spawns a `Task` that awaits `viewModel.destination(for:heldBy: places)` and
  calls `onOpen` only with a destination: what the row leads to is fetched first, so it opens only for the caller who
  tapped, while they still look at the chat they tapped in (`../ViewModels/EGM.md`). The row in `BookingRowView`
  always has an `onTap`, so its `places` is never asked; the session behind it opens through the booking notices'
  opener, which has its own check (`lily/Features/Coaches/Services/BookingNoticeOpener.swift`).
- **2026-12-23.** `PendingMessageBubble`: a failed bubble that cannot be retried (`!message.canRetry`: its files
  left the device) shows `AppBranding.Chat.filesGoneHint` under it and as its glyph's label, takes no tap, has
  no button trait, and its menu is Delete alone; any other failed bubble is as before
  [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble.failedMenu`,
  `PendingMessageBubble.failedHint`]. Not looked at on a simulator: no walk reaches a failed bubble.

- **2026-12-24.** `PendingMessageBubble` reads its hint from `AppBranding.Chat.failedHint(for:)`, draws
  `message.shownAttachments`, and attaches a menu of Stop (`viewModel.stopUploadingAgain`) and Delete while
  `message.isUploadingAgain`; a failed bubble's menu is Retry (only when `canRetry`) and Delete
  [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble`]. `DraftMediaTile` shows
  `ProgressRing` at `downloadRingSize` instead of the play badge while `draft.uploadShare != nil`; `DraftGallery`'s
  file card shows the ring in its trailing slot [`lily/Features/Chat/Views/AttachmentGallery.swift:DraftMediaTile`].
  Not drawn on a simulator yet.

- **2026-12-24, the last polish.** `ChatView` runs `viewModel.retireLandedBubbles()` whenever `viewModel.landedBubbleIDs` changes
  [`lily/Features/Chat/Views/ChatView.swift:ChatView`]. The failed hint under `PendingMessageBubble` is set
  `.multilineTextAlignment(.trailing)` [`lily/Features/Chat/Views/PendingMessageBubble.swift:PendingMessageBubble`].
  `ProgressRing` draws its white arc from twelve o'clock clockwise over `progress` of the circle
  [`lily/Features/Chat/Views/AttachmentStrip.swift:ProgressRing`].
- 2026-12-26. `chatDestination(item:dependencies:)` appends `ChatDestination(group:)` through `\.stackPush`
  and clears the item when the stack hands a path; the item push with its hide token is for a stack that hands
  none [`lily/Features/Chat/Views/ChatDestinations.swift:InPlaceChatPush`]. `ChatView` tells the view model `.active` as well as
  `.background` [`lily/Features/Chat/Views/ChatView.swift:ChatView`]. Verified by the walks
  `LilyGroupsTests.testTheInfoButtonAndASendersNameWorkInAChatOpenedInPlace` and
  `LilyPeopleTests.testTheInfoButtonWorksInAConversationOpenedFromAProfile`.

- **2026-12-25** (LB2-04). `AttachmentMenuButton`'s camera cover holds `CameraScreen`, not `CameraPicker`: the
  person's leave is asked before the system's camera is made (`lily/Features/Chat/Views/AttachmentMenuButton.swift:AttachmentMenuButton`).
- **2026-12-26 (part 11).** `FileAttachmentCard` holds its tap's task (`opening`), cancels it on disappearance (the
  bytes stay cached, nothing opens later, a copy made after the cancel is removed) and hands a failed download
  or copy up through `onFailure`, which `ChatRowView` sends to `ChatViewModel.report(_:during:)` ("Opening a
  file") [`lily/Features/Chat/Views/FileAttachmentCard.swift:open()`]. `QuickLookPreview` removes the copy that
  closed or was replaced (`PreviewFiles.replaced(_:by:)`) [`lily/Features/Chat/Views/QuickLookPreview.swift:QuickLookPreview`]. A failed bubble's menu offers Copy when the bubble has words
  [`lily/Features/Chat/Views/PendingMessageBubble.swift:failedMenu`].

## Side Effects

- `[ChatsView.swift:View.conversationLoads]` `sessionController.restore()`, `myGroups.loadIfStale()`,
  `inbox.loadIfStale()`. Both roots present `NewGroupChatSheet` from the compose button (2026-12-01).
  `[ConversationList.swift:ConversationList]` refresh runs `myGroups.reload()`,
  `inbox.reload()`; the alert runs `makeChatHistoryClearer().clear(group)`; the no-rooms button writes
  `navigation.selectedTab = .explore` (until 2026-12-20, when the button went: the list writes no tab now).
  Navigation: `openInbox()`, `open(chat:)`, `selectedConversation`, the
  `chatPath` binding, `NavigationLink` values (profiles, tournament, group info, inbox, event).
- `[ChatView.swift:ChatView]` `viewModel.appear()` on task, `cancel()` on disappear, `sceneDidEnterBackground()` on
  `.background`, `loadHistory()`; builds `ViewerHero(logger:)` and `ComposerGiveBack()`; `hidesTabBarOnCompact()`;
  `pinnedBottomBar` (2026-12-05), which sets the bottom safe area the transcript and the composer are laid out in.
- `[ChatTranscript.swift:ChatTranscript]` Presents the viewer cover, QuickLook, `PollVotersSheet`, `ReportSheet`
  (`makeReportViewModel(for:title:)`) and the block confirmation — a centered `.alert(item:)` with an explicit
  Cancel since 2026-11-29, a `.confirmationDialog(item:)` before (`viewModel.block(senderOf:)`); `openViewer` runs
  `KeyboardDismissal.dismissAndWait(atMost: AppConfig.Chat.viewerKeyboardWait)` alongside `hero.preload`; `reveal`
  scrolls (`scrollTo(id:anchor: .center)`) and highlights for `DesignTokens.Duration.messageHighlight`;
  `loadOlderPage` calls `viewModel.loadOlder()` and `policy.didNotLoadOlder()` on false; geometry writes `tracker`
  and `hero.viewport`; `.environment(\.viewerHero, hero)`.
- `[MessageLinkOpening.swift:View.messageLinkOpening]` (2026-12-03) A tapped link runs `MessageLinkOpener.takes(_:)`
  (`lily/Features/Chat/Services/MessageLinkOpener.swift`): for the app's invite link, `inviteLinks.receive(url)`
  (`lily/Core/Navigation/InviteLinkRouter.swift`: a kept link clears `navigation.isProfilePresented` and the root
  presents its join sheet, with the router's own `.groups` lines); since 2026-12-11 (Phase 2), for a coach's
  share link, `coachLinks.receive(url)` (`lily/Features/Coaches/Services/CoachLinkRouter.swift`: the Coaches tab
  on Find with the coach's page pushed, and the router's own `.coaches` line); for anything it does not take,
  one info line under
  `.chat`, "A link in a message was opened in the browser" — never the address, since an invite link's token is a
  secret — and the view answers `.systemAction`, which leaves the app for the browser.
- `[ChatTranscript+Scrolling.swift:ChatTranscript.log]` Debug lines "Transcript ... in group" under `.chat` on
  settle, reports while `tracker.logsThisReport` (`AppConfig.Chat.transcriptOpeningLogWindow` after appear) or on an
  action, following transitions, first-page reveal, phase changes, arrival summaries, and one line per room kept
  from the composer ("keeps <n> of <m> pt the composer gave back under the arriving row", points and the group id
  only); `position.scrollTo(id: endMarkerID, anchor: .bottom)` and `scrollTo(y:)`. Since 2026-12-05 the screen's
  coming and going are always logged, so a phone's log shows whether the arrival the policy waits for came:
  `screenArrived()` logs "arrived", or "arrived, the first page still hidden, ..." with the geometry as before
  (only that second line until then), and `screenDeparted()` logs "left the window" before
  `firstPageReveal.departed()` `[ChatTranscript+Scrolling.swift:ChatTranscript.screenArrived]`,
  `[ChatTranscript+Scrolling.swift:ChatTranscript.screenDeparted]`.
  `[ChatTranscript+Scrolling.swift:ChatTranscript.keepRoomGivenBack]` consumes the composer's word through
  `giveBack.claims` and writes `slack`; `[ChatTranscript+Scrolling.swift:ChatTranscript.closeSlack]` is a
  `Task.sleep` until `slack.endsAt`, then the write of `slack = nil`.
- `[ChatRowView.swift:ChatRowView]` `Task.sleep` until `clock.restsAt` (a `.task(id:)` on it), then the write of
  `restedAt`; `viewModel.vote(in:for:)`;
  `SystemRowDestination.open(through: navigation)`. Since 2026-12-11 (Phase 2) a booking's row is
  `BookingRowView`'s, and the `Task` a tapped card spawns is its own, below (until then `ChatRowView` spawned it
  for a tapped `BookingRequestCard`, into `dependencies.bookingNotices.open(for:bookingID:from:)`, 2026-12-07,
  which also bumped the coaches' change counter).
  `[MessageContextMenu.swift:MessageContextMenu]`,
  `[PendingMessageBubble.swift:PendingMessageBubble]` call `startReply(to:)` and `copy(_:)` directly and spawn
  `Task`s into `pin`, `unpin`, `retractVote`, `delete`, `retry`; `discard` runs synchronously under
  `withAnimation(.messageArrival(motion))` (`\.motion`).
  `[SystemMessageRow.swift:SystemMessageRow]` `loadLinkedContent(for:)` on task, `destination(for:)` on tap
  (superseded 2026-12-18, the fixes before the merge: `destination(for:heldBy:)` on tap, with the row's `places`).
- `[BookingRowView.swift:BookingRowView]` (2026-12-11, Phase 2) A tap on a card's surface, or on the plain line,
  spawns a `Task` into `dependencies.bookingNotices.open(for:bookingID:from:tellingTheLists:)` with
  `tellingTheLists: false`: the tab, the pane, the session's page over it and the log line ("Booking <id> opened
  from a conversation on <pane>", `.coaches`, info) are the opener's
  (`docs/egm/lily/Features/Coaches/Services/EGM.md`), and it records no change of the coaches' lists. Since
  2026-12-12 (Phase 3) the tap first reads the side, before the `Task`, through `dependencies.bookingSides` (a
  `BookingSideReader` built for that tap, `../Services/EGM.md`): it reads the room's rows and, where they place
  nobody, the caller's bookings store and coach store as they stand, asks nothing of the backend, and logs one
  `.coaches` debug line when it settles a side past the room ("Booking <id> names no side in its conversation;
  read as the <side>"). The
  plain line also runs `viewModel.loadLinkedContent(for:)` on its task, which fetches nothing for a booking's
  row. Directions calls `EventLocation.openInMaps()` (`MKMapItem.openInMaps()`: leaves the app for Maps).
  Calendar sets `isAddingToCalendar`, and the row presents the system's calendar editor as a sheet
  (`dependencies.calendarEditor`, a `SystemCalendarEditor` built per read; the editor runs outside the app, which
  asks for no calendar access). A `TimelineView(.everyMinute)` re-runs the row's content as each minute starts.
  Since 2026-12-12 (Phase 4) the `Task` goes into the protocol's `openCard(for:bookingID:)`, which makes the
  same call.
- `[PackRowView.swift:PackRowView]` (2026-12-12, Phase 4) Drawing a card reads
  `dependencies.identity.currentUserID` and `dependencies.packNotices.pane(for:)` (through `openLabel(for:)`),
  which reads whether the caller is a coach off the own-coach store and asks nothing of the backend. A tap on
  the card spawns a `Task` into `dependencies.packNotices.openCard(of:readBy:)`: the tab, the pane's root and
  the log line ("Pack <id> opened from a conversation on <pane>", `.coaches`, info) are the opener's
  (`docs/egm/lily/Features/Coaches/Services/EGM.md`); it may read the caller's own coach first, for a reader
  on the coach's side (since 2026-12-14 first only where the own-coach store holds no coach; where it holds
  one the card lands at once and the coach is read behind the landing, when stale; a session's card goes the
  same way), and it records no change of the coaches' lists. The plain line of an unnamed update
  does nothing: no task, no tap, no log. `[PackUpdateCard.swift:PackUpdateCard]` has no effect of its own.
- `[MessageComposer.swift:MessageComposer]` A `.task(id: cooldownUntil)` ticking every `AppConfig.Chat.cooldownTick`
  while cooling down; `send()`, `sendPoll(_:)`, `cancelReply()`; keyboard focus; the poll sheet; writes to the
  shared `ComposerGiveBack` (`measured(_:isAtRest:)` from `onGeometryChange`, `draftSent()` on a send).
- `[AttachmentMenuButton.swift:AttachmentMenuButton]` Presents `PhotosPicker`, the camera cover, `fileImporter`;
  calls `attachments.add(pickerItems:)`, `add(cameraImage:)`, `add(fileURLs:)`, `noteFileImportFailure`, the
  `...WithoutPicker()` fixtures. `[AttachmentStrip.swift:AttachmentStrip]` `attachments.remove`, `retry`.
  `CameraPicker` (`lily/Core/Media/Views` since 2026-12-22) the system camera. `[QuickLookPreview.swift:QuickLookPreview]`
  `.quickLookPreview`, `PreviewFiles.remove(previous)`.
- `[FileAttachmentCard.swift:FileAttachmentCard]` `loader.cachedFile(for:)`, `loader.previewFile(for:in:)` with
  progress. `[ImageAttachmentView.swift:ImageAttachmentView]`, `[VideoAttachmentView.swift:VideoAttachmentView]` load
  the `.thumbnail` through `AttachmentLoader` and write `hero?.noteThumbnail(_:for:)`.
  `[AttachmentImageLoad.swift:AttachmentImageLoad.load]` `loader.cachedFile(for:variant:)` (one more cache
  lookup, which counts as a use), `loader.file(for:variant:in:)`, then `ImageFile.load(_:maxDimension:)` (`lily/Core/Media/Services/ImageFile.swift` since 2026-12-22, `lily/Features/Chat/Services/ImageFile.swift` before; a detached ImageIO decode) and
  `loader.logger.warning` for a header over the cap; `[AttachmentTile.swift:LocalImage]` the same decode for a draft's
  file.
- `[AttachmentViewerSheet.swift:AttachmentViewerSheet]` Writes `hero.shownID`, `hero.moving`, `forgetPreloaded()`,
  `endMove()`, `driver.cancel()`; a `ShareLink` (`ShareControl`) whose sheet offers Save Image because the app target
  sets `NSPhotoLibraryAddUsageDescription` (`project.pbxproj`, translated in `lily/InfoPlist.xcstrings`); without it
  iOS 26 withholds the row; installs the pan recognizer.
  `[AttachmentViewerSheet+Motion.swift:AttachmentViewerSheet]` `driver.run` writes `hero.progress`, `hero.drag`,
  `hero.landing` every frame; `hero.log(...)`; `dismiss()` in a `Transaction` with `disablesAnimations`.
  `[ViewerHeroSource.swift:ViewerHeroSource]` `hero.place(TileGeometry, for:)` on frame change, `nil` on disappear.
- `[ImageViewerPage.swift:ImageViewerPage]` Two `AttachmentImageLoad` loads (`.full`, `.thumbnail`).
  `[VideoPlayerPage.swift:VideoPlayerPage]` `loader.previewFile` with progress, `AVPlayer` play and pause,
  `PreviewFiles.remove` on stop and cancellation.
- `[SystemMessageRow.swift:SystemMessageRow]` (2026-12-18, the fixes before the merge) `loadLinkedContent(for:)` on
  task as before; on a tap without `onTap`, one unstructured `Task` into `destination(for:heldBy:)`, then `onOpen`.
  Nothing is pushed for a caller who went back, changed tab or whose session ended while the fetch was out.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). The logic these views delegate to is pinned under
  `lilyTests/Chat`: `TranscriptScrollPolicyTests` (+Appends, +Pages, +ShortRooms, +Arrivals; the last two hold the
  rules the transcript's `isRowArriving` and its empty loaded room's `hasRows` feed; the base file holds the two
  for `isScreenArriving`, `anOffsetThatFallsWhileTheScreenArrivesIsNoScrollUp` and
  `theSameFallOnceTheScreenIsOnEndsFollowing`, 2026-12-05), `TranscriptArrivalsTests`
  (`isArriving`, `retiringTimes`), `RowClockTests` (the clock `ChatRowView` draws from), `ComposerSlackTests` (the
  height `ComposerSlackSpace` takes), `ComposerGiveBackTests` (what the composer announces and the transcript
  claims), `ChatTimelineTests`
  (`unsentMessagesFormARunOfTheirOwn`: the `isLastInRun` an unsent bubble is handed), `MessageArrivalCurveTests`,
  `MessageArrivalTests` (the removal's scale and the spring under Reduce Motion),
  `ReturnKeyPolicyTests`, `PinnedBarPositionTests`, `ChatClearPromptTests`, `ConversationSelectionTests`,
  `BubbleFillTests`, `GalleryLayoutTests`, `AttachmentImageLoadTests` (2026-12-10: also which picture is drawn at
  once and which fades in, pinned where the fact is recorded: `wasFetched` is `false` in
  `aCachedPictureIsDecodedAndHandedBack`, `aTileWithoutAThumbnailDecodesTheFullObjectAtTheThumbnailsSide` and
  `aMissingObjectFailsWithoutARequest`, `true` in `aRefusedDownloadFailsWithoutAPicture` and
  `bytesThatAreNoPictureFail`, stands while the link's refresh is held in `aFetchIsKnownBeforeItLands`, and is each
  load's own in `aLoadTheCacheServesAfterAFetchIsDrawnAtOnce`; `LocalImage`'s `awaitedPreparer` and both fades are
  seen on a simulator only), `AttachmentVariantTests`, `ImageFileTests`, `FileAttachmentCardTests`, `PollTests`
  (2026-12-10: the voters sheet's rows, `../Models/EGM.md`), `ConversationListStateTests` (2026-12-10: `ConversationList.roomsState(of:)`, a conversation alone is content
  where Home's `listState` is empty, the kept rooms from the first frame, a reload over an empty answer keeps the
  empty state), `FirstPageRevealTests.oneWaitCoversTheLoadAndTheSettling` (in `../State/EGM.md`'s suite),
  `ViewerMotionTests`, `ViewerDismissalTests`, `ViewerGeometryTests`, and, 2026-12-03, `MessageLinksTests` (which
  addresses link) and `MessageLinkOpenerTests` (where a tap leads: the browser branch with its one log line, the
  invite link kept, the invite link in a build without group chats; since 2026-12-11 (Phase 2) a coach's share
  link taken, left to the browser in a build without coaches or without coach links, and every other link left
  where it went: `aCoachsShareLinkOpensTheirPageInTheApp`, `aCoachLinkNobodyTakesGoesToTheBrowser`,
  `theCoachLinksLeaveEveryOtherLinkWhereItWent`). Rendering: `./scripts/ci.sh ui`
  (`LilyChatTests` and its `+Area` files in `lilyUITests`; `+Links`, 2026-12-03: `testAWebAddressInAMessageIsALink`,
  the address is a link in the bubble, not tapped, since that would leave for the browser, and
  `testAnInviteLinkInAMessageOpensTheJoinSheet`; the compose button, a group chat's info label and the
  chat following its info screen on Back in `LilyGroupChatTests`). No UI test taps a link that leaves for the
  browser; the opener's unit test pins that branch and its log line.
- The session request's card (2026-12-07). On screen: `lilyUITests/LilyCoachReviewTests.swift`,
  `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest`
  (renamed 2026-12-11; `./scripts/ci.sh ui`):
  as the mock coach, the conversation with Piotr, opened from the Coaching pane, carries a button whose identifier
  begins with `booking-request-` and whose label holds "Piotr asks for Lesson" and the note; tapping it shows the
  session's page (titled "Session", with the coach's two answers) and leaves the conversation behind, and Back
  from there shows the Coaching pane with the request and the tab bar back and hittable. The row behind
  the card is pinned by `lilyTests/Chat/BookingRequestRowTests.swift`
  (`../Models/EGM.md`), the rows a mock conversation carries and the booker's side by
  `lilyTests/App/AppDependenciesCoachNoticeTests.swift`,
  `AppDependenciesCoachNoticeTests.aConversationCarriesTheRequestAndANotificationOpensItsPane`, and the card's
  absence in a build without the coaches flag by `CoachesFlagTests.aConversationShowsNoRequestCard`
  (`lilyTests/Coaches/CoachesFlagTests.swift`, on the timeline, not on screen). No test reads the
  card's bold runs, the "You asked for" wording on screen or the chevron's label.
- The cards of what became of a session (2026-12-11, Phase 2). What the cards read from the row is pinned under
  `lilyTests/Chat` (`./scripts/ci.sh unit`, `../Models/EGM.md`): `BookingUpdateCardTests` (the reader's side
  that the tap opens, `theReadersSideFollowsFromWhoPostedTheRowAndWhatHappened` and
  `aRowThatDoesNotSayWhoActedPlacesNobody` (named `aRowThatDoesNotSayWhoActedReadsAsTheBookers` until
  2026-12-12, Phase 3); the caption and the sentence,
  `theCardSaysWhatHappenedAndOnACancellationWhoCalledItOff`; the place line,
  `aConfirmedSessionSaysWhereTheTwoMeet`; when the controls stand,
  `theWayThereAndTheCalendarAreOfferedUntilTheSessionEnds` and
  `aLaterCancellationCallsTheConfirmedSessionOff` (named `aCancellationAmongTheRowsCallsTheConfirmedSessionOff`
  until 2026-12-12, Phase 3); the calendar's draft,
  `theCalendarDraftIsTheSessionAsTheRowTellsIt`) and `BookingUpdateRowTests`
  (`anUpdateThisBuildCannotNameReadsAsOneLineAndAnyMarksTheCoachesListsStale`: the plain line's words). That a
  tap which tells the lists nothing marks nothing stale is the opener's, pinned by
  `BookingNoticeOpenerTests.aConversationsCardOpensTheSessionAndMarksNothingStale`
  (`lilyTests/Coaches/BookingNoticeTests.swift`). On screen (`./scripts/ci.sh ui`), against the mock world, with
  the helpers in `lilyUITests/LilyUITestCase+BookingCards.swift`
  (`assertTheConversationShowsAConfirmedSessionsCard(offer:place:)`: a button whose identifier begins with
  `booking-update-` and whose label holds "Session confirmed", the offer and the place; the buttons beginning
  `booking-directions-` and `booking-calendar-`, labelled "Directions" and "Add to calendar", inside the card's
  frame and each hittable; `tapTheSurface(of:)` taps the card above its controls):
  `lilyUITests/LilyCoachBookingTests+ChatCards.swift`,
  `LilyCoachBookingTests.testAConfirmedSessionsCardInTheConversationOpensTheSession` (the player: the
  conversation with Aylin, opened from the next session's card, carries her approval as the card; a tap on its
  surface shows the session's page, "Confirmed", naming the coach, and leaves the conversation behind; Message
  there opens the conversation again and the card leads back to the page; Back shows My sessions selected) and
  `lilyUITests/LilyCoachingTests+ChatCards.swift`,
  `LilyCoachingTests.testTheCoachsConfirmedSessionCardInTheConversationOpensTheSession` (the mock coach: the
  conversation with Mia carries the coach's own approval as the card; a tap opens the session's page and Back
  shows the Coaching pane selected). Not rendered by a test: the declined and the cancelled card, a confirmed
  card without its controls (the session ended or called off), the plain line of an unknown update, the
  controls under each other, the bold runs. No test taps Directions (it leaves for Maps) or Calendar, so the
  calendar sheet and its draft's default zone are not pinned on screen; no test asserts in the view that the
  tap passes `tellingTheLists: false`.
- The cards of a new time and of the notes (2026-12-12, Phase 3). What the cards read from the row is pinned
  under `lilyTests/Chat` (`./scripts/ci.sh unit`, `../Models/EGM.md`) by `BookingSessionChangeRowTests`: the
  captions and the sentences for both readers and the lower voice's rule,
  `theCardSaysWhatHappenedFromTheReadersSide`; which times are shown,
  `aProposalShowsTheProposedTimeOverTheOneItWouldReplace`, `aProposalsCardNamesBothItsDaysByTheDate` and
  `aProposalReadsWithoutItsEndAndWithoutItsTime`; the place line and when the controls stand,
  `aSessionMovedToANewTimeOffersTheWayThereUntilThatTimeEnds` and `aLaterMoveTakesTheControlsOffTheCardBeforeIt`;
  that each is a card and not the plain line, `theTimelineShowsEachAsASystemRow`. The side the tap opens is
  pinned by `theReadersSideOfANewTimeFollowsFromTheBookingsOtherRows` and `aRowThatNamesItsSideIsReadByItself`
  in that suite and by `BookingSideReaderTests` (`../Services/EGM.md`), whose
  `aCoachWhoTapsANewTimeThatStandsAloneLandsOverCoaching` hands the reader's answer to the opener as the row's
  tap does. On screen (`./scripts/ci.sh ui`), against the mock world:
  `lilyUITests/LilyCoachBookingTests+NewTimeTold.swift`,
  `LilyCoachBookingTests.testANewTimeProposedStandsInTheConversationAndItsCardOpensTheSession` (the player: the
  conversation with Marta, opened from her page, carries a button whose identifier begins with
  `booking-update-` and whose label holds "New time proposed", "Private lesson" and "Instead of", and neither
  "Today" nor "Tomorrow"; a tap on its surface shows the session's page, naming Marta as its coach, and leaves
  the conversation behind; Back shows the Coaches root). The same file's
  `testTheInboxTellsOfANewTimeAndItsNoticeOpensTheSession` is the inbox's
  (`docs/egm/lily/Features/Inbox/Views/EGM.md`). `lilyUITests/LilyCoachingTests+Notes.swift` reaches a finished
  session through a card: in `testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem` and
  `testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain` the mock coach opens the
  conversation with Piotr and taps the surface of the lower of its "Session confirmed" cards, which opens that
  session's page; neither looks for the notes' card afterwards. The two confirmed-card tests above find their
  pane through `assertCoachPaneIsShown(_:_:)` (`lilyUITests/LilyUITestCase+CoachPanes.swift`) since 2026-12-12,
  the panes' titles carrying counts. Not rendered by a test: the cards of a new time accepted (with or without its
  controls), declined and withdrawn (the lower voice) and of the notes; a proposal's card on the coach's side;
  the controls leaving an approval's card once a later row moved its session; a proposal that names no time.
  No UI test taps a card whose side the room's rows do not tell, so the reader's read of the stores is pinned
  by its unit suite alone, and the UI test of the proposal's card does not assert which pane the session
  opened over.
- A pack's card (2026-12-12, Phase 4). What the card reads from the row is pinned under `./scripts/ci.sh unit`
  by `lilyTests/Chat/PackUpdateCardTests.swift` and `lilyTests/Chat/PackUpdateRowTests.swift`
  ([`../Models/EGM.md`](../Models/EGM.md): the captions over the offer's name, the same to both readers
  since 2026-12-13, the terms line, the deleted sender's name, `leadsToItsPane`, the plain line's words); what the card says of its tap and where the tap
  lands by `lilyTests/Inbox/PackNoticeOpenerTests.swift` (`whatACardSaysOfItsTapIsWhereTheTapLands`,
  `aCoachTheStoreLearnsOfAtTheTapLandsOnCoachingAndTheLabelFollows`,
  `aConversationsCardLandsOnThePaneAndMarksNothingStale`, `theCardsTapIsNoNewsOfItsPack`) and, through the
  composition root, `AppDependenciesPackNoticeTests.aConversationCarriesThePacksRowsAndATappedNotificationOpensItsPane`.
  No unit test renders `PackRowView`, `PackUpdateCard` or `SystemMessageLine`. As rendered, against the mock
  world (`./scripts/ci.sh ui`, or `-only-testing:lilyUITests/LilyCoachBookingTests` and
  `lilyUITests/LilyCoachingTests`), both through the shared `packCard(saying:)`
  (`lilyUITests/LilyCoachBookingTests+PackCards.swift`), which finds a button whose identifier begins
  `pack-update-` and whose label holds the caption:
  `LilyCoachBookingTests.testAPackConfirmedStandsInTheConversationAndItsCardLandsOnMySessions` (the
  conversation with Marta opened from her page: the card's label holds "Pack confirmed", "Private lesson",
  "5 sessions for" and "Open my sessions", and since 2026-12-13 not the words "pack of", the sentence the
  card no longer has; a tap lands on the Coaches root with My sessions shown and the conversation gone) and
  `LilyCoachingTests.testThePacksCardInAClientsConversationLandsOnTheCoachingPane`
  (`lilyUITests/LilyCoachingTests+PackCards.swift`, under `-mock-coach`: the conversation with Mia is started
  from her session's card, left, and opened again from Chats while the Coaches root shows Find; the card's
  label holds "Lesson", "5 sessions for" and "Open my coaching", and a tap lands on the Coaching pane). Not
  rendered by a test: the cards of a request, a decline, a withdrawal and a close, a card without its offer or
  its terms, the plain line of an unnamed update (and that nothing on it can be tapped), and a session's card
  of a sender whose account is gone. After the review's fixes of the evening of 2026-12-12 nothing could be
  run on a simulator: the tree compiles for all three targets and lints, and the unit and UI numbers are owed
  (`docs/notes/coaches.md`, "Phase 4", Verification).
- The composer's mount and the room's following (2026-12-05; `docs/notes/chat.md`, same date). That a room just
  opened follows its bottom, so the keyboard carries the newest message up, is asserted by
  `assertTheNewestMessageIsAboveTheComposer` (`lilyUITests/LilyChatTests+Composer.swift`: the newest line's foot
  at or above the composer's top, the keyboard up), used by `testTappingTheTranscriptDismissesTheKeyboard` and
  `testTheKeyboardStaysDownAfterComingBackToTheRoom`. With the policy's `!isScreenArriving` clause removed both
  fail (the newest line at y 720, the composer at 491) and the unit test fails with two issues; with it all pass.
  Where the composer stands during a push is seen on film only, XCUITest reading frames once the app is idle,
  after the push. Evidence, iPhone 17 Pro simulator (iOS 26.5),
  `~/.claude/projects/<project>/reviews/2026-12-05-corrections/`: `sim-before-chat-composer-drops-frames.png`
  (the old mount); `sim-found-transcript-left-under-keyboard-old-vs-first-fix.png`,
  `log-found-policy-stops-following-on-push.txt` (the regression as found) and
  `log-final-tree-room-opening-follows.txt` (the room opening on the final tree); and the final tree's sheets,
  each `sim-final-tree-chat-<name>-frames.png`: `push`, `keyboard`, `keyboard-down`, `send`, `back-from-group`
  and `keyboard-after-back`, with `pop` from the earlier film, valid for the pop only (`push`, `keyboard` and
  `keyboard-down` filmed again 2026-12-06 on the form that adds the window's room as a clear inset, the others
  from the padding form, the same layout at rest; `log-keystrokes-lost-at-the-composers-line-wrap.txt` tables
  why the padding went: under XCUITest's typing a key was lost as the composer took its second line in 6 to 9
  of 16 typings of a 49-character link, against 1 or 2 of 16 on the old mount and with the clear inset; the
  `lily/Core/UI/Layout` contract). The earlier chat sheets
  showed the composer and not the rows, and are replaced by these. Two scratch runs, logged and not tests:
  `log-final-tree-cancelled-back-swipe-and-wrapped-retype.txt` (a back swipe cancelled on the group's screen,
  then the real way back and the keyboard: the newest row at y 399 above the composer at 491) and
  `log-final-tree-room-from-link-without-push-follows.txt` (a room joined from an invite link at launch, with a
  scratch history of 14 rows: the insets' change starts a glide, the room stays following and the keyboard
  carries the rows). The rules `standsOnTheWindow()` applies are pinned by `lilyTests/UI/WindowFootTests.swift`.
  The phone (iOS 27) has not been checked.
- The corrections of 2026-12-13 (the surface on `OpenableCard`, the card capsules, the two new captions). Run:
  `./scripts/ci.sh unit` for what the cards say (`BookingExpiredRowTests.theCardIsWordedForEachSideAndBlamesNobody`,
  `BookingWithdrawnRowTests.theCardSaysAWithdrawalToEachSideAndNoCancellation`, `lilyTests/Chat/`; the views
  themselves hold no logic a unit test reaches). On a simulator (`./scripts/ci.sh ui`):
  `LilyCoachBookingTests.testAWithdrawnRequestLeavesItsCardInTheConversationWithTheCoach`
  (`lilyUITests/LilyCoachBookingTests+Withdrawal.swift`: a request withdrawn after the question on My sessions,
  then its "Request withdrawn" card in the conversation with the coach), and the walks of 2026-12-11 that open a
  session from its confirmed card still stand for the surface's tap
  (`testAConfirmedSessionsCardInTheConversationOpensTheSession`,
  `testTheCoachsConfirmedSessionCardInTheConversationOpensTheSession`). Not walked by any test: a "Request
  expired" card (the mock world's clock is not advanced past a request's start in a UI run), the press feedback
  of a card, a tap beside a capsule on a chat card (the lists' cards have that walk,
  `LilyCoachBookingTests.testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules`), the two
  capsules under each other, and a confirmed card of a session without a venue. No run and no screenshot of
  these is recorded here; check them as rendered.
- (2026-12-14, after the judges looked) The look of a card's controls is Core's and is pinned there, under
  `./scripts/ci.sh unit`: `CardControlLayoutTests` (`aCapsulesTapRoomTakesNoRoomInTheLayout`,
  `everyCapsuleIsOneHeightWithAGlyphOrWithout`, `lilyTests/UI/CardControlLayoutTests.swift`) and
  `LineCapsuleTests` (`lilyTests/UI/LineCapsuleTests.swift`); no test of this directory draws Directions and
  Calendar as they now look, and no screenshot of the conversation's card after the change is recorded here.
  Known and left for the owner: a session opened from a conversation's card appears with no push, and the tab
  bar shows until the page's `hidesTabBarOnCompact()` fades it. The tap goes through
  `BookingNoticeOpening.openCard(for:bookingID:)` to `AppNavigation.showCoaches(_:pushing:)`, which selects the
  Coaches tab and swaps in a new stack with the session's page on it
  (`[lily/Core/Navigation/AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:pushing:)]`); the behaviour is the
  landing's own and older than the round.
- The system row's tap (2026-12-18, the fixes before the merge): the rule is the view model's and is pinned there,
  `lilyTests/Chat/SystemRowTapPlaceTests.swift` (`../ViewModels/EGM.md`). Not pinned by a test: that the row hands its
  `places` to that call (no hosted or UI test taps a system row and leaves before the fetch answers). The gate:
  the merge gate of 2026-12-18.
- The sender's photo beside a bubble (2026-12-22): what the row carries is pinned by
  `lilyTests/Media/PhotoWireTests.aBubbleWearsItsSendersPhotoFromTheRoster`; that `MessageBubble` hands it to its
  circle is view code, seen as rendered in the chat walks of the mock world, where two members in three wear a
  drawn portrait. No test asserts a photo in a bubble.

- **2026-12-24, the last polish.** `ProgressRingInkTests` (the arc read off a picture at seven shares); `ChatViewModelLandedBubbleTests`
  for what the screen's watch calls; `PendingBubbleHintInkTests` (the hint's two lines end at the bubble's edge,
  read off a picture of the row in Russian). The watch itself is not under a test.
- 2026-12-26 (part 11): no view test; the logic is in `PreviewFilesTests` and `ChatViewModelDeadEndTests`. Unseen on a simulator.

### The follow-up after the merge, 2026-12-26 (part 11)

- `ChatsSplitView` keeps its selection while the room is among `MyGroupsStore.heldRooms` and its detail column
  draws `heldRoom(id:)` [`lily/Features/Chat/Views/ChatsSplitView.swift:ChatsSplitView.selectionIsAvailable`]:
  a room whose row left the sidebar by an answer of Mine alone (a game's room that aged out, an answer of a
  lagging index) stays open, as a pushed chat does on a phone. Every real exit still ends in
  `MyGroupsStore.remove(id:)` and empties the detail. Not seen on an iPad.
- Every `#Preview` of this directory stands inside `#if DEBUG` (`ci.sh lint`).
