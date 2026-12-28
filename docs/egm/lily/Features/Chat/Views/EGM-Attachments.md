# Chat: Views, attachments and the viewer

Source: `lily/Features/Chat/Views/` (`AttachmentGallery.swift`, `AttachmentTile.swift`, `AttachmentImageLoad.swift`,
`ImageAttachmentView.swift`, `VideoAttachmentView.swift`, `FileAttachmentCard.swift`, `QuickLookPreview.swift`,
`AttachmentViewerSheet.swift`, `AttachmentViewerSheet+Motion.swift`, `ImageViewerPage.swift`,
`VideoPlayerPage.swift`, `ViewerBackdrop.swift`, `ViewerDismissPan.swift`, `ViewerHeroSource.swift`,
`ViewerMovingPicture.swift`, `ViewerStage.swift`). One part of the directory's contract; the index is
[`EGM.md`](EGM.md).

A message's pictures, videos and files in its bubble, and the full-screen viewer that opens a picture out of its
tile and closes it back in.

Two rules cost the most to learn and must be kept. Two hierarchies, one animation: the viewer's cover and the chat
under it both draw the moving picture, so its values are written frame by frame by `ViewerMoveDriver` into the
shared `ViewerHero`, never animated with `withAnimation` (which runs once per hierarchy, each on its own clock, a
frame apart). And each half of the picture is drawn in a `Canvas` sized to its layer's window, never as a
positioned `Image` under `mask` or `clipped()`, which may be drawn whole whatever the clip says. Every byte comes
through `AttachmentLoader`; no view here downloads by itself.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### In a bubble

- `AttachmentGallery`: a stored message's attachments; `DraftGallery`: an unsent message's, from files on the device
  [`lily/Features/Chat/Views/AttachmentGallery.swift:AttachmentGallery`].
- `AttachmentColumn`, `GalleryGrid`, `DraftMediaTile`, `\.galleryCornerRadius`, `View.galleryWidth(alignment:)`: the
  one column both galleries draw and its grid [`lily/Features/Chat/Views/AttachmentGallery.swift:AttachmentColumn`].
- `AttachmentTile`: a picture filling its tile, or its stand-in; `LocalImage`: a picture from a file on the device
  [`lily/Features/Chat/Views/AttachmentTile.swift:AttachmentTile`].
- `AttachmentImageLoad`: the observable state of one picture brought through the loader; `load`, `image`, `failed`,
  `isLoading`, `wasFetched` [`lily/Features/Chat/Views/AttachmentImageLoad.swift:AttachmentImageLoad`].
- `ImageAttachmentView`, `VideoAttachmentView`, `PlayBadge`, `DurationBadge`: a picture's and a video's tile
  [`lily/Features/Chat/Views/ImageAttachmentView.swift:ImageAttachmentView`;
  `lily/Features/Chat/Views/VideoAttachmentView.swift:VideoAttachmentView`].
- `FileAttachmentCard`, `FileCard`: a stored file's card, and the shape every file shares
  [`lily/Features/Chat/Views/FileAttachmentCard.swift:FileAttachmentCard`].
- `View.attachmentQuickLook(_:)`: opens a file's preview copy in QuickLook
  [`lily/Features/Chat/Views/QuickLookPreview.swift:attachmentQuickLook(_:)`].
- `View.viewerHeroSource(for:radii:)`: marks a gallery tile as one the viewer opens out of and closes into
  [`lily/Features/Chat/Views/ViewerHeroSource.swift:viewerHeroSource(for:radii:)`].

### The viewer

