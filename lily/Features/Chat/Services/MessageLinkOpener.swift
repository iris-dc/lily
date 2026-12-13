import Foundation

/// Where a link tapped in a message leads: the app's own invite link to its join sheet and a coach's share link
/// to that coach's page (the system never hands an app its own universal link back, it would open the browser),
/// any other address to the browser. No line logs the address: an invite link's token is a secret.
struct MessageLinkOpener {
    let inviteLinks: InviteLinkRouter
    /// Where a coach's share link leads; without it such a link goes to the browser like any other address.
    var coachLinks: (any CoachLinkOpening)?
    let logger: any Logging

    /// Whether the app took `url` itself; `false` leaves it to the system.
    func takes(_ url: URL) -> Bool {
        if GroupChatInviteLink(url: url) != nil, inviteLinks.receive(url) { return true }
        if let coachLinks, coachLinks.receive(url) { return true }
        logger.info(.chat, "A link in a message was opened in the browser")
        return false
    }
}
