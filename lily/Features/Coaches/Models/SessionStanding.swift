import Foundation

/// How a booking or a pack stands, as its mark says it: the words, and what the glyph beside them signals.
nonisolated struct SessionStanding: Equatable, Sendable {
    /// What a mark's glyph says.
    enum Signal: Equatable, Sendable {
        /// Agreed and still ahead: the one glyph the accent colours.
        case confirmed
        /// An answer is awaited.
        case waiting
        /// The session took place.
        case finished
        /// It came to nothing: declined, cancelled, or left unanswered past its start.
        case calledOff
        /// Words alone: a status this build cannot name.
        case unnamed
    }

    let text: String
    let signal: Signal
}

nonisolated extension SessionStanding {
    /// How `booking` stands at `now`: what became of one that is over, else its status, judged at that moment,
    /// so a session reads confirmed to its last second and a request expired from its start.
    init(booking: Booking, now: Date) {
        let isOver = booking.isOver(now: now)
        text = isOver ? booking.standing(now: now) : booking.status.displayName
        switch booking.status(now: now) {
        case .pending: signal = .waiting
        case .approved: signal = isOver ? .finished : .confirmed
        case .declined, .cancelled, .expired: signal = .calledOff
        case .unknown: signal = .unnamed
        }
    }

    /// Whose answer something waits for, in the words handed in ("Waiting for Aylin").
    static func waiting(_ text: String) -> SessionStanding {
        SessionStanding(text: text, signal: .waiting)
    }
}
