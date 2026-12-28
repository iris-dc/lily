import Foundation
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import lily

/// Counts the downloads it is asked for and answers `data`, or throws.
@MainActor
private final class CountingPhotoFetcher: PhotoFetching, HoldsRequests {
    var data: Data?
    private(set) var addresses: [URL] = []
    let hold = RequestHold()

    func bytes(at address: URL) async throws -> Data {
        addresses.append(address)
        try await hold.waitOrThrow()
        guard let data else { throw URLError(.badServerResponse) }
        return data
    }
}

/// The photo cache on disk and the loader over it: bytes kept by address, least recently used first out, one
/// download however many views ask, and a quiet `nil` when a photo cannot be had.
@MainActor
struct PhotoCacheAndLoaderTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "photo-cache-\(UUID().uuidString)")
    private let logger = SpyLogger()
    private let fetcher = CountingPhotoFetcher()
    private let address = RemotePhoto.fixture().thumbUrl

    private func makeCache(limitBytes: Int = 1_000_000, now: @escaping () -> Date = { .now }) -> DiskPhotoCache {
        DiskPhotoCache(directory: directory, limitBytes: limitBytes, logger: logger, now: now)
    }

    /// A photo ready for upload, its files in this suite's own folder.
    private func preparedPhoto() throws -> PreparedPhoto {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return try PhotoEncoding.prepare(try ImageFiles.blankPictureData(width: 300, height: 300, type: .jpeg),
                                         crop: nil,
                                         spec: .avatar,
                                         in: directory)
    }

    private func makeLoader() -> CachedPhotoLoader {
        CachedPhotoLoader(cache: makeCache(), fetcher: fetcher, logger: logger)
    }

    @Test func bytesAreKeptByAddress() async throws {
        let cache = makeCache()
        #expect(cache.fileURL(for: address) == nil)

        let stored = try await cache.store(Data([1, 2, 3]), for: address)

        let kept = try Data(contentsOf: stored)
        #expect(cache.fileURL(for: address) == stored && kept == Data([1, 2, 3]))
        #expect(cache.fileURL(for: RemotePhoto.fixture().url) == nil, "another address is another file")
        #expect(!stored.lastPathComponent.contains("photo-1"), "the file's name says nothing of the address")
    }

    @Test func theLeastRecentlyUsedFilesGoOnceTheBudgetIsSpent() async throws {
        var clock = Date(timeIntervalSince1970: 1_000)
        let cache = makeCache(limitBytes: 250) { clock }
        let addresses = ["a", "b", "c"].map { RemotePhoto.fixture($0).url }
        for address in addresses.prefix(2) {
            try await cache.store(Data(repeating: 7, count: 100), for: address)
            clock.addTimeInterval(10)
        }
        _ = cache.fileURL(for: addresses[0])
        clock.addTimeInterval(10)

        try await cache.store(Data(repeating: 7, count: 100), for: addresses[2])

        #expect(cache.fileURL(for: addresses[1]) == nil, "the one not used since goes")
        #expect(cache.fileURL(for: addresses[0]) != nil && cache.fileURL(for: addresses[2]) != nil)
        #expect(logger.count(in: .cache, at: .info, mentioning: "Photo cache evicted 1 files") == 1)
    }

    @Test func manyAskersShareOneDownloadAndTheNextAskIsFromMemory() async throws {
        fetcher.data = try ImageFiles.blankPictureData(width: 400, height: 300, type: .jpeg)
        fetcher.holdsRequests = true
        let loader = makeLoader()

        async let first = loader.image(for: address, side: 192)
        async let second = loader.image(for: address, side: 192)
        await settle(until: { fetcher.addresses.count == 1 })
        fetcher.releaseRequests()
        let images = await [first, second]

        #expect(images.allSatisfy { $0 != nil } && fetcher.addresses == [address])
        #expect(max(images[0]?.size.width ?? 0, images[0]?.size.height ?? 0) == 192, "decoded at the side asked for")
        #expect(loader.memoryImage(for: address, side: 192) != nil && loader.memoryImage(for: address, side: 512) == nil)
        _ = await loader.image(for: address, side: 192)
        #expect(fetcher.addresses.count == 1)
    }

    /// A bubble and a row ask for the same photo at two sides: the bytes come once.
    @Test func twoSidesShareOneDownload() async throws {
        fetcher.data = try ImageFiles.blankPictureData(width: 400, height: 300, type: .jpeg)
        fetcher.holdsRequests = true
        let loader = makeLoader()

        async let small = loader.image(for: address, side: 96)
        async let large = loader.image(for: address, side: 192)
        await settle(until: { fetcher.isHolding })
        fetcher.releaseRequests()
        let images = await [small, large]

        #expect(images.allSatisfy { $0 != nil } && fetcher.addresses == [address])
        #expect(logger.count(in: .cache, at: .debug, mentioning: "Photo cache miss") == 1)
    }

    /// A file that will not decode (cut off, or no picture at all) is dropped and the photo fetched once more.
    @Test func aFileThatWillNotDecodeIsFetchedAgain() async throws {
        try await makeCache().store(Data("not a picture".utf8), for: address)
        fetcher.data = try ImageFiles.blankPictureData(width: 400, height: 300, type: .jpeg)

        let image = await makeLoader().image(for: address, side: 192)

        #expect(image != nil && fetcher.addresses == [address])
    }

    /// A view that asks for a photo the device is just keeping waits for the copy and downloads nothing.
    @Test func anAskForAPhotoBeingKeptWaitsForTheCopy() async throws {
        let files = try preparedPhoto()
        let photo = RemotePhoto.fixture("fresh")
        let loader = makeLoader()

        let keeping = Task { await loader.keep(files, as: photo) }
        await Task.yield()
        let image = await loader.image(for: photo.thumbUrl, side: 96)
        await keeping.value

        #expect(image != nil && fetcher.addresses.isEmpty)
        files.discard()
    }

    /// An address that answers no 2xx is a warning with the status and the file's name, never the address.
    @Test func aRefusedDownloadNamesItsStatus() async {
        let backend = StubBackend(status: 404, json: "<Error><Code>NoSuchKey</Code></Error>")
        let gone = backend.baseURL.appending(path: "/avatars/u-2/gone_t.jpg")
        let loader = CachedPhotoLoader(cache: makeCache(),
                                       fetcher: URLSessionPhotoFetcher(session: backend.makeSession()),
                                       logger: logger)

        let image = await loader.image(for: gone, side: 96)

        let warnings = logger.messages(in: .cache, at: .warning)
        #expect(image == nil && warnings.count == 1)
        #expect(warnings[0].contains("gone_t.jpg") && warnings[0].contains("status 404") && !warnings[0].contains("http"))
    }

    /// Rows go on naming a photo that was changed or removed: its address is asked for once, however many of
    /// them appear and at whatever side, until the pause is over.
    @Test func aRefusedAddressIsAskedForOnceUntilThePauseIsOver() async {
        let backend = StubBackend(status: 404, json: "<Error><Code>NoSuchKey</Code></Error>")
        let gone = backend.baseURL.appending(path: "/avatars/u-2/gone_t.jpg")
        let clock = DateClock()
        let loader = CachedPhotoLoader(cache: makeCache(),
                                       fetcher: URLSessionPhotoFetcher(session: backend.makeSession()),
                                       logger: logger,
                                       now: { clock.now })

        _ = await loader.image(for: gone, side: 96)
        _ = await loader.image(for: gone, side: 96)
        _ = await loader.image(for: gone, side: 192)
        #expect(backend.requests.count == 1 && logger.messages(in: .cache, at: .warning).count == 1)

        clock.advance(by: AppConfig.Media.refusedAddressPause)
        _ = await loader.image(for: gone, side: 96)
        #expect(backend.requests.count == 2)
    }

    /// A lost connection says nothing of the photo: the next ask tries again.
    @Test func aDownloadThatFailedWithoutARefusalIsTriedAgain() async {
        let loader = makeLoader()

        _ = await loader.image(for: address, side: 192)
        _ = await loader.image(for: address, side: 192)

        #expect(fetcher.addresses.count == 2)
    }

    @Test func aPhotoOnDiskIsNotDownloadedAgain() async throws {
        fetcher.data = try ImageFiles.blankPictureData(width: 400, height: 300, type: .jpeg)
        _ = await makeLoader().image(for: address, side: 192)

        let image = await makeLoader().image(for: address, side: 320)

        #expect(image != nil && fetcher.addresses.count == 1, "a second launch reads the file")
    }

    @Test func aPhotoThatCannotBeHadIsNilAndNamesNoAddress() async {
        let image = await makeLoader().image(for: address, side: 192)

        #expect(image == nil)
        let warnings = logger.messages(in: .cache, at: .warning)
        #expect(warnings.count == 1 && warnings[0].contains("photo-1_t.jpg") && !warnings[0].contains("https://"))
    }

    @Test func aPhotoJustUploadedIsKeptUnderItsAddresses() async throws {
        let files = try preparedPhoto()
        let photo = RemotePhoto.fixture("fresh")

        await makeLoader().keep(files, as: photo)
        let image = await makeLoader().image(for: photo.url, side: 320)

        #expect(image != nil && fetcher.addresses.isEmpty, "what the device uploaded is never downloaded")
        files.discard()
    }

    @Test(arguments: [(40.0, 3.0, 192), (64.0, 2.0, 192), (130.0, 3.0, 512), (200.0, 3.0, 1024), (900.0, 3.0, 2048)])
    func aDecodeIsSizedToOneOfAHandfulOfSides(points: Double, scale: Double, pixels: Int) {
        #expect(PhotoDecodeSide.pixels(forPoints: points, scale: scale) == pixels)
    }

    @Test func aPhotosVariantsAreItsTwoAddresses() {
        let photo = RemotePhoto.fixture()
        #expect(photo.url(.full) == photo.url && photo.url(.thumb) == photo.thumbUrl && photo.url != photo.thumbUrl)
    }
}
