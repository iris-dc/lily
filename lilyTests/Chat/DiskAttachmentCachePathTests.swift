import Foundation
import Testing
@testable import lily

/// The cache in a folder whose path needs percent-encoding as a URL (a simulator under a home folder with a space
/// in its name): files are looked up by the path the file system knows, so a hit is a hit and counts as a use.
@MainActor
struct DiskAttachmentCachePathTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "attachment cache \(UUID().uuidString)")
    private let previewDirectory = FileManager.default.temporaryDirectory
        .appending(path: "attachment previews \(UUID().uuidString)")
    private let clock = DateClock()
    private let logger = SpyLogger()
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

    @Test func aDirectoryWithASpaceStillHits() async throws {
        let cache = makeCache()

        let stored = try await cache.store(bytes(10), for: "a1", variant: .full)

        #expect(directory.path().contains("%20"), "the path as a URL spells it is not the file system's")
        #expect(cache.fileURL(for: "a1", variant: .full) == stored)
        await cache.sessionWillEnd()
    }

    /// An id that is no id (a backend fault, a forged row) is a file's name all the same: it lands in the cache's
    /// folder under its digest, is found again under it, and goes with the sweep.
    @Test func anIdThatWouldLeaveTheFolderIsStoredInsideIt() async throws {
        let cache = makeCache()
        let hostile = "../escaped-\(UUID().uuidString)"

        let stored = try await cache.store(bytes(10), for: hostile, variant: .thumbnail)

        #expect(stored.deletingLastPathComponent().pathComponents == directory.pathComponents)
        #expect(stored.lastPathComponent == hostile.sha256Hex + AttachmentVariant.thumbnail.fileSuffix)
        #expect(cache.fileURL(for: hostile, variant: .thumbnail) == stored)
        let escaped = directory.appending(path: hostile + AttachmentVariant.thumbnail.fileSuffix).standardizedFileURL
        #expect(!FileManager.default.fileExists(atPath: escaped.path(percentEncoded: false)), "nothing beside the folder")
        await cache.sessionWillEnd()
    }

    /// A hit makes a file young again there too, and what was evicted is counted as gone.
    @Test func aHitInSuchAFolderCountsAsAUse() async throws {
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
        await cache.sessionWillEnd()
    }
}
