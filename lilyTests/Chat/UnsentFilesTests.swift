import Foundation
import Testing
@testable import lily

/// The folder of attachment files not sent yet: a folder of its own under `tmp`, emptied when the app launches and
/// when the session ends, so nothing a kill or a lost bubble left behind stays, and nothing beside it is touched.
/// Each case works in a folder of its own: the suites run side by side in one process.
@MainActor
struct UnsentFilesTests {
    private let logger = SpyLogger()
    private let parent = FileManager.default.temporaryDirectory.appending(path: "unsent-tests-\(UUID().uuidString)")
    private var directory: URL { parent.appending(path: "Unsent") }

    init() throws {
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
    }

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    private func write(_ name: String, in folder: URL) throws -> URL {
        let url = folder.appending(path: name)
        try Data(repeating: 7, count: 32).write(to: url)
        return url
    }

    @Test func aSweepEmptiesTheFolderLeavesItStandingAndTouchesNothingBesideIt() throws {
        let files = UnsentFiles(directory: directory, logger: logger)
        UnsentFiles.make(directory)
        let orphans = [try write("a.mp4", in: directory), try write("a.thumb.jpg", in: directory)]
        let neighbour = try write("neighbour.jpg", in: parent)

        files.sweep(because: "launch")

        #expect(orphans.allSatisfy { !exists($0) } && exists(directory) && exists(neighbour))
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false)).isEmpty)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "Unsent attachment files swept", "launch") == 1)
        try FileManager.default.removeItem(at: parent)
    }

    /// One account's unsent pictures never stay for the next: the session's end sweeps as the launch does.
    @Test func theSessionsEndSweepsTheFolder() throws {
        let files = UnsentFiles(directory: directory, logger: logger)
        UnsentFiles.make(directory)
        let orphan = try write("b.jpg", in: directory)

        files.sessionDidEnd()

        #expect(!exists(orphan) && exists(directory))
        #expect(logger.count(in: .cache, at: .debug, mentioning: "the session ended") == 1)
        try FileManager.default.removeItem(at: parent)
    }

    /// A first launch has no folder yet: the sweep makes it and reports nothing.
    @Test func aSweepOfNoFolderMakesIt() throws {
        UnsentFiles(directory: directory, logger: logger).sweep(because: "launch")

        #expect(exists(directory) && logger.messages(in: .cache, at: .warning).isEmpty)
        try FileManager.default.removeItem(at: parent)
    }

    /// The device's preparers write into the folder they are given, and make it again when it went since the last
    /// file (a sweep, or the system emptying `tmp`).
    @Test func thePreparersWriteIntoTheFolderAndMakeItAgain() async throws {
        let preparer = DeviceMediaPreparer(directory: directory, logger: logger)
        let source = try write("notes.txt", in: parent)

        let first = try await preparer.prepareFile(at: source, id: "f1", caps: .group)
        #expect(first.fileURL == directory.appending(path: "f1.txt") && exists(first.fileURL))

        try FileManager.default.removeItem(at: directory)
        let second = try await preparer.prepareFile(at: source, id: "f2", caps: .group)
        #expect(exists(second.fileURL) && !exists(first.fileURL))
        try FileManager.default.removeItem(at: parent)
    }

    @Test func theAppsFolderIsItsOwnUnderTmp() {
        let folder = UnsentFiles.defaultDirectory

        #expect(folder.lastPathComponent == AppConfig.Chat.Attachments.unsentDirectoryName)
        let tmp = FileManager.default.temporaryDirectory
        #expect(folder.deletingLastPathComponent().standardizedFileURL == tmp.standardizedFileURL)
        #expect(folder != tmp)
    }

    /// The composition root sweeps the folder with the session's other files, after the outbox stopped its uploads
    /// and dropped its bubbles' files.
    @Test func theRootSweepsItAfterTheOutbox() throws {
        let dependencies = AppDependencies.makeMock()
        let observers = dependencies.groups.sessionObservers

        let outbox = try #require(observers.firstIndex { $0 === dependencies.outbox })
        let folder = try #require(observers.firstIndex { $0 === dependencies.unsentFiles })
        #expect(outbox < folder)
    }

    /// A mock world keeps its unsent files in a folder of its own, so a root that signs out beside another (the
    /// suites, side by side in one process) sweeps nothing of the other's, and nothing of the device's.
    @Test func aMockWorldSweepsAFolderOfItsOwn() async throws {
        let (first, second) = (AppDependencies.makeMock(), AppDependencies.makeMock())
        let folder = first.unsentFiles.directory
        let tmp = FileManager.default.temporaryDirectory

        #expect(folder != UnsentFiles.defaultDirectory && folder != second.unsentFiles.directory)
        #expect(folder.lastPathComponent.hasPrefix(AppConfig.Chat.Attachments.mockUnsentDirectoryPrefix))
        #expect(folder.deletingLastPathComponent().standardizedFileURL == tmp.standardizedFileURL)
        #expect(first.groups.repositories.unsentDirectory == folder)

        let source = try write("notes.txt", in: parent)
        let kept = try await first.groups.attachments.preparer.prepareFile(at: source, id: "f1", caps: .group)
        #expect(kept.fileURL.deletingLastPathComponent().standardizedFileURL == folder.standardizedFileURL)

        second.unsentFiles.sessionDidEnd()
        #expect(exists(kept.fileURL))
        first.unsentFiles.sessionDidEnd()
        #expect(!exists(kept.fileURL))

        for stale in [folder, second.unsentFiles.directory, parent] { try FileManager.default.removeItem(at: stale) }
    }

    /// The device's data layer names the device's folder: the one a picked video lands in and the launch sweeps.
    @Test func theDevicesDataLayerNamesTheDevicesFolder() {
        let repositories = GroupRepositories.remote(client: FakeAPIClient(),
                                                    realtimeEndpoint: nil,
                                                    identity: FakeIdentityProvider(currentUserID: "u1"),
                                                    tokenProvider: nil,
                                                    logger: logger)

        #expect(repositories.unsentDirectory == UnsentFiles.defaultDirectory)
    }
}