- `AttachmentViewerSheet`: one message's pictures and videos over black, paged from the tapped one; `ViewerPageLayout`
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:AttachmentViewerSheet`].
- Its moves: `open()`, `dragged(_:)`, `letGo(at:velocity:wasCancelled:)`, `settle()`, `close()`
  [`lily/Features/Chat/Views/AttachmentViewerSheet+Motion.swift:close()`].
- `ImageViewerPage`, `VideoPlayerPage`: the two kinds of page
  [`lily/Features/Chat/Views/ImageViewerPage.swift:ImageViewerPage`;
  `lily/Features/Chat/Views/VideoPlayerPage.swift:VideoPlayerPage`].
- `ViewerMovingPicture`: one layer's half of the moving picture
  [`lily/Features/Chat/Views/ViewerMovingPicture.swift:ViewerMovingPicture`].
- `ViewerBackdrop`: one layer's black [`lily/Features/Chat/Views/ViewerBackdrop.swift:ViewerBackdrop`].
- `ViewerStage`: the chat's side of the viewer's coming and going, laid over the transcript under the composer
  [`lily/Features/Chat/Views/ViewerStage.swift:ViewerStage`].
- `ViewerDismissPan`: the drag to close as a UIKit pan
  [`lily/Features/Chat/Views/ViewerDismissPan.swift:ViewerDismissPan`].

## Invariants

### Galleries and tiles

- The stored and the unsent gallery draw through one `AttachmentColumn`, so the swap from the unsent bubble to the
  stored one moves nothing [`lily/Features/Chat/Views/AttachmentGallery.swift:AttachmentColumn.body`].
- A tile's index is the grid's (what `AttachmentSelection(tappedTile:)` takes), not the item's place among all
  attachments [`lily/Features/Chat/Views/AttachmentGallery.swift:AttachmentGallery.select(tile:)`].
- The "+N" tile stands for every hidden picture as a hero source too
  [`lily/Features/Chat/Views/AttachmentGallery.swift:AttachmentGallery.tile(_:at:among:in:)`].
- The grid and the file cards take `galleryWidthFraction` of the transcript's width; a single picture fits its own
  aspect ratio within `galleryMaxHeight` [`lily/Features/Chat/Views/AttachmentGallery.swift:GalleryGrid.single`].
- The tiles sit in an accent frame that also fills the gaps between them, each rounded by `GalleryTileShape`
  [`lily/Features/Chat/Views/AttachmentGallery.swift:GalleryGrid.shape(of:)`].
- A tile is a plain fill; it stops touches and VoiceOver at its own bounds (`contentShape`), because `clipped()`
  crops only the drawing [`lily/Features/Chat/Views/AttachmentTile.swift:AttachmentTile.body`].
- What the wait ends in is drawn at once when the device held it and fades in when it arrived (`fades`); the fade
  keys on the tile's phase, never on the picture, so one picture taking another's place fades nothing
  [`lily/Features/Chat/Views/AttachmentTile.swift:AttachmentTile.phase`].
- `wasFetched` is asked of the cache before the wait, so it does not depend on how long the wait takes
  [`lily/Features/Chat/Views/AttachmentImageLoad.swift:AttachmentImageLoad.wasFetched`].
- A picture is decoded at its variant's `maxDecodedDimension` through `ImageFile.load`
  [`lily/Features/Chat/Views/AttachmentImageLoad.swift:AttachmentImageLoad.load(_:variant:in:through:available:)`].
- A cancelled load leaves the state as it stood, so a page swiped away mid-download never shows the failed glyph
  [`lily/Features/Chat/Views/AttachmentImageLoad.swift:AttachmentImageLoad.load(_:variant:in:through:available:)`].
- A picture refused at its header for its declared size is one warning naming the id and the size
  [`lily/Features/Chat/Views/AttachmentImageLoad.swift:AttachmentImageLoad.logRefusal(_:of:through:)`].
- A video without a thumbnail shows the badge over the stand-in and downloads nothing for a frame
  [`lily/Features/Chat/Views/VideoAttachmentView.swift:VideoAttachmentView.body`].
- A tile hands its thumbnail to the room's `ViewerHero`, so the viewer opens on a picture already on the tile
  [`lily/Features/Chat/Views/ImageAttachmentView.swift:ImageAttachmentView.body`].
- `LocalImage` decodes off the main actor at a thumbnail's side, draws a file that stood there at once and fades in
  one it waited on the preparer for [`lily/Features/Chat/Views/AttachmentTile.swift:LocalImage.awaitedPreparer`].

### File cards and QuickLook

- A tap downloads through `previewFile` when needed, shows the ring meanwhile, and hands the named preview copy up;
  the card is disabled while its download runs [`lily/Features/Chat/Views/FileAttachmentCard.swift:FileAttachmentCard.open()`].
- The tap's work is the card's: once the card has left the screen nothing opens for it, and the copy it made is
  removed [`lily/Features/Chat/Views/FileAttachmentCard.swift:FileAttachmentCard.opening`].
- A failed download leaves the card as it stood and is handed up for the popup; a cancellation is quiet
  [`lily/Features/Chat/Views/FileAttachmentCard.swift:FileAttachmentCard.open()`].
- The size line is drawn unseen while the preparer works, so the name never moves
  [`lily/Features/Chat/Views/FileAttachmentCard.swift:FileCard.isPreparing`].
- QuickLook is SwiftUI's own `quickLookPreview`, never a `QLPreviewController` representable (which shows no Done
  inside another presentation); the preview copy is removed once the sheet is gone or shows another file
  [`lily/Features/Chat/Views/QuickLookPreview.swift:QuickLookPreview.body(content:)`].

### Two hierarchies, one picture

- The cover leaves the chat in place (`presentationBackground(.clear)`), is presented and taken away without the
  cover's slide, and draws its own coming and going
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:AttachmentViewerSheet.body`].
- Every move writes `hero.progress`, `hero.drag` or `hero.landing` frame by frame through `ViewerMoveDriver.run`;
  no move is a `withAnimation` on those values, because the cover and the chat are two hierarchies that would each
  animate on its own clock [`lily/Features/Chat/Views/AttachmentViewerSheet+Motion.swift:open()`;
  `lily/Features/Chat/State/ViewerMoveDriver.swift:ViewerMoveDriver`].
