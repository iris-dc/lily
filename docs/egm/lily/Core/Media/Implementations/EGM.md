# Media Implementations

Source: `lily/Core/Media/Implementations/`

## Overview

The concrete types behind the photo protocols ([Interfaces](../Interfaces/EGM.md)). On the way out
`ImagePhotoPreparer` sizes, cuts and encodes a picked picture into two JPEG files (its CPU work is the `nonisolated`
`PhotoEncoding`) and `URLSessionPhotoUploader` PUTs them to their presigned targets. On the way in
`URLSessionPhotoFetcher` downloads a photo's bytes, `DiskPhotoCache` keeps them under `Caches/` by the hash of
their address within a byte budget, and `CachedPhotoLoader` decodes them for views with one download per address,
whatever the sides asked for.
The mock world has a bucket of its own in memory (`MockPhotoStore`, served by `MockPhotoFetcher`, filled by
`MockPhotoUploader`) and drawn stand-ins for its people and coaches (`MockPhotoArt`). The composition root picks
between the two sets (`lily/App/AppDependencies+Photos.swift:PhotoWiring`).

## Interface

- `final class ImagePhotoPreparer: PhotoPreparing`:
  `init(directory: URL = FileManager.default.temporaryDirectory, logger: any Logging)`;
  `prepare(_:crop:spec:)` [`lily/Core/Media/Implementations/ImagePhotoPreparer.swift:ImagePhotoPreparer`].
- `nonisolated enum PhotoEncoding`:
  `static func prepare(_ data: Data, crop: CGRect?, spec: PhotoSpec, in directory: URL) throws -> PreparedPhoto`;
  `static func workingSide(upright: (width: Int, height: Int), kept: CGRect, maxDimension: Int) -> Int`
  [`lily/Core/Media/Implementations/ImagePhotoPreparer.swift:PhotoEncoding`].
- `nonisolated extension CGRect { static let unit }`, the whole of a picture in the unit square a crop is given in
  [`lily/Core/Media/Implementations/ImagePhotoPreparer.swift:CGRect.unit`].
- `final class URLSessionPhotoUploader: PhotoUploading`:
  `init(session: URLSession = URLSessionPhotoUploader.makeSession(), logger: any Logging)`;
  `static func makeSession() -> URLSession`; `upload(_:with:progress:)`
  [`lily/Core/Media/Implementations/URLSessionPhotoUploader.swift:URLSessionPhotoUploader`].
- `struct URLSessionPhotoFetcher: PhotoFetching`: `init(session: URLSession = URLSessionPhotoFetcher.makeSession())`;
  `static func makeSession() -> URLSession`; `bytes(at:)`
  [`lily/Core/Media/Implementations/URLSessionPhotoFetcher.swift:URLSessionPhotoFetcher`].
- `final class DiskPhotoCache: PhotoCache`: `init(directory: URL = DiskPhotoCache.defaultDirectory, limitBytes: Int =
  AppConfig.Media.diskCacheBytes, logger: any Logging, now: @escaping () -> Date = { .now })`;
  `static var defaultDirectory: URL`; `fileURL(for:)`, `store(_:for:)`, `store(copying:for:)`, `remove(_:)`
  [`lily/Core/Media/Implementations/DiskPhotoCache.swift:DiskPhotoCache`].
- `final class CachedPhotoLoader: PhotoLoading`:
  `init(cache: any PhotoCache, fetcher: any PhotoFetching, logger: any Logging)`; `memoryImage(for:side:)`,
  `image(for:side:)`, `keep(_:as:)` [`lily/Core/Media/Implementations/CachedPhotoLoader.swift:CachedPhotoLoader`].
- `final class MockPhotoStore`: `var withoutPhoto: Set<String>`;
  `func ticket(now: Date) -> PhotoUploadTicket`;
  `func receive(_ uploadID: String, photo: Data, thumbnail: Data)`; `func publish(_ uploadID: String) throws -> RemotePhoto`;
  `func isUpload(_ uploadID: String, servedAs photo: RemotePhoto) -> Bool`; `func remove(_ photo: RemotePhoto)`;
  `func avatar(of userID: String, caller: String?) -> RemotePhoto?`; `func setAvatar(_ photo: RemotePhoto?, of userID: String)`;
  `func bytes(at address: URL) -> Data?`; `nonisolated static func fixturePortrait(of userID: String) -> RemotePhoto?`;
  `nonisolated static func fixtureScene(_ index: Int, of ownerID: String) -> RemotePhoto`
  [`lily/Core/Media/Implementations/MockPhotoStore.swift:MockPhotoStore`].
