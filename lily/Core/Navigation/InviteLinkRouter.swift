import Foundation
import Observation

/// The group chat invite link the app was opened with, kept until its sheet is done with it. A link arrives as a
/// universal link (or, in a debug build, with `-open-url`) at any moment and for anyone: a signed-in caller gets the
/// join sheet, anyone else the sign-in sheet first, with the link kept for whoever then signs in. A second link
/// replaces the first, and nothing joins here: the join sheet asks. The root presents both sheets from this state.
/// The link's token is a secret, so no line here logs a URL.
@Observable
final class InviteLinkRouter: SessionObserver {
    /// A link waiting for its sheet. `id` counts the links kept, so another link is a new presentation and the token
    /// never stands in as an identity.
    nonisolated struct Pending: Identifiable, Hashable, Sendable {
        let id: Int
        let link: GroupChatInviteLink
    }

    private(set) var pending: Pending?
    private var received = 0
    private let navigation: AppNavigation
    private let logger: any Logging
    /// A group chat needs the groups and the chat: with either switched off there is no screen to join into.
    private let takesLinks: Bool

    init(navigation: AppNavigation,
         logger: any Logging,
         takesLinks: Bool = AppConfig.FeatureFlags.groups && AppConfig.FeatureFlags.chat) {
        self.navigation = navigation
        self.logger = logger
        self.takesLinks = takesLinks
    }

    /// Keeps the link when `url` is one, and answers whether it was kept; any other URL is ignored, and so is a link
    /// in a build without group chats. The profile sheet's flag is cleared: the root's sheet takes the place of a
    /// sheet a screen under it has up. The link that is already waiting keeps its presentation: the system may hand
    /// one universal link over both as a URL and as a user activity.
    @discardableResult
    func receive(_ url: URL) -> Bool {
        guard let link = GroupChatInviteLink(url: url) else {
            logger.debug(.groups, "Ignored a URL that is no invite link")
            return false
        }
        guard takesLinks else {
            logger.info(.groups, "Invite link ignored: group chats are switched off in this build")
            return false
        }
        guard pending?.link != link else {
            logger.debug(.groups, "Invite link received again; its sheet stands")
            return true
        }
        received += 1
        pending = Pending(id: received, link: link)
        navigation.isProfilePresented = false
        logger.info(.groups, "Invite link received (\(received) this run)")
        return true
    }

    /// Whether the sign-in sheet stands in for the join sheet: a link is waiting and nobody is signed in.
    func needsSignIn(in state: SessionState) -> Bool {
        pending != nil && !state.isSignedIn
    }

    /// The link the join sheet is up for: the waiting one, once someone is signed in.
    func joinable(in state: SessionState) -> Pending? {
        state.isSignedIn ? pending : nil
    }

    /// The sign-in sheet went away. Closed without a sign-in, the link goes with it; closed by one, the link stays
    /// for the join sheet that follows.
    func signInDismissed(in state: SessionState) {
        guard !state.isSignedIn, pending != nil else { return }
        logger.info(.groups, "Invite link dropped: the sign-in was closed")
        drop()
    }

    /// The join sheet is done with the link: joined, closed, or found dead.
    func drop() {
        pending = nil
    }

    func sessionDidEnd() {
        drop()
    }
}
