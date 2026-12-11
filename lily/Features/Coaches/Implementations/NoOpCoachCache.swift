import Foundation

/// The cache of a view model built without one (previews, tests): keeps nothing, so there is nothing to observe.
final class NoOpCoachCache: CoachCache {
    func coach(id: String) -> Coach? { nil }

    func store(_ coach: Coach) {}

    func remove(id: String) {}
}
