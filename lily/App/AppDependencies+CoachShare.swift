import Foundation

/// A coach's page passed on and opened by its link: the router of the links the app is opened with, and what the
/// share sheet is made from.
extension AppDependencies {
    /// Where a coach's share link leads. The router keeps no state, so it is made where it is asked for.
    var coachLinks: any CoachLinkOpening { CoachLinkRouter(navigation: navigation, logger: logger) }

    /// What makes a coach's share sheet; the root hands it to the environment for the Coaching pane's chip.
    var coachSharing: CoachSharing { CoachSharing(pasteboard: groups.pasteboard, logger: logger) }

    /// The share sheet's model for `coach`; `nil` for a coach whose page has no link to hand out.
    func makeCoachShareViewModel(for coach: Coach) -> CoachShareViewModel? {
        coachSharing.makeViewModel(for: coach)
    }

    /// A link the app was opened with, as a universal link or by a debug launch's `-open-url`, handed over by
    /// a caller that cannot wait for it: it is opened in a task of its own.
    func receiveLink(_ url: URL) {
        Task { await openLink(url) }
    }

    /// Opens a link once the launch's session check has settled, whichever way. A link can open the app, and
    /// the first frame then stands on the cached session, which that check may yet end or replace: a link
    /// routed before it is swept with the cached session, or left under the tab a restored one starts on. So a
    /// link joins the check, as every load made for a user does, and is routed after it, once: for whoever is
    /// signed in then, or under the landing for whoever comes in. With the check answered nothing is waited
    /// for. A group chat's invite link is its own router's, which is asked first; any other URL is offered to
    /// the coach links. Answers whether either took it.
    @discardableResult
    func openLink(_ url: URL) async -> Bool {
        await sessionController.restore()
        return inviteLinks.receive(url) || coachLinks.receive(url)
    }
}
