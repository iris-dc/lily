import Foundation

nonisolated extension BookingRole {
    /// The pane of the Coaches root a notice read from this side lands on: Coaching for the coach's side while
    /// the caller is a coach, the only time that pane is offered; My sessions, the pane everyone has, for the
    /// person who booked, for a side this build cannot name, and for a caller a notice calls a coach who is none.
    func noticePane(callerIsCoach: Bool) -> CoachesSegment {
        self == .coach && callerIsCoach ? .coaching : .mySessions
    }
}
