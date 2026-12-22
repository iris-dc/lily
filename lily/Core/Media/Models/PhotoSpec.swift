import Foundation

/// How a kind of photo is encoded before it is uploaded: its longest side, its small copy's, and the bytes each
/// may weigh.
nonisolated struct PhotoSpec: Hashable, Sendable {
    let maxDimension: Int
    let thumbnailMaxDimension: Int
    let maxBytes: Int
    let thumbnailMaxBytes: Int
    var jpegQuality = AppConfig.Media.jpegQuality
    var thumbnailFallbackQuality = AppConfig.Media.thumbnailFallbackJPEGQuality

    static let avatar = PhotoSpec(maxDimension: AppConfig.Media.avatarDimension,
                                  thumbnailMaxDimension: AppConfig.Media.avatarThumbnailDimension,
                                  maxBytes: AppConfig.Media.avatarMaxBytes,
                                  thumbnailMaxBytes: AppConfig.Media.avatarThumbnailMaxBytes)
    static let coachPhoto = PhotoSpec(maxDimension: AppConfig.Media.coachPhotoDimension,
                                      thumbnailMaxDimension: AppConfig.Media.coachPhotoThumbnailDimension,
                                      maxBytes: AppConfig.Media.coachPhotoMaxBytes,
                                      thumbnailMaxBytes: AppConfig.Media.coachPhotoThumbnailMaxBytes)
}
