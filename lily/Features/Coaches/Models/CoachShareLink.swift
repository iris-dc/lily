import Foundation

/// The link to a coach's page, `https://<AppConfig.AssociatedLinks.host>/coach/<coachId>`: what a coach hands
/// out, as text or as a QR code, and what opens that page in the app, on that host or on any other of
/// `AppConfig.AssociatedLinks.acceptedHosts`. The page is anyone's to read and the link carries no secret, so
/// the id may be logged.
nonisolated struct CoachShareLink: Hashable, Sendable {
    let coachID: String

    init(coachID: String) {
        self.coachID = coachID
    }

    /// `nil` for anything but the one shape: no link of the app's (`AssociatedLink`: another scheme, host or
    /// port, credentials), or a path that is not `/coach/` and one segment made of an id's characters. The host
    /// and the path are read as written, so a percent-encoded spelling is refused too, and nothing but an id
    /// ever reaches a request path. A query and a fragment are let through and never read: the association file
    /// matches the path whatever follows it, so a link something decorated on its way still opens the page.
    init?(url: URL) {
        let prefix = AppConfig.CoachLinks.pathPrefix
        guard let path = AssociatedLink.parts(of: url)?.percentEncodedPath, path.hasPrefix(prefix) else { return nil }
        let id = String(path.dropFirst(prefix.count))
        guard Self.isCoachID(id) else { return nil }
        coachID = id
    }

    /// The link itself, on the host the app writes its links on; `nil` for an id no link can carry, so the app
    /// never hands out a link it would not open.
    var url: URL? {
        guard Self.isCoachID(coachID) else { return nil }
        return AssociatedLink.url(path: AppConfig.CoachLinks.pathPrefix + coachID)
    }

    /// Whether `text` is an id and nothing more.
    static func isCoachID(_ text: String) -> Bool {
        text.matchesWhole(AppConfig.CoachLinks.coachIDPattern)
    }
}
