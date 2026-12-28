import Foundation
import Testing
@testable import lily

/// Which preview copy leaves when the QuickLook sheet's file changes, and that its folder goes with it.
struct PreviewFilesTests {
    private let first = URL(fileURLWithPath: "/tmp/AttachmentPreviews/a1/plan.pdf")
    private let second = URL(fileURLWithPath: "/tmp/AttachmentPreviews/a2/rules.pdf")

    @Test func thePreviewThatClosedOrWasReplacedIsTheOneToRemove() {
        #expect(PreviewFiles.replaced(first, by: nil) == first, "the sheet closed")
        #expect(PreviewFiles.replaced(first, by: second) == first, "a second file took the sheet over")
        #expect(PreviewFiles.replaced(nil, by: first) == nil, "the sheet opened")
        #expect(PreviewFiles.replaced(first, by: first) == nil && PreviewFiles.replaced(nil, by: nil) == nil)
    }

    @Test func removingAPreviewTakesItsFolder() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "previews-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let kept = directory.appending(path: "a1")
        let gone = directory.appending(path: "a2")
        for folder in [kept, gone] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data("bytes".utf8).write(to: folder.appending(path: "file.pdf"))
        }

        PreviewFiles.remove(gone.appending(path: "file.pdf"))

        #expect(!FileManager.default.fileExists(atPath: gone.path(percentEncoded: false)))
        #expect(FileManager.default.fileExists(atPath: kept.appending(path: "file.pdf").path(percentEncoded: false)))
    }
}

/// A caller that went away while the bytes came: the download is kept, no preview copy is made for it.
@MainActor
struct PreviewFileCancelledCallerTests {
    private let cache = FakeAttachmentCache()
    private let previewDirectory = FileManager.default.temporaryDirectory
        .appending(path: "cancelled-previews-\(UUID().uuidString)")

    @Test func aCallerCancelledWhileTheBytesCameGetsNoPreviewCopy() async throws {
        let backend = StubBackend(json: "%PDF-1.4 fake")
        let loader = AttachmentLoader(repository: FakeChatRepository(),
                                      cache: cache,
                                      session: backend.makeSession(),
                                      logger: SpyLogger(),
                                      previewDirectory: previewDirectory)
        defer { try? FileManager.default.removeItem(at: previewDirectory) }
        let named = lily.Attachment.fileFixture(id: "late-1")
        let document = lily.Attachment(id: named.id,
                                       kind: named.kind,
                                       contentType: named.contentType,
                                       sizeBytes: named.sizeBytes,
                                       fileName: named.fileName,
                                       url: backend.baseURL.appending(path: "/chat/g1/late-1"),
                                       urlExpiresAt: Date.now.addingTimeInterval(3600))
        let message = ChatMessage.fixture(id: "m1", groupID: "g1")

        let caller = Task { try await loader.previewFile(for: document, in: message) }
        caller.cancel()

        await #expect(throws: (any Error).self) { try await caller.value }
        #expect(!FileManager.default.fileExists(atPath: previewDirectory.appending(path: "late-1").path(percentEncoded: false)))
        #expect(cache.fileURL(for: "late-1", variant: .full) != nil, "the bytes stay cached for the next tap")
    }
}
