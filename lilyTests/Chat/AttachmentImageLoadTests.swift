import Testing
import UIKit
import UniformTypeIdentifiers
@testable import lily

/// `AttachmentImageLoad` is the state of one picture a view brings through the loader.
@MainActor
struct AttachmentImageLoadTests {
    private let chat = FakeChatRepository()
    private let cache = FakeAttachmentCache()
    private let logger = SpyLogger()
    private let clock = DateClock()
    private let message = ChatMessage.fixture(id: "m1", groupID: "g1")
    private let box = AttachmentImageLoad()
    /// A preview folder per test, never the process-wide one: the disk cache sweeps that one on every sign-out.
    private let previewDirectory = FileManager.default.temporaryDirectory
        .appending(path: "image-load-previews-\(UUID().uuidString)")

    private func makeLoader(_ backend: StubBackend) -> AttachmentLoader {
        AttachmentLoader(repository: chat,
                         cache: cache,
                         session: backend.makeSession(),
                         logger: logger,
                         previewDirectory: previewDirectory) { [clock] in clock.now }
    }

    private func attachment(on backend: StubBackend,
                            thumbnail: Bool = true,
                            expiresIn seconds: TimeInterval = 3600) -> lily.Attachment {
        .fixture(id: "a1",
                 url: backend.baseURL.appending(path: "/chat/g1/a1"),
                 thumbnailUrl: thumbnail ? backend.baseURL.appending(path: "/chat/g1/a1/thumb") : nil,
                 expiresAt: clock.now.addingTimeInterval(seconds))
    }

    private func pixels(of image: UIImage?) throws -> (width: Int, height: Int) {
        let bitmap = try #require(image?.cgImage)
        return (bitmap.width, bitmap.height)
    }