- Both halves read the same `ViewerHero` move, so they are one picture on every frame: the cover draws the
  `.overBars` layer, the chat's `ViewerStage` the `.underComposer` layer
  [`lily/Features/Chat/Views/ViewerMovingPicture.swift:ViewerMovingPicture.body`;
  `lily/Features/Chat/State/ViewerHero.swift:ViewerHero`].
- Each half is a `Canvas` the size of its layer's window that clips to the picture's rounded rect and draws the
  picture filling it; a positioned `Image` under `mask` or `clipped()` is drawn whole below the composer line once
  the picture is dragged [`lily/Features/Chat/Views/ViewerMovingPicture.swift:ViewerMovingPicture.picture(_:tile:space:)`].
- The moving picture and the stage take no touches and are hidden from accessibility: the pager behind holds the
  gestures and the labels [`lily/Features/Chat/Views/ViewerStage.swift:ViewerStage.body`].
- The stage draws nothing unless a picture is moving
  [`lily/Features/Chat/Views/ViewerStage.swift:ViewerStage.body`].
- While a picture moves or is dragged it is drawn by itself over the hidden pager: a transformed pager re-lays its
  UIKit page out on alternate frames [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:AttachmentViewerSheet.body`].
- A tile whose attachment is in the viewer shows the accent over the part the viewport shows only (`shownPart`), so
  a part under the composer keeps its picture behind the glass
  [`lily/Features/Chat/Views/ViewerHeroSource.swift:ViewerHeroSource.slot(viewport:)`].
- A tile reports its place for every attachment it stands for on each layout, and `nil` when it leaves the screen
  [`lily/Features/Chat/Views/ViewerHeroSource.swift:ViewerHeroSource.body(content:)`].

### The viewer's moves

- A move draws the picture itself only with a picture, a tile and motion the user allows
  (`ViewerMotion.movesPicture`); otherwise the pager fades and the drag still follows the finger
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:AttachmentViewerSheet.stage()`].
- A zoomed picture has no tile to land on and takes no closing drag
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:AttachmentViewerSheet.tile`].
- The way in draws the picture on its tile in the first frame and grows it a turn later, once the page has laid out
  where it ends [`lily/Features/Chat/Views/AttachmentViewerSheet+Motion.swift:open()`].
- Every move starts and finishes through `ViewerMotion`, so only the latest move's completion counts
  [`lily/Features/Chat/Views/AttachmentViewerSheet+Motion.swift:settle()`].
- Letting go closes only when the pan did not cancel and `ViewerDismissal.closes`; otherwise the picture settles
  back [`lily/Features/Chat/Views/AttachmentViewerSheet+Motion.swift:letGo(at:velocity:wasCancelled:)`].
- A close aims at the tile of the page on screen; a tile that moved more than a point while closing is followed
  before the chat takes over [`lily/Features/Chat/Views/AttachmentViewerSheet+Motion.swift:followTileThenLeave()`].
- The hand-over shows the tile's picture again first and takes the cover away on the next turn, with animations
  disabled, so no frame shows the accent or an empty tile
  [`lily/Features/Chat/Views/AttachmentViewerSheet+Motion.swift:leave()`].
- When the cover disappears the driver is cancelled, the preloaded pictures are forgotten and the move ends
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:AttachmentViewerSheet.body`].
- The pan begins only for a drag more up or down than sideways, takes one touch, and the pager's scroll view waits
  for it to fail; a SwiftUI drag beside the pager moves the page both ways at once
  [`lily/Features/Chat/Views/ViewerDismissPan.swift:ViewerDismissPan.Coordinator`].
