import Foundation
import Testing
@testable import lily

/// The composer's pipeline at its edges: a few preparations at a time, a retry judged by the strip and not by the
/// tile's copy, and a movie copied for a message that turned out full.
@MainActor
struct AttachmentComposerModelGateTests {
    private let harness = RealtimeHarness()
    private let group = SportGroup.fixture(id: "g", role: .member)
    private let photo = Data(repeating: 7, count: 1000)

    private func makeModel(maxPerMessage: Int = AppConfig.Chat.Attachments.maxPerMessage) -> AttachmentComposerModel {
        harness.makeAttachmentComposer(for: group, maxPerMessage: maxPerMessage)
    }

    /// A real file in a folder of the test's own, standing for the picker's copy of a movie.
    private func pickedFile(named name: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "composer-gate-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try Data(repeating: 3, count: 64).write(to: url)
        return url
    }

    @Test func preparationRunsAFewAtATime() async {
        let model = makeModel()
        let limit = AppConfig.Chat.Attachments.maxConcurrentPreparations
        harness.preparer.holdsRequests = true

        for _ in 0...limit { model.add(imageData: photo) }
        await settle(until: { harness.preparer.preparedIDs.count == limit })
        await drain()
        #expect(harness.preparer.preparedIDs.count == limit && model.preparations.waiting == 1, "one more waits for a slot")
        #expect(model.drafts.map(\.state) == Array(repeating: .preparing, count: limit + 1), "every slot shows at once")

        harness.preparer.releaseRequests()
        await settle(until: { !model.isBusy })
        #expect(harness.preparer.preparedIDs.count == limit + 1 && model.preparations.active == 0)
        #expect(model.drafts.compactMap(\.uploadedRef).count == limit + 1)
    }

    /// An item removed while it waits for its turn is never prepared and leaves no waiter behind.
    @Test func anItemRemovedWhileItWaitsIsNeverPrepared() async throws {
        let model = makeModel()
        let limit = AppConfig.Chat.Attachments.maxConcurrentPreparations
        harness.preparer.holdsRequests = true
        for _ in 0..<limit { model.add(imageData: photo) }
        let waiting = try #require(model.add(imageData: photo))
        await settle(until: { model.preparations.waiting == 1 })

        model.remove(waiting)
        await settle(until: { model.preparations.waiting == 0 })
        harness.preparer.releaseRequests()
        await settle(until: { !model.isBusy })

        #expect(!harness.preparer.preparedIDs.contains(waiting.id) && model.drafts.count == limit)
    }

    /// The tile's copy still says "failed" for a moment after a tap: a second tap must find the slot uploading.
    @Test func aSecondRetryBeforeTheFirstRenderedStartsNoSecondUpload() async throws {
        let model = makeModel()
        harness.uploader.errors = [AppError.attachmentUploadFailed]
        model.add(imageData: photo)
        await settle(until: { !model.isBusy })
        let tile = try #require(model.drafts.first)
        #expect(tile.hasFailed)
        harness.chat.ticketHold.isEnabled = true

        model.retry(tile)
        model.retry(tile)
        await settle(until: { harness.chat.ticketHold.isHolding })
        await drain()
        #expect(harness.chat.uploadRequests.count == 2, "the failed attempt's ticket and one more")

        harness.chat.ticketHold.release()
        await settle(until: { !model.isBusy })
        #expect(harness.uploader.uploads.count == 2 && model.drafts.compactMap(\.uploadedRef).count == 1)
    }

    /// A retry of a slot that is gone, or that did not fail, starts nothing.
    @Test func aRetryOfASlotThatDidNotFailStartsNothing() async throws {
        let model = makeModel()
        model.add(imageData: photo)
        await settle(until: { !model.isBusy })
        let uploaded = try #require(model.drafts.first)

        model.retry(uploaded)
        model.remove(uploaded)
        model.retry(uploaded)
        await drain()

        #expect(harness.chat.uploadRequests.count == 1 && model.drafts.isEmpty)
    }

    /// The picker copied the clip for the composer; with no slot to take it, nothing else would ever remove it.
    @Test func aPickedClipTheMessageHasNoRoomForIsRemoved() async throws {
        let model = makeModel(maxPerMessage: 1)
        model.add(imageData: photo)
        let clip = try pickedFile(named: "picked-clip.mov")
        let document = try pickedFile(named: "training-plan.pdf")

        #expect(model.add(videoAt: clip) == nil && model.add(fileAt: document) == nil)

        #expect(!FileManager.default.fileExists(atPath: clip.path(percentEncoded: false)), "the composer's own copy goes")
        #expect(FileManager.default.fileExists(atPath: document.path(percentEncoded: false)), "the importer's file is never ours")
        await settle(until: { !model.isBusy })
    }
}
