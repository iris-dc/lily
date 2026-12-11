import Foundation

/// Which coaches Find shows out of the ones it loaded. The sport is also what the list is asked for (the backend's
/// `type`); everything else is judged on the device. The default hides nobody.
nonisolated struct CoachFilter: Hashable, Sendable {
    /// One sport, or `nil` for any; a coach of several matches by any of theirs.
    var sport: EventType?
    /// Radius around the user's position; `nil` means anywhere.
    var maxDistanceMeters: Double?
    /// What the cheapest session may cost at most, in the currency it was set in; `nil` means any price.
    var maxPrice: Price?
    /// The lowest average the coach may have; `nil` means any, a coach nobody reviewed included.
    var minRating: Double?
    /// ISO weekdays (Monday 1); the coach must have general hours on one of them. Empty means any day.
    var days: Set<Int> = []

    var isActive: Bool { self != CoachFilter() }

    /// How many criteria are set: what the filter button counts.
    var activeCount: Int {
        [sport != nil, maxDistanceMeters != nil, maxPrice != nil, minRating != nil, !days.isEmpty].filter { $0 }.count
    }

    /// `origin` is the reference point for the distance criterion. Without one (location denied or not yet known)
    /// distance cannot be judged, so that criterion is skipped rather than hiding every coach.
    func matches(_ coach: Coach, from origin: Coordinate?) -> Bool {
        matchesSport(coach) && matchesDistance(coach, from: origin) && matchesPrice(coach) && matchesRating(coach)
            && matchesDays(coach)
    }

    /// Adds the weekday to the selection, or removes it when it is already selected.
    mutating func toggle(day: Int) {
        if days.remove(day) == nil { days.insert(day) }
    }

    mutating func clear() { self = CoachFilter() }

    /// The filter without a price cap set in another currency than `currencyCode`, the user's: nothing is ever
    /// converted, so such a cap could neither be shown on the slider nor moved.
    func judged(in currencyCode: String) -> CoachFilter {
        guard let maxPrice, maxPrice.currencyCode != currencyCode else { return self }
        var copy = self
        copy.maxPrice = nil
        return copy
    }

    private func matchesSport(_ coach: Coach) -> Bool {
        sport.map(coach.types.contains) ?? true
    }

    private func matchesDistance(_ coach: Coach, from origin: Coordinate?) -> Bool {
        guard let maxDistanceMeters, let origin else { return true }
        return coach.coordinate.distance(to: origin) <= maxDistanceMeters
    }

    /// A free offer always passes a cap; a priced one passes only in the cap's currency and at or under it. Nothing
    /// is converted, so a coach priced in another currency stays out while a cap is set rather than being misjudged.
    private func matchesPrice(_ coach: Coach) -> Bool {
        guard let maxPrice else { return true }
        return coach.offers.contains { offer in
            guard let price = offer.price, !price.isFree else { return true }
            return price.currencyCode == maxPrice.currencyCode && price.amount <= maxPrice.amount
        }
    }

    private func matchesRating(_ coach: Coach) -> Bool {
        guard let minRating else { return true }
        return (coach.rating.average ?? 0) >= minRating
    }

    private func matchesDays(_ coach: Coach) -> Bool {
        days.isEmpty || !days.isDisjoint(with: coach.availableDays)
    }
}
