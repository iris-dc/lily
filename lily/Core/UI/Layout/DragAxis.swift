import SwiftUI

/// The way a drag set off. Where two gestures share a surface and each reads one axis (a panel that is pulled up
/// and down and paged sideways), each asks which way the finger went first and keeps to the answer.
nonisolated enum DragAxis: Equatable, Sendable {
    case horizontal
    case vertical

    /// Sideways only where the finger went further sideways than up or down; a tie is the vertical gesture's.
    static func of(_ translation: CGSize) -> DragAxis {
        abs(translation.width) > abs(translation.height) ? .horizontal : .vertical
    }
}

/// Remembers which way one drag set off, for the gestures that share it: asked by both, it gives both the same
/// answer for the drag's whole life, however the finger wanders, and judges the drag's end by it too. Whoever sees
/// every drag on the surface forgets it when the drag is over (`forget()`), so the next one is judged anew.
final class DragAxisLock {
    private var axis: DragAxis?

    func axis(of value: DragGesture.Value) -> DragAxis {
        axis(for: value.translation)
    }

    func axis(for translation: CGSize) -> DragAxis {
        if let axis { return axis }
        let judged = DragAxis.of(translation)
        axis = judged
        return judged
    }

    func forget() {
        axis = nil
    }
}
