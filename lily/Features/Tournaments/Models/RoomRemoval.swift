import Foundation

/// One person the organiser took out of a started tournament's chat and may let back (`GET
/// /api/tournaments/{id}/room/removals`, the organiser's alone): who, the name their place in the room carries, and
/// when they went out of it, which is their own leave's moment when the organiser closed the way back afterwards.
nonisolated struct RoomRemoval: Codable, Hashable, Identifiable, Sendable {
    let userId: String
    let displayName: String
    let leftAt: Date

    var id: String { userId }

    /// The row's line under the name: when they went out of the chat.
    func caption(formattingDatesWith format: Date.FormatStyle) -> String {
        AppBranding.Tournaments.Room.removedOn(leftAt.formatted(format))
    }
}

nonisolated extension [RoomRemoval] {
    /// The removals as the backend lists them: the latest first, the same moment by the person's id.
    var latestFirst: [RoomRemoval] {
        sorted { ($1.leftAt, $0.userId) < ($0.leftAt, $1.userId) }
    }
}
