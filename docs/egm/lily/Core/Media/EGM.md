# Media

Source: `lily/Core/Media/`

## Overview

Photos, for every feature that shows or takes one: how a picked picture is made small and uploaded, and how a
stored photo is delivered, kept and drawn. There are no source files at this level. A stored photo is two public
addresses on the media CDN (`RemotePhoto`: the photo and its small copy) that never change what they serve, so the
device caches by address for good and across sessions. A new photo goes prepare (`PhotoPreparing`: sized, cut,
encoded as two JPEG files), ticket and two presigned PUTs (`PhotoSender` over `PhotoUploading`), then the feature's
own write that names the upload's id and makes it a stored photo. Nothing here knows whose photo it is: the profile
(`lily/Features/Profile`) and the coaches (`lily/Features/Coaches`) own the routes, the stores and the screens, and
the composition root wires the concrete types (`lily/App/AppDependencies+Photos.swift:PhotoWiring`,
`PhotoDependencies`) and puts the loader in the environment (`lily/App/AppRootView.swift`, `\.photoLoader`). The
constants are `AppConfig.Media` (`lily/Config/AppConfig+Media.swift`); the failures are `AppError.photo(PhotoFailure)`
([`../Errors/EGM.md`](../Errors/EGM.md)); the presigned PUT and the LRU file work are shared with chat attachments
([`../Networking/EGM.md`](../Networking/EGM.md), [`../System/EGM.md`](../System/EGM.md)). The decisions and their
evidence are in `docs/notes/photos.md`.

Four rules hold across the directory. A view never spins while a photo loads: it shows what the caller put under
the photo, and the photo fades in. No log line carries a photo's address or a signed upload address: a photo is
named by its file name, an upload by its id. The photo cache is not a session's: it is not cleared on sign-out,
because the addresses are public and name nothing of the account that saw them. Every photo leaves the device as
`image/jpeg` in two files, the photo and its small copy, and neither is ever enlarged.

The unit suites are `lilyTests/Media/CropFrameTests`, `PhotoEncodingTests`, `PhotoCacheAndLoaderTests`,
`PhotoWireTests` and `MockPhotoWorldTests`, and since the follow-up of the same day `PhotoZoomTests` (the viewer's
zoom), `PhotoPrivacyTests` (a prepared photo carries no place, camera or moment) and `PhotoReportTests` (a
profile photo's report, whose code is Groups' and People's), with `lilyTests/Chat/ImageFileTests` for the shared decode and the fakes in
`lilyTests/Support/PhotoDoubles.swift` (`./scripts/ci.sh unit`); the screens are checked on a simulator by
`lilyUITests/LilyProfileTests+Photo.swift`, `lilyUITests/LilyCoachesTests+Photos.swift` and
`lilyUITests/LilyCoachSetupTests+Photos.swift`.

## Subdirectories & Boundaries

- Models: [`./Models/EGM.md`](./Models/EGM.md) - `RemotePhoto` (the two addresses and their `Variant`), `PhotoSpec`
  (the sides and byte caps of a profile photo and of a coach's photo), `PreparedPhoto` and the upload's wire bodies
  (`PhotoUploadRequest`, `PhotoUploadTicket`, `PhotoUploadRef`), `CropFrame`, the arithmetic of a picture framed
  behind a square opening, and `PhotoZoom`, that of a photo magnified and moved on its full-screen page. Pure
  `nonisolated` values.
- Interfaces: [`./Interfaces/EGM.md`](./Interfaces/EGM.md) - the five protocols callers depend on: `PhotoPreparing`,
  `PhotoUploading`, `PhotoFetching`, `PhotoCache`, `PhotoLoading`.
- Implementations: [`./Implementations/EGM.md`](./Implementations/EGM.md) - `ImagePhotoPreparer` over `PhotoEncoding`,
  `URLSessionPhotoUploader`, `URLSessionPhotoFetcher`, `DiskPhotoCache`, `CachedPhotoLoader`, and the mock world's
  bucket and art (`MockPhotoStore`, `MockPhotoFetcher`, `MockPhotoUploader`, `MockPhotoArt`). The only directory
  here that touches the network, the disk or a log.
- Services: [`./Services/EGM.md`](./Services/EGM.md) - `ImageFile`, the one decode of a picture for a view and the
  one ImageIO recipe the upload side shares (moved from `lily/Features/Chat/Services`), and `PhotoSender`, the
  ticket and the upload as one step.
- Views: [`./Views/EGM.md`](./Views/EGM.md) - `RemotePhotoView` and the `photoLoader` environment value, the pages
  that take a picture (`PhotoLibraryPage`, `CameraPage` over `CameraPicker`, moved from `lily/Features/Chat/Views`,
  `PhotoCropScreen` over `PhotoCropView`) and `PhotoViewer` over `PhotoViewerPage`, which pinches a photo larger.
