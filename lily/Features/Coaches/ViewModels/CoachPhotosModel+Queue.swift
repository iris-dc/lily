import Foundation
import UIKit

/// The pictures on their way: one upload at a time, each prepared once, uploaded once and then added.
extension CoachPhotosModel {
    /// One upload at a time, in the order picked; a second call while one runs leaves the work to it.
    func drain() async {
        guard !isDraining else { return }
        isDraining = true
        defer { isDraining = false }
        while let next = pending.first(where: { $0.state == .queued }) {
            await send(next.id)
        }
    }

    func send(_ id: UUID) async {
        do {
            let files = try await files(for: id)
            let uploadID = try await upload(files, for: id)
            // The tile was given up while its picture went up: nothing is added.
            guard holds(id) else { return }
            if defersAdding {
                set(.ready, for: id)
                return
            }
            switch await writer.addPhoto(uploadID: uploadID, width: files.width, height: files.height, quietly: false) {
            case .success(let stored):
                await photos.loader.keep(files, as: stored.photo)
                discard(id)
            case .failure(let refusal):
                settle(id, after: refusal)
            }
        } catch {
            // Given up meanwhile: there is nobody to tell. A cancelled upload is told to nobody either; its
            // tile offers another try, and the queue moves on.
            guard holds(id) else { return }
            guard !AppError.isCancellation(error) else {
                set(.failed, for: id)
                return
            }
            logger.log(PhotoFailure.isExpected(error) ? .warning : .error, .coaches, "Coach photo upload failed: \(error)")
            errorCenter.report(error)
            giveUpOrOfferAnotherTry(id, after: error)
        }
    }

    /// What becomes of a tile whose picture never went up. One the device cannot read has nothing to try again
    /// with; where the coach can hold no more, or takes no photos, the ticket's refusal ends the queue as the
    /// add's does. Any other failure leaves the tile offering another try.
    private func giveUpOrOfferAnotherTry(_ id: UUID, after error: any Error) {
        switch error as? AppError {
        case .photo(.notAPicture):
            discard(id)
        case .photo(.limitReached), .photo(.disabled):
            discard(id)
            endQueue()
        default:
            set(.failed, for: id)
        }
    }

    /// The upload's id: the one a try before this one got, else a new upload of the files.
    func upload(_ files: PreparedPhoto, for id: UUID) async throws -> String {
        if let done = uploaded[id] { return done }
        let uploadID = try await photos.sender.send(files, ticket: writer.requestPhotoUpload) { [weak self] share in
            self?.note(share, for: id)
        }
        // A tile given up while its picture went up keeps nothing behind.
        if holds(id) { uploaded[id] = uploadID }
        return uploadID
    }

    /// What becomes of a tile whose add was refused; the store told why. Where the coach can hold no more, or
    /// takes no photos, another try has nothing to gain and the tile goes, and with it every picture still
    /// waiting its turn. A picture the backend calls no picture goes alone: the same two files would be uploaded
    /// whole to earn the same answer, as with one the device itself cannot read. Where the answer never came the
    /// upload stands, and another try sends the add alone; anything else spent it, so another try uploads anew.
    func settle(_ id: UUID, after refusal: AppError) {
        switch refusal {
        case .photo(.limitReached), .photo(.disabled):
            discard(id)
            endQueue()
        case .photo(.notAPicture):
            discard(id)
        case .network, .photo(.updateFailed), .photo(.uploadFailed), .rateLimited, .tryAgain, .tryAgainLater:
            set(.failed, for: id)
        default:
            uploaded[id] = nil
            set(.failed, for: id)
        }
    }

    /// The refusal holds for every picture still waiting its turn: each would be prepared and uploaded whole to
    /// earn the same answer and the same popup, so they go untold. The one refused was told.
    private func endQueue() {
        let waiting = pending.filter { $0.state == .queued }.map(\.id)
        guard !waiting.isEmpty else { return }
        logger.warning(.coaches, "Coach photos take no more pictures; \(waiting.count) still queued given up")
        waiting.forEach(discard)
    }

    /// A share of the upload; one that lands after the upload ended changes nothing.
    func note(_ share: Double, for id: UUID) {
        guard let index = pending.firstIndex(where: { $0.id == id }), case .uploading = pending[index].state else { return }
        pending[index].state = .uploading(max(share, .leastNonzeroMagnitude))
    }

    func holds(_ id: UUID) -> Bool {
        pending.contains { $0.id == id }
    }

    /// The picture's two files, prepared once and kept for another try.
    func files(for id: UUID) async throws -> PreparedPhoto {
        if let files = prepared[id] { return files }
        guard let data = picked[id] else { throw AppError.photo(.notAPicture) }
        let files = try await photos.preparer.prepare(data, crop: nil, spec: .coachPhoto)
        // Given up while it was prepared: the files go with it, and nothing is uploaded.
        guard holds(id) else {
            files.discard()
            throw CancellationError()
        }
        prepared[id] = files
        picked[id] = nil
        if let index = pending.firstIndex(where: { $0.id == id }) {
            pending[index].preview = UIImage(contentsOfFile: files.thumbnailURL.diskPath)
        }
        return files
    }

    func set(_ state: PendingCoachPhoto.State, for id: UUID) {
        guard let index = pending.firstIndex(where: { $0.id == id }) else { return }
        pending[index].state = state
    }

    func forget(_ id: UUID) {
        picked[id] = nil
        uploaded[id] = nil
        prepared.removeValue(forKey: id)?.discard()
    }
}
