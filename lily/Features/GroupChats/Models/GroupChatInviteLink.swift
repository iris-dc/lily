import Foundation

/// A group chat's invite link as the app was opened with it: `https://<AppConfig.AssociatedLinks.host>/join#<token>`,
/// with or without a query. The token is all that is kept, and it is a secret (whoever holds it may join): it goes
/// into a request body, never into a log line, an error or an identifier.
nonisolated struct GroupChatInviteLink: Hashable, Sendable {
    let token: String

    /// `nil` for anything but the one shape: no link of the app's (`AssociatedLink`: another scheme, host or port,
    /// credentials), another path, or a fragment that is no token. The host, the path and the fragment are read as
    /// written, so a percent-encoded spelling is refused too. A query is let through and never read: the
    /// association file matches the path whatever follows it, so a link something decorated on its way still
    /// reaches the app, and the token is the fragment's alone.
    init?(url: URL) {
        guard let parts = AssociatedLink.parts(of: url),
              parts.percentEncodedPath == AppConfig.InviteLinks.path,
              let token = parts.percentEncodedFragment, Self.isToken(token) else { return nil }
        self.token = token
    }

    /// The link carrying `token`, as the backend spells one: what the mock answers and a preview opens.
    static func url(carrying token: String) -> URL? {
        AssociatedLink.url(path: AppConfig.InviteLinks.path, fragment: token)
    }

    /// Whether `text` is a token and nothing more.
    static func isToken(_ text: String) -> Bool {
        text.matchesWhole(AppConfig.InviteLinks.tokenPattern)
    }
}

/// Prints without the token, so a link interpolated into a log line by mistake discloses nothing.
nonisolated extension GroupChatInviteLink: CustomStringConvertible, CustomDebugStringConvertible {
    var description: String { "GroupChatInviteLink(token: \(AppConfig.InviteLinks.redacted))" }
    var debugDescription: String { description }
}
