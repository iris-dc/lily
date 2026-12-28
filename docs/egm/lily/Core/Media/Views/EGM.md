# Media Views

Source: `lily/Core/Media/Views/`

## Overview

The SwiftUI pieces every photo screen shares. `RemotePhotoView` draws a stored photo through the loader it reads
from the environment. Three pages take a new picture and are pushed on the stack they are opened from, never
presented, so a sheet stays one layer of sheets: `PhotoLibraryPage` (the system's library inline), `CameraPage`
(the system camera) and `PhotoCropScreen` over `PhotoCropView` (a picked picture framed behind a round opening).
`PhotoViewer` shows photos full screen, one to a page, and since the follow-up of 2026-12-22 each page is a
`PhotoViewerPage`, which pinches its photo larger. `CameraPicker`, the representable over
`UIImagePickerController`, moved here from `lily/Features/Chat/Views`: the chat's attach menu still presents it as
a cover, and `CameraPage` pushes it. The features decide where the pages stand (`lily/Features/Profile/Views`,
`lily/Features/Coaches/Views`).

## Interface

- `struct RemotePhotoView: View`: `let photo: RemotePhoto`, `var variant: RemotePhoto.Variant = .thumb`,
  `let side: CGFloat` (the longest side the photo has as the caller shows it, in points), `var fills = true`,
  `var rimmed = false` [`lily/Core/Media/Views/RemotePhotoView.swift:RemotePhotoView`].
- `nonisolated enum PhotoDecodeSide { static func pixels(forPoints points: CGFloat, scale: CGFloat) -> Int }`
  [`lily/Core/Media/Views/RemotePhotoView.swift:PhotoDecodeSide`].
- `extension EnvironmentValues { @Entry var photoLoader: (any PhotoLoading)? }`
  [`lily/Core/Media/Views/RemotePhotoView.swift:EnvironmentValues.photoLoader`].
- `struct PhotoLibraryPage: View`: `let limit: Int`,
  `let onPick: (_ pictures: [Data], _ unread: Int) -> Void`, `let onFailure: () -> Void`
  [`lily/Core/Media/Views/PhotoLibraryPage.swift:PhotoLibraryPage`].
- `struct CameraPage: View`: `let onShot: (Data) -> Void` [`lily/Core/Media/Views/CameraPage.swift:CameraPage`].
- `struct CameraPicker: UIViewControllerRepresentable`: `let onPick: (UIImage) -> Void`,
  `var onCancel: (() -> Void)?`, `static var isAvailable: Bool`
  [`lily/Core/Media/Views/CameraPicker.swift:CameraPicker`].
- `struct PhotoCropScreen: View`: `let data: Data`, `let onUse: (CGRect) -> Void`, `let onUnreadable: () -> Void`
  [`lily/Core/Media/Views/PhotoCropScreen.swift:PhotoCropScreen`].
- `struct PhotoCropView: View`: `let image: UIImage`, `@Binding var crop: CGRect`
  [`lily/Core/Media/Views/PhotoCropView.swift:PhotoCropView`].
- `struct PhotoViewer: View`: `init(photos: [PhotoViewer.Item], index: Int, onReport: ((Int) -> Void)? = nil)`,
  written out since the last review of 2026-12-22 (the memberwise one over `photos`, `@State var index` and
  `var onReport` until then; `photos` was `[RemotePhoto]` before the follow-up's first review);
  `let photos: [Item]`, the rest private; nested
  `struct Item: Hashable` (`let photo: RemotePhoto`, `let aspect: CGFloat`, width over height)
  [`lily/Core/Media/Views/PhotoViewer.swift:PhotoViewer.init(photos:index:onReport:)`, `PhotoViewer.Item`].
- `struct PhotoViewerPage: View` (2026-12-22, the follow-up; rewritten after its review the same day):
  `let photo: RemotePhoto`, `let aspect: CGFloat` (the photo's width over height), `let size: CGSize` (the
  page's), `let label: String` (VoiceOver's name for the photo), `let isShown: Bool` (whether it is the page on
  screen), `let onZoomed: (Bool) -> Void` [`lily/Core/Media/Views/PhotoViewerPage.swift:PhotoViewerPage`].

- **2026-12-25** (LF-06, LB2-04). `CameraScreen(onPick:onCancel:)` and `EnvironmentValues.cameraAccess: (any
  CameraAccess)?` (`lily/Core/Media/Views/CameraScreen.swift`).

## Invariants

- `RemotePhotoView` fills the frame it is given and draws nothing of its own until it has the picture: what the
  caller put under it shows through (the initials), and stays when the photo cannot be had. A picture the loader
  has in memory is drawn in the first frame; one that arrives fades in. There is no spinner and no placeholder.
  Without a loader in the environment (a preview) it stays empty. `fills` cuts the photo where it overhangs the
  frame; `false` shows it whole inside. `rimmed` lays a light hairline circle over a photo drawn in a circle, and
  only once the photo is there: initials never wear it
  [`RemotePhotoView.swift:RemotePhotoView.body`, `RemotePhotoView.image`].
- `side` is the photo's own longest side as it is shown, not the frame's: a photo that fills a frame of another
  shape is larger than the frame, and the decode is sized to the photo
  [`RemotePhotoView.swift:RemotePhotoView.side`, `RemotePhotoView.request`].
- The load is keyed by the address and the decode's side in pixels (`Request`): a view given another photo loads
  again, and so does a view that grows. A picture loaded for an earlier address is never drawn for the new one;
  the same photo at the side it was shown at before stands in until the larger decode is there
  [`RemotePhotoView.swift:RemotePhotoView.body`, `RemotePhotoView.image`, `RemotePhotoView.Request`].
- `PhotoDecodeSide.pixels` is the view's points times the display scale, rounded up to the first of
  `AppConfig.Media.decodeSides` that covers it, or the largest of them: one photo is decoded for a handful of sizes
  and not for every row height [`RemotePhotoView.swift:PhotoDecodeSide.pixels(forPoints:scale:)`].
- `PhotoLibraryPage` is a `PhotosPicker` in the inline style, images only, in the pictures' current encoding. With
  a limit of one a tap picks; with more the selection is ordered and the bar's Add (`photoLibraryAdd`) takes it.
  Since the review of 2026-12-22 a selection of more than one is delivered as it is tapped
  (`.continuousAndOrdered`), so the bar's "Add N" counts with the taps, and the library's own confirm and cancel
  are off for every limit (`photosPickerDisabledCapabilities(.selectionActions)`): the bar's Add is the one
  confirm. Found on the real system library: until then the system drew its own tick, and the bar's button read
  "Add" until that tick was tapped.
  The picked pictures' bytes are handed over in the order chosen, with the count of the picked ones whose bytes
  could not be had beside them (`unread`); a pick none of whose bytes could be read calls `onFailure` instead. The
  picker is disabled while the bytes are read. A read is cancelled when the page disappears and then calls
  neither: its pictures would go to a stack that has moved on. The library runs out of process, so the app asks
  for no photo-library access and sees only what was picked
  [`PhotoLibraryPage.swift:PhotoLibraryPage.body`, `startReading()`].
- `CameraPage` hides the navigation bar and the back button; a shot is handed over as JPEG bytes at
  `AppConfig.Media.cameraShotQuality` and the caller moves on from the page, a cancel (or a shot that cannot be
  encoded) dismisses it [`CameraPage.swift:CameraPage.body`].
- `CameraPicker.isAvailable` is false on the simulator and on a device without a camera, and the ways to the camera
  hide then. Presented without `onCancel` it dismisses itself after a shot or a cancel; given `onCancel` (a pushed
  page) it dismisses nothing and leaves the navigation to its caller, calling `onCancel` for a cancel and for a
  shot that carries no image. The usage text is `INFOPLIST_KEY_NSCameraUsageDescription`
  [`CameraPicker.swift:CameraPicker.makeCoordinator()`, `CameraPicker.Coordinator`].
- `PhotoCropScreen` decodes the picked bytes once, at a side the screen can show (`ImageFile.load` from bytes at
  `AppConfig.Media.cropPreviewDimension`, without the pixel cap: the picture is the user's own), over black;
  "Use photo" (`photoCropUse`) is disabled until the picture stands and answers the part to keep in the picture's
  unit square. Bytes that are no picture call `onUnreadable`. What is stored is cut from the picked bytes by the
  preparer, never from the screen's copy [`PhotoCropScreen.swift:PhotoCropScreen.body`].
- `PhotoCropView` keeps the opening square, its side the smaller of the view's sides less the screen margins,
  whatever the picture's size: the picture overflows it and is clipped, and the shade and the ring lie over the
  opening, never over the picture. A drag and a pinch run together, each held within `CropFrame`'s limits. Each
  ends into the frame as it stands at that moment (`standing(side:)`), never the frame the gestures were made
  from: a finger lifted from a pinch while the other moves on keeps the zoom, and the move ends on top; the kept
  part is reported on every change and at once on appearing. A new opening (a rotation, a split view) keeps the
  zoom and the part framed, at its new size: the picture's offset is scaled with the opening and held within the
  limits again. The view is one accessibility element (`photoCropArea`)
  [`PhotoCropView.swift:PhotoCropView.body`, `PhotoCropView.gestures(from:)`].
- `PhotoViewer` pages through the photos over black in the dark scheme, each shown whole at the full variant, with
  its small copy, which the page behind has shown, drawn under it until the photo is there (drawn by
  `PhotoViewerPage` since the follow-up). The
  bar holds the close button, "<n> of <total>" and, only when `onReport` is given, a menu whose one item reports
  the photo shown, by its place (a plain item since the review, not a destructive one). Dots under the photos
  say which is shown; one photo has none, and since the last pass of that day it has no count either. It is a cover over
  a screen that stands on a tab's stack, never over a sheet. The bar's two glyphs are drawn in a box of one size
  (`DesignTokens.Layout.viewerGlyphBox`), so the circles round the close and the menu are one shape
  [`PhotoViewer.swift:PhotoViewer.body`, `bar`, `glyph(_:)`, `dots`; `PhotoViewerPage.swift:PhotoViewerPage.body`].
- The viewer's pages are a horizontal paging scroll view, not a paged `TabView` (2026-12-22, the review of the
  follow-up): a `ScrollView(.horizontal)` over a `LazyHStack` without spacing, each page identified by its
  place, with `scrollTargetLayout()`, `scrollTargetBehavior(.paging)` and the indicators hidden. The reason is
  the zoom: `scrollDisabled` on a paged tab view did not hold its pages, and a swipe over a magnified photo
  turned the page (the walk `testACoachsPhotosOpenFullScreenAndOneIsReported` failed on exactly that)
  [`PhotoViewer.swift:PhotoViewer.pages`, `PhotoViewer.scroller`].
- Where the pages stand (2026-12-22, the last review; as it stands after the last pass of that day). One
  state, `shown: Int`, is the place the pages stand at. The scroll view reads and writes it through the private
  `shownPlace` (`scrollPosition(id: shownPlace)`), which ignores a write of no page: a scroll that names none
  (between two pages, or while it is laid out again) changes nothing, and the pages are still where they last
  stood (for one review round `shown` was an `Int?` the scroll view wrote directly, read as `shown ?? start`).
  The photo on screen, `index`, is `shown` held inside `photos.indices`, since a coach read again under the
  viewer may hold fewer photos. The count, the dots, the report and each page's `isShown` read `index`. `start`
  is the place the viewer opens at: the pages are put at the tapped photo by a `ScrollViewReader` scroll to it
  on appear, because a first value of the scroll position was not taken (seen on screenshots: the counter said
  "2 of 3" over the first photo)
  [`PhotoViewer.swift:PhotoViewer.shown`, `PhotoViewer.shownPlace`, `PhotoViewer.index`, `PhotoViewer.start`,
  `PhotoViewer.pages`].
- When the place on screen becomes magnified the pages are scrolled onto it (2026-12-22, the last pass): a
  scroll view stops where it stands when scrolling is switched off, so a photo magnified while the pages were
  still moving is brought onto its page. With one photo the pages do not bounce sideways
  (`scrollBounceBehavior(.basedOnSize, axes: .horizontal)`)
  [`PhotoViewer.swift:PhotoViewer.pages`, `PhotoViewer.scroller`].
- Each page is as wide as the viewer (`containerRelativeFrame(.horizontal)`; the viewer is a cover over the
  whole window), measured by its own `GeometryReader` and clipped to its frame, so a magnified photo stays out
  of the bar and off its neighbours (2026-12-22, the last review) [`PhotoViewer.swift:PhotoViewer.scroller`].
- `PhotoViewerPage` (2026-12-22, the follow-up; as it stands after its review) magnifies its photo by
  `PhotoZoom` ([Models](../Models/EGM.md)). A pinch magnifies about the fingers at any size. One finger carries
  the photo only while it is magnified, and the carry is attached only then: at its own size the page holds the
  pinch alone and a swipe is the viewer's scroll's. On a magnified photo the pinch and the carry run
  simultaneously since the last review of that day (`magnify.simultaneously(with: carry)`), not exclusively:
  with the pinch first in an exclusive pair a one-finger drag never started (seen on screenshots: a swipe moved
  nothing). A pinch is a drag of two fingers as well, so while one runs the carry stands aside, and
  `carryMetAPinch` keeps a carry that ran into a pinch from going on once a finger lifts, measured from before
  the pinch; it clears when the carry ends. Since the last pass of that day a pinch goes on from the photo as
  it is drawn when the pinch begins (`pinchBase`, cleared when the pinch ends), not from where the last gesture
  left it, so a pinch that joins a carry does not snap back to where the carry began; and a carry that ends
  while a pinch still runs does not land the photo: the pinch's end does. Either landing is about the pinch's
  point. While the
  fingers are down the photo follows them freely. The photo
  as drawn is view state, and whether a pinch or a carry is under way is gesture state, which falls back
  however the gesture ends, a cancelled one included (as in the chat's `ImageViewerPage`); when it falls the
  photo lands from wherever the fingers had it, a pinch about the point its fingers came down on. Landing is
  `settled(on:within:about:)` over the page and the photo's aspect, within
  `DesignTokens.Layout.viewerMaxZoom` and `viewerZoomRest`: never larger than the limit, back at its own size
  when let go under the rest, and never with the photo's edge inside the page's. That way back is animated
  whatever the motion preference: it follows the fingers' own move. A double tap puts a magnified photo back
  and does not magnify, as in the chat's viewer, and VoiceOver's zoom action goes to the limit about the centre,
  or back; these two move the photo on their own and jump where `\.motion` allows no movement. A page that is no
  longer the one on screen goes back to its own size, and one whose size changed (a turned or resized window)
  holds the photo inside the new one, both without animation
  [`PhotoViewerPage.swift:PhotoViewerPage.magnify`, `PhotoViewerPage.carry`, `PhotoViewerPage.carryMetAPinch`,
  `PhotoViewerPage.pinchBase`, `PhotoViewerPage.land(_:about:moving:)`, `PhotoViewerPage.body`].
- A page is one element for VoiceOver: the photo's name (the viewer passes "Photo <n> of <total>"), the image
  trait and the zoom action
  [`PhotoViewerPage.swift:PhotoViewerPage.body`, `PhotoViewer.swift:PhotoViewer.scroller`].
- A magnified photo is what a swipe moves: each page tells the viewer, at once on appearing and on every change,
  whether its photo is magnified or being pinched (`onZoomed`), and the viewer keeps the places that are in a
  set, each page answering for its own, so one that settles after the pages moved on cannot leave another's
  held. The scroll view's scrolling is off (`scrollDisabled`) only while the place on screen is in the set, so
  the pages wait until that photo is back at its own size
  [`PhotoViewer.swift:PhotoViewer.scroller`, `PhotoViewer.zoomed`].
- Accessibility identifiers (`lily/Config/AccessibilityIdentifiers+Photos.swift`): `photoLibraryAdd`,
  `photoCropArea`, `photoCropUse`, `photoViewer` (a container), `photoViewerClose`, `photoViewerMenu`,
  `photoViewerReport`, `photoViewerCount`.

- **2026-12-25.** `CameraPicker` is made only by `CameraScreen`, and only while its gate stands on `.camera`;
  `CameraPage` and the chat's cover both go through it. On `.refused` the screen draws a `ContentScreen` with
  the mark `DesignTokens.Symbols.cameraRefused`, `AppBranding.Photos.cameraRefusedTitle` and `-Message`, "Open
  Settings" (`UIApplication.openSettingsURLString`) and Cancel (`onCancel`, else `dismiss`); while `.asking`, and
  before its task ran, it is black.

## Side Effects

- `RemotePhotoView`: `loader.memoryImage(for:side:)` while drawing and one `loader.image(for:side:)` per address
  and side in a `task`, cancelled with the view [`RemotePhotoView.swift:RemotePhotoView.body`].
- `PhotoLibraryPage`: `PhotosPickerItem.loadTransferable(type: Data.self)` for each picked item, in an unstructured
  `Task` the page holds and cancels when it disappears [`PhotoLibraryPage.swift:PhotoLibraryPage.startReading()`].
- `CameraPicker` and `CameraPage`: the system camera; the first use raises the system's camera prompt.
- `PhotoCropScreen`: one detached decode through `ImageFile.load` [`PhotoCropScreen.swift:PhotoCropScreen.body`].
- `PhotoViewer`: `dismiss()` from its close button; the report is the caller's. `PhotoViewerPage` holds its zoom
  in view state and calls `onZoomed`; nothing else.
- No logging in this directory: the models that own a pick or an upload log it.

## Verification

- Run: `./scripts/ci.sh unit` for the pure parts: `lilyTests/Media/PhotoCacheAndLoaderTests` pins
  `PhotoDecodeSide.pixels` over five sizes, `lilyTests/Media/CropFrameTests` the arithmetic `PhotoCropView`
  draws by, and `lilyTests/Media/PhotoZoomTests` (2026-12-22, the follow-up) the arithmetic `PhotoViewerPage`
  magnifies by.
- The pages are checked on a simulator by the UI tests, with the library's pick stood in for
  (`-mock-attachment-picker`): `lilyUITests/LilyProfileTests+Photo.swift` (the framing page and "Use photo"),
  `lilyUITests/LilyCoachesTests+Photos.swift` (the viewer: its count, its menu and the report; since the
  follow-up `testACoachsPhotosOpenFullScreenAndOneIsReported` also pinches the photo larger, finds that a swipe
  then leaves the count where it was, which is the step the paged tab view failed and the scroll view is there
  for, and that after a double tap a swipe moves on; since the last review of that day it proves the page and
  not the count alone: the image named "Photo 2 of 3" stands at the screen's left edge once the viewer is open,
  the count does not leave "2 of 3" under a swipe over the magnified photo, and after the double tap the swipe
  lands on the image named "Photo 3 of 3", at the left edge) and
  `lilyUITests/LilyCoachSetupTests+Photos.swift` (tiles drawn through `RemotePhotoView`).
- Not exercised by any test: the system library page and the camera (the simulator has no camera, and the UI tests
  run with the stand-in pick), so neither the `unread` count nor the cancelled read, nor the bar's "Add N"
  counting with the taps and the library's own confirm being off; what a pinch or a drag of
  the framing page keeps (the profile's UI test pinches the picture and asserts nothing of the part kept) and
  its new opening; `RemotePhotoView`'s rim, its second ask when it grows and the
  viewer's small copy under the photo; of the viewer's zoom, where a carried photo goes and stops (the walk's
  swipe over the magnified photo is a carry, and only the count is asserted), a carry that runs into a pinch
  and a pinch that joins a carry, a magnified photo staying inside its page's frame, the pages scrolled onto
  a place magnified while they moved, a viewer of one photo (no count, no sideways bounce) and one whose coach
  came to hold fewer photos under it,
  the point a pinch holds on screen, a cancelled gesture's landing, VoiceOver's zoom action, the motion
  preference on the double tap, a page that changed its size, and a page going back to its own size once it is
  no longer shown (the arithmetic under them is `PhotoZoomTests`'; the views are walked for the pinch, the
  held pages and the double tap alone).

- **2026-12-25.** By picture only: the refused page, hosted (`docs/notes/photos.md`, this date). No walk reaches
  it: a simulator has no camera, so every way to it is hidden there.

- **2026-12-26 (review finding LF-07).** `PhotoLibraryPage.startReading()` reads through `PickReading.read`
  (`lily/Core/Media/Services/PickReading.swift`): the order, the `unread` count and the nothing a cancelled read
  answers are pinned by `lilyTests/Media/PickReadingTests`, so of the "Not exercised" list above the `unread` count
  and the cancelled read are exercised now, below the view. The page itself is met by one walk without the
  stand-in pick, `lilyUITests/LilyProfileTests+Library.swift:testTheLibraryIsAPageOverThePhotosPageAndBackReturnsToIt`
  (the bar "Library" on the profile sheet's stack, nothing framed, Back to the photo's page, opened again); what is
  picked inside the system's library is still reached by no test. Written and not run on this date.
