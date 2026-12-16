import SwiftUI

/// The Coaches stack: what a pane of the root pushes over it, and the landings that show a pane from its root,
/// alone or with one page over it.
extension AppNavigation {
    func popCoachesToRoot() {
        coachesPath = NavigationPath()
    }

    /// Pushes `destination` over what the Coaches stack shows: the way a pane of the root opens a page (the
    /// conversation with whoever booked), so the page stands on the path a landing judges the stack by.
    func pushOnCoaches(_ destination: some Hashable) {
        coachesPath.append(destination)
    }

    /// Lands on the Coaches root with `segment` showing, whatever was pushed there; the sheets over the tabs
    /// yield. A landing made for a `request` that went through asks the pane to show its card. Nothing moves in
    /// a build without the tab.
    func showCoaches(_ segment: CoachesSegment, for request: SentRequest? = nil) {
        guard shows(.coaches) else { return }
        lowerShellSheets()
        landOnCoaches(segment, for: request)
    }

    /// The landing alone, with every sheet left where it stands: where a request that was sent takes the user
    /// under its own sheet, which then leaves over the pane. The pane is asked to show the card of `request`,
    /// once; a landing made for none asks for nothing, and drops what an earlier one asked. Nothing moves in a
    /// build without the tab.
    func landOnCoaches(_ segment: CoachesSegment, for request: SentRequest? = nil) {
        guard shows(.coaches) else { return }
        selectedTab = .coaches
        if !coachesPath.isEmpty { coachesStack += 1 }
        popCoachesToRoot()
        coachesSegment = segment
        coachesLanding += 1
        keepsTabBarWhole = true
        coachesLandedFor = request
    }

    /// The pane showed the card of the request its landing was made for: it is not asked again.
    func coachesRequestShown() {
        coachesLandedFor = nil
    }

    /// Lands on the Coaches root with `segment` showing and `destination` the one page over it, whatever was
    /// pushed there: where a notice about a booking and Home's next session take the user, so Back leads to the
    /// pane. The page is recorded: a stack that takes another's place is asked once for the old one's top page,
    /// and while the path is the landing's it builds this page alone (`coachesPagePath`). A page this call left
    /// there, still alone on the path, is shown and not pushed over itself; what such a page opens it pushes on
    /// the path, so a page that is covered is never taken for one that stands. Nothing moves in a build without
    /// the tab.
    func showCoaches(_ segment: CoachesSegment, pushing destination: some Hashable) {
        guard shows(.coaches) else { return }
        guard coachesLanded?.page != AnyHashable(destination) else {
            lowerShellSheets()
            selectedTab = .coaches
            coachesSegment = segment
            return
        }
        showCoaches(segment)
        coachesPath.append(destination)
        coachesLanded = (AnyHashable(destination), coachesPath)
    }

    /// What the Coaches path says to a page its stack is asked for (`StackPage`).
    var coachesPagePath: StackPageRule.Path {
        StackPageRule.Path(holdsPages: !coachesPath.isEmpty, landing: coachesLanded?.page)
    }

    /// The user scrolls the root a landing showed: the bar minimises again as on every root.
    func letTabBarMinimize() {
        if keepsTabBarWhole { keepsTabBarWhole = false }
    }
}
