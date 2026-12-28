# Media Services

Source: `lily/Core/Media/Services/`

## Overview

Two helpers with no protocol of their own. `ImageFile`, a `nonisolated` enum, is the one decode of a picture for a
view (a chat attachment's tile, the viewer, a draft's local file, a stored photo, a picked photo before it is
framed) and the one ImageIO recipe the upload side shares: the chat's `ImageEncoding`
(`lily/Features/Chat/Implementations`) and the photos' `PhotoEncoding` ([Implementations](../Implementations/EGM.md))
both downsample and write JPEG through it. It moved here from `lily/Features/Chat/Services` when photos began to
use it. `PhotoSender` takes a prepared photo to the bucket in the two steps every photo upload has, the ticket and
the two PUTs, and answers the upload's id for the write that makes it a stored photo.

## Interface

- `nonisolated enum ImageFile`: `enum Refusal: Error, Equatable, Sendable` (`notAPicture`,
  `overThePixelCap(width: Int, height: Int)`);
  `static func load(_ url: URL, maxDimension: Int) async throws -> UIImage`;
  `static func load(_ data: Data, maxDimension: Int) async throws -> UIImage`;
  `static func declaredSize(of source: CGImageSource) -> (width: Int, height: Int)?`;
  `static func uprightSize(of source: CGImageSource) -> (width: Int, height: Int)?`;
  `static func downsampled(_ source: CGImageSource, maxDimension: Int) -> CGImage?`;
  `static func jpegData(_ image: CGImage, quality: Double) -> Data?`;
  `static func isWithinPixelCap(width: Int, height: Int) -> Bool`
  [`lily/Core/Media/Services/ImageFile.swift:ImageFile`].
- `struct PhotoSender`: `let uploader: any PhotoUploading`;
  `func send(_ photo: PreparedPhoto, ticket: (PhotoUploadRequest) async throws -> PhotoUploadTicket, progress:
  @escaping @MainActor (Double) -> Void) async throws -> String`
  [`lily/Core/Media/Services/PhotoSender.swift:PhotoSender`].

- **2026-12-25** (LF-06, LB2-04). `CameraGate(access: (any CameraAccess)?)`, `@Observable`: `standing: CameraStanding`,
  `ask() async` (`lily/Core/Media/Services/CameraGate.swift:CameraGate`).

## Invariants

- `ImageFile.load` from a file reads the header first and decodes no pixel of a picture whose declared size is
  not within `AppConfig.Chat.Attachments.imageMaxDeclaredPixels` (a product that overflows `Int`, or an empty
  side, counts as over it), throwing `Refusal.overThePixelCap`, because ImageIO downsamples a JPEG or a PNG while
  reading but builds a GIF's whole canvas first. Bytes that are no picture, a missing file, or a header without a
  size throw `Refusal.notAPicture`. What passes is decoded straight to `maxDimension` on its longest side, never
  at the size the file declares [`ImageFile.swift:ImageFile.load(_:maxDimension:)`, `ImageFile.decoded`,
  `ImageFile.isWithinPixelCap(width:height:)`].
- `ImageFile.load` from bytes in memory is the decode of a picture the user picked themselves, before it is
  framed: the same header read and the same downsampled decode, without the pixel cap. The cap is for files that
  reach the device from somebody else; the user's own 48 MP shot is theirs to use, and it is still never decoded
  at its full size [`ImageFile.swift:ImageFile.load(_:maxDimension:)`, `ImageFile.decoded`].
- `ImageFile.downsampled` is `CGImageSourceCreateThumbnailAtIndex` with the thumbnail always made from the image,
  the EXIF orientation applied in the pixels (a portrait photo stays portrait) and
  `kCGImageSourceThumbnailMaxPixelSize` as the bound: never upscaled, `nil` for bytes ImageIO cannot read
  [`ImageFile.swift:ImageFile.downsampled(_:maxDimension:)`].
- `ImageFile.declaredSize(of:)` reads the pixel size from the header without decoding; it is the size as the file
  stores it, before the orientation is applied. `uprightSize(of:)` is the size the picture has once its EXIF
  orientation is applied: for the four orientations that lay a picture on its side the declared sides change
  places, for every other and for a file without the tag it is the declared size. A crop given in the upright
  picture's unit square is measured against it [`ImageFile.swift:ImageFile.declaredSize(of:)`,
  `ImageFile.swift:ImageFile.uprightSize(of:)`].
