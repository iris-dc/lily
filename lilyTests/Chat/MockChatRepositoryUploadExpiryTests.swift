import Foundation
import Testing
@testable import lily

/// The mock's bucket keeps an upload no message was sent with for a day, as the backend's does: a send that names one
/// after that, or one that left the bucket otherwise, is `ATTACHMENT_NOT_FOUND` with nothing stored; the same files
/// under new tickets go, under the message's own client id; and what a message was sent with stays. An upload a
/// message carries is refused to another message for good, and one an earlier request of a send still holds is
/// `TRY_AGAIN` with the seconds left, as the backend's markers answer.
extension MockChatRepositoryTests {
    private var retention: TimeInterval { AppConfig.Chat.Attachments.mockUploadRetention }

    private func makeRepository(attachments: MockAttachmentStore, clock: DateClock) -> MockChatRepository {
        MockChatRepository(groups: groups,
                           transport: transport,
                           identity: identity,
                           logger: logger,
                           attachments: attachments,
                           autoReplies: false,
                           now: { clock.now },
                           sleep: { [sleep] in try await sleep.sleep(for: $0) })
    }

    /// A picture's files put into the mock's bucket under a ticket asked now; the draft names that upload.
    private func upload(_ files: AttachmentDraft,
                        _ repository: MockChatRepository,
                        store: MockAttachmentStore) async throws -> AttachmentDraft {
        let ticket = try await repository.requestUpload(groupID: kickers, files.uploadRequest)
        try await MockAttachmentUploader(store: store) { _ in }.upload(files, with: ticket) { _ in }
        return files.updating(state: .uploaded(files.ref(attachmentID: ticket.attachmentId)))
    }

    private func message(_ attachments: [AttachmentDraft], clientID: String = UUID().uuidString.lowercased()) -> MessageDraft {
        var draft = MessageDraft(clientMessageID: clientID)
        draft.attachments = attachments
        return draft
    }

    /// The two times the mock's bucket answers by, beside where the backend holds each: the bucket's lifecycle
    /// rule in rose (`lib/config.ts`, `storage.chatIncomingRetentionDays`) and the claim's life in Laurel
    /// (`src/main/resources/application.yaml`, `chat.attachment-claim-ttl`). A change there is made here first.
    @Test func theMocksTimesAreTheBackends() {
        let (chatIncomingRetentionDays, attachmentClaimTTL) = (1, "PT90S")

        #expect(retention == TimeInterval(chatIncomingRetentionDays) * 86_400)
        #expect("PT\(Int(AppConfig.Chat.Attachments.mockClaimLife))S" == attachmentClaimTTL)
    }

    /// An upload a message carries cannot be named by another message: the backend's bare 400, which reaches the
    /// app as the send's fallback, and nothing is stored. The message it belongs to is still answered on a repeat.
    @Test func anUploadAMessageCarriesIsRefusedToAnotherMessage() async throws {
        let (store, clock) = (MockAttachmentStore(), DateClock())
        let repository = makeRepository(attachments: store, clock: clock)
        let files = try AttachmentDraft.prepared(id: "pic-\(UUID().uuidString)", data: Data(repeating: 3, count: 64))
        let uploaded = try await upload(files, repository, store: store)
        let first = message([uploaded])
        let sent = try await repository.send(groupID: kickers, first)

        await #expect(throws: AppError.messageSendFailed) { try await repository.send(groupID: kickers, message([uploaded])) }

        #expect(try await repository.newest(groupID: kickers).items.last?.id == sent.message.id, "nothing was stored")
        #expect(try await repository.send(groupID: kickers, first).message.id == sent.message.id)
        files.deleteLocalFiles()
    }

