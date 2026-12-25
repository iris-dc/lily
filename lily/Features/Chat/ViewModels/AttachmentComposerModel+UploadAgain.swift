import Foundation

/// The files of an unsent message put into the bucket once more. The backend keeps an upload no message names for a
/// day, so a send that comes later than that is refused until the same files stand there again; the strip's own
/// items are untouched, and the uploads share its slots.
extension AttachmentComposerModel {
    /// Every draft under a new ticket, in the order given: all of them, or a throw. A file that left the device is
    /// `.attachmentFilesGone` before anything moves, a thumbnail gone alone lets its picture go without one.
    /// `isWanted` is asked before each ticket and again before each PUT, with the files, so nothing goes up for a
    /// bubble that went meanwhile and no PUT starts on a file that went with it. `progress` is told the share of
    /// each draft's bytes sent so far, by draft id, as the strip's ring is.
    func uploadAgain(_ sent: [AttachmentDraft],
                     while isWanted: () -> Bool,
                     progress: @escaping @MainActor (String, Double) -> Void) async throws -> [AttachmentDraft] {
        let drafts = try sent.map { try $0.readyToUploadAgain() }
        var uploaded: [AttachmentDraft] = []
        for draft in drafts {
            uploaded.append(try await uploadAgain(draft, while: isWanted) { progress(draft.id, $0) })
        }
        return uploaded
    }

    private func uploadAgain(_ draft: AttachmentDraft,
                             while isWanted: () -> Bool,
                             progress: @escaping @MainActor (Double) -> Void) async throws -> AttachmentDraft {
        try await slots.acquire()
        defer { slots.release() }
        guard isWanted() else { throw CancellationError() }
        let ticket = try await repository.requestUpload(groupID: groupID, draft.uploadRequest)
        // The ticket was a wait of its own: a sign-out or a cleared chat meanwhile took the bubble and its files.
        guard isWanted() else { throw CancellationError() }
        guard try draft.readyToUploadAgain() == draft else { throw AppError.attachmentFilesGone }
        try await uploader.upload(draft, with: ticket, progress: progress)
        logger.info(.chat, "Attachment \(draft.id) uploaded again as \(ticket.attachmentId) in group \(groupID)")
        return draft.updating(state: .uploaded(draft.ref(attachmentID: ticket.attachmentId)))
    }
}
