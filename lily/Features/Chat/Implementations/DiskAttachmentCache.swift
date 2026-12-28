import Foundation

/// Attachment bytes under `Caches/Attachments/<id>` and `<id>.thumb`, least recently used first out once the files
/// exceed `diskCacheBytes`. "Used" is the file's modification date, bumped on every hit (the file system's access
/// date is not kept reliably). The system may purge `Caches/` on its own, which is fine: a miss downloads again.
/// The file work runs on a detached task (`LRUFileStore`), so a 40 MB write never holds the main actor.
/// Cleared when the session ends, the preview copies included, so one account's pictures never stay on the device
/// for the next; from the sweep until the state flips every store is refused, so nothing of the ended account
/// re-creates the folder. The sweep empties the URL cache too, where a default session keeps a copy of what it
/// downloads: no session of the app has one, and whatever lies there is not left for the next account either.
final class DiskAttachmentCache: AttachmentCache, SessionObserver {
    private let files: LRUFileStore
    private let previewDirectory: URL
    private let responseCache: URLCache
    private let logger: any Logging
    /// Set by `sessionWillEnd` before the sweep, cleared by `sessionDidEnd`: a store in between (a tile that appeared
    /// after the loader's drain, a send that answered after it) would re-create the folder for the ended account.
    private var isEnding = false

    init(directory: URL = DiskAttachmentCache.defaultDirectory,
         previewDirectory: URL = PreviewFiles.directory,
         responseCache: URLCache = .shared,
         limitBytes: Int = AppConfig.Chat.Attachments.diskCacheBytes,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        files = LRUFileStore(directory: directory,
                             limitBytes: limitBytes,
                             name: "Attachment cache",
                             logger: logger,
                             now: now)
        self.previewDirectory = previewDirectory
        self.responseCache = responseCache
        self.logger = logger
    }

    static var defaultDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appending(path: AppConfig.Chat.Attachments.cacheDirectoryName)
    }

    func fileURL(for id: String, variant: AttachmentVariant) -> URL? {
        files.hit(location(of: id, variant: variant))
    }

    @discardableResult
    func store(_ data: Data, for id: String, variant: AttachmentVariant) async throws -> URL {
        try refuseWhileEnding(id)
        return try await files.write(data, to: location(of: id, variant: variant))
    }

    @discardableResult
    func store(copying fileURL: URL, for id: String, variant: AttachmentVariant) async throws -> URL {
        try refuseWhileEnding(id)
        return try await files.copy(fileURL, to: location(of: id, variant: variant))
    }

    /// Oldest first, until the rest fits. Runs after every store, so the budget holds without a timer.
    func evict() async {
        await files.evict()
    }

    /// A removal the file system refuses is a warning and no "cleared" line: a failed clear never claims a clean device.
    func clear() async {
        responseCache.removeAllCachedResponses()
        let directory = files.directory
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

    /// The id is the backend's, and a file's name here: one that is not plainly an id is named by its digest, so it
    /// cannot leave the folder.
    private func location(of id: String, variant: AttachmentVariant) -> URL {
        files.directory.appending(path: id.asFileName + variant.fileSuffix)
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
