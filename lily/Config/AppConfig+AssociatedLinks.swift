import Foundation

nonisolated extension AppConfig {
    /// The app's own links, the universal links it is opened with: `https://<host>/...`. What follows the host is
    /// each kind of link's own (`InviteLinks`, `CoachLinks`).
    enum AssociatedLinks {
        static let scheme = "https"
        /// The host of every link the app writes: the site's, where a link that did not open the app lands on a
        /// page. Never the API's base URL, which serves requests and is no place to send a person.
        static let host = "iskra.red"
        /// The API's host, on which links are in people's hands too: the app writes none there and opens each one.
        static let formerHost = "api.iskra.red"
        /// The hosts a link is honoured on, the associated domains of the app's entitlement.
        static let acceptedHosts = [host, formerHost]
        /// How long Copy reads "Copied" on a sheet that hands a link out.
        static let copiedDuration: Duration = .seconds(2)
    }
}
