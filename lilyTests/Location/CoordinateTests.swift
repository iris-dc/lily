import Foundation
import Testing
@testable import lily

struct CoordinateTests {
    @Test func distanceToSelfIsZero() {
        let point = Coordinate(latitude: 52.52, longitude: 13.405)
        #expect(point.distance(to: point) == 0)
    }

    @Test func distanceMatchesKnownValue() {
        // Berlin -> Hamburg, roughly 255 km.
        let berlin = Coordinate(latitude: 52.5200, longitude: 13.4050)
        let hamburg = Coordinate(latitude: 53.5511, longitude: 9.9937)
        let km = berlin.distance(to: hamburg) / 1000
        #expect(km > 250 && km < 260)
    }

    @Test func distanceIsSymmetric() {
        let a = Coordinate(latitude: 0, longitude: 0)
        let b = Coordinate(latitude: 1, longitude: 1)
        #expect(abs(a.distance(to: b) - b.distance(to: a)) < 0.001)
    }

    /// Laurel receives only the printed two-decimal text of `coarse` (and re-rounds that text HALF_UP), so the printed
    /// value is the contract: this side rounds halves away from zero and prints fixed decimals (`"%.2f"`).
    @Test func roundingKeepsTheGivenDecimalsWithHalvesAwayFromZero() {
        #expect(Coordinate(latitude: 52.5449, longitude: -0.1251).rounded(toDecimals: 2)
                == Coordinate(latitude: 52.54, longitude: -0.13))
        #expect(Coordinate(latitude: 0.125, longitude: -0.125).rounded(toDecimals: 2)
                == Coordinate(latitude: 0.13, longitude: -0.13))
        #expect(Coordinate(latitude: 52.5, longitude: 13.4).rounded(toDecimals: 2) == Coordinate(latitude: 52.5, longitude: 13.4))
    }

    /// A spot kept rounded is recognised as the one it was rounded from whichever way a half went: 18.615 is
    /// 18.61 by this device's arithmetic and 18.62 by the backend's, and both lie within the grain of it.
    /// Rounding moves a component half a step at most, so the cell beside either is another spot.
    @Test func aRoundedSpotLiesWithinTheGrainOfTheOneItCameFrom() {
        let sent = Coordinate(latitude: 54.3521, longitude: 18.615)
        #expect(sent.rounded(toDecimals: 2) == Coordinate(latitude: 54.35, longitude: 18.61))
        #expect(Coordinate(latitude: 54.35, longitude: 18.61).isWithinGrain(ofDecimals: 2, from: sent))
        #expect(Coordinate(latitude: 54.35, longitude: 18.62).isWithinGrain(ofDecimals: 2, from: sent))
        #expect(sent.isWithinGrain(ofDecimals: 2, from: sent))
        #expect(!Coordinate(latitude: 54.35, longitude: 18.63).isWithinGrain(ofDecimals: 2, from: sent))
        #expect(!Coordinate(latitude: 54.35, longitude: 18.60).isWithinGrain(ofDecimals: 2, from: sent))
        #expect(!Coordinate(latitude: 54.36, longitude: 18.62).isWithinGrain(ofDecimals: 2, from: sent), "0.0079 of a degree")
        #expect(!Coordinate(latitude: 54.34, longitude: 18.61).isWithinGrain(ofDecimals: 2, from: sent))
    }

    /// Halves on both sides of zero and at every place: each is within the grain of its two neighbours and of
    /// nothing further.
    @Test(arguments: [(0.125, 2), (-0.125, 2), (-33.86785, 4), (179.5, 0)])
    func aHalfLiesWithinTheGrainOfBothItsNeighbours(half: Double, decimals: Int) {
        let step = pow(10.0, -Double(decimals))
        let sent = Coordinate(latitude: half, longitude: half)
        func stored(_ steps: Double) -> Coordinate { Coordinate(latitude: half + steps * step, longitude: half) }

        #expect(stored(0.5).isWithinGrain(ofDecimals: decimals, from: sent))
        #expect(stored(-0.5).isWithinGrain(ofDecimals: decimals, from: sent))
        #expect(!stored(0.6).isWithinGrain(ofDecimals: decimals, from: sent))
        #expect(!stored(-0.6).isWithinGrain(ofDecimals: decimals, from: sent))
    }

    /// The cards' one distance rule: meters from the user's position, and nothing while that is unknown.
    @Test func theDistanceFromAnOriginIsInMetersAndNothingWithoutOne() {
        let berlin = Coordinate(latitude: 52.5200, longitude: 13.4050)
        let hamburg = Coordinate(latitude: 53.5511, longitude: 9.9937)
        #expect(berlin.distance(from: hamburg)?.value == berlin.distance(to: hamburg))
        #expect(berlin.distance(from: hamburg)?.unit == .meters && berlin.distance(from: nil) == nil)
        #expect(EventLocation(name: "Mauerpark", coordinate: berlin).distance(from: hamburg) == berlin.distance(from: hamburg))
    }

    /// What Explore sends and what its staleness check compares must be one rounding.
    @Test func coarseRoundsToThePositionPrecision() {
        let point = Coordinate(latitude: 52.5449, longitude: 13.4051)
        #expect(point.coarse == point.rounded(toDecimals: AppConfig.Events.positionPrecision))
        #expect(point.coarse != point)
    }
}

@MainActor
struct MockLocationServiceTests {
    @Test func returnsConfiguredCoordinate() async {
        #expect(await MockLocationService().currentLocation() == AppConfig.Location.mockCenter)
        #expect(await MockLocationService(coordinate: nil).currentLocation() == nil)
    }
}
