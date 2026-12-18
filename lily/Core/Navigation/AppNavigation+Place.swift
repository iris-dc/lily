import SwiftUI

/// What the shell shows, as a screen that waits for an answer reads it (`PlaceKeeping`).
extension AppNavigation {
    /// The stack of the tab on screen.
    var shownPath: NavigationPath {
        switch selectedTab {
        case .home: homePath
        case .explore: explorePath
        case .coaches: coachesPath
        case .chat: chatPath
        }
    }

    /// Whether the Coaches root is what the tabs show, with nothing pushed over it: the one answer for every
    /// screen that asks, whatever stands over the tabs.
    var showsCoachesRoot: Bool {
        selectedTab == .coaches && coachesPath.isEmpty
    }

    /// The same, on `segment`.
    func showsCoachesRoot(_ segment: CoachesSegment) -> Bool {
        showsCoachesRoot && coachesSegment == segment
    }

    /// Lands on the Coaches root with `segment` showing unless the tabs show just that already: for a screen
    /// over the tabs that leaves onto a landing it made earlier, which a link or a notice may have taken since.
    /// A landing that still stands is left as it is, so nothing is made anew under the screen that leaves.
    func showCoachesRootUnlessShown(_ segment: CoachesSegment) {
        guard !showsCoachesRoot(segment) else { return }
        showCoaches(segment)
    }
}
