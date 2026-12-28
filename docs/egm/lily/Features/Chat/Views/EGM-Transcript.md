# Chat: Views, the transcript

Source: `lily/Features/Chat/Views/` (`ChatTranscript.swift`, `ChatTranscript+Pins.swift`,
`ChatTranscript+Scrolling.swift`, `ChatRowView.swift`, `DaySeparator.swift`, `SystemMessageRow.swift`,
`MessageArrival.swift`, `RowReveal.swift`, `RunTimeLine.swift`, `ArrivalTracker.swift`, `ScrollTracker.swift`,
`ComposerSlackSpace.swift`, `TranscriptWidth.swift`). One part of the directory's contract; the index is
[`EGM.md`](EGM.md).

The scrolling list of a chat: it draws the view model's rows, hands every geometry report and scroll phase to
`TranscriptScrollPolicy` and applies the action it answers, draws a row's arrival from a clock, and presents the
viewer, QuickLook, the voters' sheet and the block confirmation.

The transcript decides no scroll rule itself: every rule is the policy's (`lily/Features/Chat/Models`). A pin
scrolls the end marker, never the bottom edge or a computed offset. A row's structure never changes when its
arrival ends. Nothing here calls a repository.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

- `ChatTranscript`: the list; built by `ChatView` with the room's `ViewerHero` and `ComposerGiveBack`; `endMarkerID`
  is the id of the zero-height view after the rows [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript`].
- `TranscriptScrollPolicy.Snapshot.init(_:)`: a snapshot from a `ScrollGeometry`
  [`lily/Features/Chat/Views/ChatTranscript.swift:Snapshot`].
- `ChatRowView`: one row (a day chip, a bubble, a system note or card, an unsent message), `Equatable`
  [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView`].
- `DaySeparator`: a day boundary in a small glass chip
  [`lily/Features/Chat/Views/DaySeparator.swift:DaySeparator`].
- `SystemMessageRow`, `SystemMessageLine`: a centred note as a button, and the line alone for a note that leads
  nowhere [`lily/Features/Chat/Views/SystemMessageRow.swift:SystemMessageRow`].
- `MessageRemovalTransition`, `ChatRow.arrivalCorner`, `Animation.messageArrival(_:)`, `Animation.firstPageFade`,
  `Animation.keyboardGlide(_:)`: how a row leaves, the corner it grows from, and the transcript's three curves
  [`lily/Features/Chat/Views/MessageArrival.swift:MessageRemovalTransition`].
- `RowReveal`: a `Layout` that takes a fraction of its row's height
  [`lily/Features/Chat/Views/RowReveal.swift:RowReveal`].
- `RunTimeLine`: the time under the last bubble of a run
  [`lily/Features/Chat/Views/RunTimeLine.swift:RunTimeLine`].
- `ArrivalTracker`, `ScrollTracker`: the arrivals and the scroll state, held by reference
  [`lily/Features/Chat/Views/ArrivalTracker.swift:ArrivalTracker`; `lily/Features/Chat/Views/ScrollTracker.swift:ScrollTracker`].
- `ComposerSlackSpace`: the room `ComposerSlack` still holds, under the rows
  [`lily/Features/Chat/Views/ComposerSlackSpace.swift:ComposerSlackSpace`].
- `\.transcriptWidth`, `View.transcriptFraction(_:alignment:)`, `View.measuringTranscriptWidth(_:)`: the width the
  rows may share [`lily/Features/Chat/Views/TranscriptWidth.swift:transcriptFraction(_:alignment:)`].

## Invariants

### The list's structure

- The rows are a `LazyVStack` inside a plain `VStack` with no spacing, followed by `ComposerSlackSpace` and the end
  marker, which is never lazy, so the scroll view always knows where the content ends
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.endMarkerID`].
- The scroll view anchors to the bottom for its initial offset and for alignment; the position is bound to the
  bottom edge before the first pin, which binds it to the end marker
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.position`].
- Each row is `ChatRowView` wrapped in `equatable()`: the body runs on every pin, and an unchanged row is left as
  drawn [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView`].
- A row compares by its `ChatRow`, the highlight, its two clocks and the identity of the view model and the
  dependencies; the closures are left out [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView`].
