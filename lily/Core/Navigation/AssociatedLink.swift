import Foundation

/// The app's own links (`AppConfig.AssociatedLinks`): what makes a URL one of them, and how one is spelled. What
/// its path and its fragment must hold is each kind of link's own rule (`GroupChatInviteLink`, `CoachShareLink`).
/// A link may carry a secret, so nothing here keeps or logs one.
nonisolated enum AssociatedLink {
    /// The parts of `url` when it stands on the app's own ground: `https` and the associated host, in whatever
    /// letter case, with no port and no credentials. The host is read as written, so a percent-encoded spelling
    /// is refused too. `nil` for anything else; the path, the query and the fragment are left to the caller.
    static func parts(of url: URL) -> URLComponents? {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == AppConfig.AssociatedLinks.scheme,
              parts.encodedHost?.lowercased() == AppConfig.AssociatedLinks.host,
              parts.port == nil, parts.user == nil, parts.password == nil else { return nil }
        return parts
    }

    /// The link at `path` on the app's host, with `fragment` where one is given.
    static func url(path: String, fragment: String? = nil) -> URL? {
        var parts = URLComponents()
        parts.scheme = AppConfig.AssociatedLinks.scheme
        parts.host = AppConfig.AssociatedLinks.host
        parts.path = path
        parts.fragment = fragment
        return parts.url
    }
}
