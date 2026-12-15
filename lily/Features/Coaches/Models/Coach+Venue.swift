import Foundation

/// A coach's venue, read off the flat place: every coach has the spot they are found by, and only one who works
/// at a venue has its name.
nonisolated extension Coach {
    /// The venue's name; `nil` for a coach without one, a blank name reading as none.
    var venueName: String? { locationName.nonBlankTrimmed }

    /// The venue as the map and Maps take it; `nil` for a coach without one, whose spot is the centre of an
    /// area and no place to send anybody to.
    var venue: EventLocation? { venueName.map { EventLocation(name: $0, coordinate: coordinate) } }

    /// What a request says of the place before it is sent: the venue, or that the place is to be agreed, in
    /// the words the session keeps once it is asked for.
    var placeLine: String { venueName ?? AppBranding.Coaches.Place.toBeAgreed }

    /// The spot whose surroundings say roughly where a coach without a venue works; `nil` for a coach with a
    /// venue, whose place has a name already.
    var areaSpot: Coordinate? { venueName == nil ? coordinate : nil }

    /// How far the coach is, as a card and the page say it: to a venue as measured; to an area, whose spot is
    /// kept coarse, in whole steps of `AppConfig.Coaches.areaDistanceStepMeters` and never less than one, since
    /// a finer figure would say more than the spot does. `nil` while the user's position is unknown.
    func shownDistance(from origin: Coordinate?) -> Measurement<UnitLength>? {
        guard let measured = distance(from: origin), venueName == nil else { return distance(from: origin) }
        let step = AppConfig.Coaches.areaDistanceStepMeters
        return Measurement(value: max((measured.value / step).rounded(), 1) * step, unit: .meters)
    }
}
