import Foundation
import Testing
@testable import lily

/// The filter's distance and rating sliders: what a position stands for, and where the slider stands for a
/// criterion, by the rules the sheet's two bindings go by.
struct CoachFilterScalesTests {
    private typealias Knobs = AppConfig.Coaches.Filter

    /// Kilometres on the slider, metres in the criterion; the far end is anywhere and lifts it.
    @Test func theFarEndLiftsTheDistance() {
        let farEnd = Knobs.distanceRangeKilometers.upperBound

        #expect(CoachDistanceScale.range == Knobs.distanceRangeKilometers)
        #expect(CoachDistanceScale.meters(at: 5) == 5_000 && CoachDistanceScale.meters(at: farEnd - 1) == (farEnd - 1) * 1_000)
        #expect(CoachDistanceScale.meters(at: farEnd) == nil && CoachDistanceScale.meters(at: farEnd + 1) == nil)
        #expect(CoachDistanceScale.position(of: 5_000) == 5 && CoachDistanceScale.position(of: nil) == farEnd)
        #expect(CoachDistanceScale.position(of: (farEnd + 30) * 1_000) == farEnd, "a limit past the scale stands at its end")
    }

    /// The first stop is any rating; each stop after it is one floor, in order, and back again.
    @Test func everyStopIsAFloorAndTheFirstIsAny() {
        let floors = Knobs.ratingFloors

        #expect(CoachRatingStops.range == 0...Double(floors.count))
        #expect(CoachRatingStops.floor(at: 0) == nil && CoachRatingStops.stop(of: nil) == 0)
        for (index, floor) in floors.enumerated() {
            let stop = Double(index + 1)
            #expect(CoachRatingStops.floor(at: stop) == floor && CoachRatingStops.stop(of: floor) == stop, "stop \(index + 1)")
        }
        #expect(CoachRatingStops.floor(at: 1) == floors.first, "the first floor is reachable")
        #expect(CoachRatingStops.floor(at: Double(floors.count)) == floors.last)
        #expect(CoachRatingStops.floor(at: Double(floors.count + 1)) == nil && CoachRatingStops.stop(of: 4.2) == 0,
                "a stop past the scale and a floor off it are any rating")
        #expect(CoachRatingStops.floor(at: 1.4) == floors.first, "the nearest stop")
        #expect(CoachRatingStops.floor(at: 1.6) == floors[1])
    }
}
