import Foundation

/// How a room stands to the live feed at one moment. A catch-up asks before its first request and after its
/// last: only a room heard under one subscription the whole time has missed nothing in between.
nonisolated enum RoomHearing: Hashable, Sendable {
    /// No subscription is out for the room: nothing published there reaches this device.
    case unheard
    /// A subscription is on its way and the API has not confirmed it: what is published until it does is missed.
    case awaited
    /// Subscribed and confirmed. The id is that subscription's, so two answers are equal only within one
    /// unbroken stretch of listening.
    case heard(UUID)

    var isHeard: Bool {
        if case .heard = self { true } else { false }
    }
}
