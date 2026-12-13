import Foundation

nonisolated extension AppConfig {
    /// The app's own links, the universal links it is opened with: `https://<host>/...`. What follows the host is
    /// each kind of link's own (`InviteLinks`, `CoachLinks`).
    enum AssociatedLinks {
        static let scheme = "https"
        /// The one host a link is honoured on, the associated domain of the app's entitlement.
        static let host = "api.iskra.red"
        /// How long Copy reads "Copied" on a sheet that hands a link out.
        static let copiedDuration: Duration = .seconds(2)
    }
}
