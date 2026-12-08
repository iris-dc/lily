import Foundation

/// For previews and tests: nothing is stored.
final class NoOpCoachFilterStore: CoachFilterStore {
    func load() -> CoachFilter? { nil }

    func save(_ filter: CoachFilter) {}

    func clear() {}
}
