import Foundation

/// The device's preparers behind the one `MediaPreparer` seam: pictures, videos and files each by their own worker,
/// all writing into the one folder of unsent files (`UnsentFiles`), made again before each write if it went. The remote data layer uses it as it is; the mock one wraps it in
/// `MockMediaPreparer`, which adds the fixtures the pickers would otherwise provide.
final class DeviceMediaPreparer: MediaPreparer {
    private let images: ImagePreparer
    private let videos: VideoPreparer
    private let files: FilePreparer
    private let directory: URL

    init(directory: URL, logger: any Logging) {
        self.directory = directory
        images = ImagePreparer(directory: directory, logger: logger)
        videos = VideoPreparer(directory: directory, logger: logger)
        files = FilePreparer(directory: directory, logger: logger)
    }

    func prepareImage(_ data: Data, id: String, caps: AttachmentCaps) async throws -> AttachmentDraft {
        UnsentFiles.make(directory)
        return try await images.prepareImage(data, id: id, caps: caps)
    }

    func prepareVideo(at url: URL, id: String, caps: AttachmentCaps) async throws -> AttachmentDraft {
        UnsentFiles.make(directory)
        return try await videos.prepareVideo(at: url, id: id, caps: caps)
    }

    func prepareFile(at url: URL, id: String, caps: AttachmentCaps) async throws -> AttachmentDraft {
        UnsentFiles.make(directory)
        return try await files.prepareFile(at: url, id: id, caps: caps)
    }
}
