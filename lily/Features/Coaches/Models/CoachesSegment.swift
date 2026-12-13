import Foundation

/// The Coaches root's panes, in the picker's order: one at a time, each carrying its own title. With a single
/// segment on offer the root draws no picker.
nonisolated enum CoachesSegment: Hashable, CaseIterable, Sendable {
    /// Coaches to find, with the search and the filter.
    case find
    /// The caller's own bookings as an agenda; a guest is asked to sign in there.
    case mySessions
    /// The coach's own side: requests to answer, the sessions agreed, and the way to their schedule and profile.
    case coaching

    /// The segments this caller is offered, in declaration order; Find and My sessions are anyone's, Coaching a
    /// coach's.
    static func offered(isCoach: Bool) -> [CoachesSegment] {
        allCases.filter { $0.isOffered(isCoach: isCoach) }
    }

    /// The segment's short name.
    var title: String {
        switch self {
        case .find: AppBranding.Coaches.findSegment
        case .mySessions: AppBranding.Coaches.mySessionsSegment
        case .coaching: AppBranding.Coaches.coachingSegment
        }
    }

    /// The segment's label in the picker: its name, followed by the number of things that wait on the pane for
    /// the caller's answer while there are any ("My sessions · 1", "Coaching · 3").
    func title(waiting: Int) -> String {
        waiting >= 1 ? AppBranding.Coaches.segmentTitle(title, waiting: waiting) : title
    }

    private func isOffered(isCoach: Bool) -> Bool {
        switch self {
        case .find, .mySessions: true
        case .coaching: isCoach
        }
    }
}
