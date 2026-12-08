import Foundation

/// What the schedule page shows for the chosen offer and week: the spinner until the starts answer, the grid, a
/// week without a single start, or why there is nothing.
nonisolated enum CoachScheduleState: Equatable, Sendable {
    case loading
    case grid(WeekGrid)
    /// The coach has no hours for this offer in the week.
    case empty
    case failed
}
