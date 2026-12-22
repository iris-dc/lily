import Foundation

/// Attachment bytes under `Caches/Attachments/<id>` and `<id>.thumb`, least recently used first out once the files
/// exceed `diskCacheBytes`. "Used" is the file's modification date, bumped on every hit (the file system's access
/// date is not kept reliably). The system may purge `Caches/` on its own, which is fine: a miss downloads again.
/// The file work runs on a detached task (`LRUFiles`), so a 40 MB write never holds the main actor.
/// Cleared when the session ends, the preview copies included, so one account's pictures never stay on the device
/// for the next; from the sweep until the state flips every store is refused, so nothing of the ended account
/// re-creates the folder.
final class DiskAttachmentCache: AttachmentCache, SessionObserver {
    private let directory: URL
    private let previewDirectory: URL
    private let limitBytes: Int
    private let logger: any Logging
    private let now: () -> Date
    /// Set by `sessionWillEnd` before the sweep, cleared by `sessionDidEnd`: a store in between (a tile that appeared
    /// after the loader's drain, a send that answered after it) would re-create the folder for the ended account.
    private var isEnding = false

    init(directory: URL = DiskAttachmentCache.defaultDirectory,
         previewDirectory: URL = PreviewFiles.directory,
         limitBytes: Int = AppConfig.Chat.Attachments.diskCacheBytes,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.directory = directory
        self.previewDirectory = previewDirectory
        self.limitBytes = limitBytes
        self.logger = logger
        self.now = now
    }

    static var defaultDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appending(path: AppConfig.Chat.Attachments.cacheDirectoryName)
    }

    func fileURL(for id: String, variant: AttachmentVariant) -> URL? {
        let url = location(of: id, variant: variant)
        guard FileManager.default.fileExists(atPath: url.path()) else { return nil }
        LRUFiles.touch(url, usedAt: now())
        return url
    }

    @discardableResult
    func store(_ data: Data, for id: String, variant: AttachmentVariant) async throws -> URL {
        try refuseWhileEnding(id)
        let url = location(of: id, variant: variant)
        let stamp = now()
        try await Task.detached(priority: .userInitiated) {
            try LRUFiles.write(data, to: url, usedAt: stamp)
        }.value
        await evict()
        return url
    }

    @discardableResult
    func store(copying fileURL: URL, for id: String, variant: AttachmentVariant) async throws -> URL {
        try refuseWhileEnding(id)
        let url = location(of: id, variant: variant)
        let stamp = now()
        try await Task.detached(priority: .userInitiated) {
            try LRUFiles.copy(fileURL, to: url, usedAt: stamp)
        }.value
        await evict()
        return url
    }

    /// Oldest first, until the rest fits. Runs after every store, so the budget holds without a timer.
    func evict() async {
        let directory = self.directory
        let limitBytes = self.limitBytes
        let eviction = await Task.detached(priority: .utility) {
            LRUFiles.evict(in: directory, limitBytes: limitBytes)
        }.value
        if eviction.removed > 0 {
            logger.info(.cache, "Attachment cache evicted \(eviction.removed) files (\(eviction.removedBytes) B)")
        }
        if eviction.failed > 0 {
            logger.warning(.cache, "Attachment cache could not evict \(eviction.failed) files")
        }
    }

    /// A removal the file system refuses is a warning and no "cleared" line: a failed clear never claims a clean device.
    func clear() async {
        let directory = self.directory
        let previewDirectory = self.previewDirectory
        let clearing = await Task.detached(priority: .userInitiated) {
            AttachmentCacheFiles.clear(directory, previews: previewDirectory)
        }.value
        if let error = clearing.cacheError {
            logger.warning(.cache, "Attachment cache could not be cleared: \(error)")
        }
        if let error = clearing.previewsError {
            logger.warning(.cache, "Attachment previews could not be cleared: \(error)")
        }
        if clearing.succeeded {
            logger.debug(.cache, "Attachment cache cleared")
        }
    }

    /// Awaited by the session controller before the state flips, so the device is clean (or the warning logged) before
    /// the next account can sign in; stores are refused from here until `sessionDidEnd`.
    func sessionWillEnd() async {
        isEnding = true
        await clear()
    }

    /// The clearing happened in `sessionWillEnd`; the next account's stores go through again.
    func sessionDidEnd() {
        isEnding = false
    }

    /// Nothing of the ended account is written after its sweep; callers treat the cancellation as quiet.
    private func refuseWhileEnding(_ id: String) throws {
        guard isEnding else { return }
        logger.debug(.cache, "Attachment \(id) store refused: the session is ending")
        throw CancellationError()
    }

    private func location(of id: String, variant: AttachmentVariant) -> URL {
        directory.appending(path: id + variant.fileSuffix)
    }
}

/// The clearing of DiskAttachmentCache, free of any actor so it runs on a detached task.
nonisolated enum AttachmentCacheFiles {
    struct Clearing: Sendable {
        let cacheError: (any Error)?
        let previewsError: (any Error)?

        var succeeded: Bool { cacheError == nil && previewsError == nil }
    }

    /// The cache directory and the preview copies, each attempted whatever became of the other, so a stuck preview
    /// folder never keeps an account's pictures on the device.
    static func clear(_ directory: URL, previews previewDirectory: URL) -> Clearing {
        Clearing(cacheError: failure { try FileManager.default.removeItemIfPresent(at: directory) },
                 previewsError: failure { try PreviewFiles.removeAll(in: previewDirectory) })
    }

    private static func failure(of work: () throws -> Void) -> (any Error)? {
        do {
            try work()
            return nil
        } catch {
            return error
        }
    }
}
