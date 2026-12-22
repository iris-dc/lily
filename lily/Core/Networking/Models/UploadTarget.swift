import Foundation

/// One presigned PUT: the URL and exactly the headers the signature covers (`Content-Type`, `Content-Length`,
/// `x-amz-meta-uploader`), which the uploader sends as they are.
nonisolated struct UploadTarget: Hashable, Codable, Sendable {
    let url: URL
    let headers: [String: String]
}
