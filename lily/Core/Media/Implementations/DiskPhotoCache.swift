import CryptoKit
import Foundation

/// Photo bytes under `Caches/Photos/<hash of the address>`, least recently used first out once the files exceed
/// `diskCacheBytes` (`LRUFiles`). The system may purge `Caches/` on its own, which is fine: a miss downloads again.
/// The file work runs on a detached task, so a write never holds the main actor.
final class DiskPhotoCache: PhotoCache {
    private let directory: URL
    private let limitBytes: Int
    private let logger: any Logging
    private let now: () -> Date

    init(directory: URL = DiskPhotoCache.defaultDirectory,
         limitBytes: Int = AppConfig.Media.diskCacheBytes,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.directory = directory
        self.limitBytes = limitBytes
        self.logger = logger
        self.now = now
    }

    static var defaultDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appending(path: AppConfig.Media.cacheDirectoryName)
    }

    func fileURL(for address: URL) -> URL? {
        let url = location(of: address)
        guard FileManager.default.fileExists(atPath: url.path()) else { return nil }
        LRUFiles.touch(url, usedAt: now())
        return url
    }

    @discardableResult
    func store(_ data: Data, for address: URL) async throws -> URL {
        let url = location(of: address)
        let stamp = now()
        try await Task.detached(priority: .userInitiated) { try LRUFiles.write(data, to: url, usedAt: stamp) }.value
        await evict()
        return url
    }

    @discardableResult
    func store(copying fileURL: URL, for address: URL) async throws -> URL {
        let url = location(of: address)
        let stamp = now()
        try await Task.detached(priority: .userInitiated) { try LRUFiles.copy(fileURL, to: url, usedAt: stamp) }.value
        await evict()
        return url
    }

    func remove(_ address: URL) {
        try? FileManager.default.removeItemIfPresent(at: location(of: address))
    }

    /// Oldest first, until the rest fits. Runs after every store, so the budget holds without a timer.
    private func evict() async {
        let directory = self.directory
        let limitBytes = self.limitBytes
        let eviction = await Task.detached(priority: .utility) { LRUFiles.evict(in: directory, limitBytes: limitBytes) }.value
        if eviction.removed > 0 {
            logger.info(.cache, "Photo cache evicted \(eviction.removed) files (\(eviction.removedBytes) B)")
        }
        if eviction.failed > 0 {
            logger.warning(.cache, "Photo cache could not evict \(eviction.failed) files")
        }
    }

    /// A file name the address cannot escape the directory with, and that says nothing of it.
    private func location(of address: URL) -> URL {
        let digest = SHA256.hash(data: Data(address.absoluteString.utf8))
        return directory.appending(path: digest.map { String(format: "%02x", $0) }.joined())
    }
}
