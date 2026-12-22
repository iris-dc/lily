import CoreGraphics

/// A coach's photo while a finger carries its tile over the others: which one, and how far from its place.
nonisolated struct PhotoLift: Equatable, Sendable {
    let id: String
    var translation: CGSize = .zero

    /// The photo whose tile is under `point` when the lifted one is let go, other than itself: the place it takes.
    /// `ids` are the photos shown, so a tile that is gone is never a target.
    func target(at point: CGPoint, among ids: [String], frames: [String: CGRect]) -> String? {
        ids.first { $0 != id && frames[$0]?.contains(point) == true }
    }
}
