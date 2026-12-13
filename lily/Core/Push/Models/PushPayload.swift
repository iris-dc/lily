import Foundation

/// What a tapped notification asks the app to open; built from the payload's strings alone, so the delegate can hand
/// it to the main actor.
nonisolated enum PushTap: Hashable, Sendable {
    /// A game reminder: the game's detail.
    case event(id: String)
    /// A match reminder: the tournament's detail with that match's sheet up.
    case match(tournamentID: String, matchID: String)
    /// A notice or a reminder about a booking: the Coaching pane for the coach, My sessions for the booker.
    case booking(id: String, role: BookingRole)
    /// A notice about a pack of sessions: the pane the pack stands on, Coaching for its coach, My sessions for
    /// the person who asked.
    case pack(id: String, role: BookingRole)

    /// For log lines: ids only.
    var logName: String {
        switch self {
        case .event(let id): "event \(id)"
        case .match(let tournamentID, let matchID): "match \(matchID) of tournament \(tournamentID)"
        case .booking(let id, let role): "booking \(id) as the \(role.wireName)"
        case .pack(let id, let role): "pack \(id) as the \(role.wireName)"
        }
    }
}

/// Reads the notification payload the backend sends; the one place that knows its keys.
nonisolated enum PushPayload {
    /// The tap a reminder or a notification of the coaches feature asks for, or `nil` for any other payload or
    /// one missing its ids. A pack's notification goes out under the bookings' kind and names its pack where a
    /// booking's names its booking; one that names both is the booking's. Neither asks for anything in a build
    /// without the coaches feature (`coaches`): the pane it leads to is not there.
    static func tap(from userInfo: [AnyHashable: Any], coaches: Bool = AppConfig.FeatureFlags.coaches) -> PushTap? {
        let keys = AppConfig.Push.Payload.self
        switch userInfo[keys.kind] as? String {
        case keys.eventReminder:
            return value(userInfo, keys.eventID).map { .event(id: $0) }
        case keys.matchReminder:
            guard let tournamentID = value(userInfo, keys.tournamentID), let matchID = value(userInfo, keys.matchID) else {
                return nil
            }
            return .match(tournamentID: tournamentID, matchID: matchID)
        case keys.bookingUpdate, keys.bookingReminder:
            guard coaches, let role = value(userInfo, keys.recipientRole).map(BookingRole.init(wireName:)) else { return nil }
            if let bookingID = value(userInfo, keys.bookingID) { return .booking(id: bookingID, role: role) }
            return value(userInfo, keys.packID).map { .pack(id: $0, role: role) }
        default:
            return nil
        }
    }

    private static func value(_ userInfo: [AnyHashable: Any], _ key: String) -> String? {
        guard let value = userInfo[key] as? String, !value.isEmpty else { return nil }
        return value
    }
}
