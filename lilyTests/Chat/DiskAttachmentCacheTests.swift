import Foundation
import Testing
@testable import lily

/// The on-disk cache in directories of its own per test, never the process-wide preview folder: files keyed by id and
/// variant, the least recently used out first once over the budget, a hit counting as a use, nothing left after the session.
@MainActor
struct DiskAttachmentCacheTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "attachment-cache-\(UUID().uuidString)")
    private let previewDirectory = FileManager.default.temporaryDirectory
        .appending(path: "attachment-previews-\(UUID().uuidString)")
    private let clock = DateClock()
    private let logger = SpyLogger()
    /// A URL cache of the test's own, never the process-wide one the app's sweep empties.
    private let responses = URLCache(memoryCapacity: 1 << 20,
                                     diskCapacity: 1 << 22,
                                     directory: FileManager.default.temporaryDirectory
                                         .appending(path: "attachment-responses-\(UUID().uuidString)"))

    private func makeCache(limitBytes: Int = 100) -> DiskAttachmentCache {
        DiskAttachmentCache(directory: directory,
                            previewDirectory: previewDirectory,
                            responseCache: responses,
                            limitBytes: limitBytes,
                            logger: logger) { [clock] in clock.now }
    }

    private func bytes(_ count: Int) -> Data {
        Data(repeating: 1, count: count)
    }

    @Test func storesAndAnswersFilesByIdAndVariant() async throws {
        let cache = makeCache()

        let full = try await cache.store(bytes(10), for: "a1", variant: .full)
        let thumbnail = try await cache.store(bytes(5), for: "a1", variant: .thumbnail)

        #expect(cache.fileURL(for: "a1", variant: .full) == full && cache.fileURL(for: "a1", variant: .thumbnail) == thumbnail)
        #expect(full != thumbnail && full.lastPathComponent == "a1" && thumbnail.lastPathComponent == "a1.thumb")
        #expect(try Data(contentsOf: full).count == 10 && cache.fileURL(for: "a2", variant: .full) == nil)
    }

    /// A build whose downloads ran on a default session left copies of them in the URL cache, keyed by their
    /// links: they go with the session like the files.
    @Test func theSessionsEndEmptiesTheURLCacheToo() async throws {
        let url = try #require(URL(string: "https://bucket.example/chat/g1/a1/thumb?X-Amz-Signature=abc"))
        let request = URLRequest(url: url)
        let headers = ["Last-Modified": "Tue, 22 Dec 2026 10:00:00 GMT", "ETag": "\"a1\""]
        let response = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers))
        responses.storeCachedResponse(CachedURLResponse(response: response, data: bytes(64)), for: request)
        await settle(until: { responses.cachedResponse(for: request) != nil })
        let cache = makeCache()

        await cache.sessionWillEnd()

        await settle(until: { responses.cachedResponse(for: request) == nil })
        #expect(responses.cachedResponse(for: request) == nil)
    }

    @Test func storingAgainReplacesTheFile() async throws {
        let cache = makeCache()
        try await cache.store(bytes(10), for: "a1", variant: .full)

        let url = try await cache.store(bytes(20), for: "a1", variant: .full)

        #expect(try Data(contentsOf: url).count == 20)
    }

    @Test func copiesALocalFileIn() async throws {
        let cache = makeCache()
        let source = FileManager.default.temporaryDirectory.appending(path: "picked-\(UUID().uuidString).jpg")
        try bytes(30).write(to: source)

        let url = try await cache.store(copying: source, for: "a1", variant: .full)

        let copied = try Data(contentsOf: url)
        #expect(url != source && copied.count == 30)
        #expect(FileManager.default.fileExists(atPath: source.path()), "the source is left alone")
    }

    /// Over the budget, the oldest files go first; a hit makes a file young again.
    @Test func evictsTheLeastRecentlyUsedFirst() async throws {
        let cache = makeCache(limitBytes: 100)
        try await cache.store(bytes(40), for: "a", variant: .full)
        clock.advance(by: 1)
        try await cache.store(bytes(40), for: "b", variant: .full)
        clock.advance(by: 1)
        _ = cache.fileURL(for: "a", variant: .full)
        clock.advance(by: 1)

        try await cache.store(bytes(40), for: "c", variant: .full)

        #expect(cache.fileURL(for: "b", variant: .full) == nil, "the oldest untouched file went")
        #expect(cache.fileURL(for: "a", variant: .full) != nil && cache.fileURL(for: "c", variant: .full) != nil)
        #expect(logger.messages(in: .cache, at: .info).contains("Attachment cache evicted 1 files (40 B)"))
    }

    @Test func aStoreWithinTheBudgetEvictsNothing() async throws {
        let cache = makeCache(limitBytes: 100)
        try await cache.store(bytes(40), for: "a", variant: .full)
        try await cache.store(bytes(40), for: "b", variant: .full)

        #expect(cache.fileURL(for: "a", variant: .full) != nil && cache.fileURL(for: "b", variant: .full) != nil)
        #expect(logger.messages(in: .cache, at: .info).isEmpty)
    }

    @Test func theSessionsEndClearsEverything() async throws {
        let cache = makeCache()
        try await cache.store(bytes(10), for: "a", variant: .full)
        try await cache.store(bytes(10), for: "a", variant: .thumbnail)

        await cache.sessionWillEnd()

        #expect(cache.fileURL(for: "a", variant: .full) == nil && cache.fileURL(for: "a", variant: .thumbnail) == nil)
        #expect(!FileManager.default.fileExists(atPath: directory.path()))
        #expect(logger.messages(in: .cache, at: .debug).contains { $0.contains("cleared") })
        #expect(logger.entries.allSatisfy { $0.level != .warning }, "a clean clear warns about nothing")
        cache.sessionDidEnd()
        let again = try await cache.store(bytes(1), for: "b", variant: .full)
        #expect(again.lastPathComponent == "b", "and it works again once the session has ended")
    }

    /// From the sweep until the state flips, nothing may re-create the folder for the ended account.
    @Test func aStoreWhileTheSessionEndsIsRefusedAndTheFolderStaysAbsent() async throws {
        let cache = makeCache()
        try await cache.store(bytes(10), for: "a", variant: .full)
        let source = FileManager.default.temporaryDirectory.appending(path: "sent-\(UUID().uuidString).jpg")
        try bytes(3).write(to: source)
        await cache.sessionWillEnd()

        await #expect(throws: CancellationError.self) { try await cache.store(bytes(1), for: "b", variant: .full) }
        await #expect(throws: CancellationError.self) { try await cache.store(copying: source, for: "c", variant: .full) }

        #expect(!FileManager.default.fileExists(atPath: directory.path()), "the folder stays absent")
        #expect(logger.count(in: .cache, at: .debug, mentioning: "store refused", "session is ending") == 2)
        #expect(logger.hasLine(in: .cache, at: .debug, mentioning: "Attachment b store refused"))
    }

    @Test func theDefaultDirectoryIsUnderCaches() {
        let url = DiskAttachmentCache.defaultDirectory
        #expect(url.lastPathComponent == AppConfig.Chat.Attachments.cacheDirectoryName)
        #expect(url.path().contains("/Caches/"))
    }
}
