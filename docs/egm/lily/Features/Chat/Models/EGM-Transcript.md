# Chat: Models, the transcript and the viewer

Source: `lily/Features/Chat/Models/` (`TranscriptScrollPolicy.swift`, `TranscriptScrollPolicy+Snapshot.swift`,
`TranscriptArrivals.swift`, `ArrivalMotion.swift`, `MessageArrivalCurve.swift`, `RowClock.swift`,
`ComposerSlack.swift`, `ViewerGeometry.swift`, `ViewerMotion.swift`, `ViewerLayer.swift`, `ViewerDismissal.swift`,
`MovingPicture.swift`). One part of the directory's contract; the index is [`EGM.md`](EGM.md).

The rules of motion, as pure values a view reads: what the transcript's scroll position does after each geometry
report, scroll phase and appended row; which rows are arriving and how a row grows in on a clock; the room the
composer gives back under a growing row; and where the attachment viewer draws its picture, which of its moves may
finish and when a drag closes it.

Nothing here animates, reads a view or the wall clock: every rule takes its geometry and its `Date` as inputs, so
it is tested without a view. Following the bottom is a state the policy keeps, never a reading of one geometry
report. The numbers are `DesignTokens`' and `AppConfig`'s.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### The transcript

- `TranscriptScrollPolicy`: the scroll rules; inputs `isRowArriving`, `isScreenArriving`; state `hasSettled`,
  `isFollowing`, `pendingRestore`; `Phase`, `Action`, `PendingRestore`
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy`].
- Its entry points: `geometryChanged(from:to:hasRows:canLoadOlder:oldestID:)`, `scrollPhaseChanged(to:at:)`,
  `rowArrived(_:at:)`, `leavesTheBottom()`, `reappeared()`, `landedAtOnce()`, `willLoadOlder(at:oldestID:)`,
  `didNotLoadOlder()` [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.geometryChanged(from:to:hasRows:canLoadOlder:oldestID:)`].
- `TranscriptScrollPolicy.Snapshot`: one geometry report; `fitsTheScreen`, `movesTheBottom(from:)`,
  `bottomFell(from:)`, `wasScrolledUp(from:)`, `empty`
  [`lily/Features/Chat/Models/TranscriptScrollPolicy+Snapshot.swift:Snapshot`].
- `TranscriptArrivals`: which rows are arriving and from when; `update(to:at:history:lasting:)`, `start(of:)`,
  `isArriving(at:lasting:)`, `retiringTimes(in:)`, `HistoryLoads`
  [`lily/Features/Chat/Models/TranscriptArrivals.swift:TranscriptArrivals`].
- `MessageArrivalCurve`: a row growing in, frame by frame from a clock; `standard`, `still`, `frame(elapsed:)`,
  `settlingDuration`, `Frame` [`lily/Features/Chat/Models/MessageArrivalCurve.swift:MessageArrivalCurve`].
- `RowClock`: the clock one row is drawn from; `frame(at:)`, `retiringTime(at:)`, `restsAt`, `isMoving(at:)`
  [`lily/Features/Chat/Models/RowClock.swift:RowClock`].
- `ComposerSlack`: the room the bottom gave back under a row that is still growing in; `height(at:)`, `endsAt`,
  `widened(by:at:underRowArrivedAt:)` [`lily/Features/Chat/Models/ComposerSlack.swift:ComposerSlack`].
- `ArrivalMotion`: how the transcript moved while one row arrived, for the log; `record(offset:contentHeight:at:)`,
  `summary` [`lily/Features/Chat/Models/ArrivalMotion.swift:ArrivalMotion`].

### The viewer

- `ViewerGeometry`: where the viewer draws its picture at one moment; `init(page:aspectRatio:tile:progress:drag:)`,
  `clip`, `underComposer`, `overComposer`, `shownPart(of:in:)`, `backdropOpacity`, `chromeOpacity`, `fit`, `fill`,
  `mix`; `TileGeometry` [`lily/Features/Chat/Models/ViewerGeometry.swift:ViewerGeometry`].
