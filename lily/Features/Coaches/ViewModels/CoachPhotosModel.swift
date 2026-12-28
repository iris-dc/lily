import Foundation
import Observation
import UIKit

/// A coach's photos while they are managed: the stored ones in their order, and the pictures on their way in, one
/// upload at a time so they land in the order they were picked. A picture is prepared (sized, encoded), uploaded
/// and then added to the coach; a failure leaves its tile offering another try. On the coach's own page each
/// landing is the store's, and so are the order and the removals. In the become-a-coach flow there is no coach
/// yet (`defersAdding`): uploads wait as ready tiles and are added once the coach is stored (`addReady()`).
/// What is on its way belongs to the caller who picked it: it goes when the session ends or the flow is left.
@Observable
final class CoachPhotosModel: SessionObserver {
    var pending: [PendingCoachPhoto] = []
    /// The order shown while an order's write is out, so the tiles do not jump back before it answers.
    private var shownOrder: [String]?
    /// An order or a removal is on the wire.
    private(set) var isWriting = false

    @ObservationIgnored var picked: [UUID: Data] = [:]
    @ObservationIgnored var prepared: [UUID: PreparedPhoto] = [:]
    /// The uploads that went up, by tile, kept until the picture is stored: another try after a failed add
    /// sends the add again under the same id, never the picture twice.
    @ObservationIgnored var uploaded: [UUID: String] = [:]
    @ObservationIgnored var isDraining = false

    let store: any CoachProfileStore
    let writer: any CoachPhotoWriting
    let photos: PhotoDependencies
    let errorCenter: ErrorCenter
    let logger: any Logging
    let defersAdding: Bool

    init(store: any CoachProfileStore,
         writer: any CoachPhotoWriting,
         photos: PhotoDependencies,
         errorCenter: ErrorCenter,
         logger: any Logging,
         defersAdding: Bool = false) {
        self.store = store
        self.writer = writer
        self.photos = photos
        self.errorCenter = errorCenter
        self.logger = logger
        self.defersAdding = defersAdding
    }

    /// The coach's stored photos, in the order shown.
    var stored: [CoachPhoto] {
        let held = defersAdding ? [] : store.coach?.photos ?? []
        guard let shownOrder else { return held }
        let ordered = shownOrder.compactMap { id in held.first { $0.id == id } }
        return ordered.count == held.count ? ordered : held
    }

    let limit = AppConfig.Media.coachPhotosMax
    var count: Int { stored.count + pending.count }
    var placesLeft: Int { max(limit - count, 0) }
    var isUploading: Bool { pending.contains { if case .uploading = $0.state { true } else { false } } }
    /// The order cannot be changed now: a write of it is out, or a picture is landing, which changes the set an
    /// order must name.
    var holdsOrder: Bool { isWriting || isUploading }
    /// The picture that stands in for the library's pick in a run without system pickers.
    var standInPick: Data? { photos.standInPick?() }
    var offersCamera: Bool { CameraPicker.isAvailable }

    /// Takes as many of the picked pictures as there are places left, in the order picked.
    func add(_ pictures: [Data]) async {
        for data in pictures.prefix(placesLeft) {
            let id = UUID()
            picked[id] = data
            pending.append(PendingCoachPhoto(id: id, state: .queued))
        }
        await drain()
    }

    /// A tap on the tile that adds: the library's or the camera's page through `open`, or, in a run without
    /// system pickers, the stand-in picture at once in the library's place.
    func pick(from step: CoachPhotoStep, open: (CoachPhotoStep) -> Void) {
        if step == .library, let standIn = standInPick {
            Task { await add([standIn]) }
        } else {
            open(step)
        }
    }

    /// The pick gave no picture (one the library could not hand over).
    func reportFailedPick() {
        logger.warning(.coaches, "Picking a coach photo gave no picture")
        errorCenter.report(AppError.photo(.notAPicture))
    }

    func retry(_ id: UUID) async {
        guard let index = pending.firstIndex(where: { $0.id == id }), pending[index].state == .failed else { return }
        pending[index].state = .queued
        await drain()
    }

    /// Gives up a picture that is not stored: its tile goes, and so do its files.
    func discard(_ id: UUID) {
        pending.removeAll { $0.id == id }
        forget(id)
    }

    /// Gives up everything on its way: the flow was left, or the session ended. An upload still out ends alone
    /// and finds its tile gone.
    func abandon() {
        pending.map(\.id).forEach(forget)
        pending = []
        shownOrder = nil
    }

    func sessionDidEnd() {
        abandon()
    }

    /// In the flow, where nothing is stored yet: the picture that will be added first, and so be the cover.
    func makePendingCover(_ id: UUID) {
        guard let index = pending.firstIndex(where: { $0.id == id }), index > 0 else { return }
        pending.insert(pending.remove(at: index), at: 0)
    }

    func makeCover(_ photoID: String) async {
        guard let first = stored.first, first.id != photoID else { return }
        await move(photoID, before: first.id)
    }

    /// Puts one stored photo where another stands; the rest close up. The tiles move at once and go back if the
    /// write fails.
    func move(_ photoID: String, before otherID: String) async {
        var ids = stored.map(\.id)
        guard !holdsOrder, photoID != otherID, let from = ids.firstIndex(of: photoID),
              let destination = ids.firstIndex(of: otherID) else { return }
        ids.insert(ids.remove(at: from), at: destination)
        shownOrder = ids
        isWriting = true
        defer { (isWriting, shownOrder) = (false, nil) }
        _ = await writer.orderPhotos(ids)
    }

    /// One place towards the start (`-1`) or the end (`1`): how the order is changed without carrying a tile.
    func step(_ photoID: String, by places: Int) async {
        let ids = stored.map(\.id)
        guard let place = ids.firstIndex(of: photoID), ids.indices.contains(place + places) else { return }
        await move(photoID, before: ids[place + places])
    }

    func remove(_ photoID: String) async {
        guard !isWriting else { return }
        isWriting = true
        defer { isWriting = false }
        _ = await writer.removePhoto(id: photoID)
    }

    /// The flow's last word once the coach is stored: every ready picture is added, in order. Answers whether all
    /// of them landed; a picture still uploading or failed counts as one that did not, and its tile is dropped,
    /// since the flow is over. No picture's failure is told by itself: the lot is told once, with where to add
    /// them later.
    func addReady() async -> Bool {
        var allLanded = true
        for item in pending {
            guard item.state == .ready, let uploadID = uploaded[item.id], let files = prepared[item.id] else {
                allLanded = false
                continue
            }
            let added = await writer.addPhoto(uploadID: uploadID, width: files.width, height: files.height, quietly: true)
            if case .success(let stored) = added {
                await photos.loader.keep(files, as: stored.photo)
            } else {
                allLanded = false
            }
        }
        pending.map(\.id).forEach(forget)
        pending = []
        if !allLanded { errorCenter.report(AppError.photo(.notAllAdded)) }
        return allLanded
    }
}
