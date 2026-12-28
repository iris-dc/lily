import Foundation

#if DEBUG
/// The mock world's bucket: what the mock uploader put there waits under its upload id until a mock repository
/// makes it a stored photo, served at a `mock://photos/…` address by `MockPhotoFetcher`. The people and coaches of
/// the mock world get drawn stand-ins (`MockPhotoArt`), made when first asked for.
final class MockPhotoStore {
    private struct Upload {
        let photo: Data
        let thumbnail: Data
    }

    private var uploads: [String: Upload] = [:]
    private var served: [URL: Data] = [:]
    /// The photo an account set through the profile mock; no entry for one that set none.
    private var chosen: [String: RemotePhoto] = [:]
    /// The mock world's people who never wear a portrait: a deleted account carries no photo.
    var withoutPhoto: Set<String> = []

    /// A ticket for an upload that `receive` will take.
    func ticket(now: Date) -> PhotoUploadTicket {
        let id = UUID().uuidString
        return PhotoUploadTicket(uploadId: id,
                                 upload: UploadTarget(url: address("upload/\(id)"), headers: [:]),
                                 thumbnailUpload: UploadTarget(url: address("upload/\(id)/thumb"), headers: [:]),
                                 expiresAt: now.addingTimeInterval(AppConfig.Media.mockUploadTicketTTL))
    }

    /// What the mock uploader does in place of the two PUTs.
    func receive(_ uploadID: String, photo: Data, thumbnail: Data) {
        uploads[uploadID] = Upload(photo: photo, thumbnail: thumbnail)
    }

    /// The upload as a stored photo; the backend's `PHOTO_NOT_FOUND` when nothing was uploaded under the id.
    func publish(_ uploadID: String) throws -> RemotePhoto {
        guard let upload = uploads.removeValue(forKey: uploadID) else { throw AppError.photo(.notFound) }
        let photo = Self.published(uploadID)
        served[photo.url] = upload.photo
        served[photo.thumbUrl] = upload.thumbnail
        return photo
    }

    /// Whether `photo` is the one `uploadID` became: a repeat of a write that landed.
    func isUpload(_ uploadID: String, servedAs photo: RemotePhoto) -> Bool {
        photo == Self.published(uploadID)
    }

    func remove(_ photo: RemotePhoto) {
        served[photo.url] = nil
        served[photo.thumbUrl] = nil
    }

    /// The photo a person of the mock world has. The caller's is what they set through the profile mock and
    /// nothing until then; anyone else wears the drawn portrait two in three of the world's people have, so the
    /// initials are seen beside the photos.
    func avatar(of userID: String, caller: String?) -> RemotePhoto? {
        if userID == caller { return chosen[userID] }
        return withoutPhoto.contains(userID) ? nil : Self.fixturePortrait(of: userID)
    }

    /// The profile mock's word on its account's photo; `nil` is "none".
    func setAvatar(_ photo: RemotePhoto?, of userID: String) {
        chosen[userID] = photo
    }

    /// The drawn portrait of one of the mock world's people, the same on every ask; `nil` for one in three.
    nonisolated static func fixturePortrait(of userID: String) -> RemotePhoto? {
        MockPhotoArt.stableIndex(of: userID) % AppConfig.Media.mockPortraitGap == 0
            ? nil
            : photo(named: portraitPrefix + userID)
    }

    /// A drawn court scene under a stable address.
    nonisolated static func fixtureScene(_ index: Int, of ownerID: String) -> RemotePhoto {
        photo(named: "\(scenePrefix)\(index)-\(ownerID)")
    }

    /// What an address serves: what was published, else the fixture its name asks for, drawn when asked.
    func bytes(at address: URL) -> Data? {
        if let data = served[address] { return data }
        let name = address.deletingPathExtension().lastPathComponent
        if name.hasPrefix(Self.portraitPrefix) {
            return MockPhotoArt.portrait(seed: String(name.dropFirst(Self.portraitPrefix.count)))
        }
        if name.hasPrefix(Self.scenePrefix) {
            let index = name.dropFirst(Self.scenePrefix.count).prefix { $0.isNumber }
            return MockPhotoArt.scene(Int(index) ?? 0)
        }
        return nil
    }

    /// An upload's two addresses once published.
    nonisolated private static func published(_ uploadID: String) -> RemotePhoto {
        RemotePhoto(url: address("\(uploadID).\(fileExtension)"),
                    thumbUrl: address("\(uploadID)\(thumbnailSuffix).\(fileExtension)"))
    }

    nonisolated private static let portraitPrefix = "portrait-"
    nonisolated private static let scenePrefix = "scene-"
    nonisolated private static let thumbnailSuffix = AppConfig.Media.thumbnailFileSuffix
    nonisolated private static let fileExtension = AppConfig.Media.fileExtension

    nonisolated private static func photo(named name: String) -> RemotePhoto {
        RemotePhoto(url: address("\(name).\(fileExtension)"), thumbUrl: address("\(name).\(fileExtension)"))
    }

    private func address(_ path: String) -> URL { Self.address(path) }

    nonisolated private static func address(_ path: String) -> URL {
        var components = URLComponents()
        components.scheme = AppConfig.Media.mockURLScheme
        components.host = AppConfig.Media.mockURLHost
        components.path = "/" + path
        // The parts are constants and ids, so the address always forms.
        return components.url ?? URL(fileURLWithPath: "/")
    }
}

/// Serves the mock world's photos to the loader.
struct MockPhotoFetcher: PhotoFetching {
    let store: MockPhotoStore

    func bytes(at address: URL) async throws -> Data {
        guard let data = store.bytes(at: address) else { throw URLError(.fileDoesNotExist) }
        return data
    }
}

/// Puts a prepared photo into the mock world's bucket, with progress spread over a moment so the bar is seen.
struct MockPhotoUploader: PhotoUploading {
    let store: MockPhotoStore
    var sleep: Sleep = systemSleep

    func upload(_ photo: PreparedPhoto,
                with ticket: PhotoUploadTicket,
                progress: @escaping @MainActor (Double) -> Void) async throws {
        let steps = AppConfig.Media.mockUploadSteps
        for step in 1...steps {
            try await sleep(AppConfig.Media.mockUploadDelay / steps)
            progress(Double(step) / Double(steps))
        }
        guard let bytes = try? Data(contentsOf: photo.fileURL),
              let thumbnail = try? Data(contentsOf: photo.thumbnailURL) else { throw AppError.photo(.uploadFailed) }
        store.receive(ticket.uploadId, photo: bytes, thumbnail: thumbnail)
    }
}
#endif