- `ViewerLayer` (`overBars`, `underComposer`) with `window(viewport:screen:progress:)` and
  `backdrop(viewport:screen:moving:)`: which side of the composer line a layer draws
  [`lily/Features/Chat/Models/ViewerLayer.swift:ViewerLayer`].
- `ViewerMotion`: the viewer's phases and which move may finish; `startOpening()`, `drag()`, `startSettling()`,
  `startClosing()`, `finish(_:)`, `takesDrag`, `movesPicture(hasPicture:hasTile:motion:)`
  [`lily/Features/Chat/Models/ViewerMotion.swift:ViewerMotion`].
- `ViewerDismissal`: the drag to close; `beginsDismissal(velocity:)`, `projected(drag:velocity:)`,
  `closes(drag:velocity:)` [`lily/Features/Chat/Models/ViewerDismissal.swift:ViewerDismissal`].
- `MovingPicture`: the picture the viewer draws on its way in and out
  [`lily/Features/Chat/Models/MovingPicture.swift:MovingPicture`].

## Invariants

### Following the bottom

- Following starts with the first report that has rows and a content height: the policy settles, follows and pins
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.judge(from:to:hasRows:canLoadOlder:oldestID:)`].
- Only a rest moves the state for a scroll with a phase: a touch suspends following, a rest at the bottom resumes
  it, a rest away from the bottom ends it [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.rested(at:)`].
- A rest in rows that fit the screen, or while a follower's row is arriving, follows and pins
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.rested(at:)`].
- A scroll the scroll view makes on its own (the status bar's scroll to the top) ends following from its first
  frame: the offset fell while the content did not shrink and neither the inset nor the visible height changed
  [`lily/Features/Chat/Models/TranscriptScrollPolicy+Snapshot.swift:wasScrolledUp(from:)`].
- A falling offset is never read as a scroll up while a row is arriving, while the screen is arriving, during a
  slide or a glide, in rows that fit the screen, or as the landing of the policy's own pin
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.wasScrolledUp(from:to:)`].
- A pin's landing is the report after a pin when only the offset moved or it ended on the bottom
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.lastActionWasPin`].
- `leavesTheBottom()` ends following, a slide and a pending fetch before a scroll the transcript makes itself, and
  answers whether the reader followed [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.leavesTheBottom()`].
- `reappeared()` pins a follower before the first report
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.reappeared()`].

### What moves the bottom

- For a follower in rows taller than the screen, a change of the content's height pins the bottom at once
  (`scrollToBottom`), frame by frame [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.bottomMoved(from:to:)`].
- A change of the bottom inset or the visible height alone rides to the bottom on the keyboard's spring
  (`glideToBottom`), and its rest is the bottom [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.bottomMoved(from:to:)`].
- While a ride runs, content motion re-aims the ride and never pins
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.bottomMoved(from:to:)`].
- The bottom falling away under a row that is growing in is pinned and starts no ride
  [`lily/Features/Chat/Models/TranscriptScrollPolicy+Snapshot.swift:bottomFell(from:)`].
- Rows that fit the screen are never pinned per frame and never ridden: the scroll view's own bottom alignment
  keeps them on the composer [`lily/Features/Chat/Models/TranscriptScrollPolicy+Snapshot.swift:fitsTheScreen`].
