import Foundation

/// Framework-free coordinate so models and tests never import CoreLocation.
nonisolated struct Coordinate: Codable, Hashable, Sendable {
    let latitude: Double
    let longitude: Double

    private static let earthRadiusMeters = 6_371_000.0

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

    /// Whether both components lie less than one step of `decimals` places from `other`'s: how a spot kept
    /// rounded is recognised as the one it was rounded from, whichever way a half went (this device and the
    /// backend part ways on a next decimal of exactly five).
    func isWithinGrain(ofDecimals decimals: Int, from other: Coordinate) -> Bool {
        let grain = pow(10.0, -Double(decimals))
        return abs(latitude - other.latitude) < grain && abs(longitude - other.longitude) < grain
    }

    /// The position as the backend receives it (`AppConfig.Events.positionPrecision`, about a kilometre): what Explore
    /// sends with a request and what its staleness check compares, so the two can never drift apart.
    var coarse: Coordinate { rounded(toDecimals: AppConfig.Events.positionPrecision) }
}
