import Foundation

/// A `CoachFilter` as it is kept between launches, as JSON. Every key may be missing, so a filter kept by an older
/// build still reads; what this build cannot offer is dropped on the way back in.
nonisolated struct PersistedCoachFilter: Codable, Equatable, Sendable {
    let sport: EventType?
    /// `nil` is "anywhere", as on the filter; the key is then absent.
    let maxDistanceMeters: Double?
    let maxPrice: Price?
    let minRating: Double?
    /// Ascending, so equal selections store the same bytes.
    let days: [Int]

    init(_ filter: CoachFilter) {
        sport = filter.sport
        maxDistanceMeters = filter.maxDistanceMeters
        maxPrice = filter.maxPrice
        minRating = filter.minRating
        days = filter.days.sorted()
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sport = try container.decodeIfPresent(EventType.self, forKey: .sport)
        maxDistanceMeters = try container.decodeIfPresent(Double.self, forKey: .maxDistanceMeters)
        maxPrice = try container.decodeIfPresent(Price.self, forKey: .maxPrice)
        minRating = try container.decodeIfPresent(Double.self, forKey: .minRating)
        days = try container.decodeIfPresent([Int].self, forKey: .days) ?? []
    }

    enum CodingKeys: String, CodingKey {
        case sport, maxDistanceMeters, maxPrice, minRating, days
    }

    /// The filter as the list applies it. A sport this build does not know, a rating the slider has no stop for and
    /// a day outside the week (a filter kept by another build) are left out: the sheet could neither show nor clear
    /// them.
    var filter: CoachFilter {
        CoachFilter(sport: sport.flatMap { $0.isUnknown ? nil : $0 },
                    maxDistanceMeters: maxDistanceMeters,
                    maxPrice: maxPrice,
                    minRating: minRating.flatMap { AppConfig.Coaches.Filter.ratingFloors.contains($0) ? $0 : nil },
                    days: Set(days.filter(AppConfig.Coaches.weekdays.contains)))
    }
}
