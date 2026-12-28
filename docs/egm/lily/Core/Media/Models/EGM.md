# Media Models

Source: `lily/Core/Media/Models/`

## Overview

The value types of a photo: how one is addressed once stored (`RemotePhoto`), how a kind of photo is encoded before
it leaves the device (`PhotoSpec`), what a prepared photo is and the three wire bodies of its upload
(`PreparedPhoto`, `PhotoUploadRequest`, `PhotoUploadTicket`, `PhotoUploadRef`), the arithmetic of framing a
picture behind a square opening (`CropFrame`) and, since the follow-up of 2026-12-22, of a photo magnified and
moved on its full-screen page (`PhotoZoom`). Every type is `nonisolated` and `Sendable`; nothing here performs I/O
except `PreparedPhoto.discard()`, which removes the two files it names.

## Interface

- `nonisolated struct RemotePhoto: Hashable, Codable, Sendable`: `let url: URL`, `let thumbUrl: URL`;
  `enum Variant: Sendable { case full, thumb }`; `func url(_ variant: Variant) -> URL`
  [`lily/Core/Media/Models/RemotePhoto.swift:RemotePhoto`].
- `nonisolated struct PhotoSpec: Hashable, Sendable`: `let maxDimension: Int`, `let thumbnailMaxDimension: Int`,
  `let maxBytes: Int`, `let thumbnailMaxBytes: Int`, `var jpegQuality = AppConfig.Media.jpegQuality`,
  `var thumbnailFallbackQuality = AppConfig.Media.thumbnailFallbackJPEGQuality`; `static let avatar`,
  `static let coachPhoto` [`lily/Core/Media/Models/PhotoSpec.swift:PhotoSpec`].
- `nonisolated struct PreparedPhoto: Hashable, Sendable`: `let fileURL: URL`, `let thumbnailURL: URL`,
  `let sizeBytes: Int`, `let thumbnailSizeBytes: Int`, `let width: Int`, `let height: Int`;
  `var request: PhotoUploadRequest`; `func discard()` [`lily/Core/Media/Models/PhotoUpload.swift:PreparedPhoto`].
- `nonisolated struct PhotoUploadRequest: Encodable, Hashable, Sendable`: `let sizeBytes: Int`,
  `let thumbnailSizeBytes: Int` [`lily/Core/Media/Models/PhotoUpload.swift:PhotoUploadRequest`].
- `nonisolated struct PhotoUploadTicket: Hashable, Codable, Sendable`: `let uploadId: String`,
  `let upload: UploadTarget`, `let thumbnailUpload: UploadTarget`, `let expiresAt: Date` (`UploadTarget` is in
  [Networking Models](../../Networking/Models/EGM.md)) [`lily/Core/Media/Models/PhotoUpload.swift:PhotoUploadTicket`].
- `nonisolated struct PhotoUploadRef: Encodable, Hashable, Sendable`: `let uploadId: String`
  [`lily/Core/Media/Models/PhotoUpload.swift:PhotoUploadRef`].
- `nonisolated struct CropFrame: Equatable, Sendable`: `let pictureSize: CGSize`, `let side: CGFloat`,
  `private(set) var zoom: CGFloat = 1`, `private(set) var offset: CGSize = .zero`,
  `var maxZoom: CGFloat = AppConfig.Media.cropMaxZoom`; `var displayed: CGSize`;
  `func adjusted(magnifiedBy factor: CGFloat = 1, movedBy translation: CGSize = .zero) -> CropFrame`;
  `var unitRect: CGRect` [`lily/Core/Media/Models/CropFrame.swift:CropFrame`].
- `nonisolated struct PhotoZoom: Equatable, Sendable` (2026-12-22, the follow-up; rewritten after its review the
  same day): `private(set) var scale: CGFloat = 1`, `private(set) var offset: CGSize = .zero`;
  `var isZoomed: Bool`; `func pinched(by magnification: CGFloat, about point: CGPoint) -> PhotoZoom`;
  `func dragged(by translation: CGSize) -> PhotoZoom`;
  `func settled(on stage: Stage, within limits: Limits, about point: CGPoint = .zero) -> PhotoZoom` (in place of
  `settled(in:limit:)`). Nested: `struct Stage: Equatable, Sendable` (`let page: CGSize`, `let photo: CGSize`,
  `init(page: CGSize, aspect: CGFloat)`) and `struct Limits: Equatable, Sendable` (`let most: CGFloat`,
  `let rest: CGFloat`) [`lily/Core/Media/Models/PhotoZoom.swift:PhotoZoom`, `PhotoZoom.Stage`, `PhotoZoom.Limits`].

- **2026-12-25** (LF-06, LB2-04). `CameraPermission` (`notDetermined`, `denied`, `authorized`) and `CameraStanding`
  (`asking`, `camera`, `refused`; `init(_: CameraPermission)`), both `nonisolated enum: Equatable, Sendable`
  (`lily/Core/Media/Models/CameraPermission.swift`).

## Invariants

- A stored photo is two addresses and nothing else: the photo and its small copy. Both keys are required on the
  wire (`url`, `thumbUrl`); a person without a photo carries no `RemotePhoto` at all, never one with empty
  addresses. An address never changes what it serves, which is what lets the caches key by address
  [`RemotePhoto.swift:RemotePhoto`].
- `PhotoSpec.avatar` and `PhotoSpec.coachPhoto` take every number from `AppConfig.Media` (the side, the small copy's
  side and the two byte caps of each kind), which mirror Laurel's `media` block; both encode at
  `AppConfig.Media.jpegQuality` with `thumbnailFallbackJPEGQuality` for a small copy that is over its cap
  [`PhotoSpec.swift:PhotoSpec.avatar`, `PhotoSpec.swift:PhotoSpec.coachPhoto`].
