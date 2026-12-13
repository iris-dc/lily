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

    /// Lands on the Coaches root with `segment` showing, whatever was pushed there: where a request just sent
    /// takes the user. Nothing moves in a build without the tab.
    func showCoaches(_ segment: CoachesSegment) {
        guard shows(.coaches) else { return }
        lowerShellSheets()
        selectedTab = .coaches
        if !coachesPath.isEmpty { coachesStack += 1 }
        popCoachesToRoot()
        coachesSegment = segment
        coachesLanding += 1
        keepsTabBarWhole = true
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
