import Foundation

/// What a send does once the backend no longer holds the uploads it names. An upload no message was sent with is
/// kept for a day, and a send that names one after that is refused with `ATTACHMENT_NOT_FOUND`, which does not say
/// which upload is gone: every file of the bubble, kept on the device for Retry, goes up again under a new ticket
/// and the message is sent once more under its own client id. No other refusal costs an upload.
extension ChatViewModel {
    /// The bubble's files up again, then the send, once: the send that follows never uploads again by itself, so a
    /// refusal that repeats ends in a failed bubble and the popup, never in a loop. The client id stays the
    /// message's own, so a first send that landed after all is answered again by the backend instead of stored a
    /// second time. The bubble is looked for after every wait: once it went (its message arrived, the room was
    /// cleared, the session ended) nothing more is sent and nothing reported. While the files go up the bubble
    /// shows each one's share, and the upload is the outbox's to stop (`stopUploadingAgain`).
    func uploadAgainAndSend(_ clientMessageID: String) async {
        guard let bubble = pendingMessage(clientMessageID) else { return }
        updatePending(clientMessageID) { $0.beginUpload() }
        do {
            let uploaded = try await outbox.run(for: clientMessageID) { [self] in
                try await attachments.uploadAgain(bubble.attachments) {
                    pendingMessage(clientMessageID) != nil
                } progress: { [weak self] draftID, share in
                    self?.updatePending(clientMessageID) { $0.noteUpload(of: draftID, share: share) }
                }
            }
            updatePending(clientMessageID) { $0.adopt(uploaded) }
            guard let renewed = pendingMessage(clientMessageID) else {
                logger.info(.chat, "Message \(clientMessageID) left group \(group.id) while its files went up again")
                return
            }
            await perform(renewed.draft, mayUploadAgain: false)
        } catch {
            failUploadingAgain(error, clientMessageID: clientMessageID)
        }
    }

    /// The user stopped the files going up again: the bubble fails as it stood, still owing its upload, with Retry
    /// and Delete, and nothing is reported.
    func stopUploadingAgain(_ message: PendingMessage) {
        logger.info(.chat, "Upload made again for message \(message.clientMessageID) in group \(group.id) stopped")
        outbox.stop(message.clientMessageID)
    }

    /// The files did not go up: the bubble fails still owing its upload, or for good when a file left the device.
    /// A bubble that went meanwhile reports nothing, and neither does a cancellation.
    private func failUploadingAgain(_ error: any Error, clientMessageID: String) {
        guard pendingMessage(clientMessageID) != nil else {
            logger.info(.chat, "Message \(clientMessageID) left group \(group.id) before its files went up again")
            return
        }
        let filesGone = error as? AppError == .attachmentFilesGone
        updatePending(clientMessageID) { $0.fail(losing: filesGone ? .files : .uploads) }
        report(error, during: "Uploading the files of message \(clientMessageID) again")
    }
}