- `struct MockPhotoFetcher: PhotoFetching { let store: MockPhotoStore }`;
  `struct MockPhotoUploader: PhotoUploading { let store: MockPhotoStore; var sleep: Sleep = systemSleep }`
  [`lily/Core/Media/Implementations/MockPhotoStore.swift:MockPhotoFetcher`, `MockPhotoUploader`].
- `enum MockPhotoArt`: `nonisolated static func stableIndex(of text: String) -> Int`;
  `static func portrait(seed: String) -> Data`; `static func scene(_ index: Int) -> Data`
  [`lily/Core/Media/Implementations/MockPhotoArt.swift:MockPhotoArt`].

- **2026-12-25** (LF-06, LB2-04). `SystemCameraAccess(logger:)`: `CameraAccess` over
  `AVCaptureDevice.authorizationStatus(for: .video)`; `nonisolated static permission(for: AVAuthorizationStatus)`
  (`lily/Core/Media/Implementations/SystemCameraAccess.swift:SystemCameraAccess`).

## Invariants

- `PhotoEncoding.prepare` never decodes the full bitmap: it reads the header for the picture's size as it is seen
  (`ImageFile.uprightSize`, [Services](../Services/EGM.md): a portrait shot is stored on its side, and the crop is
  given in the upright picture), works out the side to decode the whole picture at so that the kept part comes
  out `spec.maxDimension` on its longest side and never more than the file holds (`workingSide`), downsamples
  upright through `ImageFile.downsampled`, cuts the kept part and encodes it as a JPEG at `spec.jpegQuality`. A
  frame whose two sides come out a pixel apart at most after rounding is cut square, so a framed square stays
  one. A photo is never enlarged. The small copy is made
  from the photo's own bytes at `spec.thumbnailMaxDimension`; over its cap it is encoded once more at
  `spec.thumbnailFallbackQuality` [`ImagePhotoPreparer.swift:PhotoEncoding.prepare(_:crop:spec:in:)`,
  `PhotoEncoding.workingSide(upright:kept:maxDimension:)`, `PhotoEncoding.cut(_:to:)`, `PhotoEncoding.thumbnailData`].
- Its refusals: bytes ImageIO cannot read, a header without a size, a crop that leaves nothing inside the unit
  square, or an image that cannot be cut or written are `.photo(.notAPicture)`; a photo over `spec.maxBytes`, or a
  small copy still over `spec.thumbnailMaxBytes` at the fallback quality, is `.photo(.tooLarge)`. A photo is never
  prepared without its small copy. Cancellation is checked before the decode and before the small copy
  [`ImagePhotoPreparer.swift:PhotoEncoding.prepare(_:crop:spec:in:)`].
- A prepared photo carries its picture and nothing of the shot (pinned 2026-12-22, when the privacy copy came to
  say so; the code is as it was): both files are encoded anew from the decoded pixels with the quality as their
  one property (`ImageFile.jpegData`, [Services](../Services/EGM.md)), so the place, the camera, the lens and the
  moment a camera writes into a file's header are in neither, and the picture's turn is applied to the pixels
  and not carried as a tag [`ImagePhotoPreparer.swift:PhotoEncoding.prepare(_:crop:spec:in:)`].
- The two files are named by one new UUID, the small copy with `AppConfig.Media.thumbnailFileSuffix`, both with
  `AppConfig.Media.fileExtension`; a small copy that cannot be written takes the photo's file with it, so nothing
  is left that no one holds. `PreparedPhoto.width` and `height` are the encoded photo's pixels
  [`ImagePhotoPreparer.swift:PhotoEncoding.prepare(_:crop:spec:in:)`, `PhotoEncoding.write`].
- `ImagePhotoPreparer.prepare` runs the encoding off the main actor and tied to the caller (`DetachedWork.run`), so
  a cancelled caller ends the work [`ImagePhotoPreparer.swift:ImagePhotoPreparer.prepare(_:crop:spec:)`].
- `URLSessionPhotoUploader.upload` sends the small copy first and the photo after it, each through
  `PresignedPut.send` with exactly the headers its target names (`lily/Core/Networking/PresignedPut.swift`). The
  share reported is the bytes of both files sent so far over their total, never above one, and one once both
  landed. `PresignedPut.Failure.connection` becomes `.network` and `.refused` becomes `.photo(.uploadFailed)`;
  cancellation passes through. Foreground only: an upload the app is backgrounded through fails
  [`URLSessionPhotoUploader.swift:URLSessionPhotoUploader.upload(_:with:progress:)`, `URLSessionPhotoUploader.put`].
