import UIKit

/// A picture on its way to the coach's photos, as its tile draws it.
struct PendingCoachPhoto: Identifiable {
    enum State: Equatable {
        /// Being prepared and uploaded, with the share of the bytes sent.
        case uploading(Double)
        /// The upload or the write that adds it failed; the tile offers another try.
        case failed
        /// Uploaded and waiting for the coach to exist: the become-a-coach flow adds it once the coach is stored.
        case ready
    }

    let id: UUID
    var state: State
    /// The picture's small copy once it is prepared; the tile is empty until then.
    var preview: UIImage?
}
