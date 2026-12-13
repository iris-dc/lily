import Foundation

/// How a send from a screen that is not the room's chat ended.
nonisolated enum MessageSendOutcome: Equatable, Sendable {
    /// The room holds the message: stored by this send, or by an earlier one under the draft's id.
    case sent
    /// The send failed and the failure was reported. The screen that sent paces itself by it: the pause after one
    /// message too many is the screen's to keep.
    case failed(AppError)
    /// Nothing was sent and nothing reported: a cancellation, or a send that never started.
    case dropped

    var isSent: Bool { self == .sent }
}
