import Foundation
import Testing
@testable import lily

/// What a pick-on-map row says: the invitation and "Not set" until a place is chosen, then that a spot is set,
/// or, on a row that names its spot, what the spot is called, under a title that says so once the spot was set
/// on the map.
struct PlaceMapRowTextTests {
    private typealias Copy = AppBranding.Events.Create

    @Test func aRowThatNamesNoSpotSaysWhetherOneIsSet() {
        let none = PlaceMapRowText(placeChosen: false, hasSpot: false)
        let proposed = PlaceMapRowText(placeChosen: false, hasSpot: true)
        let chosen = PlaceMapRowText(placeChosen: true, hasSpot: true)

        #expect(none.title == Copy.orPickOnMap && none.value == Copy.spotNotSet && proposed == none)
        #expect(chosen.title == Copy.pickOnMap && chosen.value == Copy.spotSet)
        #expect(PlaceMapRowText(placeChosen: true, hasSpot: true, spotName: "Berlin", isSetOnMap: true) == chosen,
                "a row that names nothing says nothing more")
    }

    @Test func aRowThatNamesItsSpotSaysWhatItIsCalled() {
        let named = PlaceMapRowText(placeChosen: true, hasSpot: true, namesSpot: true, spotName: "Berlin")
        let unnamed = PlaceMapRowText(placeChosen: true, hasSpot: true, namesSpot: true)
        let proposed = PlaceMapRowText(placeChosen: false, hasSpot: true, namesSpot: true, spotName: "Berlin", isSetOnMap: true)

        #expect(named.title == Copy.pickOnMap && named.value == "Berlin")
        #expect(unnamed.title == Copy.pickOnMap && unnamed.value == Copy.spotSet, "set, though nobody names it")
        #expect(proposed.title == Copy.orPickOnMap && proposed.value == Copy.spotNotSet, "a proposal is no choice")
    }

    /// The row says that the spot was set on the map once it was, where it read as the invitation before.
    @Test func aSpotSetOnTheMapIsSaidInTheTitle() {
        let named = PlaceMapRowText(placeChosen: true, hasSpot: true, namesSpot: true, spotName: "Berlin", isSetOnMap: true)
        let unnamed = PlaceMapRowText(placeChosen: true, hasSpot: true, namesSpot: true, isSetOnMap: true)

        #expect(named.title == Copy.spotSetOnMap && named.value == "Berlin")
        #expect(unnamed.title == Copy.spotSetOnMap && unnamed.value == nil, "the title says it; nothing is said twice")
        #expect(Copy.spotSetOnMap != Copy.pickOnMap && Copy.spotSetOnMap.contains("on the map"))
    }
}
