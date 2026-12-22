import Foundation

/// A photo ready to upload: its two JPEG files in the temporary directory and what they measure.
nonisolated struct PreparedPhoto: Hashable, Sendable {
    let fileURL: URL
    let thumbnailURL: URL
    let sizeBytes: Int
    let thumbnailSizeBytes: Int
    let width: Int
    let height: Int

    /// What the ticket is asked with.
    var request: PhotoUploadRequest {
        PhotoUploadRequest(sizeBytes: sizeBytes, thumbnailSizeBytes: thumbnailSizeBytes)
    }

    /// The files are the device's own copies; once uploaded, or given up, they go.
    func discard() {
        try? FileManager.default.removeItemIfPresent(at: fileURL)
        try? FileManager.default.removeItemIfPresent(at: thumbnailURL)
    }
}

/// Body of a photo's upload-ticket route: what the device is about to upload, so the backend can refuse a size
/// before any bytes move.
nonisolated struct PhotoUploadRequest: Encodable, Hashable, Sendable {
    let sizeBytes: Int
    let thumbnailSizeBytes: Int
}

/// Answer of a photo's upload-ticket route: the id the photo will have, where to PUT it and its small copy, and
/// until when the links work.
nonisolated struct PhotoUploadTicket: Hashable, Codable, Sendable {
    let uploadId: String
    let upload: UploadTarget
    let thumbnailUpload: UploadTarget
    let expiresAt: Date
}

/// Body of the route that makes an uploaded photo the stored one.
nonisolated struct PhotoUploadRef: Encodable, Hashable, Sendable {
    let uploadId: String
}
