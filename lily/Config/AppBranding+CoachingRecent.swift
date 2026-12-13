import Foundation

nonisolated extension AppBranding.Coaches.Dashboard {
    /// The Coaching pane's last section: the confirmed sessions that are over.
    static var recentSessions: String { localized("Recent sessions") }
}

nonisolated extension AppBranding.Coaches.ScheduleEditor {
    /// On the coach's own grid: the half hours a new time proposed for a session holds until it is answered.
    static var proposed: String { localized("Proposed time") }
}