- The pinned bar is a `safeAreaBar` at the top, outside the list's identifier
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.body`].
- A tap anywhere on the transcript gives the keyboard up; the rows' own controls win the tap
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.body`].
- Rows size themselves from the measured usable width (`\.transcriptWidth`), falling back to
  `containerRelativeFrame` only before the first measure
  [`lily/Features/Chat/Views/TranscriptWidth.swift:TranscriptFraction`].

### Applying the policy

- Whether the content's end is at the bottom is the end marker's place to say, never the reported content height: the
  marker is no lower than the composer's top within `atBottomThreshold`
  [`lily/Features/Chat/Views/ScrollTracker.swift:ScrollTracker.endIsOnComposer`].
- A report is judged against the last report the policy saw (`tracker.geometry`), not SwiftUI's previous value
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:geometryChanged(to:laidOutRows:)`].
- The row count handed to the policy is that of the body that made the layout, not the model's
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:geometryChanged(to:laidOutRows:)`].
- A loaded room that holds nothing counts as having its first page, so the first row to arrive is pinned like any
  later one [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:geometryChanged(to:laidOutRows:)`].
- The policy is told before each judgement whether a row is arriving and whether the screen is arriving
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:isRowArriving`].
- `scrollToBottom` scrolls the end marker to the bottom at once; `animateToBottom` and `glideToBottom` do it a turn
  later on the arrival's spring and the keyboard's spring
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:apply(_:)`].
- Under Reduce Motion a slide or a glide lands at once and the policy hears `landedAtOnce()`
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:apply(_:)`].
- `loadOlder` tells the policy the geometry and the oldest id before the page is asked for, and `didNotLoadOlder()`
  when the page brought nothing [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.loadOlderPage()`].
- A scroll phase maps to the policy's: interacting is touched, idle is resting, anything else is moving
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:Phase`].
- On every appearance a follower is pinned before the first report (`reappeared()`)
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.body`].
- The scroll tracker is a reference, so a geometry tick never re-runs the body
  [`lily/Features/Chat/Views/ScrollTracker.swift:ScrollTracker`].

### A row arriving and leaving

- The arrivals are brought up to date while the body runs, so the first frame that draws an appended row knows when
  it arrived; the policy hears of the newest arrival there too
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.noteArrivals(in:)`].
- A row is drawn from a `TimelineView` that is paused when nothing arrives: its reveal, opacity and scale are read
  off `RowClock` each frame [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView.body`].
- The timeline and the reveal wrap every row at all times, so a row's structure never changes when its arrival ends
  and its bubble is not rebuilt [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView.body`].
- Under Reduce Motion the curve is `still`: a row is whole from its first frame
  [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView.curve`].
- `RowReveal` lays its row out at the row's own height and takes a fraction of it, the row placed at its top, so the
  part not yet revealed lies under the composer [`lily/Features/Chat/Views/RowReveal.swift:RowReveal.sizeThatFits(proposal:subviews:cache:)`].
- A row grows from and shrinks into its sender's corner: bottom trailing for the caller's, bottom leading for
  another member's, the bottom edge for a chip or a note [`lily/Features/Chat/Views/MessageArrival.swift:arrivalCorner`].
- Only the leaving phase of the transition changes a row; an inserted row is drawn as it is
  [`lily/Features/Chat/Views/MessageArrival.swift:MessageRemovalTransition.body(content:phase:)`].
- A time line that is retiring keeps a fraction of its room and fades faster than its room goes
  [`lily/Features/Chat/Views/RunTimeLine.swift:RunTimeLine.body`].
- The room the composer gives back is kept only for a follower while a row grows in and when `ComposerGiveBack`
  claims the fall; in rows that fit the screen only what still fits is kept
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:keepRoomGivenBack(from:to:)`].
- `ComposerSlackSpace` is always in the content, at no height when nothing is held
  [`lily/Features/Chat/Views/ComposerSlackSpace.swift:ComposerSlackSpace.body`].

### The first page