- `PreparedPhoto.request` carries exactly the two sizes of the two files, so the ticket route can refuse a size
  before a byte moves [`PhotoUpload.swift:PreparedPhoto.request`].
- `PhotoUploadTicket` decodes the backend's keys as they are (`uploadId`, `upload`, `thumbnailUpload`,
  `expiresAt`); `uploadId` is the id the stored photo will have [`PhotoUpload.swift:PhotoUploadTicket`].
- `CropFrame.displayed`: the picture's shorter side fills the opening at zoom one and grows with `zoom`; a picture
  without a size is shown as the opening's own square [`CropFrame.swift:CropFrame.displayed`].
- `CropFrame.adjusted(magnifiedBy:movedBy:)` keeps `zoom` within `1...maxZoom`, scales the offset by the zoom's
  growth first (the point under the opening's centre stays there) and adds the translation after, then holds the
  offset within the reach on each axis, half of what the shown picture overhangs the opening by, so the picture
  always covers the opening [`CropFrame.swift:CropFrame.adjusted(magnifiedBy:movedBy:)`, `CropFrame.swift:CropFrame.settled`].
- `CropFrame.unitRect` is the opening's square in the picture's unit square: its width and height are the opening's
  side over the shown width and height, centred where the offset puts it; a frame that shows nothing answers the
  whole unit square [`CropFrame.swift:CropFrame.unitRect`].
- `PhotoZoom` is a scale about the page's centre and the shift after it: a point `c` of the fitted photo,
  measured from the centre, is drawn at `c * scale + offset`. It starts at the photo's own size (scale one, no
  shift), and `isZoomed` is `scale > 1` [`PhotoZoom.swift:PhotoZoom`, `PhotoZoom.swift:PhotoZoom.isZoomed`].
- `PhotoZoom.pinched(by:about:)` multiplies the scale and moves the offset so that the point under the fingers,
  measured from the page's centre, stays under them (`point - (point - offset) * magnification`);
  `dragged(by:)` adds the translation. Neither holds anything within a limit: while the fingers are down the
  photo may be smaller than the page, larger than the limit, or off its edge
  [`PhotoZoom.swift:PhotoZoom.pinched(by:about:)`, `PhotoZoom.swift:PhotoZoom.dragged(by:)`].
- `PhotoZoom.Stage` is the page a photo is shown on and the size the photo has fitted whole into it, from the
  photo's aspect (width over height): a photo wider than the page's shape takes the page's width, any other its
  height. An aspect or a page side that is not positive gives the photo the page's own size
  [`PhotoZoom.swift:PhotoZoom.Stage.init(page:aspect:)`].
- `PhotoZoom.settled(on:within:about:)` is where the fingers leave it. The scale is held within
  `1...limits.most`; one that comes out under `limits.rest` goes back to the photo's own size with no shift, so
  a photo let go smaller, or hardly larger, is not magnified and two fingers resting on it do not hold the
  pages. A scale past the limit comes back to it about `point`, where the fingers were (the page's centre when
  none is given), so what they held stays as near as the page allows. The offset is then held within the reach
  on each axis, half of what the magnified photo, not the page, overhangs the page by (`(photo * scale - page)
  / 2`, never under zero): the photo's edge is never inside the page's, and a photo shorter than the page on
  an axis stays centred on it until it has grown past the page. Numbers no finger makes are no place to rest
  either (2026-12-22, the last pass): a scale that is not positive, or an offset that comes out not finite (an
  endless magnification), answers the photo's own size with no shift. The limits are the caller's
  (`DesignTokens.Layout.viewerMaxZoom` and `viewerZoomRest` on the viewer's page)
  [`PhotoZoom.swift:PhotoZoom.settled(on:within:about:)`].

## Side Effects

- `PreparedPhoto.discard()` removes the two files through `FileManager.removeItemIfPresent(at:)`, a failure
  swallowed [`PhotoUpload.swift:PreparedPhoto.discard()`].
- Otherwise none (pure values).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). `lilyTests/Media/CropFrameTests` pins the framing
  arithmetic (the middle square at rest, the reach of a move, the zoom's limits, a zoom out that settles a moved
  picture, a picture without a size); `lilyTests/Media/PhotoEncodingTests` pins the two kinds' sizes against the
  contract (`theKindsCarryTheContractsSizes`) and that a discarded photo's files go; `lilyTests/Media/PhotoWireTests`
  pins `RemotePhoto` on every payload that names a person and on a coach; `lilyTests/Profile/ProfilePhotoTests`
  pins the ticket's decoding and the request's two sizes.
- `lilyTests/Media/PhotoZoomTests` (2026-12-22, the follow-up; seven tests since its review, eight since the
  last pass) pins the zoom's
  arithmetic over a 400 by 800 page, limits of four and 1.1, a photo of the page's own shape and a wide one that
  is 300 high on it: `aPhotoFitsItsPageWhole` (the stage, a photo of no known shape included),
  `aPhotoStartsAtItsOwnSize`, `aPinchKeepsThePointUnderTheFingers` (through two pinches about two points),
  `aPinchPastTheLimitComesBackAboutTheFingers` (and about the centre without their point),
  `aPhotoLetGoSmallerOrHardlyLargerGoesBackToItsOwnSize`, `anEndlessPinchLandsOnThePhotosOwnSize` (an infinite
  magnification, whose offset is not finite, and a magnification of zero both land on the photo's own size),
  `aCarriedPhotoStopsWhereItsEdgeMeetsThePages` and
  `aPhotoShorterThanThePageCannotBeCarriedOffIt` (the wide photo at twice and four times its size, and a pinch
  begun in the black band above it).
