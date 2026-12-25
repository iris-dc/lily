import Foundation
import Testing
@testable import lily

/// An upload made again while it runs: the bubble shows each file's share of bytes, Stop and Delete end it, a
/// session that ends while a ticket is out starts no PUT, and a send that fails afterwards keeps the new uploads.
@MainActor
struct ChatViewModelUploadAgainRunTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)

    private func makeOpenChat(pictures: Int = 1) async -> (RealtimeHarness, ChatViewModel) {
        let harness = RealtimeHarness()
        let viewModel = await harness.openChat(for: group, room: .fixture(messages: [.fixture(id: "m1")]))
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

    /// A send that fails after the upload made again for a reason of its own keeps the new uploads: the bubble
    /// owes no upload, and the next tap sends the same ids without asking for a ticket.
    @Test(arguments: [AppError.tryAgain, AppError.network])
    func aSendThatFailsAfterTheUploadKeepsTheNewUploads(failure: AppError) async throws {
        let (harness, viewModel) = await makeOpenChat()
        // A lost race is repeated once by itself, so it takes two to fail the send.
        harness.chat.sendErrors = [AppError.attachmentNotFound, failure] + (failure == .tryAgain ? [failure] : [])
        await viewModel.send()
        let bubble = try #require(viewModel.pending.first)
        #expect(bubble.hasFailed && bubble.canRetry && !bubble.needsUpload && bubble.attachmentLoss == nil)
        #expect(bubble.draft.uploadedRefs.map(\.attachmentId) == ["att-2"] && harness.chat.uploadRequests.count == 2)
        #expect(harness.errorCenter.current?.error == failure)

        await viewModel.retry(bubble)

        #expect(harness.chat.uploadRequests.count == 2, "no ticket for uploads that stand")
        #expect(harness.chat.sentDrafts.last.map(attachmentIDs) == ["att-2"] && viewModel.pending.isEmpty)
    }

    /// The session ends while a ticket of the upload made again is out: the bubble and its files went, so no PUT
    /// starts on a file that is gone, nothing is sent for the account that left and nothing is reported.
    @Test func aSessionEndingWhileATicketIsOutStartsNoPUT() async throws {
        let (harness, viewModel) = await makeOpenChat()
        harness.chat.sendErrors = [AppError.attachmentNotFound]
        let puts = harness.uploader.uploads.count
        harness.chat.ticketHold.isEnabled = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.chat.ticketHold.isHolding })
        let files = try #require(viewModel.pending.first).attachments.flatMap(\.localFiles)

        harness.outbox.sessionDidEnd()
        harness.chat.ticketHold.release()
        await send.value

        #expect(harness.uploader.uploads.count == puts, "no PUT after the ticket")
        #expect(harness.chat.sentDrafts.count == 1 && viewModel.pending.isEmpty && harness.errorCenter.current == nil)
        #expect(files.allSatisfy { !exists($0) })
    }

    /// While the files go up again the bubble shows each one's share of bytes, as the strip's ring shows a first
    /// upload; sent, the bubble is gone with its rings.
    @Test func theBubbleShowsTheSharesOfAnUploadMadeAgain() async throws {
        let (harness, viewModel) = await makeOpenChat(pictures: 2)
        harness.chat.sendErrors = [AppError.attachmentNotFound]
        harness.uploader.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.uploader.inFlight == 1 })

        let bubble = try #require(viewModel.pending.first)
        #expect(bubble.isUploadingAgain && bubble.state == .sending)
        #expect(bubble.shownAttachments.map(\.uploadShare) == [0.5, 0], "the first is under way, the second waits")

        harness.uploader.releaseRequests()
        await send.value
        #expect(viewModel.pending.isEmpty && harness.chat.sentDrafts.count == 2)
    }

    /// Stop ends the upload: nothing more goes up or out, nothing is reported, and the bubble stands failed with
    /// Retry, still owing its upload, so the next tap starts from the files.
    @Test func stoppingAnUploadMadeAgainLeavesTheBubbleToRetry() async throws {
        let (harness, viewModel) = await makeOpenChat(pictures: 2)
        harness.chat.sendErrors = [AppError.attachmentNotFound]
        harness.uploader.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.uploader.inFlight == 1 })
        let tickets = harness.chat.uploadRequests.count

        viewModel.stopUploadingAgain(try #require(viewModel.pending.first))
        harness.uploader.releaseRequests()
        await send.value

        let stopped = try #require(viewModel.pending.first)
        #expect(stopped.hasFailed && stopped.canRetry && stopped.needsUpload && !stopped.isUploadingAgain)
        #expect(harness.chat.sentDrafts.count == 1 && harness.chat.uploadRequests.count == tickets, "the second file never went")
        #expect(harness.errorCenter.current == nil)
        #expect(harness.logger.messages(in: .chat, at: .info).count { $0.contains("stopped") } == 1)

        await viewModel.retry(stopped)
        #expect(viewModel.pending.isEmpty && harness.chat.sentDrafts.count == 2)
    }

    /// Delete while the files go up: the upload stops first, then the bubble and its files go; nothing is sent.
    @Test func deletingABubbleWhoseFilesGoUpStopsTheUpload() async throws {
        let (harness, viewModel) = await makeOpenChat()
        harness.chat.sendErrors = [AppError.attachmentNotFound]
        harness.uploader.holdsRequests = true
        let send = Task { await viewModel.send() }
        await settle(until: { harness.uploader.inFlight == 1 })
        let bubble = try #require(viewModel.pending.first)

        viewModel.discard(bubble)
        harness.uploader.releaseRequests()
        await send.value

        #expect(viewModel.pending.isEmpty && harness.chat.sentDrafts.count == 1 && harness.errorCenter.current == nil)
        #expect(bubble.attachments.flatMap(\.localFiles).allSatisfy { !exists($0) })
    }
}
