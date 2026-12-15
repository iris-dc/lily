import Foundation

/// A push the backend may send, as Settings' Notifications screen names it; the raw values are Laurel's payload kinds
/// (`AppConfig.Push.Payload`). The inbox keeps its items regardless: a mute silences the banner, never the record.
nonisolated enum NotificationKind: String, CaseIterable, Sendable {
    case eventReminder = "event_reminder"
    case matchReminder = "match_reminder"
    case eventCancelled = "event_cancelled"
    /// Anything that happens to a session but its reminder: asked for, confirmed, declined, cancelled, a request
    /// taken back or left unanswered at its start, a new time proposed, answered or taken back, notes written.
    /// What becomes of a pack of sessions goes out under it too: asked for, approved, declined, taken back,
    /// closed.
    case bookingUpdate = "booking_update"
    /// An hour before a confirmed session, to the coach and to the person who booked.
    case bookingReminder = "booking_reminder"

    /// The kinds Settings offers a switch for: the booking ones only while the coaches feature is on.
    static var offered: [NotificationKind] {
        allCases.filter { !$0.isAboutBookings || AppConfig.FeatureFlags.coaches }
    }

    var isAboutBookings: Bool { self == .bookingUpdate || self == .bookingReminder }

    /// The `kind` the backend's payload and the device row's mutes carry.
    var wireName: String { rawValue }
}
