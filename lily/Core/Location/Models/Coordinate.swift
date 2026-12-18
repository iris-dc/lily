import Foundation

/// Framework-free coordinate so models and tests never import CoreLocation.
nonisolated struct Coordinate: Codable, Hashable, Sendable {
    let latitude: Double
    let longitude: Double

    private static let earthRadiusMeters = 6_371_000.0
    /// How far past half a step a rounded component may lie, as a fraction of the step: far above what binary
    /// arithmetic adds to a half, far below anything a map can show.
    private static let grainSlack = 1e-6

    /// Great-circle distance in meters (haversine).
    func distance(to other: Coordinate) -> Double {
        let lat1 = latitude * .pi / 180, lat2 = other.latitude * .pi / 180
        let dLat = lat2 - lat1
        let dLon = (other.longitude - longitude) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * Self.earthRadiusMeters * asin(min(1, sqrt(a)))
    }

    /// Meters from `origin`, or `nil` while the user's position is unknown: the one distance rule every card
    /// shares, whatever stands at the spot.
    func distance(from origin: Coordinate?) -> Measurement<UnitLength>? {
        origin.map { Measurement(value: distance(to: $0), unit: .meters) }
    }

    /// Both components rounded to `decimals` places, halves away from zero, as the backend rounds them.
    func rounded(toDecimals decimals: Int) -> Coordinate {
        let factor = pow(10.0, Double(decimals))
        return Coordinate(latitude: (latitude * factor).rounded() / factor,
                          longitude: (longitude * factor).rounded() / factor)
    }

    /// Whether both components lie within half a step of `decimals` places from `other`'s: how a spot kept
    /// rounded is recognised as the one it was rounded from, whichever way a half went (this device and the
    /// backend part ways on a next decimal of exactly five). Rounding moves a component by half a step at most,
    /// so the neighbouring cell is another spot; the slack is for the arithmetic alone.
    func isWithinGrain(ofDecimals decimals: Int, from other: Coordinate) -> Bool {
        let reach = pow(10.0, -Double(decimals)) * (0.5 + Self.grainSlack)
        return abs(latitude - other.latitude) <= reach && abs(longitude - other.longitude) <= reach
    }

    /// The position as the backend receives it (`AppConfig.Events.positionPrecision`, about a kilometre): what Explore
    /// sends with a request and what its staleness check compares, so the two can never drift apart.
    var coarse: Coordinate { rounded(toDecimals: AppConfig.Events.positionPrecision) }
}
