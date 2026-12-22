import Foundation

/// PUTs a photo's two files to their presigned targets (`PresignedPut`) over a session of its own, which does not
/// wait for a connection: a page stands locked while its photo goes up, so no connection is a failure told at
/// once. Foreground only: an upload the app is backgrounded through fails, and trying again asks for a new ticket.
final class URLSessionPhotoUploader: PhotoUploading {
    private let session: URLSession
    private let logger: any Logging

    init(session: URLSession = URLSessionPhotoUploader.makeSession(), logger: any Logging) {
        self.session = session
        self.logger = logger
    }

    static func makeSession() -> URLSession {
        PresignedPut.makeSession(waitsForConnectivity: false,
                                 timeout: AppConfig.Media.uploadTimeout,
                                 stall: AppConfig.Media.uploadStallTimeout)
    }

    func upload(_ photo: PreparedPhoto,
                with ticket: PhotoUploadTicket,
                progress report: @escaping @MainActor (Double) -> Void) async throws {
        let total = Double(max(photo.sizeBytes + photo.thumbnailSizeBytes, 1))
        let relay: @Sendable (Int64) -> Void = { sent in
            Task { @MainActor in report(min(Double(sent) / total, 1)) }
        }
        let thumbnailBytes = Int64(photo.thumbnailSizeBytes)
        // The small copy first: it is a few kilobytes, and the photo's own bytes then carry the bar to its end.
        try await put(photo.thumbnailURL, to: ticket.thumbnailUpload, id: ticket.uploadId, onBytesSent: relay)
        try await put(photo.fileURL, to: ticket.upload, id: ticket.uploadId) { relay(thumbnailBytes + $0) }
        report(1)
    }

    private func put(_ fileURL: URL,
                     to target: UploadTarget,
                     id: String,
                     onBytesSent: @escaping @Sendable (Int64) -> Void) async throws {
        do {
            try await PresignedPut.send(fileURL, to: target, over: session, onBytesSent: onBytesSent)
        } catch PresignedPut.Failure.connection(let reason) {
            logger.warning(.network, "Photo \(id) upload failed before a response: \(reason)")
            throw AppError.network
        } catch PresignedPut.Failure.refused(let status) {
            logger.error(.network, "Photo \(id) upload refused with status \(status)")
            throw AppError.photo(.uploadFailed)
        }
    }
}
