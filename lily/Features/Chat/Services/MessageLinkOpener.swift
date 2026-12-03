import Foundation

/// Where a link tapped in a message leads: the app's own invite link to its join sheet (the system never hands an
/// app its own universal link back, it would open the browser), any other address to the browser. No line logs the
/// address: an invite link's token is a secret.
struct MessageLinkOpener {
    let inviteLinks: InviteLinkRouter
    let logger: any Logging

    /// Whether the app took `url` itself; `false` leaves it to the system.
    func takes(_ url: URL) -> Bool {
        if GroupChatInviteLink(url: url) != nil, inviteLinks.receive(url) { return true }
        logger.info(.chat, "A link in a message was opened in the browser")
        return false
    }
}
