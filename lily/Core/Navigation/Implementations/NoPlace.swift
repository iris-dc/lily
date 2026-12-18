import SwiftUI

/// `PlaceKeeping` for a screen that leads nowhere: nothing stands for it, so no answer it waited for opens a
/// screen. What a view model is built with unless it is handed the shell's, so a route wired without its check
/// opens nothing rather than opening unchecked, and says so: a button that does nothing must be found in the
/// log.
struct NoPlace: PlaceKeeping {
    let logger: any Logging

    func stand() -> StandingPlace {
        StandingPlace(userID: nil, shell: 0, tab: .explore, path: NavigationPath(), pane: nil, isUnderProfile: false)
    }

    func isStillCaller(at place: StandingPlace, orDrop what: String) -> Bool {
        logger.warning(.ui, "\(what) dropped: the screen that waited for it was built without its place check")
        return false
    }

    func stillStands(_ place: StandingPlace, orDrop what: String) -> Bool {
        isStillCaller(at: place, orDrop: what)
    }
}
