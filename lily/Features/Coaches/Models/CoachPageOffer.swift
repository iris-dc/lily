import Foundation

/// What a coach's page offers the caller for one of its two actions, the chat and the booking.
nonisolated enum CoachPageOffer: Equatable, Sendable {
    /// Not offered at all: either action on the caller's own page or a deleted coach's, the booking of a coach who
    /// paused, the chat with the feature switched off.
    case none
    /// Offered to a guest, who is asked to sign in first.
    case signIn
    case open
}

nonisolated extension Coach {
    /// Whether a session or a pack can be asked of the coach at all: they are listed, and their account stands.
    /// A coach who paused or left refuses both.
    var takesBookings: Bool { listed && !isDeleted }
}
