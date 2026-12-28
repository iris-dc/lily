import AVFoundation
import Foundation

nonisolated extension AppConfig.Chat {
    /// Chat attachments: the caps mirrored from Laurel's `attachments` block (so a draft that passes here is never
    /// refused for its size), how images and videos are re-encoded on the device, how files are taken in, the on-disk
    /// cache and the upload pipeline.
    enum Attachments {
        /// Attachments per message; Laurel's `max-per-message`.
        static let maxPerMessage = 10
        /// A file name longer than this (UTF-16 units, as Bean Validation counts) is a 400; Laurel's `max-file-name-length`.
        static let fileNameMaxLength = 255
        /// What a shown file name never carries, as Laurel's `AttachmentPolicy` drops it from a stored one: the line
        /// and paragraph separators, and the direction embeddings, overrides and isolates, with which a name
        /// ending in one type reads as another.
        static let fileNameDroppedScalars: [ClosedRange<UInt32>] = [0x2028...0x2029, 0x202A...0x202E, 0x2066...0x2069]
        /// An image after the device re-encoded it; Laurel's `image-max-bytes`.
        static let imageMaxBytes = 10 * 1024 * 1024
        /// Longest side of an image after downsampling, in pixels.
        static let imageMaxDimension = 2048
        static let imageJPEGQuality = 0.85
        /// Every image leaves the device as a JPEG (a HEIC or a PNG included), so one type is allowed everywhere.
        static let imageContentType = "image/jpeg"
        /// Longest side of the thumbnail the transcript renders, in pixels; Laurel's `thumbnail-max-bytes` caps its size.
        static let thumbnailMaxDimension = 512
        static let thumbnailMaxBytes = 200 * 1024
        /// A thumbnail over the cap is encoded again at this quality; one still over it is left out.
        static let thumbnailFallbackJPEGQuality = 0.6
        /// A stored picture whose header declares more pixels than this is not decoded at all (its tile shows the failed
        /// glyph and a warning names the size). This app's own uploads are at most 2048 x 2048, a fourfold margin, and
        /// ImageIO builds a GIF's whole canvas, about 4 B/px, before it can shrink it, so 16 MP keeps one hostile GIF to
        /// about 64 MB; raise it only with that arithmetic redone.
        static let imageMaxDeclaredPixels = 16_000_000
        /// The content types Laurel accepts for images and videos; the mock ticket refuses the rest like the backend.
        static let imageContentTypes = ["image/jpeg", "image/png", "image/webp", "image/gif"]
        static let videoContentTypes = ["video/mp4", "video/quicktime"]
        /// A video after the device exported it; Laurel's `video-max-bytes`.
        static let videoMaxBytes = 50 * 1024 * 1024
        /// The longest video the composer takes, in seconds; refused before any export work when over.
        static let videoMaxDurationSeconds: TimeInterval = 180
        /// The presets a video may leave the device at, best first, each H.264 in an MP4. A clip goes out at the
        /// first whose export the room's byte cap takes, so a clip of the longest allowed duration is sent
        /// smaller instead of refused: the last preset's rate keeps three minutes well under either cap.
        static let videoExportLadder = [
            VideoExportStep(preset: AVAssetExportPreset1280x720, frame: CGSize(width: 1280, height: 720)),
            VideoExportStep(preset: AVAssetExportPreset960x540, frame: CGSize(width: 960, height: 540)),
            VideoExportStep(preset: AVAssetExportPreset640x480, frame: CGSize(width: 640, height: 480)),
            VideoExportStep(preset: AVAssetExportPresetMediumQuality),
        ]
        static let videoContentType = "video/mp4"
        static let videoFileExtension = "mp4"
        /// Where in a video the thumbnail frame is taken, in seconds; clamped into a shorter clip.
        static let videoThumbnailTime: TimeInterval = 0.5
        /// Any other file; Laurel's `file-max-bytes`.
        static let fileMaxBytes = 40 * 1024 * 1024
        /// The video and file caps in a direct conversation (`AttachmentCaps.direct`); Laurel's `direct-video-max-bytes`
        /// and `direct-file-max-bytes`. Pictures keep `imageMaxBytes` there, and files the group's cap.
        static let directVideoMaxBytes = 40 * 1024 * 1024
        static let directFileMaxBytes = 40 * 1024 * 1024
        /// What a file is declared as when the system cannot name its type.
        static let fallbackFileContentType = "application/octet-stream"
        /// Bytes the on-disk cache keeps; the least recently used files go first.
        static let diskCacheBytes = 200 * 1024 * 1024
        /// A presigned link this close to its expiry is refreshed before the download.
        static let urlRefreshMargin: TimeInterval = 60
        static let maxConcurrentUploads = 2
        /// How many picked items are prepared at once: each is a video export or a picture's decode and re-encode.
        static let maxConcurrentPreparations = 2
        /// The slowest uplink a transfer is waited out on, in bytes a second (512 kbit/s).
        static let uploadFloorBytesPerSecond = 64 * 1024
        /// How long one PUT may take in all, the wait for a connection included: the largest attachment a room
        /// takes at the floor rate (800 s), inside the 15 minutes a ticket's link lives. A foreground session, so
        /// backgrounding mid-upload fails the attachment.
        static let uploadTimeout = TimeInterval(max(videoMaxBytes, fileMaxBytes) / uploadFloorBytesPerSecond)
        /// How long no byte may move before an upload under way is given up: a dead link is not waited out.
        static let uploadStallTimeout: TimeInterval = 30
        /// The mock uploader spreads its progress over this long, in `mockUploadSteps` steps.
        static let mockUploadDelay: Duration = .milliseconds(600)
        static let mockUploadSteps = 4
        /// How long the mock's presigned links and tickets live.
        static let mockLinkTTL: TimeInterval = .hour
        static let mockUploadTicketTTL: TimeInterval = 900
        /// How long the mock keeps an upload no message was sent with, like the day the backend's bucket gives one.
        static let mockUploadRetention: TimeInterval = .day
        /// How long a request of a send holds the uploads it names in the mock, like the backend's claim: a send
        /// that names one meanwhile is asked to come back (`TRY_AGAIN` with the seconds left).
        static let mockClaimLife: TimeInterval = 90
        /// Scheme and host of the mock's presigned URLs; `MockAttachmentURLProtocol` answers them from the mock store.
        static let mockURLScheme = "mock"
        static let mockURLHost = "attachments"
        /// The data sets in `Assets.xcassets` the mock picker hands over as the picked photo, the recorded clip and the
        /// picked file, and the names the clip and the file get on the device.
        static let mockPhotoAssetName = "MockAttachmentPhoto"
        static let mockVideoAssetName = "MockAttachmentVideo"
        static let mockFileAssetName = "MockAttachmentFile"
        static let mockVideoFileName = "clip.mp4"
        static let mockFileName = "training-plan.pdf"
        /// Under the temporary directory: a cached file is given its name and extension back here for QuickLook.
        static let previewDirectoryName = "AttachmentPreviews"
        /// Under the temporary directory: the files of attachments not sent yet (`UnsentFiles`), and what the name
        /// of a mock world's own such folder begins with.
        static let unsentDirectoryName = "UnsentAttachments"
        static let mockUnsentDirectoryPrefix = "MockUnsentAttachments-"
        /// The cache directory under `Caches/`, and how a thumbnail's file is told from the full object's.
        static let cacheDirectoryName = "Attachments"
        static let thumbnailFileSuffix = ".thumb"
        /// The files a prepared image is written to, next to each other in the temporary directory.
        static let preparedFileExtension = "jpg"
        /// The status a presigned link answers once its signature expired; the loader refreshes the link once on it.
        static let forbiddenStatus = 403
    }
}

nonisolated extension AppConfig.API.Paths {
    /// `POST` asks for a presigned upload ticket for one attachment of a message about to be sent in the group.
    static func uploads(id: String) -> String {
        "\(group(id: id))/uploads"
    }

    /// `GET` answers fresh presigned links for an attachment; the message id is in the path because the caller's
    /// history floor is checked against the message.
    static func attachment(id: String, messageID: String, attachmentID: String) -> String {
        "\(message(id: id, messageID: messageID))/attachments/\(attachmentID)"
    }
}

nonisolated extension AppConfig.LaunchArguments {
    /// Makes "Photo library" add the bundled `MockAttachmentPhoto` at once instead of opening the system picker, which
    /// XCUITest cannot drive (it runs out of process); the UI tests pass it with `-mock-events`. A profile photo's
    /// and a coach's "Choose from library" take a drawn stand-in the same way.
    static let mockAttachmentPicker = "-mock-attachment-picker"
}