- The uploader's own session does not wait for a connection, gives the whole upload
  `AppConfig.Media.uploadTimeout` and gives up after `AppConfig.Media.uploadStallTimeout` without a byte moving
  (`PresignedPut.makeSession(waitsForConnectivity: false, timeout:stall:)`): a page stands locked while its photo
  goes up, so no connection is a failure told at once and a stalled upload does not hold the page for the whole
  allowance, where the chat's upload session waits
  [`URLSessionPhotoUploader.swift:URLSessionPhotoUploader.makeSession()`].
- `URLSessionPhotoFetcher` uses an ephemeral session of its own with no URL cache and
  `AppConfig.Media.downloadTimeout` as its request timeout: no cookies and no credentials travel to the media host.
  A response that is not HTTP throws `URLError(.badServerResponse)`; one whose status is outside
  `AppConfig.API.successStatuses` throws `PhotoFetchRefusal(status:)`
  [`URLSessionPhotoFetcher.swift:URLSessionPhotoFetcher.makeSession()`, `bytes(at:)`].
- `DiskPhotoCache` names a file by the SHA-256 of the address's absolute string in hex, so an address can neither
  leave the directory nor be read off the file name. `fileURL(for:)` answers only a file that exists and bumps its
  "last used" date; each `store` writes or copies on a detached task and then evicts least recently used files
  until the directory is within `limitBytes` (`LRUFiles`, `lily/Core/System/LRUFiles.swift`). The default directory
  is `Caches/<AppConfig.Media.cacheDirectoryName>`. `remove(_:)` deletes the one file of an address and is silent
  when there is none. The cache is not cleared when a session ends
  [`DiskPhotoCache.swift:DiskPhotoCache.location(of:)`, `fileURL(for:)`, `store(_:for:)`, `store(copying:for:)`,
  `remove(_:)`, `evict()`].
- `CachedPhotoLoader` keys memory and the decodes in flight by side and address: a second asker of the same
  address at the same side joins the first one's decode, and the next ask is answered from memory. The decode is
  `ImageFile.load` at `side`. Memory is an `NSCache` bounded twice, by `AppConfig.Media.memoryCacheCount` pictures
  and by `AppConfig.Media.memoryCacheBytes` of decoded pixels (a picture's cost is its bytes per row times its
  height), and dropped under pressure. Any failure answers `nil`
  [`CachedPhotoLoader.swift:CachedPhotoLoader.init(cache:fetcher:logger:)`, `image(for:side:)`, `decoded`, `key`].
- The file of an address arrives once, whatever the sides asked for: the files on their way to the disk are kept
  by address (`arrivals`), and whoever needs the file meanwhile waits for that arrival and never downloads beside
  it. With no arrival under way the disk cache answers, and only a miss downloads and stores
  [`CachedPhotoLoader.swift:CachedPhotoLoader.file(for:)`, `arrive(at:_:)`].
- A cached file that will not decode (swept away under the reader, or a body that was no picture) is removed from
  the cache and the photo fetched once more; a second failure is the load's failure
  [`CachedPhotoLoader.swift:CachedPhotoLoader.picture(at:side:)`].
- `CachedPhotoLoader.keep(_:as:)` copies the uploaded photo under `photo.url` and its small copy under
  `photo.thumbUrl`. Both copies are announced as arrivals before the first wait, the small one first since it is
  what lists draw, so a view that asks for the new address at once waits for the copy and downloads nothing. A
  copy that fails is logged and nothing else happens (the photo is downloaded when first shown)
  [`CachedPhotoLoader.swift:CachedPhotoLoader.keep(_:as:)`].
- `MockPhotoStore` keeps the backend's rules. A ticket names two `mock://photos/upload/…` targets and expires
  `AppConfig.Media.mockUploadTicketTTL` after `now`. `publish` takes the upload out of the waiting ones and serves
  it at `<uploadId>.jpg` and `<uploadId>_t.jpg` (the extension and the small copy's suffix are
  `AppConfig.Media.fileExtension` and `thumbnailFileSuffix`, the ones the prepared files wear); an id nothing was uploaded under, or one published already, is
  `.photo(.notFound)`. `isUpload(_:servedAs:)` is whether a photo is the one that upload became, which is how a
  mock repository recognises a repeat of a write that landed [`MockPhotoStore.swift:MockPhotoStore.ticket(now:)`,
  `publish(_:)`, `isUpload(_:servedAs:)`].
