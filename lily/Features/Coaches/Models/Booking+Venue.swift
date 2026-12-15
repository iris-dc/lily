import Foundation

/// A session's venue, read off the booking's snapshot of its coach's place: the spot is always there, the venue's
/// name only where the coach had one at the request.
nonisolated extension Booking {
    /// The venue's name; `nil` for a session whose place the two agree, a blank name reading as none.
    var venueName: String? { locationName.nonBlankTrimmed }

    /// The venue as the map and Maps take it; `nil` without one: the spot alone is the centre of the coach's
    /// area, and no place to send anybody to.
    var venue: EventLocation? { venueName.map { EventLocation(name: $0, coordinate: coordinate) } }

    /// Whether the place is still to be agreed at `now`: the coach named no venue, and the session can still
    /// take place.
    func awaitsPlace(now: Date) -> Bool { venue == nil && !isOver(now: now) }

    /// What a card says of the place at `now`: the venue, or that the place is to be agreed while the session
    /// can still take place; nothing of a session without a venue that is over.
    func placeLine(now: Date) -> String? {
        venueName ?? (awaitsPlace(now: now) ? AppBranding.Coaches.Place.toBeAgreed : nil)
    }
}
