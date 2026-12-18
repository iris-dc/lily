import Foundation

extension AppDependencies {
    /// The check around a wait whose answer opens a screen, the one every such screen is handed: who asked and
    /// what they were looking at, over the session's identity and the shell's navigation.
    var places: any PlaceKeeping {
        Self.makePlaces(identity: identity, navigation: navigation, logger: logger)
    }

    /// The one place that builds it, also for what is wired before the composition root stands (the push
    /// openers, the notices about a booking).
    static func makePlaces(identity: any IdentityProvider,
                           navigation: AppNavigation,
                           logger: any Logging) -> any PlaceKeeping {
        ShellPlaceKeeper(identity: identity, navigation: navigation, logger: logger)
    }
}
