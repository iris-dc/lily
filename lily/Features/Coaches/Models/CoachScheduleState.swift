import Foundation

/// What the schedule page shows for the chosen offer and week: nothing until the starts answer, the grid, a
/// week without a single start, or why there is nothing.
nonisolated enum CoachScheduleState: Equatable, Sendable {
    case loading
    case grid(WeekGrid)
    /// The coach has no hours for this offer in the week.
    case empty
    case failed

    /// The state without the grid it carries: what a screen's fade is keyed on, so a grid that changes in place
    /// stays the view it was.
    enum Phase: Hashable, Sendable {
        case loading
        case grid
        case empty
        case failed
    }

    var phase: Phase {
        switch self {
        case .loading: .loading
        case .grid: .grid
        case .empty: .empty
        case .failed: .failed
        }
    }
}
