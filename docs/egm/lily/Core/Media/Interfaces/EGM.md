# Media Interfaces

Source: `lily/Core/Media/Interfaces/`

## Overview

The five protocols photos are handled through: two on the way out (`PhotoPreparing` turns picked bytes into the two
JPEG files, `PhotoUploading` moves them into the bucket) and three on the way in (`PhotoFetching` downloads bytes,
`PhotoCache` keeps them by address, `PhotoLoading` hands views decoded pictures). Callers depend on these, never on
the concrete types in [Implementations](../Implementations/EGM.md); the value types they move are in
[Models](../Models/EGM.md). The one error declared here is `PhotoFetchRefusal`, the status a photo's address
answered with. The protocols carry no isolation attribute, so in the app target they are main-actor isolated.

## Interface

- `protocol PhotoPreparing { func prepare(_ data: Data, crop: CGRect?, spec: PhotoSpec) async throws -> PreparedPhoto }`
  [`lily/Core/Media/Interfaces/PhotoPreparing.swift:PhotoPreparing`].
- `protocol PhotoUploading { func upload(_ photo: PreparedPhoto, with ticket: PhotoUploadTicket, progress: @escaping
  @MainActor (Double) -> Void) async throws }` [`lily/Core/Media/Interfaces/PhotoUploading.swift:PhotoUploading`].
- `protocol PhotoFetching { func bytes(at address: URL) async throws -> Data }`
  [`lily/Core/Media/Interfaces/PhotoFetching.swift:PhotoFetching`].
- `nonisolated struct PhotoFetchRefusal: Error, Equatable, LocalizedError { let status: Int }`, whose
  `errorDescription` is "status <n>" [`lily/Core/Media/Interfaces/PhotoFetching.swift:PhotoFetchRefusal`].
- `protocol PhotoCache: AnyObject`: `func fileURL(for address: URL) -> URL?`;
  `@discardableResult func store(_ data: Data, for address: URL) async throws -> URL`;
  `func remove(_ address: URL)`;
  `@discardableResult func store(copying fileURL: URL, for address: URL) async throws -> URL`
  [`lily/Core/Media/Interfaces/PhotoCache.swift:PhotoCache`].
- `protocol PhotoLoading: AnyObject`: `func memoryImage(for address: URL, side: Int) -> UIImage?`;
  `func image(for address: URL, side: Int) async -> UIImage?`;
  `func keep(_ uploaded: PreparedPhoto, as photo: RemotePhoto) async`
  [`lily/Core/Media/Interfaces/PhotoLoading.swift:PhotoLoading`].

- **2026-12-25** (LF-06, LB2-04). `CameraAccess` with `permission: CameraPermission { get }` and
  `request() async -> CameraPermission` (`lily/Core/Media/Interfaces/CameraAccess.swift:CameraAccess`).

## Invariants

- `PhotoPreparing.prepare`: `crop` is the part to keep in the upright picture's unit square, `nil` keeping all of
  it. Bytes that are no picture throw `.photo(.notAPicture)`, a result over the spec's caps `.photo(.tooLarge)`;
  cancellation passes through [`PhotoPreparing.swift:PhotoPreparing.prepare(_:crop:spec:)`].
- `PhotoUploading.upload` PUTs the photo and its small copy to the ticket's two targets. `progress` runs on the main
  actor with the share of all bytes sent so far and ends at one. A refused PUT throws `.photo(.uploadFailed)`, a
  lost connection `.network`; cancellation passes through [`PhotoUploading.swift:PhotoUploading.upload(_:with:progress:)`].
- `PhotoFetching.bytes(at:)` answers the bytes or throws: an answer that is no 2xx, or no answer.
  `PhotoFetchRefusal` carries the status of an answer that is no 2xx and nothing of the address, so the line that
  reports it can name the status without naming where the photo is
  [`PhotoFetching.swift:PhotoFetching.bytes(at:)`, `PhotoFetchRefusal`].
- `PhotoCache` keys by address and a hit is good for as long as the file stays, because an address never changes
  what it serves. A hit counts as a use, so the least recently used files are the ones evicted. `remove(_:)` drops
  what is kept for one address, for a file that would not decode; it is not how a session ends. Photos are public,
  so the cache outlives a session: nothing here is a `SessionObserver` [`PhotoCache.swift:PhotoCache`].
- `PhotoLoading.memoryImage(for:side:)` does no work: it answers only a picture already in memory at that side, so
  a row that scrolls back draws in its first frame. `image(for:side:)` answers the picture decoded to `side` pixels
  on its longest side, or `nil` when it cannot be had; it never throws, and the view keeps what stands in for the
  photo. `keep(_:as:)` stores a photo the device just uploaded under the addresses the backend gave it, so it is
  never downloaded [`PhotoLoading.swift:PhotoLoading`].

## Side Effects

- None of their own: the protocols declare the file, network and memory work their conformers do
  ([Implementations](../Implementations/EGM.md)).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). The protocols are pinned through their conformers in
  `lilyTests/Media/PhotoEncodingTests`, `PhotoCacheAndLoaderTests` and `PhotoWireTests`; the fakes the other suites
  stand in for them (`FakePhotoPreparer`, `FakePhotoUploader`, `FakePhotoLoader`) are in
  `lilyTests/Support/PhotoDoubles.swift`.