    /// An upload another request of a send holds: `TRY_AGAIN` with the whole seconds left, one at least, for as
    /// long as the claim lasts; then the send goes, the upload still where it was.
    @Test func anUploadHeldByAnotherRequestAsksForTheSecondsLeft() async throws {
        let (store, clock) = (MockAttachmentStore(), DateClock())
        let repository = makeRepository(attachments: store, clock: clock)
        let files = try AttachmentDraft.prepared(id: "pic-\(UUID().uuidString)", data: Data(repeating: 3, count: 64))
        let uploaded = try await upload(files, repository, store: store)
        let draft = message([uploaded])
        let life = AppConfig.Chat.Attachments.mockClaimLife
        store.claim(try #require(uploaded.uploadedRef).attachmentId, now: clock.now)

        await #expect(throws: AppError.tryAgainLater(retryAfter: life)) { try await repository.send(groupID: kickers, draft) }
        clock.advance(by: life - 0.4)
        await #expect(throws: AppError.tryAgainLater(retryAfter: 1)) { try await repository.send(groupID: kickers, draft) }

        clock.advance(by: 0.4)
        let sent = try await repository.send(groupID: kickers, draft)
        #expect(sent.message.attachments.map(\.id) == uploaded.uploadedRef.map { [$0.attachmentId] })
        files.deleteLocalFiles()
    }

    /// The backend's order: an upload that is gone is `ATTACHMENT_NOT_FOUND` whatever stands under another's id.
    @Test func aGoneUploadIsSaidBeforeAHeldOne() async throws {
        let (store, clock) = (MockAttachmentStore(), DateClock())
        let repository = makeRepository(attachments: store, clock: clock)
        let files = try AttachmentDraft.prepared(id: "pic-\(UUID().uuidString)", data: Data(repeating: 3, count: 64))
        let held = try await upload(files, repository, store: store)
        let gone = try await upload(files, repository, store: store)
        store.claim(try #require(held.uploadedRef).attachmentId, now: clock.now)
        store.discardUpload(try #require(gone.uploadedRef).attachmentId)

        await #expect(throws: AppError.attachmentNotFound) { try await repository.send(groupID: kickers, message([held, gone])) }
        files.deleteLocalFiles()
    }

    /// A second short of the day the upload is still there; at the day it is gone and the send is refused whole.
    @Test func anUploadIsKeptForADayAndRefusedAfter() async throws {
        let (store, clock) = (MockAttachmentStore(), DateClock())
        let repository = makeRepository(attachments: store, clock: clock)
        let files = try AttachmentDraft.prepared(id: "pic-\(UUID().uuidString)", data: Data(repeating: 3, count: 64))
        let kept = try await upload(files, repository, store: store)
        let lost = try await upload(files, repository, store: store)

        clock.advance(by: retention - 1)
        let sent = try await repository.send(groupID: kickers, message([kept]))
        #expect(sent.message.attachments.map(\.id) == kept.uploadedRef.map { [$0.attachmentId] })

        clock.advance(by: 1)
        await #expect(throws: AppError.attachmentNotFound) { try await repository.send(groupID: kickers, message([lost])) }
        #expect(try await repository.newest(groupID: kickers).items.last?.id == sent.message.id, "nothing was stored")
        files.deleteLocalFiles()
    }

    /// The repository's part of what a failed bubble's Retry walks (the view model's is
    /// `ChatViewModelOverMockTests`): the send is refused, the same files go up under a new ticket, and the
    /// message is stored once under its own client id.
    @Test func theSameFilesUnderANewTicketAreSentUnderTheSameClientId() async throws {
        let (store, clock) = (MockAttachmentStore(), DateClock())
        let repository = makeRepository(attachments: store, clock: clock)
        let files = try AttachmentDraft.prepared(id: "pic-\(UUID().uuidString)", data: Data(repeating: 3, count: 64))
        let first = try await upload(files, repository, store: store)
        let clientID = UUID().uuidString.lowercased()
        clock.advance(by: 2 * retention)
        await #expect(throws: AppError.attachmentNotFound) {
            try await repository.send(groupID: kickers, message([first], clientID: clientID))
        }

        let again = try await upload(files, repository, store: store)
        #expect(again.uploadedRef?.attachmentId != first.uploadedRef?.attachmentId, "a new ticket, a new id")
        let sent = try await repository.send(groupID: kickers, message([again], clientID: clientID))
        let replayed = try await repository.send(groupID: kickers, message([first], clientID: clientID))

        #expect(sent.message.clientMessageId == clientID && replayed.message.id == sent.message.id)
        #expect(sent.message.attachments.map(\.id) == again.uploadedRef.map { [$0.attachmentId] })
        let stored = try await repository.newest(groupID: kickers).items.filter { $0.clientMessageId == clientID }
        #expect(stored.count == 1, "one message, whichever send is answered")
        files.deleteLocalFiles()
    }

    /// Several attachments, one of them gone: the send is refused whole and the upload still there is still there.
    @Test func oneGoneUploadRefusesTheWholeSendAndSpendsNothing() async throws {
        let (store, clock) = (MockAttachmentStore(), DateClock())
        let repository = makeRepository(attachments: store, clock: clock)
        let files = try AttachmentDraft.prepared(id: "pic-\(UUID().uuidString)", data: Data(repeating: 3, count: 64))
        let standing = try await upload(files, repository, store: store)
        let gone = try await upload(files, repository, store: store)
        store.discardUpload(try #require(gone.uploadedRef).attachmentId)

        await #expect(throws: AppError.attachmentNotFound) {
            try await repository.send(groupID: kickers, message([standing, gone]))
        }

        let sent = try await repository.send(groupID: kickers, message([standing]))
        #expect(sent.message.attachments.count == 1)
        files.deleteLocalFiles()
    }

    /// What a message was sent with lives with the message: its link is answered after the day, a replay of the send
    /// is answered with the stored message, and nothing discards it.
    @Test func whatAMessageWasSentWithOutlivesTheDay() async throws {
        let (store, clock) = (MockAttachmentStore(), DateClock())
        let repository = makeRepository(attachments: store, clock: clock)
        let files = try AttachmentDraft.prepared(id: "pic-\(UUID().uuidString)", data: Data(repeating: 3, count: 64))
        let uploaded = try await upload(files, repository, store: store)
        let draft = message([uploaded])
        let sent = try await repository.send(groupID: kickers, draft)
        let attachmentID = try #require(sent.message.attachments.first).id

        clock.advance(by: 3 * retention)
        store.discardUpload(attachmentID)

        #expect(store.data(for: attachmentID, variant: .full) != nil)
        #expect(try await repository.send(groupID: kickers, draft).message.id == sent.message.id)
        let link = try await repository.refreshAttachment(groupID: kickers,
                                                          messageID: sent.message.id,
                                                          attachmentID: attachmentID)
        #expect(link.url == sent.message.attachments.first?.url)
        files.deleteLocalFiles()
    }
}
