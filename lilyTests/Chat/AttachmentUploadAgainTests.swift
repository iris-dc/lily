import Foundation
import Testing
@testable import lily

/// The pieces under an unsent message's second upload: what the bubble remembers of a refusal, which files a draft
/// can still send, and the composer putting them up again under new tickets, in order, only while they are wanted.
@MainActor
struct AttachmentUploadAgainTests {
    /// What an upload told of its bytes, by draft id.
    @MainActor
    private final class ToldShares {
        var shares: [String: [Double]] = [:]
    }

    private let harness = RealtimeHarness()
    private let group = SportGroup.fixture(id: "g", role: .member)

    private func preparedDraft(_ id: String) throws -> AttachmentDraft {
        let draft = try AttachmentDraft.prepared(id: "\(id)-\(UUID().uuidString)", data: Data(repeating: 9, count: 200))
        return draft.updating(state: .uploaded(draft.ref(attachmentID: "old-\(id)")))
    }

    /// The files up again with nobody watching their progress.
    private func uploadAgain(_ sent: [AttachmentDraft],
                             through model: AttachmentComposerModel,
                             while isWanted: () -> Bool = { true }) async throws -> [AttachmentDraft] {
        try await model.uploadAgain(sent, while: isWanted) { _, _ in }
    }

    private func bubble(with attachments: [AttachmentDraft] = []) -> PendingMessage {
        var draft = MessageDraft()
        draft.text = "hello"
        draft.attachments = attachments
        return PendingMessage(draft: draft, sentAt: harness.clock.now)
    }

    /// A failure says what it knows of the attachments and a later one that says nothing keeps it: a bubble that
    /// owes an upload still owes it after a lost connection. Files gone is for good.
    @Test func aBubbleRemembersWhatARefusalLeftOfItsAttachments() throws {
        var message = bubble(with: [try preparedDraft("a")])
        #expect(!message.hasFailed && !message.canRetry && !message.needsUpload && message.attachmentLoss == nil)

        message.fail()
        #expect(message.hasFailed && message.canRetry && !message.needsUpload)

        message.fail(losing: .uploads)
        #expect(message.canRetry && message.needsUpload)
        message.state = .sending
        message.fail()
        #expect(message.needsUpload, "a failure that names nothing keeps what the last one said")

        message.fail(losing: .files)
        #expect(message.hasFailed && !message.canRetry && !message.needsUpload && message.attachmentLoss == .files)
    }

    /// While its files go up again the bubble shows each under its ring; the rings go when the upload ends, however
    /// it ends, and a share told after that is dropped.
    @Test func aBubbleShowsItsFilesSharesOnlyWhileTheyGoUp() throws {
        let draft = try preparedDraft("a")
        var message = bubble(with: [draft])
        #expect(!message.isUploadingAgain && message.shownAttachments == [draft])

        message.fail(losing: .uploads)
        message.state = .sending
        message.beginUpload()
        #expect(message.isUploadingAgain && message.shownAttachments.map(\.uploadShare) == [0])
        message.noteUpload(of: draft.id, share: 0.4)
        #expect(message.shownAttachments.map(\.uploadShare) == [0.4] && message.attachments == [draft], "shown, not held")

        message.fail()
        #expect(!message.isUploadingAgain && message.shownAttachments == [draft] && message.needsUpload)
        message.noteUpload(of: draft.id, share: 0.9)
        #expect(message.uploadShares == nil)

        message.state = .sending
        message.beginUpload()
        message.adopt([draft])
        #expect(!message.isUploadingAgain && message.uploadShares == nil)
        draft.deleteLocalFiles()
    }

