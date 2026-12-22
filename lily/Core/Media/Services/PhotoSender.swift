import Foundation

/// Takes a prepared photo to the bucket: asks for the ticket, uploads the two files, and answers the upload's id
/// for the write that makes it a stored photo. The prepared files stay the caller's, to keep or to discard.
struct PhotoSender {
    let uploader: any PhotoUploading

    func send(_ photo: PreparedPhoto,
              ticket: (PhotoUploadRequest) async throws -> PhotoUploadTicket,
              progress: @escaping @MainActor (Double) -> Void) async throws -> String {
        let issued = try await ticket(photo.request)
        try await uploader.upload(photo, with: issued, progress: progress)
        return issued.uploadId
    }
}