- `MockPhotoStore.avatar(of:caller:)`: the caller's photo is what the profile mock set through `setAvatar(_:of:)`
  and nothing until then; an id in `withoutPhoto` has none (the composition root names the mock world's deleted
  account there, since a deleted account carries no photo); anyone else wears `fixturePortrait(of:)`, which is
  `nil` for one id in
  `AppConfig.Media.mockPortraitGap` by `MockPhotoArt.stableIndex`, the same on every launch. `bytes(at:)` serves
  what was published, else draws the fixture the address's file name asks for (`portrait-<id>`, `scene-<n>-<owner>`),
  else answers `nil`; a fixture's small copy is its photo's own address
  [`MockPhotoStore.swift:MockPhotoStore.avatar(of:caller:)`, `fixturePortrait(of:)`, `fixtureScene(_:of:)`, `bytes(at:)`].
- `MockPhotoFetcher` throws `URLError(.fileDoesNotExist)` for an address the store does not serve.
  `MockPhotoUploader` reports its progress in `AppConfig.Media.mockUploadSteps` steps over `mockUploadDelay`, then
  reads the two files and hands them to the store; files it cannot read are `.photo(.uploadFailed)`
  [`MockPhotoStore.swift:MockPhotoFetcher.bytes(at:)`, `MockPhotoUploader.upload(_:with:progress:)`].
- `MockPhotoArt` draws square JPEGs: a head-and-shoulders portrait whose palette follows `stableIndex(of: seed)`,
  and a court scene by index. `stableIndex` is the same for the same text on every launch, which `hashValue` is not
  [`MockPhotoArt.swift:MockPhotoArt.stableIndex(of:)`, `portrait(seed:)`, `scene(_:)`].

- **2026-12-25.** `.restricted` and any status the SDK adds read as `.denied`. `request()` asks the system only
  while the permission is `.notDetermined` and logs the answer once under `.ui` ("Camera access asked").
- **2026-12-26 (part 11).** `DiskPhotoCache` looks a file up by `url.path(percentEncoded: false)`, as the attachment
  cache does (both through `URL.diskPath` since the two steps were merged, 2026-12-26)
  [`lily/Core/Media/Implementations/DiskPhotoCache.swift`].

## Side Effects

- `PhotoEncoding.prepare` writes two files into `directory` (the temporary directory by default), atomically; the
  caller discards them (`PreparedPhoto.discard()`). `ImagePhotoPreparer` logs `.cache` at debug: "Photo prepared:
  <bytes> B, <width>x<height>" [`ImagePhotoPreparer.swift:PhotoEncoding.write`, `ImagePhotoPreparer.prepare(_:crop:spec:)`].
- `URLSessionPhotoUploader`: two HTTP `PUT`s over the upload session. It logs `.network` at warning "Photo
  <uploadId> upload failed before a response: <reason>" and at error "Photo <uploadId> upload refused with status
  <status>"; the lines carry the upload's id and never the signed address [`URLSessionPhotoUploader.swift:URLSessionPhotoUploader.put`].
- `URLSessionPhotoFetcher`: one HTTP `GET` per call; no logging of its own (the loader logs)
  [`URLSessionPhotoFetcher.swift:URLSessionPhotoFetcher.bytes(at:)`].
- `DiskPhotoCache`: creates, writes, touches and removes files under its directory. It logs `.cache` at info "Photo
  cache evicted <n> files (<bytes> B)" and at warning "Photo cache could not evict <n> files"
  [`DiskPhotoCache.swift:DiskPhotoCache.evict()`] (moved 2026-12-26: `LRUFileStore.evict()` in `lily/Core/System`,
  which the cache holds).
- `CachedPhotoLoader`: spawns one unstructured `Task` per address and side being decoded and one per address whose
  file is arriving, each cleared when it settles; holds decoded pictures in an `NSCache`; removes a cached file
  that will not decode. It logs `.cache` at debug "Photo cache hit", "Photo cache miss" and "Photo cache file
  unreadable; fetching again", and at warning "Photo <file name> unavailable: <reason>" and "Photo <file name> not
  kept after upload: <reason>". A photo is named by the last component of its address, never by the address; the
  reason of a refused download is its status ("status 404")
  [`CachedPhotoLoader.swift:CachedPhotoLoader.decoded`, `picture(at:side:)`, `file(for:)`, `keep(_:as:)`].
