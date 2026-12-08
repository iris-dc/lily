import Foundation

/// Where Find's filter outlives the process: the last criteria the user set come back on the next launch.
protocol CoachFilterStore {
    /// The stored filter, `nil` when none was saved (or the stored one no longer reads).
    func load() -> CoachFilter?
    func save(_ filter: CoachFilter)
    func clear()
}
