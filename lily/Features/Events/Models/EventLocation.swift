import Foundation

/// The place of events, groups, tournaments and match schedules: a name at a coordinate, in the backend's
/// `LocationDto` shape (the coordinate nested, never flattened).
nonisolated struct EventLocation: Hashable, Codable, Sendable {
    let name: String
    let coordinate: Coordinate

    /// Meters from `origin`, or `nil` while the user's position is unknown: the spot's own rule
    /// (`Coordinate.distance(from:)`), which the event, group and tournament cards share.
    func distance(from origin: Coordinate?) -> Measurement<UnitLength>? {
        coordinate.distance(from: origin)
    }
}