- `MockPhotoStore`, `MockPhotoFetcher`, `MockPhotoUploader` and `MockPhotoArt`: memory only, apart from the
  uploader reading the two prepared files; no network and no logging.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Media`).
- `PhotoEncodingTests`: a coach's photo keeps its shape within the longest side, a profile photo is the framed
  square at its side, a small picture is never made larger, the decode is sized to the framed part (`workingSide`),
  a portrait shot stored on its side is framed upright at the full side
  (`aPortraitShotStoredOnItsSideIsFramedUpright`), bytes that are no picture and a photo over its cap, or whose
  small copy is over its own, are refused.
- `PhotoPrivacyTests` (2026-12-22, the follow-up): a JPEG written as a camera stores a shot, on its side with a
  GPS, a TIFF and an Exif block (`theShotItselfCarriesWhatACameraWrites`), prepared for either kind
  (`aPreparedPhotoCarriesNoPlaceCameraOrMoment(spec:)`, over `PhotoSpec.avatar` and `.coachPhoto`): neither the
  photo nor its small copy has a GPS block, a camera make or model, an original date or a lens, and the
  orientation reads as upright.
- `PhotoCacheAndLoaderTests`: bytes kept by address, the least recently used files going once the budget is spent,
  many askers sharing one download with the next ask from memory, two sides sharing one download with one "Photo
  cache miss" line (`twoSidesShareOneDownload`), a cached file that will not decode fetched again
  (`aFileThatWillNotDecodeIsFetchedAgain`), an ask for a photo being kept waiting for the copy and downloading
  nothing (`anAskForAPhotoBeingKeptWaitsForTheCopy`), a refused download's warning naming the status and the file
  name and never the address (`aRefusedDownloadNamesItsStatus`, through `URLSessionPhotoFetcher` over a stubbed
  session), a photo on disk not downloaded again, a photo that cannot be had answering `nil` in a line that names
  no address, and a photo just uploaded kept under its two addresses.
- `PhotoWireTests`: `anUploadIsTwoPutsWithTheTicketsHeadersTheSmallCopyFirst` and
  `aRefusedPutFailsTheUploadWithoutNamingTheAddress` pin `URLSessionPhotoUploader`.
- `MockPhotoWorldTests`: `theCallerHasNoPhotoUntilTheySetOneAndADeletedAccountNever` (`avatar(of:caller:)`: the
  caller's own, another person's drawn portrait, an id in `withoutPhoto`, and what the caller set as seen by
  themselves) and `aRosterCarriesThePhotosAsTheyStandWhenItIsAnswered` (the groups mock reading the bucket at the
  ask). The store's other rules are pinned where the mocks that use it are: `lilyTests/Profile/ProfilePhotoTests`
  (`theMockKeepsTheBackendsRules`) and `lilyTests/Coaches/CoachPhotoWritesTests` (`MockCoachPhotoRulesTests`).
- Not pinned by a unit suite: that a framed square is cut exactly square (the encoding tests allow each side a
  pixel either way), the memory budget in bytes, the uploader's session not waiting for a connection and its two timeouts,
  `URLSessionPhotoFetcher` against a live host, and what `MockPhotoArt` draws (seen in the UI tests' screens).

- **2026-12-25.** `CameraAccessTests.aRefusalAndARestrictionAreBothRefusedAndOnlyNeverAskedIsAsked`.
- 2026-12-26 (part 11): covered through the shared rule in `DiskAttachmentCachePathTests`; no test of its own.
- **2026-12-26, the low bucket (T3).** `CachedPhotoLoader` remembers an address its host answered
  `AppConfig.Media.finalRefusalStatuses` (403, 404, 410) for and answers `nil` without a request for
  `AppConfig.Media.refusedAddressPause` (ten minutes); any other failure is tried again at the next ask, a file
  arriving under the address lifts it, and the loader takes a clock (`now:`)
  [`lily/Core/Media/Implementations/CachedPhotoLoader.swift:CachedPhotoLoader.image(for:side:)`]. `DiskPhotoCache`
  asks by `URL.diskPath`. Correction of this contract's "never decodes the full bitmap": a frame that keeps less
  than the photo's side is decoded at the file's full size
  [`lily/Core/Media/Implementations/ImagePhotoPreparer.swift:PhotoEncoding.workingSide(upright:kept:maxDimension:)`].
  `MockPhotoStore` and `MockPhotoArt` stay in every configuration (other areas' mocks draw from them). Tests
  (unrun): `PhotoCacheAndLoaderTests.aRefusedAddressIsAskedForOnceUntilThePauseIsOver`,
  `.aDownloadThatFailedWithoutARefusalIsTriedAgain`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `DiskPhotoCache` holds its files through `LRUFileStore` (name "Photo cache"): hits, stores, the eviction and
  its two log lines are the shared store's; the naming and `remove` stay here
  [`lily/Core/Media/Implementations/DiskPhotoCache.swift:DiskPhotoCache`]. No behaviour changed.
- `MockPhotoArt` and `MockPhotoStore` (with `MockPhotoFetcher` and `MockPhotoUploader` in its file) are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one.
