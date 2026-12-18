import Foundation
import Testing
@testable import lily

/// The one rule of the spot a save stores: a venue's as it came, an area's rounded to two decimals of a degree,
/// as the backend keeps it. The mock, the flow's last look and the check of a lost answer go by it, and the
/// distance to an area is said no finer than the spot is kept.
@MainActor
struct CoachStoredSpotTests {
    private static let spot = Coordinate(latitude: 54.3521, longitude: 18.6466)
    private static let coarse = Coordinate(latitude: 54.35, longitude: 18.65)
    private static let center = AppConfig.Location.mockCenter
    /// English words, kilometres and a decimal point, whatever the machine's region.
    private let locale = Locale(identifier: "en_IE")

    /// A draft without a venue, valid, at the demo centre.
    private static func free() -> CoachDraft {
        var draft = CoachDraft.fixture()
        draft.venueName = ""
        return draft
    }

    @Test func aSaveKeepsAVenuesSpotAndRoundsAnAreas() {
        let named = CoachDraft.fixture()
        #expect(AppConfig.Coaches.areaDecimals == 2)
        #expect(named.storedSpot(Self.spot) == Self.spot)
        #expect(Coach.fixture().saving(named, at: Self.spot).coordinate == Self.spot, "the venue's pin, as it came")

        let free = Self.free()
        #expect(free.storedSpot(Self.spot) == Self.coarse)
        #expect(Coach.fixture().saving(free, at: Self.spot).coordinate == Self.coarse, "the centre of an area")
    }

    /// The backend rounds a half up where this device's arithmetic lands just under it: a longitude of 18.615
    /// is 18.61 here and 18.62 there. Either is the draft's spot, stored.
    @Test func aStoredAreaIsRecognisedWithinTheGrainWhicheverWayAHalfWent() {
        let half = Coordinate(latitude: 54.3521, longitude: 18.615)
        var free = Self.free()
        free.area.pickSpot(half)
        let base = Coach.fixture(id: "u-1")
        let here = base.saving(free, at: half)
        let there = base.saving(free, at: Coordinate(latitude: 54.35, longitude: 18.62))
        let elsewhere = base.saving(free, at: Coordinate(latitude: 54.35, longitude: 18.63))

        #expect(here.coordinate == Coordinate(latitude: 54.35, longitude: 18.61), "this device's rounding")
        #expect(there.coordinate == Coordinate(latitude: 54.35, longitude: 18.62), "the backend's")
        #expect(free.matches(here) && free.matches(there), "never judged by equality")
        #expect(!free.matches(elsewhere), "a step and a half away is another area")
        #expect(free.isStored(half, as: half), "a backend that does not round yet stores it as sent")
    }

    /// An area moved by less than a step lands in the cell beside the one stored. The coach as it was is then
    /// not what a save of the draft keeps, or a save whose answer was lost would pass for one that landed.
    @Test func theCellBesideIsAnotherArea() {
        let before = Coordinate(latitude: 54.35, longitude: 18.60)
        let moved = Coordinate(latitude: 54.3562, longitude: 18.6031)
        var free = Self.free()
        free.area.pickSpot(moved)
        let base = Coach.fixture(id: "u-1")

        #expect(free.storedSpot(moved) == Coordinate(latitude: 54.36, longitude: 18.60))
        #expect(free.matches(base.saving(free, at: moved)))
        #expect(!free.matches(base.saving(free, at: before)), "0.0062 of a degree from the spot: the old cell")
        #expect(!free.isStored(moved, as: before) && free.isStored(moved, as: free.storedSpot(moved)))
    }

    /// A venue's spot is the pin: only the very spot is the one that was saved.
    @Test func aStoredVenueIsRecognisedByItsVerySpot() {
        let named = CoachDraft.fixture()
        let base = Coach.fixture(id: "u-1")

        #expect(named.matches(base.saving(named, at: Self.center)))
        #expect(!named.matches(base.saving(named, at: Coordinate(latitude: 52.52, longitude: 13.41))))
        #expect(!named.matches(base.saving(Self.free(), at: Self.center)), "the venue is part of what was saved")
    }

    /// The distance to a venue is said as measured. To an area it is said in whole kilometres and never as less
    /// than one: the spot is the middle of a grid cell about that wide.
    @Test func theDistanceToAnAreaIsNeverSaidFinerThanItsSpotIsKept() throws {
        let origin = Coordinate(latitude: 52.52, longitude: 13.405)
        let near = Coordinate(latitude: 52.523, longitude: 13.405)
        let further = Coordinate(latitude: 52.535, longitude: 13.405)
        let measured = try #require(near.distance(from: origin)?.value)
        #expect(measured > 300 && measured < 400)

        let venue = Coach.fixture(coordinate: near)
        #expect(venue.shownDistance(from: origin)?.value == measured && venue.shownDistance(from: nil) == nil)

        let area = Coach.fixture(venueName: nil, coordinate: near)
        #expect(area.distance(from: origin)?.value == measured, "the filter and the order still go by the spot")
        #expect(area.shownDistance(from: origin)?.value == 1_000 && area.shownDistance(from: nil) == nil)
        #expect(Coach.fixture(venueName: nil, coordinate: origin).shownDistance(from: origin)?.value == 1_000, "never 0 m")
        #expect(Coach.fixture(venueName: nil, coordinate: further).shownDistance(from: origin)?.value == 2_000)

        let text = try #require(area.shownDistance(from: origin)?.roadText(locale: locale))
        #expect(text.hasPrefix("1") && text.hasSuffix("km"), "the formatter's own words: \(text)")
    }
}
