import Foundation
import UIKit
@testable import lily

extension RemotePhoto {
    /// A stored photo at the addresses the backend gives one: the id as the file's name, `_t` for the small copy.
    static func fixture(_ id: String = "photo-1", folder: String = "avatars/u1") -> RemotePhoto {
        RemotePhoto(url: URL(string: "https://media.example/\(folder)/\(id).jpg")!,
                    thumbUrl: URL(string: "https://media.example/\(folder)/\(id)_t.jpg")!)
    }
}

extension PhotoUploadTicket {
    static func fixture(_ id: String = "upload-1") -> PhotoUploadTicket {
        PhotoUploadTicket(uploadId: id,
                          upload: UploadTarget(url: URL(string: "https://bucket.example/incoming/\(id)")!,
                                               headers: ["Content-Type": "image/jpeg"]),
                          thumbnailUpload: UploadTarget(url: URL(string: "https://bucket.example/incoming/\(id)/thumb")!,
                                                        headers: ["Content-Type": "image/jpeg"]),
                          expiresAt: Date(timeIntervalSince1970: 1_800_000_000))
    }
}

extension CoachPhoto {
    static func fixture(_ id: String, width: Int = 2048, height: Int = 1365) -> CoachPhoto {
        let photo = RemotePhoto.fixture(id, folder: "coaches/c1")
        return CoachPhoto(id: id, url: photo.url, thumbUrl: photo.thumbUrl, width: width, height: height)
    }
}

extension PreparedPhoto {
    /// A prepared photo whose files are not on disk: for a test that never reads them.
    static func fixture(_ name: String = "prepared",
                        sizeBytes: Int = 70_000,
                        width: Int = 1024,
                        height: Int = 1024) -> PreparedPhoto {
        PreparedPhoto(fileURL: URL(fileURLWithPath: "/nowhere/\(name).jpg"),
                      thumbnailURL: URL(fileURLWithPath: "/nowhere/\(name).thumb.jpg"),
                      sizeBytes: sizeBytes,
                      thumbnailSizeBytes: 9_000,
                      width: width,
                      height: height)
    }
}

/// Scriptable `PhotoPreparing`: records what it was asked to prepare and answers `result`, or a prepared photo
/// named by the call's place.
@MainActor
final class FakePhotoPreparer: PhotoPreparing {
    struct Call: Equatable {
        let bytes: Int
        let crop: CGRect?
        let spec: PhotoSpec
    }

    var result: Result<PreparedPhoto, any Error>?
    private(set) var calls: [Call] = []

    func prepare(_ data: Data, crop: CGRect?, spec: PhotoSpec) async throws -> PreparedPhoto {
        calls.append(Call(bytes: data.count, crop: crop, spec: spec))
        if let result { return try result.get() }
        return .fixture("prepared-\(calls.count)")
    }
}

/// Scriptable `PhotoUploading`: records the tickets it uploaded under and reports the shares it is given; the
/// next upload throws `errors`' first, when there is one. While `hold` is enabled an upload parks before it ends.
@MainActor
final class FakePhotoUploader: PhotoUploading, HoldsRequests {
    var errors: [any Error] = []
    var shares: [Double] = [0.5]
    let hold = RequestHold()
    private(set) var uploads: [String] = []

    func upload(_ photo: PreparedPhoto,
                with ticket: PhotoUploadTicket,
                progress: @escaping @MainActor (Double) -> Void) async throws {
        uploads.append(ticket.uploadId)
        shares.forEach(progress)
        try await hold.waitOrThrow()
        if !errors.isEmpty { throw errors.removeFirst() }
        progress(1)
    }
}

/// A `PhotoLoading` that loads nothing and records what it was asked to keep.
@MainActor
final class FakePhotoLoader: PhotoLoading {
    private(set) var kept: [RemotePhoto] = []

    func memoryImage(for address: URL, side: Int) -> UIImage? { nil }
    func image(for address: URL, side: Int) async -> UIImage? { nil }

    func keep(_ uploaded: PreparedPhoto, as photo: RemotePhoto) async {
        kept.append(photo)
    }
}

extension PhotoDependencies {
    /// Photos over fakes, for a model's test.
    @MainActor
    static func fake(preparer: FakePhotoPreparer? = nil,
                     uploader: FakePhotoUploader? = nil,
                     loader: FakePhotoLoader? = nil) -> PhotoDependencies {
        PhotoDependencies(loader: loader ?? FakePhotoLoader(),
                          preparer: preparer ?? FakePhotoPreparer(),
                          sender: PhotoSender(uploader: uploader ?? FakePhotoUploader()))
    }
}

extension FakeMyCoachRepository {
    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        photoTicketRequests.append(request)
        if let photoTicket { return try photoTicket.get() }
        return .fixture("upload-\(photoTicketRequests.count)")
    }

    /// Like the backend: the upload joins the stored coach's photos last, and a repeat answers the coach as stored.
    func addPhoto(_ payload: AddCoachPhotoPayload) async throws -> Coach {
        addedPhotos.append(payload)
        if let photoAddError { throw photoAddError }
        try throwIfScripted()
        guard var coach = stored else { throw AppError.coachNotFound }
        if !coach.photos.contains(where: { $0.id == payload.uploadId }) {
            coach.photos.append(.fixture(payload.uploadId, width: payload.width, height: payload.height))
        }
        stored = coach
        try loseAnswerIfScripted()
        return coach
    }

    func orderPhotos(_ ids: [String]) async throws -> Coach {
        photoOrders.append(ids)
        try throwIfScripted()
        guard var coach = stored else { throw AppError.coachNotFound }
        coach.photos = ids.compactMap { id in coach.photos.first { $0.id == id } }
        stored = coach
        try loseAnswerIfScripted()
        return coach
    }

    func removePhoto(id: String) async throws -> Coach {
        removedPhotoIDs.append(id)
        try throwIfScripted()
        guard var coach = stored else { throw AppError.coachNotFound }
        coach.photos.removeAll { $0.id == id }
        stored = coach
        try loseAnswerIfScripted()
        return coach
    }
}

/// The schedule's scripted repository takes no photos.
extension ScriptedScheduleRepository {
    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        throw AppError.photo(.uploadFailed)
    }

    func addPhoto(_ payload: AddCoachPhotoPayload) async throws -> Coach { throw AppError.photo(.uploadFailed) }
    func orderPhotos(_ ids: [String]) async throws -> Coach { throw AppError.photo(.updateFailed) }
    func removePhoto(id: String) async throws -> Coach { throw AppError.photo(.updateFailed) }
}
