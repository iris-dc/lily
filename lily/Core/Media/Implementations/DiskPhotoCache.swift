import Foundation

/// Photo bytes under `Caches/Photos/<hash of the address>`, least recently used first out once the files exceed
/// `diskCacheBytes` (`LRUFileStore`). The system may purge `Caches/` on its own, which is fine: a miss downloads
/// again. The file work runs on a detached task, so a write never holds the main actor.
final class DiskPhotoCache: PhotoCache {
    private let files: LRUFileStore

    init(directory: URL = DiskPhotoCache.defaultDirectory,
         limitBytes: Int = AppConfig.Media.diskCacheBytes,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        files = LRUFileStore(directory: directory, limitBytes: limitBytes, name: "Photo cache", logger: logger, now: now)
    }

    static var defaultDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appending(path: AppConfig.Media.cacheDirectoryName)
    }

    func fileURL(for address: URL) -> URL? {
        files.hit(location(of: address))
    }

    @discardableResult
    func store(_ data: Data, for address: URL) async throws -> URL {
        try await files.write(data, to: location(of: address))
    }

    @discardableResult
    func store(copying fileURL: URL, for address: URL) async throws -> URL {
        try await files.copy(fileURL, to: location(of: address))
    }

    func remove(_ address: URL) {
        try? FileManager.default.removeItemIfPresent(at: location(of: address))
    }

    /// A file name the address cannot escape the directory with, and that says nothing of it.
    private func location(of address: URL) -> URL {
        files.directory.appending(path: address.absoluteString.sha256Hex)
    }
}
