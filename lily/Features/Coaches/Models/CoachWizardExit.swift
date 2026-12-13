import Foundation

/// How a new coach leaves the end of the become-a-coach flow.
nonisolated enum CoachWizardExit: Hashable, Sendable {
    /// Onto the Coaching pane.
    case coaching
    /// Onto the coach's schedule, over the Coaching pane, where single days are blocked.
    case schedule
}