    /// The files up again: the bubble names the new uploads, owes nothing, and its draft goes out under its own id.
    @Test func adoptingNewUploadsClearsWhatTheBubbleOwed() throws {
        let old = try preparedDraft("a")
        var message = bubble(with: [old])
        message.fail(losing: .uploads)
        let renewed = old.updating(state: .uploaded(old.ref(attachmentID: "new-a")))

        message.adopt([renewed])

        #expect(message.attachmentLoss == nil && !message.needsUpload && message.canRetry)
        #expect(message.draft.uploadedRefs.map(\.attachmentId) == ["new-a"])
        #expect(message.draft.clientMessageID == message.clientMessageID)
        old.deleteLocalFiles()
    }

    @Test func aDraftWithItsFilesOnTheDeviceGoesUpAsItIs() throws {
        let draft = try preparedDraft("a")
        #expect(try draft.readyToUploadAgain() == draft)
        draft.deleteLocalFiles()
    }

    /// The thumbnail alone gone: the same attachment without one, in the ticket's request and in what the send names.
    @Test func aDraftWithoutItsThumbnailGoesUpWithoutOne() throws {
        let draft = try preparedDraft("a")
        try FileManager.default.removeItem(at: try #require(draft.thumbnailURL))

        let ready = try draft.readyToUploadAgain()

        #expect(ready.thumbnailURL == nil && ready.thumbnailSizeBytes == nil && ready.uploadRequest.thumbnail == nil)
        #expect(ready.id == draft.id && ready.fileURL == draft.fileURL && ready.sizeBytes == draft.sizeBytes)
        #expect(ready.kind == draft.kind && ready.width == draft.width && ready.height == draft.height)
        #expect(!ready.ref(attachmentID: "x").hasThumbnail && ready.previewURL == draft.fileURL)
        draft.deleteLocalFiles()
    }

    @Test func aDraftWhoseFileLeftTheDeviceCannotGoUp() throws {
        let draft = try preparedDraft("a")
        try FileManager.default.removeItem(at: draft.fileURL)

        #expect(throws: AppError.attachmentFilesGone) { try draft.readyToUploadAgain() }
        draft.deleteLocalFiles()
    }

    /// Each draft under a ticket of its own, in the order given, and the strip's own items untouched.
    @Test func theComposerUploadsEachFileUnderANewTicketInOrder() async throws {
        let model = harness.makeAttachmentComposer(for: group)
        let sent = [try preparedDraft("a"), try preparedDraft("b")]

        let uploaded = try await uploadAgain(sent, through: model)

        #expect(uploaded.map(\.id) == sent.map(\.id))
        #expect(uploaded.compactMap(\.uploadedRef).map(\.attachmentId) == ["att-1", "att-2"])
        #expect(harness.chat.uploadRequests.map(\.request.clientAttachmentId) == sent.map(\.id))
        #expect(harness.uploader.uploads.map(\.ticket.attachmentId) == ["att-1", "att-2"])
        #expect(model.drafts.isEmpty && !model.isBusy)
        sent.forEach { $0.deleteLocalFiles() }
    }

    /// One file gone: nothing moves, not even the files still there.
    @Test func aMissingFileStopsTheUploadBeforeAnyTicket() async throws {
        let model = harness.makeAttachmentComposer(for: group)
        let sent = [try preparedDraft("a"), try preparedDraft("b")]
        try FileManager.default.removeItem(at: sent[1].fileURL)

        await #expect(throws: AppError.attachmentFilesGone) { try await uploadAgain(sent, through: model) }

        #expect(harness.chat.uploadRequests.isEmpty && harness.uploader.uploads.isEmpty)
        sent.forEach { $0.deleteLocalFiles() }
    }

    /// Asked before every ticket (and before every PUT): once the bubble is no longer wanted nothing more goes up.
    @Test func nothingGoesUpOnceTheBubbleIsNoLongerWanted() async throws {
        let model = harness.makeAttachmentComposer(for: group)
        let sent = [try preparedDraft("a"), try preparedDraft("b")]
        var asked = 0

        await #expect(throws: CancellationError.self) {
            try await uploadAgain(sent, through: model) {
                asked += 1
                return asked <= 2
            }
        }

        #expect(harness.chat.uploadRequests.count == 1 && harness.uploader.uploads.count == 1,
                "the first went, the second did not")
        sent.forEach { $0.deleteLocalFiles() }
    }

    /// The ticket is a wait of its own (up to the request's timeout): a bubble that went during it gets no PUT.
    @Test func aBubbleGoneWhileTheTicketWasOutGetsNoPUT() async throws {
        let model = harness.makeAttachmentComposer(for: group)
        let sent = [try preparedDraft("a")]
        var isWanted = true
        harness.chat.ticketHold.isEnabled = true
        let upload = Task { try await uploadAgain(sent, through: model) { isWanted } }
        await settle(until: { harness.chat.ticketHold.isHolding })

        isWanted = false
        harness.chat.ticketHold.release()

        await #expect(throws: CancellationError.self) { try await upload.value }
        #expect(harness.chat.uploadRequests.count == 1 && harness.uploader.uploads.isEmpty, "a ticket, and no PUT")
        sent.forEach { $0.deleteLocalFiles() }
    }

    /// A file that went while the ticket was out (the session's files were swept, the bubble not yet): no PUT starts
    /// on a file that is not there, and the failure says what is true.
    @Test func aFileGoneWhileTheTicketWasOutGetsNoPUT() async throws {
        let model = harness.makeAttachmentComposer(for: group)
        let sent = [try preparedDraft("a")]
        harness.chat.ticketHold.isEnabled = true
        let upload = Task { try await uploadAgain(sent, through: model) }
        await settle(until: { harness.chat.ticketHold.isHolding })

        sent.forEach { $0.deleteLocalFiles() }
        harness.chat.ticketHold.release()

        await #expect(throws: AppError.attachmentFilesGone) { try await upload.value }
        #expect(harness.uploader.uploads.isEmpty)
    }

    /// Each file's share of bytes is told under its draft's id, as the strip's ring is told.
    @Test func theSharesOfBytesAreToldByDraft() async throws {
        let model = harness.makeAttachmentComposer(for: group)
        let sent = [try preparedDraft("a"), try preparedDraft("b")]
        let told = ToldShares()

        _ = try await model.uploadAgain(sent, while: { true }, progress: { told.shares[$0, default: []].append($1) })

        #expect(told.shares == [sent[0].id: [0.5, 1], sent[1].id: [0.5, 1]])
        sent.forEach { $0.deleteLocalFiles() }
    }

    /// A ticket or a PUT that fails is the upload's own failure, and the slot it held is free again.
    @Test func aFailedUploadThrowsAndGivesItsSlotBack() async throws {
        let model = harness.makeAttachmentComposer(for: group)
        let sent = [try preparedDraft("a")]
        harness.uploader.errors = [AppError.attachmentUploadFailed]

        await #expect(throws: AppError.attachmentUploadFailed) { try await uploadAgain(sent, through: model) }

        let again = try await uploadAgain(sent, through: model)
        #expect(again.compactMap(\.uploadedRef).map(\.attachmentId) == ["att-2"])
        sent.forEach { $0.deleteLocalFiles() }
    }

    /// The popup of a send whose uploads are gone no longer tells the sender to remove anything: a tap uploads
    /// again. Files gone is said as it is, with the one thing left to do.
    @Test func theTwoRefusalsSayWhatATapDoes() {
        let gone = ErrorMessageMapper.message(for: .attachmentNotFound)
        #expect(gone.title == "Attachment missing")
        #expect(gone.body == "The upload is no longer there. Tap the message to upload it again.")

        let filesGone = ErrorMessageMapper.message(for: .attachmentFilesGone)
        #expect(filesGone.title == "Attachment missing")
        #expect(filesGone.body == "It is no longer on this device. Delete the message and send it again.")
        #expect(AppBranding.Chat.filesGoneHint == "Not sent. The attachment is no longer on this device.")
        #expect(AppError.attachmentFilesGone.isChatRefusal && !AppError.attachmentNotFound.isChatRefusal)
    }
}
