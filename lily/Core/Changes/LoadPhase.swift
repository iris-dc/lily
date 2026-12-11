import Foundation

/// The state of something read once, without what it carries: what a screen's fades run on (`arrivalFade(on:)`),
/// so content that is read again in place is no new arrival.
nonisolated enum LoadPhase: Hashable, Sendable {
    /// Nothing to draw yet.
    case waiting
    /// It is drawn.
    case arrived
    /// It is no longer there to be had.
    case gone
    /// The read failed with nothing to draw in its place.
    case failed
}
