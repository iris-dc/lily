import Foundation

/// What whoever shows a room is handed about it.
nonisolated enum RoomNews: Hashable, Sendable {
    /// An event off the room's channel, already applied to the room cache.
    case event(RealtimeEnvelope)
    /// The room was just read over REST, by anyone: rows may stand in the cache that no event announced.
    case caughtUp

    /// The channel's event, when that is the news.
    var event: RealtimeEnvelope? {
        if case .event(let envelope) = self { envelope } else { nil }
    }
}
