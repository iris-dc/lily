import Foundation

/// PUTs attachment files to their presigned targets (`PresignedPut`) over the upload session. Foreground only: an
/// upload the app is backgrounded through fails, and Retry asks for a new ticket. The ring's share is
/// `UploadProgress`'s: the file and its thumbnail as one total.
final class URLSessionAttachmentUploader: AttachmentUploader {
    private let session: URLSession
    private let logger: any Logging

    init(session: URLSession = URLSessionAttachmentUploader.makeSession(), logger: any Logging) {
        self.session = session
        self.logger = logger
    }

    static func makeSession() -> URLSession { PresignedPut.makeSession() }

    func upload(_ draft: AttachmentDraft,
                with ticket: UploadTicket,
                progress report: @escaping @MainActor (Double) -> Void) async throws {
        let progress = UploadProgress(fileBytes: draft.sizeBytes, thumbnailBytes: draft.thumbnailSizeBytes ?? 0)
        let relay: @Sendable (Double) -> Void = { share in Task { @MainActor in report(share) } }
        try await put(draft.fileURL, to: ticket.upload, id: draft.id) { relay(progress.share(fileSent: $0)) }
        if let thumbnail = ticket.thumbnailUpload, let thumbnailURL = draft.thumbnailURL {
            try await put(thumbnailURL, to: thumbnail, id: draft.id) { relay(progress.share(thumbnailSent: $0)) }
        }
        report(1)
    }

    private func put(_ fileURL: URL,
                     to target: UploadTarget,
                     id: String,
                     onBytesSent: @escaping @Sendable (Int64) -> Void) async throws {
        do {
            try await PresignedPut.send(fileURL, to: target, over: session, onBytesSent: onBytesSent)
        } catch PresignedPut.Failure.connection(let reason) {
            logger.warning(.chat, "Attachment \(id) upload failed before a response: \(reason)")
            throw AppError.network
        } catch PresignedPut.Failure.refused(let status) {
            logger.error(.chat, "Attachment \(id) upload refused with status \(status)")
            throw AppError.attachmentUploadFailed
        }
    }
}
