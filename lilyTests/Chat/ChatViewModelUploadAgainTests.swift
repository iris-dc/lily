import Foundation
import Testing
@testable import lily

/// A send whose uploads the backend no longer holds (`ATTACHMENT_NOT_FOUND`: an upload no message was sent with is
/// kept for a day). The refusal names no upload, so every file of the bubble goes up again under a new ticket and
/// the message is sent once more under its own client id: once per tap, never in a loop, never as a second message,
/// and not at all once a file left the device. What the bubble shows while the files go up, how the upload is
/// stopped and what a wait for a ticket leaves are in `ChatViewModelUploadAgainRunTests`.
@MainActor
struct ChatViewModelUploadAgainTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private let first = ChatMessage.fixture(id: "m1")

    private func makeOpenChat(pictures: Int = 1) async -> (RealtimeHarness, ChatViewModel) {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [first]))
        viewModel.draft.text = "hello"
        for _ in 0..<pictures {
            viewModel.attachments.add(imageData: Data(repeating: 1, count: 300))
        }
        await settle(until: { viewModel.canSend })
        return (harness, viewModel)
    }

    private func attachmentIDs(_ draft: MessageDraft) -> [String] {
        draft.payload.attachments?.map(\.attachmentId) ?? []
    }

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    /// A chat whose one bubble failed twice over gone uploads: the tap's one automatic upload was made, the next tap
    /// starts from the files.
    private func failedOverGoneUploads() async -> (RealtimeHarness, ChatViewModel) {
        let (harness, viewModel) = await makeOpenChat()
        harness.chat.sendErrors = [AppError.attachmentNotFound, AppError.attachmentNotFound]
        await viewModel.send()
        return (harness, viewModel)
    }

    /// The send's tap is a tap: the files go up again under a new ticket and the same message is sent, with no
    /// popup and no failed bubble on the way.
    @Test func aSendRefusedForGoneUploadsPutsTheFilesUpAgainAndSends() async throws {
        let (harness, viewModel) = await makeOpenChat()
        let clientID = viewModel.draft.clientMessageID
        harness.chat.sendErrors = [AppError.attachmentNotFound]

        await viewModel.send()

        #expect(harness.chat.sentDrafts.map(\.clientMessageID) == [clientID, clientID], "one message, sent under one id")
        #expect(harness.chat.sentDrafts.map(attachmentIDs) == [["att-1"], ["att-2"]])
        #expect(harness.chat.uploadRequests.count == 2)
        #expect(harness.uploader.uploads.map(\.ticket.attachmentId) == ["att-1", "att-2"])
        #expect(Set(harness.uploader.uploads.map(\.draft.fileURL)).count == 1, "the same file")
        #expect(viewModel.pending.isEmpty && harness.errorCenter.current == nil)
        let stored = try #require(viewModel.room.messages.last)
        #expect(stored.clientMessageId == clientID && stored.attachments.map(\.id) == ["att-2"])
        #expect(harness.attachmentCache.copied.map(\.id) == ["att-2", "att-2"], "the files seed the cache under the new id")
        #expect(harness.logger.messages(in: .chat, at: .warning).count { $0.contains("names uploads that are gone") } == 1)
        #expect(harness.logger.messages(in: .chat, at: .info).count { $0.contains("uploaded again as att-2") } == 1)
    }

    /// A refusal that repeats after the upload ends in a failed bubble and the popup: one upload per tap. The next
    /// tap never sends the refused ids first; it starts from the files.
    @Test func aRefusalThatRepeatsFailsTheBubbleAndTheNextTapStartsFromTheFiles() async throws {
        let (harness, viewModel) = await failedOverGoneUploads()
        let bubble = try #require(viewModel.pending.first)
        #expect(harness.chat.sentDrafts.count == 2 && harness.chat.uploadRequests.count == 2, "one upload again, no loop")
        #expect(bubble.hasFailed && bubble.canRetry && bubble.needsUpload)
        #expect(harness.errorCenter.current?.error == .attachmentNotFound)

        await viewModel.retry(bubble)

        #expect(harness.chat.sentDrafts.count == 3 && harness.chat.uploadRequests.count == 3)
        #expect(harness.chat.sentDrafts.last.map(attachmentIDs) == ["att-3"], "the refused ids are never sent again")
        #expect(viewModel.pending.isEmpty && viewModel.room.messages.last?.attachments.map(\.id) == ["att-3"])
    }

    /// A tap on a bubble that failed for another reason sends it as it is; told then that the uploads are gone, it
    /// uploads once, and a second refusal stops there.
    @Test func oneRetryTapUploadsAgainOnceAtMost() async throws {
        let (harness, viewModel) = await makeOpenChat()
        harness.chat.sendErrors = [AppError.unknown]
        await viewModel.send()
        let bubble = try #require(viewModel.pending.first)
        #expect(bubble.hasFailed && bubble.canRetry && !bubble.needsUpload && harness.chat.uploadRequests.count == 1)
        harness.chat.sendErrors = [AppError.attachmentNotFound, AppError.attachmentNotFound]

        await viewModel.retry(bubble)

        #expect(harness.chat.sentDrafts.map(attachmentIDs) == [["att-1"], ["att-1"], ["att-2"]])
        #expect(harness.chat.uploadRequests.count == 2, "the tap uploaded again once")
        #expect(viewModel.pending.map(\.needsUpload) == [true] && viewModel.pending.map(\.hasFailed) == [true])
        #expect(harness.errorCenter.current?.error == .attachmentNotFound)
    }

    /// Several attachments go up again whole and in order, each under a ticket of its own: the backend names no
    /// attachment in its refusal, so none is taken for standing.
    @Test func everyAttachmentOfTheMessageGoesUpAgainInOrder() async throws {
        let (harness, viewModel) = await makeOpenChat(pictures: 2)
        harness.chat.sendErrors = [AppError.attachmentNotFound]

        await viewModel.send()

        #expect(harness.chat.sentDrafts.map(attachmentIDs) == [["att-1", "att-2"], ["att-3", "att-4"]])
        let uploaded = harness.uploader.uploads.map(\.draft.id)
        #expect(uploaded.count == 4 && Array(uploaded.prefix(2)) == Array(uploaded.suffix(2)), "the same two, in order")
        #expect(viewModel.pending.isEmpty && viewModel.room.messages.last?.attachments.map(\.id) == ["att-3", "att-4"])
    }

    /// One file of several gone from the device: the message cannot go whole, so nothing goes up, the popup says
    /// why once, and the bubble offers Delete alone. No attachment is dropped from a message silently.
    @Test func aFileGoneFromTheDeviceLeavesTheBubbleWithDeleteAlone() async throws {
        let (harness, viewModel) = await makeOpenChat(pictures: 2)
        harness.chat.sendErrors = [AppError.attachmentNotFound, AppError.attachmentNotFound]
        await viewModel.send()
        let bubble = try #require(viewModel.pending.first)
        let kept = try #require(bubble.attachments.first).localFiles
        try FileManager.default.removeItem(at: try #require(bubble.attachments.last).fileURL)
        let (sends, tickets) = (harness.chat.sentDrafts.count, harness.chat.uploadRequests.count)

        await viewModel.retry(bubble)

        let unsendable = try #require(viewModel.pending.first)
        #expect(unsendable.hasFailed && !unsendable.canRetry && !unsendable.needsUpload && unsendable.attachmentLoss == .files)
        #expect(harness.chat.sentDrafts.count == sends && harness.chat.uploadRequests.count == tickets, "nothing went up or out")
        #expect(harness.errorCenter.current?.error == .attachmentFilesGone)
        #expect(harness.logger.messages(in: .chat, at: .error).allSatisfy { !$0.contains("attachmentFilesGone") },
                "files the device no longer keeps are a state, not a fault")

        await viewModel.retry(unsendable)
        #expect(harness.chat.sentDrafts.count == sends && viewModel.pending.map(\.state) == [.failed], "a tap sends nothing")

        viewModel.discard(unsendable)
        #expect(viewModel.pending.isEmpty && kept.allSatisfy { !exists($0) }, "Delete takes the bubble and what is left of it")
    }

    /// A thumbnail gone alone does not hold the message: its picture goes up without one, as a picture whose
    /// thumbnail could not be made does.
    @Test func aThumbnailGoneAloneLetsThePictureGoWithoutOne() async throws {
        let (harness, viewModel) = await failedOverGoneUploads()
        let bubble = try #require(viewModel.pending.first)
        try FileManager.default.removeItem(at: try #require(bubble.attachments.first?.thumbnailURL))

        await viewModel.retry(bubble)

        #expect(harness.chat.uploadRequests.last?.request.thumbnail == nil)
        #expect(harness.chat.sentDrafts.last?.payload.attachments?.map(\.hasThumbnail) == [false])
        #expect(viewModel.pending.isEmpty && harness.chat.sentDrafts.count == 3)
    }

    /// An upload that fails leaves the bubble failed and still owing it: nothing is sent, the popup says what failed,
    /// and the next tap uploads again.
    @Test func anUploadThatFailsLeavesTheBubbleOwingIt() async throws {
        let (harness, viewModel) = await failedOverGoneUploads()
        let bubble = try #require(viewModel.pending.first)
        let sends = harness.chat.sentDrafts.count
        harness.chat.uploadError = AppError.network

        await viewModel.retry(bubble)

        #expect(harness.chat.sentDrafts.count == sends, "nothing is sent without its uploads")
        #expect(viewModel.pending.map(\.needsUpload) == [true] && viewModel.pending.map(\.canRetry) == [true])
        #expect(harness.errorCenter.current?.error == .network)

        harness.chat.uploadError = nil
        await viewModel.retry(try #require(viewModel.pending.first))
        #expect(viewModel.pending.isEmpty && harness.chat.sentDrafts.count == sends + 1)
    }

    /// The first send landed after all and its message arrives while the files go up again: the bubble is settled by
    /// it, its files seed the cache under the ids that message holds, and nothing more is sent or reported.
    @Test func theFirstSendsMessageArrivingMeanwhileSettlesTheBubbleAndNothingMoreIsSent() async throws {
        let (harness, viewModel) = await makeOpenChat()
        let clientID = viewModel.draft.clientMessageID
        harness.chat.sendErrors = [AppError.attachmentNotFound]
        harness.uploader.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.uploader.inFlight == 1 })
        #expect(viewModel.pending.map(\.state) == [.sending])
        let landed = ChatMessage.fixture(id: "m2",
                                         senderUserID: TestFixtures.user.id,
                                         text: "hello",
                                         clientMessageID: clientID,
                                         attachments: [.fixture(id: "att-1")])

        harness.transport.post(.message(landed), to: .room(groupID: "g", epoch: 1))
        await settle(until: { viewModel.pending.isEmpty })
        harness.uploader.releaseRequests()
        await send.value

        #expect(harness.chat.sentDrafts.count == 1, "the upload that finished late sends nothing")
        #expect(viewModel.room.messages.map(\.id) == ["m1", "m2"] && harness.errorCenter.current == nil)
        #expect(harness.attachmentCache.copied.map(\.id) == ["att-1", "att-1"])
    }

    /// The send after the upload is answered with the message the first send stored, under the first uploads' ids:
    /// one message stands, the bubble goes, and its files leave the device though that message names none of them.
    @Test func aReplayOfTheFirstSendsMessageSettlesTheBubbleWithoutASecondMessage() async throws {
        let (harness, viewModel) = await makeOpenChat()
        let clientID = viewModel.draft.clientMessageID
        let files = try #require(viewModel.attachments.drafts.first).localFiles
        harness.chat.sendErrors = [AppError.attachmentNotFound]
        harness.chat.sentMessages = [ChatMessage.fixture(id: "m2",
                                                         senderUserID: TestFixtures.user.id,
                                                         text: "hello",
                                                         clientMessageID: clientID,
                                                         attachments: [.fixture(id: "att-1")])]

        await viewModel.send()

        #expect(harness.chat.sentDrafts.map(\.clientMessageID) == [clientID, clientID])
        #expect(viewModel.room.messages.map(\.id) == ["m1", "m2"] && viewModel.pending.isEmpty)
        #expect(harness.attachmentCache.copied.isEmpty, "the stored ids are not the files' ids: nothing to seed")
        #expect(files.allSatisfy { !exists($0) }, "the files went with the bubble")
        #expect(harness.errorCenter.current == nil)
    }

    /// A session that ends while the files go up again takes the bubble and its files: nothing is sent for the
    /// account that left, and nothing is reported.
    @Test func aSessionEndingWhileTheFilesGoUpSendsNothing() async throws {
        let (harness, viewModel) = await makeOpenChat(pictures: 2)
        harness.chat.sendErrors = [AppError.attachmentNotFound]
        harness.uploader.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.uploader.inFlight == 1 })
        let tickets = harness.chat.uploadRequests.count

        harness.outbox.sessionDidEnd()
        harness.uploader.releaseRequests()
        await send.value

        #expect(harness.chat.sentDrafts.count == 1 && harness.chat.uploadRequests.count == tickets,
                "no ticket and no send after the session ended")
        #expect(viewModel.pending.isEmpty && harness.errorCenter.current == nil)
    }

    /// A sign-out between the failure and the tap: the bubble went with its files, so a tap that still carries it
    /// uploads and sends nothing.
    @Test func aTapOnABubbleTheSignOutTookDoesNothing() async throws {
        let (harness, viewModel) = await failedOverGoneUploads()
        let bubble = try #require(viewModel.pending.first)
        let (sends, tickets) = (harness.chat.sentDrafts.count, harness.chat.uploadRequests.count)

        harness.outbox.sessionDidEnd()
        await viewModel.retry(bubble)

        #expect(harness.chat.sentDrafts.count == sends && harness.chat.uploadRequests.count == tickets)
        #expect(bubble.attachments.flatMap(\.localFiles).allSatisfy { !exists($0) })
    }
}
