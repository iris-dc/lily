import Foundation

/// What the events map needs from the screen it stands on: the makers behind its panel, the tournaments that stand
/// on the map beside the games, and the screen's one sheet slot for what the panel asks to present (sign-in, the
/// invite sheet).
struct EventsMapHost {
    let dependencies: AppDependencies
    /// The public tournaments taking entries; `nil` in a build without tournaments.
    let tournaments: TournamentListViewModel?
    let present: (ExploreSheet) -> Void
}
