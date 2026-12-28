import Foundation

/// What one run of a tournament screen's reading task is for: a tournament change made anywhere, or the scene
/// active again. The detail and the entries list pushed over it key their task on it.
nonisolated struct TournamentReadOccasion: Hashable, Sendable {
    let version: Int
    let isActive: Bool
}
