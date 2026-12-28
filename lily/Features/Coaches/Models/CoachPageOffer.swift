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

/// What a guest asked for on a coach's page before the sign-in sheet came up, in the log's words.
nonisolated enum CoachGuestAsk: String, Sendable {
    case bookSession = "book a session"
    case message = "message the coach"
    case pack = "get a pack"
}

nonisolated extension Coach {
    /// Whether a session or a pack can be asked of the coach at all: they are listed. A coach who paused
    /// refuses both; one whose account is gone has no profile to read.
    var takesBookings: Bool { listed }
}
