import Foundation

/// The cache of a view model built without one (previews, tests): keeps nothing, so there is nothing to observe.
final class NoOpCoachCache: CoachCache {
    func coach(id: String) -> Coach? { nil }

    func store(_ coach: Coach) {}

    func remove(id: String) {}

    func areaName(of coach: Coach) -> String? { nil }

    func store(areaName name: String, of coach: Coach) {}
}
