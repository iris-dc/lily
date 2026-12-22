import CoreGraphics
import Foundation

/// One of a coach's photos as the backend names it: the photo and its small copy, with the photo's pixel size so
/// a tile takes its shape before the bytes arrive. A coach holds up to `AppConfig.Media.coachPhotosMax`, in the
/// order the coach set; the first is the cover.
nonisolated struct CoachPhoto: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let url: URL
    let thumbUrl: URL
    let width: Int
    let height: Int

    var photo: RemotePhoto { RemotePhoto(url: url, thumbUrl: thumbUrl) }

    /// Width over height; a square for a photo whose size is not known.
    var aspect: CGFloat {
        width > 0 && height > 0 ? CGFloat(width) / CGFloat(height) : 1
    }

    /// The photo's longest side, in points, when it fills a frame of `size` and is cut where it overhangs: what
    /// its decode is sized to, so a wide photo in a square tile is not drawn from too few pixels.
    func longestSide(filling size: CGSize) -> CGFloat {
        let aspect = aspect
        let shown = aspect > size.width / max(size.height, 1)
            ? CGSize(width: size.height * aspect, height: size.height)
            : CGSize(width: size.width, height: size.width / aspect)
        return max(shown.width, shown.height)
    }
}

/// Body of `POST /api/me/coach/photos`: the upload that becomes the coach's next photo, and its pixel size.
nonisolated struct AddCoachPhotoPayload: Encodable, Hashable, Sendable {
    let uploadId: String
    let width: Int
    let height: Int
}

/// Body of `PUT /api/me/coach/photos`: the coach's photos by id, in the order they are to stand.
nonisolated struct CoachPhotoOrderPayload: Encodable, Hashable, Sendable {
    let photoIds: [String]
}