- A room opened without its history lays its first page out hidden and fades it in once the layout has settled
  (`FirstPageReveal`); `LoadingSpace` stands for VoiceOver meanwhile
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:firstPageWait`].
- Rows laid out before the page (a pending send, a live line) are not the first page
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:geometryChanged(to:laidOutRows:)`].
- A history load that brought nothing changes no layout, so the policy is told from `historyEnded()`
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:historyEnded()`].

### Quotes, pins and system rows

- A tapped quote ends following first (`leavesTheBottom()`), scrolls its original to the centre once the view model
  has it, and washes it for `messageHighlight`; a second tap or the screen's leaving cancels the lookup
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:reveal(_:)`].
- A tap on the pinned bar reveals the shown pin's message and steps to the pin before; a change of the pins shows
  the newest again [`lily/Features/Chat/Views/ChatTranscript+Pins.swift:pinnedBar`].
- A system row's tap fetches its destination first (`destination(for:heldBy:)` with the place keeper), so it opens
  only for the caller who tapped, on the chat they tapped in
  [`lily/Features/Chat/Views/SystemMessageRow.swift:SystemMessageRow.body`].
- A pin's note leads to the pinned message as a quote does
  [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView.pinnedMessageTap(for:)`].
- A booking's row with a booking and a pack's row with a pack are cards; every other system row is the centred line
  [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView.systemRow(for:)`].
- A bubble gets a context menu only when `MessageMenuItems` offers something
  [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView.messageBubble(for:retiringTime:)`].

### What the transcript presents

- The viewer opens as a full-screen cover without the cover's slide, once the tapped picture's full version is
  decoded or `viewerPreloadWait` has passed, and after the keyboard is gone
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.openViewer(_:)`].
- A file opens in QuickLook from the preview copy the loader named; the voters are a sheet; a block asks in a
  centered alert [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.body`].
- The tasks of a viewer on its way and of a quote's lookup are cancelled when the transcript disappears
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.body`].
- Links in messages open where `MessageLinkOpener` says, through the environment's `openURL`
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.body`].

## Side Effects

- Through `ChatViewModel`: `loadOlder()`, `revealQuoted(id:)`, `block(senderOf:)`, `unpin(_:)`, `vote`,
  `destination(for:heldBy:)`, `loadLinkedContent(for:)`, `report(_:during:)`
  [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView.messageBubble(for:retiringTime:)`].
- Shared state: the room's `ViewerHero` (`viewport`, the tiles' places) and `ComposerGiveBack`
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.hero`].
- Navigation: a system row's destination opens through `AppNavigation` (`SystemRowDestination.open(through:)`)
  [`lily/Features/Chat/Views/ChatRowView.swift:ChatRowView.systemRow(for:)`].
- The keyboard: `KeyboardDismissal.dismiss()` on a tap, `dismissAndWait` before the viewer
  [`lily/Features/Chat/Views/ChatTranscript.swift:ChatTranscript.openViewer(_:)`].
- Logs, all `.chat` at debug and all as "Transcript <text> in group <id>": every action, every report while a row
  arrives and for `transcriptOpeningLogWindow` after an appearance, the inset's changes, following starting and
  stopping, the row count's changes, and one line per arrival with `ArrivalMotion.summary`
  [`lily/Features/Chat/Views/ChatTranscript+Scrolling.swift:log(_:)`].

## Verification

Unit tests (`lilyTests/Chat/`): `TranscriptScrollPolicyTests.swift` and its `+Appends`, `+Arrivals`, `+Pages`,
`+ShortRooms` files, `TranscriptArrivalsTests.swift`, `MessageArrivalTests.swift`, `MessageArrivalCurveTests.swift`,
`RowClockTests.swift`, `ComposerSlackTests.swift`, `ComposerGiveBackTests.swift`, `FirstPageRevealTests.swift`,
`ArrivalMotionTests.swift`, `SystemRowTapPlaceTests.swift`, `SystemRowContentTests.swift`,
`MessageMenuItemsTests.swift`.

UI tests (`lilyUITests/`): `LilyChatTests.swift`, `LilyChatBubbleTests.swift`, `LilyChatTests+Composer.swift`,
`LilyChatTests+DeletedQuote.swift`, `LilyChatTests+Rows.swift`, `LilyChatTests+Links.swift`.

A change to an arrival, a pin or a ride is recorded on a simulator and cut into frames
(`docs/notes/build-test-and-simulator.md`); a green test run does not cover motion.