- `ImageFile.jpegData` answers the image as JPEG bytes at `quality`, or `nil` when ImageIO cannot write it; the
  caller words the failure in its own terms (`.attachmentTypeNotAllowed` for an attachment, `.photo(.notAPicture)`
  for a photo) [`ImageFile.swift:ImageFile.jpegData(_:quality:)`].
- `PhotoSender.send` asks `ticket` with the photo's two sizes, uploads through `uploader` with the ticket it was
  given, and answers that ticket's `uploadId`. A failure of either step is thrown as it came; nothing is retried
  here, and another try asks for a new ticket. It does not remove the prepared files: the caller discards them
  once the photo is stored or given up [`PhotoSender.swift:PhotoSender.send(_:ticket:progress:)`].

- **2026-12-25.** `standing` starts as `CameraStanding(access.permission)`, `.camera` without an access; `ask()`
  calls `request()` only while `.asking` and at most once.

## Side Effects

- `ImageFile.load` reads the file (`CGImageSourceCreateWithURL`) or the bytes (`CGImageSourceCreateWithData`), both
  with `kCGImageSourceShouldCache: false`, and decodes on `Task.detached(priority: .userInitiated)`, so neither
  stalls the main actor. No logging of its own: the caller logs a refusal
  [`ImageFile.swift:ImageFile.load(_:maxDimension:)`].
- `PhotoSender`: one call of the ticket closure (a `POST` in the remote repositories) and the uploader's two PUTs;
  no logging of its own [`PhotoSender.swift:PhotoSender.send(_:ticket:progress:)`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root).
- `lilyTests/Chat/ImageFileTests` pins the decode from a file: a picture decoded to its pixels and within the
  bound, a file that is no picture and a missing file refused, a header over the pixel cap or absurd refused
  unread, a picture at the cap still decoded, the cap's overflow and empty sides, and an EXIF-rotated picture
  decoded upright. The decode from bytes in memory is pinned by
  `lilyTests/Media/PhotoEncodingTests.theUsersOwnLargeShotIsDecodedForFraming` (a picture over the pixel cap is
  decoded within the bound), and `uprightSize(of:)` through `aPortraitShotStoredOnItsSideIsFramedUpright` of the
  same suite.
- `ImageFile.jpegData` and `downsampled` are pinned through their callers: `lilyTests/Media/PhotoEncodingTests` and
  the chat's image-encoding suites under `lilyTests/Chat`.
- `PhotoSender` is pinned through the models that send with it: `lilyTests/Profile/ProfilePhotoModelTests` and
  `lilyTests/Coaches/CoachPhotosModelTests` (a ticket asked, an upload, the id handed to the write; a failed
  upload; another try with the same files).

- **2026-12-25.** `CameraAccessTests` (`aRefusedCameraIsNeverOpenedAndNobodyIsAskedTwice`,
  `someoneNeverAskedIsAskedFirstAndTheirAnswerDecides`, `someoneWhoAllowsTheCameraGetsItAtOnce`).

- **2026-12-26 (review finding LF-07).** `enum PickReading` [`lily/Core/Media/Services/PickReading.swift:PickReading`]:
  `static func read<Pick>(_ picks: [Pick], bytes: (Pick) async -> Data?) async -> Outcome?` reads the picks one
  after the other in the order given and answers `Outcome(pictures:unread:)` (`unread` is the number of picks whose
  `bytes` answered `nil`), or `nil` when its task was cancelled by the end of the read. No side effect of its own.
  It is the read `PhotoLibraryPage.startReading()` held inline until now, unchanged. Verification:
  `lilyTests/Media/PickReadingTests` (`picturesComeInTheOrderTheyWerePicked`,
  `aPickThatGaveNoBytesIsCountedBesideTheOnesThatDid`, `picksThatAllGaveNothingAnswerNoPictureAndCountEveryOne`,
  `aReadWhosePageWentAwayAnswersNothing`); written and not run on this date.
