import Foundation

/// What a pick-on-map row says, wherever it stands: the way to the map, and whether a spot is set. Until the
/// place really is chosen the title reads as the explicit alternative ("Or set the spot on the map") over "Not
/// set": a proposed spot never counts as a choice. A row that names its spot (a coach's area) says what the
/// chosen spot is called where the others say "Spot set", and once that spot was set on the map its title says
/// so, with the name alone under it and nothing while there is none.
nonisolated struct PlaceMapRowText: Equatable, Sendable {
    let title: String
    /// What stands with the title; `nil` under a title that already says the spot is set.
    let value: String?

    private typealias Copy = AppBranding.Events.Create

    init(placeChosen: Bool, hasSpot: Bool, namesSpot: Bool = false, spotName: String? = nil, isSetOnMap: Bool = false) {
        let isSet = placeChosen && hasSpot
        let saysSetOnMap = namesSpot && isSet && isSetOnMap
        if saysSetOnMap {
            title = Copy.spotSetOnMap
        } else {
            title = placeChosen ? Copy.pickOnMap : Copy.orPickOnMap
        }
        if !isSet {
            value = Copy.spotNotSet
        } else if namesSpot {
            value = spotName ?? (saysSetOnMap ? nil : Copy.spotSet)
        } else {
            value = Copy.spotSet
        }
    }
}
