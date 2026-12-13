import Foundation

/// The other person of a booking, as one side sees them: who a session's page names, links to and writes to.
nonisolated struct SessionCounterpart: Equatable, Sendable {
    let id: String
    /// The name every row shows: the localized "Deleted user" once the account behind it is gone.
    let name: String
    let isDeleted: Bool
}

nonisolated extension Booking {
    /// The coach for the person who booked, and that person for the coach. A side this build cannot name reads
    /// as the booker's, the side everyone has.
    func counterpart(for role: BookingRole) -> SessionCounterpart {
        role == .coach
            ? SessionCounterpart(id: bookerId, name: shownBookerName, isDeleted: isBookerDeleted)
            : SessionCounterpart(id: coachId, name: shownCoachName, isDeleted: isCoachDeleted)
    }

    /// Whether a clock in `zone` shows another time at the session's start than the coach's own: the page then
    /// says whose clock its times are on.
    func startsOnAnotherClock(than zone: TimeZone) -> Bool {
        zone.secondsFromGMT(for: startsAt) != self.zone.secondsFromGMT(for: startsAt)
    }
}
