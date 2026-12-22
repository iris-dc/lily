import CoreGraphics
import Foundation
import Observation

/// The caller's profile photo on its page: the picked picture while it is framed, the upload with its share, and
/// the removal. A picture goes through the preparer (cut to the framed square, sized, encoded), the bucket and the
/// write that makes it the caller's; what the device just uploaded is kept for the loader, so the new photo is
/// drawn without a download. A failure reaches the popup and the page stays as it was.
@Observable
final class ProfilePhotoModel {
    enum Phase: Equatable {
        case idle
        /// Preparing and uploading, with the share of the bytes sent.
        case uploading(Double)
        case removing
    }

    private(set) var phase: Phase = .idle
    /// The picture picked and not yet framed; the framing page reads it.
    private(set) var picked: Data?

    private let store: ProfileStore
    private let photos: PhotoDependencies
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(store: ProfileStore, photos: PhotoDependencies, errorCenter: ErrorCenter, logger: any Logging) {
        self.store = store
        self.photos = photos
        self.errorCenter = errorCenter
        self.logger = logger
    }

    var photo: RemotePhoto? { store.avatar }
    var displayName: String? { store.displayName }
    var isBusy: Bool { phase != .idle }
    /// The share of the upload, while one is out.
    var uploadShare: Double? {
        if case .uploading(let share) = phase { return share }
        return nil
    }
    /// The picture that stands in for the library's pick in a run without system pickers.
    var standInPick: Data? { photos.standInPick?() }
    var offersCamera: Bool { CameraPicker.isAvailable }

    func pick(_ data: Data) {
        picked = data
    }

    /// The picked bytes were no picture the device can read.
    func reportUnreadablePick() {
        picked = nil
        logger.warning(.auth, "Picked profile photo could not be read")
        errorCenter.report(AppError.photo(.notAPicture))
    }

    /// A pick whose bytes never came (a picture the library could not hand over).
    func reportFailedPick() {
        logger.warning(.auth, "Picking a profile photo gave no picture")
        errorCenter.report(AppError.photo(.notAPicture))
    }

    /// The framed part of the picked picture becomes the caller's photo.
    func use(crop: CGRect) async {
        guard !isBusy, let data = picked else { return }
        phase = .uploading(0)
        // The pick stays until the upload is over: the framing page draws it while it slides away.
        defer { (phase, picked) = (.idle, nil) }
        do {
            let prepared = try await photos.preparer.prepare(data, crop: crop, spec: .avatar)
            defer { prepared.discard() }
            let uploadID = try await photos.sender.send(prepared, ticket: store.requestPhotoUpload) { [weak self] share in
                // A share that lands after the upload ended must not lock the page again.
                if case .uploading = self?.phase { self?.phase = .uploading(share) }
            }
            let profile = try await store.setPhoto(uploadID: uploadID)
            if let stored = profile.avatar { await photos.loader.keep(prepared, as: stored) }
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.log(PhotoFailure.isExpected(error) ? .warning : .error, .auth, "Profile photo update failed: \(error)")
            errorCenter.report(error)
        }
    }

    func remove() async {
        guard !isBusy, photo != nil else { return }
        phase = .removing
        defer { phase = .idle }
        do {
            _ = try await store.removePhoto()
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.error(.auth, "Profile photo removal failed: \(error)")
            errorCenter.report(error)
        }
    }
}
