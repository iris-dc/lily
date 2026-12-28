import Foundation
import Testing
@testable import lily

/// The cache directory's file work on names the file system holds as they are: a space and a letter outside
/// ASCII, which a percent-encoded path would miss.
struct LRUFilesTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "LRU files ö-\(UUID().uuidString)")
    private let written = Date(timeIntervalSince1970: 1_800_000_000)

    /// Read off the file system each time: a `URL` keeps the resource values it was asked for once.
    private func usedAt(_ url: URL) throws -> Date? {
        try FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false))[.modificationDate] as? Date
    }

    @Test func aHitOnANameWithASpaceMovesItsDate() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appending(path: "Plan für Samstag.pdf")
        try LRUFiles.write(Data("bytes".utf8), to: file, usedAt: written)
        #expect(try usedAt(file) == written)

        LRUFiles.touch(file, usedAt: written + 60)

        #expect(try usedAt(file) == written + 60)
    }

    /// A second store under the same name takes the first one's place: the slot is cleared before the copy.
    @Test func aCopyOverANameWithASpaceReplacesWhatWasThere() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = directory.appending(path: "source")
        let file = directory.appending(path: "Plan für Samstag.pdf")
        try LRUFiles.write(Data("old".utf8), to: file, usedAt: written)
        try LRUFiles.write(Data("new".utf8), to: source, usedAt: written)

        try LRUFiles.copy(source, to: file, usedAt: written + 60)

        #expect(try Data(contentsOf: file) == Data("new".utf8))
    }
}
