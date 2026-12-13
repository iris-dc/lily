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

    /// A link the app was opened with, as a universal link or by a debug launch's `-open-url`: a group chat's
    /// invite link is its own router's, which is asked first; any other URL is offered to the coach links.
    /// Answers whether either took it.
    @discardableResult
    func receiveLink(_ url: URL) -> Bool {
        inviteLinks.receive(url) || coachLinks.receive(url)
    }
}
