import Foundation

/// The app's own links (`AppConfig.AssociatedLinks`): what makes a URL one of them, and how one is spelled. What
/// its path and its fragment must hold is each kind of link's own rule (`GroupChatInviteLink`, `CoachShareLink`).
/// A link may carry a secret, so nothing here keeps or logs one.
nonisolated enum AssociatedLink {
    /// The parts of `url` when it stands on the app's own ground: `https` and one of the associated hosts
    /// (`acceptedHosts`: the one the app writes on, and the one whose links it still opens), in whatever letter
    /// case, with no port and no credentials. The host is read as written and compared whole, so a
    /// percent-encoded spelling, a subdomain and a look-alike are refused too. `nil` for anything else; the path,
    /// the query and the fragment are left to the caller, and are the same on every host.
    static func parts(of url: URL) -> URLComponents? {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == AppConfig.AssociatedLinks.scheme,
              let host = parts.encodedHost?.lowercased(), AppConfig.AssociatedLinks.acceptedHosts.contains(host),
              parts.port == nil, parts.user == nil, parts.password == nil else { return nil }
        return parts
    }

    /// The link at `path` on the host the app writes its links on, with `fragment` where one is given.
    static func url(path: String, fragment: String? = nil) -> URL? {
        var parts = URLComponents()
        parts.scheme = AppConfig.AssociatedLinks.scheme
        parts.host = AppConfig.AssociatedLinks.host
        parts.path = path
        parts.fragment = fragment
        return parts.url
    }
}
