import Foundation

/// Where a coach works, as the place picker fills it (`PlacePickingDraft`): the spot, which is all of it that is
/// stored, the text that found it, and how it came to be there. A coach is found by this spot, so it must be
/// their own choice: a tapped suggestion, a spot set on the map, or the stored coach's. The device's position is
/// only ever proposed. How the spot came to be there also says whether it may pin a venue (`pinsVenue`): an
/// area's spot is a town's centre or a spot the backend keeps coarse, and no place to send anybody to.
nonisolated struct CoachAreaDraft: Hashable, Sendable, PlacePickingDraft {
    /// A stored coach's spot, and whether it was stored as a venue's.
    nonisolated struct StoredSpot: Hashable, Sendable {
        let coordinate: Coordinate
        let hasVenue: Bool
    }

    /// What the search field holds: the name of the suggestion that was picked, or what is typed to find one.
    /// It finds the spot and never reaches the wire, whose `locationName` is the venue's.
    var locationName = ""
    /// The picker's detail line, which a coach's pages do not offer: a venue has its meeting point.
    var locationDetail = ""
    var coordinate: Coordinate?
    /// Whether the spot was set on the map in this draft; a stored coach's spot is told by `stored`.
    var spotPickedOnMap = false
    var suggestedName: String?
    /// The spot the draft began with, for an edit; `nil` for a new coach.
    private(set) var stored: StoredSpot?
    /// Whether the suggestion `suggestedName` stands for is a venue.
    private(set) var suggestionIsVenue = false

    /// No spot yet: a new coach's, before the flow proposes one.
    init() {}

    /// A stored coach's spot, which is their own choice: nothing typed here moves it. It is a venue's spot
    /// only for a coach stored with a venue.
    init(stored coordinate: Coordinate, hasVenue: Bool) {
        self.coordinate = coordinate
        stored = StoredSpot(coordinate: coordinate, hasVenue: hasVenue)
    }

    /// A tapped suggestion is the area, and a venue's spot when the place is one.
    mutating func pick(_ suggestion: PlaceSuggestion) {
        apply(suggestion)
        suggestionIsVenue = suggestion.isVenue
    }

    /// Whether the spot is the coach's own choice: set on the map, taken from a suggestion that still names
    /// the field or whose name was cleared from it, or the stored one as it came. Other words typed after a
    /// suggestion look for another spot, so the one found earlier no longer counts.
    var isChosen: Bool {
        guard coordinate != nil else { return false }
        return placeChosen || (suggestedName != nil && locationName.trimmed.isEmpty) || standsAsStored
    }

    /// Whether the spot was chosen as one a venue can stand at: set on the map in this draft, a tapped venue's,
    /// or stored with a venue. A town or a district from the suggestions and a spot stored without a venue
    /// are an area's alone.
    var pinsVenue: Bool {
        guard coordinate != nil else { return false }
        if spotPickedOnMap { return true }
        if suggestedName != nil { return suggestionIsVenue }
        return standsAsStored && stored?.hasVenue == true
    }

    /// The spot is still the stored coach's: none was set on the map and no suggestion taken since.
    private var standsAsStored: Bool {
        guard let stored else { return false }
        return !spotPickedOnMap && suggestedName == nil && coordinate == stored.coordinate
    }
}
