import Foundation

/// Moves a prepared photo into the bucket through the presigned targets a `PhotoUploadTicket` names.
protocol PhotoUploading {
    /// PUTs the photo and its small copy. `progress` runs on the main actor with the share of all bytes sent so
    /// far, ending at one. A refused PUT is `.photo(.uploadFailed)`, a lost connection `.network`; cancellation
    /// passes through.
    func upload(_ photo: PreparedPhoto,
                with ticket: PhotoUploadTicket,
                progress: @escaping @MainActor (Double) -> Void) async throws
}