- A slide's or a ride's rest follows and pins, wherever the motion left it; under Reduce Motion `landedAtOnce()`
  does the same without a rest [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.landedAtOnce()`].

### A reader of older messages

- Another member's row or a system row never moves a reader of older messages; the caller's own row slides them
  down (`animateToBottom`) once the content has grown with it
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.fetchingTheReader(from:to:)`].
- For a follower, an arriving row ends a ride that has brought the end onto the composer and leaves one still on its
  way [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.rowArrived(_:at:)`].
- Rows that come to fit the screen follow again on that report
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.fetchingTheReader(from:to:)`].
- The page before is asked for (`loadOlder`) only after the first settle, near the top, while more can be loaded
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.judge(from:to:hasRows:canLoadOlder:oldestID:)`].
- While an older page is pending, growth under the same oldest message is the new baseline; the taller layout after
  the oldest message moved is the prepend, compensated by `scrollTo(y:)` against the reader's latest offset
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.restoring(_:at:oldestID:)`].
- A report near the top before the restore has moved the offset asks for no page
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.isRestoreLanding`].
- A follower drops a pending restore: the bottom is pinned as ever
  [`lily/Features/Chat/Models/TranscriptScrollPolicy.swift:TranscriptScrollPolicy.judge(from:to:hasRows:canLoadOlder:oldestID:)`].

### Arrivals

- Every row after the last one the transcript already held arrives; an older page prepended above, a row changed in
  place and a removal never do [`lily/Features/Chat/Models/TranscriptArrivals.swift:TranscriptArrivals.update(to:at:history:lasting:)`].
- The first rows the transcript sees, and those a history load brings (one in flight, or one finished after the last
  update), appear as they are [`lily/Features/Chat/Models/TranscriptArrivals.swift:TranscriptArrivals.HistoryLoads`].
- An arrival older than `lasting` is over and forgotten
  [`lily/Features/Chat/Models/TranscriptArrivals.swift:TranscriptArrivals.isArriving(at:lasting:)`].
- A row that runs on into a row arriving after it gives its time line up on that arrival's clock; rows that arrived
  together never do [`lily/Features/Chat/Models/TranscriptArrivals.swift:TranscriptArrivals.retiringTimes(in:)`].
- A row's arrival is read off the time elapsed after it arrived, never an insertion transition: invisible, at
  `startScale` and with no height at zero, at rest once the spring has settled
  [`lily/Features/Chat/Models/MessageArrivalCurve.swift:MessageArrivalCurve.frame(elapsed:)`].
- The scale keeps the spring's bounce; the fade and the height rise without one, so the rows above never move back
  down [`lily/Features/Chat/Models/MessageArrivalCurve.swift:MessageArrivalCurve.fade`].
- `still` (Reduce Motion) rests at every instant and settles at once
  [`lily/Features/Chat/Models/MessageArrivalCurve.swift:MessageArrivalCurve.still`].
- A retiring time line is gone after the spring's own duration; a row rests once its arrival has settled and the
  time it gives up is gone [`lily/Features/Chat/Models/RowClock.swift:RowClock.restsAt`].
- `ComposerSlack` goes on the arriving row's clock, measured against how far the row had come when the room opened,
  and is gone once the row has settled [`lily/Features/Chat/Models/ComposerSlack.swift:ComposerSlack.height(at:)`].
- A second fall under a later row widens the room by what is left plus the new fall, on that row's clock
  [`lily/Features/Chat/Models/ComposerSlack.swift:ComposerSlack.widened(by:at:underRowArrivedAt:)`].
- `ArrivalMotion` counts reports within `transcriptFrameWindow` (4 ms) of a frame's first as one frame, whose last
  report alone reaches the screen [`lily/Features/Chat/Models/ArrivalMotion.swift:ArrivalMotion.record(offset:contentHeight:at:)`;
  `lily/Config/AppConfig+Chat.swift:transcriptFrameWindow`].

### The viewer's geometry

- `progress` 0 is the picture fitted to its page, 1 is the picture on its tile, cropped and rounded like it; every
  value is linear in `progress`, so frames written one by one stay on the path
  [`lily/Features/Chat/Models/ViewerGeometry.swift:ViewerGeometry.init(page:aspectRatio:tile:progress:drag:)`].
- The drag moves the picture up or down only, at full size
  [`lily/Features/Chat/Models/ViewerGeometry.swift:ViewerGeometry.init(page:aspectRatio:tile:progress:drag:)`].
- The moving picture is drawn in two parts split at the composer line: the viewer's cover draws everything above it
  (`clip`), the chat draws what lies below it, under the composer (`underComposer`)
  [`lily/Features/Chat/Models/ViewerLayer.swift:ViewerLayer.window(viewport:screen:progress:)`].
- The cover's clip at the top is the whole screen while the picture is fitted or dragged and the viewport's edge from
  `viewerViewportCutProgress` on the way to the tile, linear in between
  [`lily/Features/Chat/Models/ViewerGeometry.swift:ViewerGeometry.clip(viewport:screen:progress:)`].
- Without a viewport the cover draws the whole screen and the chat draws nothing
  [`lily/Features/Chat/Models/ViewerGeometry.swift:ViewerGeometry.underComposer(viewport:screen:)`].
- `shownPart(of:in:)` is the part of a tile the viewport shows, in the tile's own coordinates: the whole tile
  without a viewport, `nil` when none of it shows [`lily/Features/Chat/Models/ViewerGeometry.swift:ViewerGeometry.shownPart(of:in:)`].
- The backdrop is gone on the tile and fades over `viewerFadeDistance` of drag; the chrome's opacity is one minus
  the backdrop's [`lily/Features/Chat/Models/ViewerGeometry.swift:ViewerGeometry.backdropOpacity(progress:drag:)`].
- A layer's black is the whole screen for the cover while the pager fades (no move) and its own side of the composer
  line during a move; the chat draws none without a move
  [`lily/Features/Chat/Models/ViewerLayer.swift:ViewerLayer.backdrop(viewport:screen:moving:)`].
- `fit` and `fill` answer the bounds themselves for an unknown ratio
  [`lily/Features/Chat/Models/ViewerGeometry.swift:ViewerGeometry.fit(_:in:)`].

### The viewer's motion

- Every move that starts is numbered and only the latest one's completion counts
  [`lily/Features/Chat/Models/ViewerMotion.swift:ViewerMotion.finish(_:)`].
- A picture on its way in, open or dragged takes the finger; one settling or closing ignores it
  [`lily/Features/Chat/Models/ViewerMotion.swift:ViewerMotion.takesDrag`].
- `startSettling()` answers only while dragging; `startClosing()` answers from anything but a close under way, so a
  close is never undone by a finger [`lily/Features/Chat/Models/ViewerMotion.swift:ViewerMotion.startClosing()`].
- The latest way in or spring back leaves the picture `open`
  [`lily/Features/Chat/Models/ViewerMotion.swift:ViewerMotion.finish(_:)`].
- A move draws the picture itself only with a picture, a tile to land on and motion the user allows
  (`MotionPreference`); otherwise the pager fades in place
  [`lily/Features/Chat/Models/ViewerMotion.swift:ViewerMotion.movesPicture(hasPicture:hasTile:motion:)`].
- Only a drag that starts more up or down than sideways is the viewer's
  [`lily/Features/Chat/Models/ViewerDismissal.swift:ViewerDismissal.beginsDismissal(velocity:)`].
- Letting go closes when the drag, with its throw projected forward for `viewerThrowProjection`, reaches
  `viewerDismissDistance` [`lily/Features/Chat/Models/ViewerDismissal.swift:ViewerDismissal.closes(drag:velocity:)`].

## Side Effects

- None: no network, disk, log, navigation or store. `ArrivalMotion.summary` is a line the transcript logs.

## Verification

Unit tests (`lilyTests/Chat/`):

- The scroll policy: `TranscriptScrollPolicyTests.swift` and its `+Appends`, `+Arrivals`, `+Pages`, `+ShortRooms`
  files.
- Arrivals: `TranscriptArrivalsTests.swift`, `MessageArrivalCurveTests.swift`, `MessageArrivalTests.swift`,
  `RowClockTests.swift`, `ComposerSlackTests.swift`, `ComposerGiveBackTests.swift`, `ArrivalMotionTests.swift`,
  `FirstPageRevealTests.swift`.
- The viewer: `ViewerGeometryTests.swift`, `ViewerMotionTests.swift`, `ViewerDismissalTests.swift`,
  `ViewerHeroTests.swift`, `ViewerMoveDriverTests.swift`.

UI tests (`lilyUITests/`): `LilyChatBubbleTests.swift`, `LilyChatTests+Composer.swift`, `LilyChatTests+Viewer.swift`.

Motion is checked by recording on a simulator and cutting frames; a green test run does not cover it.
