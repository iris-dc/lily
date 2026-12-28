# Coaches: Views: a coach's photos

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `CoachPhotoGrid`, `CoachPhotoSource`, `CoachPhotosScreen`.

The page a coach manages their photos on, the grid of tiles it shares with the become-a-coach flow, and the
library or camera pushed over either. `CoachPhotosModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) holds
the stored photos and the pictures on their way and writes through `CoachPhotoWriting`
([`../State/EGM.md`](../State/EGM.md)). These views never upload or write a photo themselves, never spin, and
never present the library or the camera as a sheet: both are pages pushed on the stack the grid stands on. The
photos on a coach's page as others see it are in [`EGM-CoachPage.md`](EGM-CoachPage.md); the app's photo rules
are in `docs/notes/photos.md`.

## Interface

- `lily/Features/Coaches/Views/CoachPhotosScreen.swift:CoachPhotosScreen`: the page of ten places (`model`,
  `open`), built for `CoachingDestination.photos` with the root's one photos model.
- `lily/Features/Coaches/Views/CoachPhotoGrid.swift:CoachPhotoGrid`: the photos as tiles in three columns
  (`model`, `showsFreePlaces`, `onAdd`).
- `lily/Features/Coaches/Views/CoachPhotoSource.swift:CoachPhotoSource`: the library or the camera for a
  `CoachPhotoStep` (`step`, `model`, `leave`).

## Invariants

- The tiles stand in this order: the stored photos in their order, the pictures on their way in, the tile that
  adds one while a place is left, and, where `showsFreePlaces` is on, the places still free
  (`lily/Features/Coaches/Views/CoachPhotoGrid.swift:CoachPhotoGrid.body`).
- The free places are drawn on the page of ten places and not in the become-a-coach flow.
- The first tile wears "Cover".
- A stored tile's menu offers "Make it the cover" and "Remove"; a tile dragged onto another takes its place.
- A tile is carried by the grid's own gesture (a short hold lifts it), not by the system's drag
  (`lily/Features/Coaches/Views/CoachPhotoGrid.swift:CoachPhotoGrid.carry`,
  `lily/Features/Coaches/Models/PhotoLift.swift:PhotoLift`).
- A move of the order is animated only where `\.motion` allows movement.
- A picture still uploading fills in under a line; one that failed is one button that tries again with the same
  picture. Nothing spins.
- The tile that adds is hidden when `onAdd` is `nil`; it opens the library at a tap, or offers the library and
  the camera where the device has a camera.
- `CoachPhotoSource` leaves its page first (`leave`) and then hands what was picked to the model
  (`model.add(_:)`); a pick the library could not hand over whole is told (`model.reportFailedPick()`)
  (`lily/Features/Coaches/Views/CoachPhotoSource.swift:CoachPhotoSource.body`).
- The page of ten places hides the tab bar on a compact width, and its bar says how many places are taken.
- The page's `open` pushes the library or the camera on the Coaches stack; the pushed page takes itself off only
  while the path is the one it stood on top of ([`EGM-Root.md`](EGM-Root.md)).

Identifiers: `coachPhotosPage`, `coachPhotosCount`, `coachPhotoTile(_:)`, `coachPhotoCover`,
`coachPhotoMakeCover`, `coachPhotoRemove`, `coachPhotoRetry(_:)`, `coachPhotosAdd`, `coachPhotosLibrary`,
`coachPhotosCamera`.

## Side Effects

- The model: adds, orders, removes and retries go through `CoachPhotosModel`, which uploads and writes; a failure
  is told by the model.
- Navigation: `CoachPhotoStep` is pushed by the grid's host and popped by the source page.
- The system: the photo library and the camera, through the app's media pages (`Core/Media`).
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/CoachPhotosModelTests.swift`, `lilyTests/Coaches/CoachPhotosModelTests+Failures.swift`: the
  model the grid draws.
- `lilyTests/Coaches/CoachPhotoWritesTests.swift`: the writes behind it.
- `lilyTests/Coaches/CoachWizardPhotosTests.swift`: the grid's model in the flow.
- UI: `lilyUITests/LilyCoachSetupTests+Photos.swift`, `lilyUITests/LilyCoachesTests+Photos.swift`,
  `lilyUITests/LilyUITestCase+Photos.swift`.
