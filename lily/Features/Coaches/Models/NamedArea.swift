import Foundation

/// A spot and what the device's geocoder calls its surroundings: an area's name is kept with the spot it was
/// asked about, so it is never read for another one.
nonisolated struct NamedArea: Hashable, Sendable {
    let coordinate: Coordinate
    let name: String
}
