import Foundation

/// The filter's distance slider: kilometres on the slider over a criterion kept in metres. The far end stands for
/// "any distance" and lifts the criterion.
nonisolated enum CoachDistanceScale {
    static var range: ClosedRange<Double> { AppConfig.Coaches.Filter.distanceRangeKilometers }

    /// Where the slider stands for a limit in metres: on it within the range, at the far end for none and for one
    /// past it.
    static func position(of meters: Double?) -> Double {
        meters.map { min($0 / AppConfig.Events.metersPerKilometer, range.upperBound) } ?? range.upperBound
    }

    /// The limit in metres a slider position stands for: none at the far end.
    static func meters(at kilometers: Double) -> Double? {
        kilometers >= range.upperBound ? nil : kilometers * AppConfig.Events.metersPerKilometer
    }
}

/// The filter's rating slider counts stops: "any rating", then one per floor (`AppConfig.Coaches.Filter.ratingFloors`).
nonisolated enum CoachRatingStops {
    private static var floors: [Double] { AppConfig.Coaches.Filter.ratingFloors }

    static var range: ClosedRange<Double> { 0...Double(floors.count) }

    /// The stop a floor stands at; the first, "any rating", for none and for a floor the scale does not hold.
    static func stop(of floor: Double?) -> Double {
        floor.flatMap(floors.firstIndex(of:)).map { Double($0 + 1) } ?? 0
    }

    /// The floor a stop stands for: none at the first.
    static func floor(at stop: Double) -> Double? {
        let index = Int(stop.rounded()) - 1
        return floors.indices.contains(index) ? floors[index] : nil
    }
}
