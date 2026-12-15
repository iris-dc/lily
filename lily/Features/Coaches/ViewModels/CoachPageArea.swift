import Foundation
import Observation

/// Roughly where a coach without a venue works, in words, for a reader of their page: the town the reader's
/// device names the coach's spot with. The wire carries the spot alone, so its name is asked of the device's
/// geocoder: once per page and spot, and not again after a failure, which is quiet (the page then reads as it
/// does without a name). A name found is kept with the session's cached coach, so the next page of the same
/// coach opens with it and asks nothing.
@Observable
final class CoachPageArea {
    /// The name this page was given, with the spot it is of.
    private var named: NamedArea?
    /// The spot this page asked about, whatever came of it.
    @ObservationIgnored private var asked: Coordinate?

    private let geocoder: any GeocodingService
    private let cache: any CoachCache
    private let logger: any Logging

    init(geocoder: any GeocodingService, cache: any CoachCache, logger: any Logging) {
        self.geocoder = geocoder
        self.cache = cache
        self.logger = logger
    }

    /// What the surroundings of the coach's spot are called: as this page was told, else as the cache keeps it;
    /// `nil` for a coach with a venue, whose place has a name, and until one is known.
    func name(for coach: Coach) -> String? {
        guard let spot = coach.areaSpot else { return nil }
        if let named, named.coordinate == spot { return named.name }
        return cache.areaName(of: coach)
    }

    /// Asks what the surroundings of the coach's spot are called, unless the coach has a venue, the name is
    /// known, or this page asked about the spot before. A page that left before the answer has not asked.
    func load(for coach: Coach) async {
        guard let spot = coach.areaSpot, asked != spot, name(for: coach) == nil else { return }
        asked = spot
        do {
            guard let name = try await geocoder.localityName(for: spot)?.nonBlankTrimmed else {
                logger.debug(.location, "The area of coach \(coach.id) has no name on this device")
                return
            }
            named = NamedArea(coordinate: spot, name: name)
            cache.store(areaName: name, of: coach)
            logger.debug(.location, "The area of coach \(coach.id) was named")
        } catch {
            guard !AppError.isCancellation(error) else {
                asked = nil
                return
            }
            logger.warning(.location, "The area of coach \(coach.id) could not be named")
        }
    }
}
