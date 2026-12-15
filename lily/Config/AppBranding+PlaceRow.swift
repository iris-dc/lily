import Foundation

nonisolated extension AppBranding.Events.Create {
    /// A pick-on-map row's title once its spot was set on the map, on a row that names the spot under it: the
    /// row then says what happened where it reads "Set the spot on the map" before.
    static var spotSetOnMap: String { localized("Spot set on the map") }
}
