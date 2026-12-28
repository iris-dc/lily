import Foundation

nonisolated extension AppConfig {
    /// Photos of people and of coaches: how they are encoded before they leave the device (the caps mirror Laurel's
    /// `media` block, so a photo that passes here is never refused for its size), and how the device keeps what it
    /// has shown. A stored photo's address never changes its content, so the caches key by address.
    enum Media {
        /// A photo is encoded as the chat's pictures are: one quality, and one for a small copy over its cap.
        static let jpegQuality = Chat.Attachments.imageJPEGQuality
        static let thumbnailFallbackJPEGQuality = Chat.Attachments.thumbnailFallbackJPEGQuality
        /// A profile photo is a square: its side, its small copy's side, and Laurel's `avatar-max-bytes` and
        /// `avatar-thumbnail-max-bytes`.
        static let avatarDimension = 1024
        static let avatarThumbnailDimension = 256
        static let avatarMaxBytes = 1024 * 1024
        static let avatarThumbnailMaxBytes = 100 * 1024
        /// A coach's photo keeps its shape: its longest side, its small copy's, and Laurel's `coach-photo-max-bytes`
        /// and `coach-photo-thumbnail-max-bytes`.
        static let coachPhotoDimension = 2048
        static let coachPhotoThumbnailDimension = 512
        static let coachPhotoMaxBytes = 5 * 1024 * 1024
        static let coachPhotoThumbnailMaxBytes = 200 * 1024
        /// Photos a coach may hold; Laurel's `coach-photos-max`.
        static let coachPhotosMax = 10
        /// The files a prepared photo waits in until it is uploaded: its extension, and the small copy's suffix.
        static let fileExtension = Chat.Attachments.preparedFileExtension
        static let thumbnailFileSuffix = "_t"
        /// The side a picked picture is decoded at for the page it is framed on.
        static let cropPreviewDimension = 2048
        /// A camera shot is handed over as a JPEG at this quality, before the encode that sizes it.
        static let cameraShotQuality = 0.95
        /// How far a profile photo may be magnified while it is framed.
        static let cropMaxZoom = 5.0
        /// How long a coach's photo is held before it lifts to be moved; shorter than the system's hold for a
        /// menu, so a hold that moves on carries the tile and one that stays opens the menu.
        static let reorderHold: TimeInterval = 0.2
        /// The cache directory under `Caches/`, the bytes it keeps (the least recently used files go first) and how
        /// many decoded pictures stay in memory.
        static let cacheDirectoryName = "Photos"
        /// The mock world's cache folder under the temporary directory, one a process.
        static let mockCacheDirectoryPrefix = "MockPhotos-"
        static let diskCacheBytes = 150 * 1024 * 1024
        static let memoryCacheCount = 200
        /// The decoded pictures' bytes kept in memory: a full-screen photo is some ten megabytes.
        static let memoryCacheBytes = 96 * 1024 * 1024
        /// How long one upload may take (a coach's photo may be five megabytes on a slow uplink), and how long
        /// no byte may move before it is given up: its page stands locked meanwhile.
        static let uploadTimeout: TimeInterval = 120
        static let uploadStallTimeout = Chat.Attachments.uploadStallTimeout
        /// How long one download may take.
        static let downloadTimeout: TimeInterval = 30
        /// What a photo's host answers for an address that holds nothing (any more): the photo was changed or
        /// removed, and asking again earns the same.
        static let finalRefusalStatuses: Set<Int> = [403, 404, 410]
        /// How long such an address is left alone before it is asked for again.
        static let refusedAddressPause: TimeInterval = 10 * .minute
        /// A decode is asked for at the pixels the view shows, rounded up to one of these sides, so one photo is
        /// decoded for a handful of sizes and not for every row height.
        static let decodeSides = [96, 192, 320, 512, 1024, 2048]
        /// The mock's photo addresses; `MockPhotoFetcher` answers them from the mock store.
        static let mockURLScheme = Chat.Attachments.mockURLScheme
        static let mockURLHost = "photos"
        /// The mock uploader keeps the pace and the ticket's life of the chat's mock uploader.
        static let mockUploadDelay = Chat.Attachments.mockUploadDelay
        static let mockUploadSteps = Chat.Attachments.mockUploadSteps
        static let mockUploadTicketTTL = Chat.Attachments.mockUploadTicketTTL
        /// One in this many of the mock world's people has no photo, so the initials are seen beside the photos.
        static let mockPortraitGap = 3
    }
}
