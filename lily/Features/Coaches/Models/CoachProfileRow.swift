import Foundation

/// The profile's row into coaching, for a signed-in caller: the persistent door.
nonisolated enum CoachProfileRow: Hashable, Sendable {
    /// "Coach on iskra", for a caller the backend answered is no coach: starts the become-a-coach flow.
    case become
    /// "My coaching", for a coach: shows the Coaching pane.
    case coaching

    private typealias Copy = AppBranding.Coaches.Door

    var title: String {
        switch self {
        case .become: Copy.title
        case .coaching: Copy.myCoaching
        }
    }

    var subtitle: String {
        switch self {
        case .become: Copy.message
        case .coaching: Copy.myCoachingSubtitle
        }
    }
}

extension CoachProfileStore {
    /// What the profile's row offers a signed-in caller: their pane to a coach, the flow to a caller the backend
    /// answered is none, and nothing while that read is out or failed, since nobody knows then.
    var profileRow: CoachProfileRow? {
        if isCoach { return .coaching }
        return offersBecomingCoach(signedIn: true) ? .become : nil
    }
}
