import Foundation

/// What the system's calendar editor is filled in with for a new event; the user saves or discards it there.
nonisolated struct CalendarDraft: Hashable, Sendable {
    let title: String
    /// The place by name, with its spot for the calendar's map and travel time; both absent where the event
    /// has no place.
    let locationName: String?
    let coordinate: Coordinate?
    let start: Date
    let end: Date
    /// The zone the event is kept in: the place's own, so it reads right on a device elsewhere.
    let timeZone: TimeZone
}
