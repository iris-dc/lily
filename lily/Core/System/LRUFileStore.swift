import Foundation

/// The files of one cache directory, least recently used first out once they exceed `limitBytes`: what a cache
/// does with a file once it has named it (`LRUFiles`). A hit counts as a use; every store is followed by the
/// eviction, so the budget holds without a timer. The file work runs on detached tasks, so a large write never
/// holds the main actor. `name` starts the eviction's two log lines ("Photo cache").
final class LRUFileStore {
    let directory: URL
    private let limitBytes: Int
    private let name: String
    private let logger: any Logging
    private let now: () -> Date

    init(directory: URL, limitBytes: Int, name: String, logger: any Logging, now: @escaping () -> Date) {
        self.directory = directory
        self.limitBytes = limitBytes
        self.name = name
        self.logger = logger
        self.now = now
    }

    /// `url` when a file lies there, noted as used now; `nil` on a miss.
    func hit(_ url: URL) -> URL? {
        guard FileManager.default.fileExists(atPath: url.diskPath) else { return nil }
        LRUFiles.touch(url, usedAt: now())
        return url
    }

    @discardableResult
    func write(_ data: Data, to url: URL) async throws -> URL {
        let stamp = now()
        try await Task.detached(priority: .userInitiated) { try LRUFiles.write(data, to: url, usedAt: stamp) }.value
        await evict()
        return url
    }

    @discardableResult
    func copy(_ source: URL, to url: URL) async throws -> URL {
        let stamp = now()
        try await Task.detached(priority: .userInitiated) { try LRUFiles.copy(source, to: url, usedAt: stamp) }.value
        await evict()
        return url
    }

    /// Oldest first, until the rest fits.
    func evict() async {
        let directory = self.directory
        let limitBytes = self.limitBytes
        let eviction = await Task.detached(priority: .utility) { LRUFiles.evict(in: directory, limitBytes: limitBytes) }.value
        if eviction.removed > 0 {
            logger.info(.cache, "\(name) evicted \(eviction.removed) files (\(eviction.removedBytes) B)")
        }
        if eviction.failed > 0 {
            logger.warning(.cache, "\(name) could not evict \(eviction.failed) files")
        }
    }
}
