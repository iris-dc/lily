import Foundation

/// The folder the files of attachments on their way into a message live in until the message is stored or dropped:
/// a picture's re-encoded copy and its thumbnail, an exported clip, a copied file, the picker's copy of a movie.
/// A folder of their own under `tmp`, so that what a kill, a lost bubble or a refused slot left behind can be told
/// from everything else there and removed: when the app launches (no unsent message outlives a launch, the outbox
/// is in memory) and when the session ends, so one account's unsent pictures never stay on the device for the next.
final class UnsentFiles: SessionObserver {
    let directory: URL
    private let fileManager: FileManager
    private let logger: any Logging

    init(directory: URL, fileManager: FileManager = .default, logger: any Logging) {
        self.directory = directory
        self.fileManager = fileManager
        self.logger = logger
    }

    nonisolated static var defaultDirectory: URL {
        FileManager.default.temporaryDirectory.appending(path: AppConfig.Chat.Attachments.unsentDirectoryName)
    }

    /// A folder of its own for one mock world, so nothing a mock run writes or sweeps is the device's: every
    /// call answers another.
    nonisolated static func mockDirectory() -> URL {
        let name = AppConfig.Chat.Attachments.mockUnsentDirectoryPrefix + UUID().uuidString
        return FileManager.default.temporaryDirectory.appending(path: name)
    }

    /// The folder, made if it is not there: a sweep or the system may have removed it since the last file.
    nonisolated static func make(_ directory: URL, fileManager: FileManager = .default) {
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    /// Removes every file in the folder and leaves it standing, empty.
    func sweep(because reason: String) {
        do {
            try fileManager.removeItemIfPresent(at: directory)
            Self.make(directory, fileManager: fileManager)
            logger.debug(.cache, "Unsent attachment files swept: \(reason)")
        } catch {
            logger.warning(.cache, "Unsent attachment files not swept (\(reason)): \(error.localizedDescription)")
        }
    }

    func sessionDidEnd() {
        sweep(because: "the session ended")
    }
}
