import Foundation

nonisolated extension AppConfig.Coaches {
    /// How long before a session's start both sides are reminded, the backend's `reminders.lead`.
    static let reminderLead: TimeInterval = .hour
}