- The pan's translation is counted from where it began, so the page does not jump
  [`lily/Features/Chat/Views/ViewerDismissPan.swift:ViewerDismissPan.handleUIGestureRecognizerAction(_:context:)`].
- VoiceOver's escape closes the viewer; the viewer is an accessibility container, so Close keeps its identifier
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:AttachmentViewerSheet.body`].

### Pages

- The pictures the pages loaded are written to a reference only `ShareControl` reads in a body, so a picture
  finishing its load never re-renders the pager: a `TabView` re-rendered while its page controller settles can stick
  between two pages [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:LoadedPictures`].
- The pages' frames and previews are kept out of observation; the viewer reads them when its own state moves
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:ViewerPageLayout`].
- Share is drawn hidden while the page has no picture, so the caption between Close and Share never jumps
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:ShareControl.body`].
- A picture page keeps the stand-in under the full picture while that fades in over it; a preloaded picture skips the
  load, and a stand-in is fetched only without a thumbnail or a preload
  [`lily/Features/Chat/Views/ImageViewerPage.swift:ImageViewerPage.body`].
- A page's fade keys on its phase (waiting, picture, failed), never on the picture
  [`lily/Features/Chat/Views/ImageViewerPage.swift:ImageViewerPage.phase`].
- Zoom settles within 1 and `viewerMaxZoom`; a double tap resets it; a page reports whether it is zoomed or pinched
  from its first appearance [`lily/Features/Chat/Views/ImageViewerPage.swift:ImageViewerPage.settle(to:)`].
- A video page loads and plays only while it is the current page, from `previewFile`'s named copy; a page swiped
  away stops, and a cancelled load makes no player [`lily/Features/Chat/Views/VideoPlayerPage.swift:VideoPlayerPage.load()`].
- The preview copy is removed with the player, so a hard link in the temporary directory does not keep a cleared
  clip's bytes [`lily/Features/Chat/Views/VideoPlayerPage.swift:VideoPlayerPage.stop()`].

## Side Effects

- Network and disk only through `AttachmentLoader` (`file`, `cachedFile`, `previewFile`) and `ImageFile.load`;
  preview copies are removed through `PreviewFiles.remove`
  [`lily/Features/Chat/Views/FileAttachmentCard.swift:FileAttachmentCard.open()`].
- Shared state: the room's `ViewerHero` (`shownID`, `progress`, `drag`, `landing`, `moving`, the tiles' places, the
  thumbnails, the preloaded pictures) [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:AttachmentViewerSheet.hero`].
- System: QuickLook, `AVPlayer`, the system's share sheet for the picture on screen
  [`lily/Features/Chat/Views/AttachmentViewerSheet.swift:ShareControl`].
- Logs: `ViewerHero.log` lines for the viewer's open, growth, close and a tile that moved; one `.chat` warning for a
  picture over the pixel cap [`lily/Features/Chat/Views/AttachmentViewerSheet+Motion.swift:close()`].

## Verification

Unit tests (`lilyTests/Chat/`): `AttachmentImageLoadTests.swift`, `GalleryLayoutTests.swift`,
`AttachmentSelectionTests.swift`, `FileAttachmentCardTests.swift`, `PreviewFilesTests.swift`, `ViewerGeometryTests.swift`,
`ViewerMotionTests.swift`, `ViewerDismissalTests.swift`, `ViewerHeroTests.swift`, `ViewerMoveDriverTests.swift`,
`ImageFileTests.swift`.

UI tests (`lilyUITests/`): `LilyChatTests+Attachments.swift`, `LilyChatTests+Video.swift`,
`LilyChatTests+Viewer.swift`.

The viewer's moves are recorded on a simulator and cut into frames; the reasons of the two rules are in
`docs/notes/chat.md` ("The picture passes under the composer, which fades, as in Messages").