    /// `StubBackend` serves text only, so a picture that decodes reaches the box through the cache.
    private func png() -> Data {
        let size = CGSize(width: 8, height: 8)
        return UIGraphicsImageRenderer(size: size).pngData { context in
            UIColor.systemRed.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }

    @Test func aCachedPictureIsDecodedAndHandedBack() async throws {
        let backend = StubBackend(json: "never asked")
        try await cache.store(png(), for: "a1", variant: .thumbnail)
        #expect(box.isLoading, "a fresh box is loading")

        let handed = await box.load(attachment(on: backend), variant: .thumbnail, in: message, through: makeLoader(backend))

        #expect(handed != nil && box.image === handed)
        #expect(!box.failed && !box.isLoading)
        #expect(backend.requests.isEmpty, "a cache hit downloads nothing")
        #expect(!box.wasFetched, "what the device held is drawn at once")
    }

    @Test func aRefusedDownloadFailsWithoutAPicture() async {
        let backend = StubBackend(status: 404)

        let handed = await box.load(attachment(on: backend), variant: .thumbnail, in: message, through: makeLoader(backend))

        #expect(handed == nil && box.image == nil)
        #expect(box.failed && !box.isLoading)
        #expect(box.wasFetched, "the failed glyph of a fetch fades in")
    }

    @Test func bytesThatAreNoPictureFail() async {
        let backend = StubBackend(json: "not a picture")

        let handed = await box.load(attachment(on: backend), variant: .thumbnail, in: message, through: makeLoader(backend))

        #expect(handed == nil && box.image == nil && box.failed)
        #expect(backend.requests.count == 1, "the bytes were fetched once and refused by the decoder")
        #expect(logger.messages(in: .chat, at: .warning).isEmpty, "only a picture over the pixel cap warns")
        #expect(box.wasFetched, "bytes the cache did not hold were fetched, whatever they turn out to be")
    }

    /// The tile reads the answer in the frame the wait ends in, so it stands while the fetch is still out: here the
    /// link's refresh, held before any byte is asked for.
    @Test func aFetchIsKnownBeforeItLands() async {
        let backend = StubBackend(json: "never asked")
        let loader = makeLoader(backend)
        chat.holdsRequests = true

        let task = Task {
            await box.load(attachment(on: backend, expiresIn: 30), variant: .thumbnail, in: message, through: loader)
        }
        await settle(until: { chat.refreshRequests.count == 1 })

        #expect(box.wasFetched && box.isLoading, "known while nothing has landed")
        chat.releaseRequests()
        _ = await task.value
        #expect(box.wasFetched && box.failed, "a link the backend no longer refreshes fails, and its glyph fades in")
    }

    /// The answer is each load's own: a box whose fetch failed draws at once what the cache holds by the next load.
    @Test func aLoadTheCacheServesAfterAFetchIsDrawnAtOnce() async throws {
        let backend = StubBackend(status: 404)
        let loader = makeLoader(backend)
        await box.load(attachment(on: backend), variant: .thumbnail, in: message, through: loader)
        #expect(box.wasFetched && box.failed)

        try await cache.store(png(), for: "a1", variant: .thumbnail)
        await box.load(attachment(on: backend), variant: .thumbnail, in: message, through: loader)

        #expect(!box.wasFetched && box.image != nil && !box.failed)
    }

    /// The bound follows the variant asked for through the loader's substitution of the full object.
    @Test func aTileWithoutAThumbnailDecodesTheFullObjectAtTheThumbnailsSide() async throws {
        let backend = StubBackend(json: "never asked")
        try await cache.store(ImageFiles.blankPictureData(width: 1200, height: 900, type: .png), for: "a1", variant: .full)

        let handed = await box.load(attachment(on: backend, thumbnail: false),
                                    variant: .thumbnail,
                                    in: message,
                                    through: makeLoader(backend))

        #expect(try pixels(of: handed) == (512, 384))
        #expect(backend.requests.isEmpty, "the cached full object serves the tile")
        #expect(!box.wasFetched, "and counts as held, though no thumbnail is")
    }

    @Test func theViewerDecodesAtThePicturesSide() async throws {
        let backend = StubBackend(json: "never asked")
        try await cache.store(ImageFiles.blankPictureData(width: 3000, height: 1500, type: .png), for: "a1", variant: .full)

        let handed = await box.load(attachment(on: backend), variant: .full, in: message, through: makeLoader(backend))

        #expect(try pixels(of: handed) == (2048, 1024))
    }

    /// A picture over the cap fails like bytes that are no picture, and one warning names the id and the declared size.
    @Test func aPictureOverThePixelCapFailsWithOneWarning() async throws {
        let backend = StubBackend(json: "never asked")
        let bomb = try ImageFiles.blankPictureData(width: 5000, height: 5000, type: .gif)
        try await cache.store(bomb, for: "a1", variant: .thumbnail)

        let handed = await box.load(attachment(on: backend), variant: .thumbnail, in: message, through: makeLoader(backend))

        #expect(handed == nil && box.image == nil && box.failed)
        #expect(logger.count(in: .chat, at: .warning, mentioning: "a1") == 1)
        #expect(logger.hasLine(in: .chat, at: .warning, mentioning: "a1", "5000x5000"))
    }

    @Test func aMissingObjectFailsWithoutARequest() async {
        let backend = StubBackend(json: "the whole clip")

        let handed = await box.load(attachment(on: backend),
                                    variant: .thumbnail,
                                    in: message,
                                    through: makeLoader(backend),
                                    available: false)

        #expect(handed == nil && box.failed && !box.isLoading)
        #expect(backend.requests.isEmpty, "never the whole clip for a frame")
        #expect(!box.wasFetched, "nothing was fetched, so the stand-in is drawn at once")
    }

    /// A cancelled caller's refusal leaves the box as it was, never failed. Deterministic: the task inherits the main actor
    /// and cannot start before the test yields, so it is cancelled before the loader throws.
    @Test func aCancelledLoadStaysLoading() async {
        let backend = StubBackend(status: 404)
        let loader = makeLoader(backend)

        let task = Task { await box.load(attachment(on: backend), variant: .thumbnail, in: message, through: loader) }
        task.cancel()
        let handed = await task.value

        #expect(handed == nil && box.image == nil)
        #expect(!box.failed && box.isLoading)
    }
}
