import Foundation

/// What the events map needs from the screen it stands on: the makers behind its panel, the tournaments that stand
/// on the map beside the games, the screen's one sheet slot for what the panel asks to present (sign-in, the
/// invite sheet), and the way into the screen's filter.
struct EventsMapHost {
    let dependencies: AppDependencies
    /// The public tournaments taking entries; `nil` in a build without tournaments.
    let tournaments: TournamentListViewModel?
    let present: (ExploreSheet) -> Void
    /// Shows the filter's form, as the toolbar's button does.
    let openFilter: () -> Void
}
