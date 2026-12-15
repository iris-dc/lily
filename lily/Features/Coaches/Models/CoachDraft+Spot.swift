import Foundation

/// The one rule of the spot a save stores, as the backend keeps it: a venue's spot as it came, since it is the
/// venue's pin; without a venue the spot rounded to `AppConfig.Coaches.areaDecimals`, the centre of an area. The
/// mock's save, the flow's last look and the check of a save whose answer was lost all go by it.
nonisolated extension CoachDraft {
    /// What a save of this draft keeps of `spot`.
    func storedSpot(_ spot: Coordinate) -> Coordinate {
        trimmedVenueName == nil ? spot.rounded(toDecimals: AppConfig.Coaches.areaDecimals) : spot
    }

    /// Whether `stored` is what a save of this draft keeps of `spot`: the very spot with a venue; without one
    /// any spot within the grain of it, never an equal one alone, since this device and the backend round a
    /// half apart.
    func isStored(_ spot: Coordinate, as stored: Coordinate) -> Bool {
        guard trimmedVenueName == nil else { return stored == spot }
        return stored.isWithinGrain(ofDecimals: AppConfig.Coaches.areaDecimals, from: spot)
    }
}
