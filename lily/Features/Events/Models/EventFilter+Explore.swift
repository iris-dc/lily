import Foundation

/// The filter is Explore's, not the games' alone: the tournaments and the groups standing beside them, on the screen
/// and on the map, are narrowed by the criteria they share with a game, the sport and the radius. The rest (how
/// many are in, the time of day, the level, the dates, open spots) is a game's own and hides neither.
nonisolated extension EventFilter {
    func matches(_ tournament: Tournament, from origin: Coordinate?) -> Bool {
        allows(tournament.type) && reaches(tournament.location.coordinate, from: origin)
    }

    /// A group of any sport matches every choice, and one that named no place is never out of reach.
    func matches(_ group: SportGroup, from origin: Coordinate?) -> Bool {
        let allowsSport = group.type.map(allows) ?? true
        let isInReach = group.location.map { reaches($0.coordinate, from: origin) } ?? true
        return allowsSport && isInReach
    }
}
