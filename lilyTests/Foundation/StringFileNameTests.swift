import Foundation
import Testing
@testable import lily

/// A name read off the wire becomes a path component only as itself when it is plainly an id, else as its digest.
struct StringFileNameTests {
    @Test(arguments: ["01J9B4X6KQ2M8N0P3R5T7V9W1Y", "a1", "late-1", "mock_attachment-7", "3f2504e0-4f89-11d3-9a0c-0305e82c3301"])
    func anIdNamesItsFileAsBefore(id: String) {
        #expect(id.asFileName == id)
    }

    @Test(arguments: ["../x", "..", ".", "a/b", "a\\b", "", "a b", "a.b", "ä", String(repeating: "a", count: 65), "a\u{0}b"])
    func anythingElseIsNamedByItsDigest(text: String) {
        let name = text.asFileName

        #expect(name == text.sha256Hex && name.count == 64)
        #expect(!name.contains("/") && !name.contains("."))
    }

    @Test func aNameAppendedToAFolderStaysInside() {
        let folder = URL(fileURLWithPath: "/tmp/Attachments")
        let hostile = "../../Library/Preferences/iris.lily.plist"

        let file = folder.appending(path: hostile.asFileName).standardizedFileURL
        let raw = folder.appending(path: hostile).standardizedFileURL

        #expect(file.pathComponents.dropLast() == ["/", "tmp", "Attachments"])
        #expect(!raw.pathComponents.contains("Attachments"), "what the raw id would have done")
    }
}
