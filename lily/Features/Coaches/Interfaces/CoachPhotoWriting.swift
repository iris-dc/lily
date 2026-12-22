import Foundation

/// The writes of the caller's coach's photos. Apart from the profile's save: a photo is added, moved or removed
/// by itself, the moment the coach does it.
protocol CoachPhotoWriting: AnyObject {
    /// Where to PUT a coach photo and its small copy; works before the caller is a coach.
    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket
    /// The uploaded photo becomes the coach's last one. Answers the photo as stored, or why it was not, which
    /// was reported unless `quietly`: the become-a-coach flow adds several at once and tells of them together.
    func addPhoto(uploadID: String, width: Int, height: Int, quietly: Bool) async -> Result<CoachPhoto, AppError>
    /// Sets the order of the photos the coach holds; answers whether it landed, a failure having been reported.
    func orderPhotos(_ ids: [String]) async -> Bool
    /// Removes one photo; answers whether it landed, a failure having been reported.
    func removePhoto(id: String) async -> Bool
}
