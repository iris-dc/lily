import Foundation

/// What the events map needs from the screen it stands on: the makers behind its panel, and the screen's one sheet
/// slot for what the panel asks to present (sign-in, the invite sheet).
struct EventsMapHost {
    let dependencies: AppDependencies
    let present: (ExploreSheet) -> Void
}
