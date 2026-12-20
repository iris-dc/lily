import Foundation

/// `PlaceKeeping` over the session's identity and the shell's navigation. The caller is judged by who is signed
/// in and by the shell's generation, which every ended session moves: a person who signed out and in again
/// during a wait is the same user in another shell, and the place they asked from went with the first.
final class ShellPlaceKeeper: PlaceKeeping {
    private let identity: any IdentityProvider
    private let navigation: AppNavigation
    private let logger: any Logging

    init(identity: any IdentityProvider, navigation: AppNavigation, logger: any Logging) {
        self.identity = identity
        self.navigation = navigation
        self.logger = logger
    }

    func stand() -> StandingPlace {
        StandingPlace(userID: identity.currentUserID,
                      shell: navigation.shellGeneration,
                      tab: navigation.selectedTab,
                      path: navigation.shownPath,
                      pane: navigation.selectedTab == .coaches ? navigation.coachesSegment : nil,
                      isUnderProfile: navigation.isProfilePresented || navigation.premiumOffer != nil)
    }

    func isStillCaller(at place: StandingPlace, orDrop what: String) -> Bool {
        guard identity.currentUserID == place.userID else {
            logger.debug(.cache, "\(what) for a previous caller dropped")
            return false
        }
        guard navigation.shellGeneration == place.shell else {
            logger.debug(.cache, "\(what) for a session that ended dropped")
            return false
        }
        return true
    }

    func stillStands(_ place: StandingPlace, orDrop what: String) -> Bool {
        guard isStillCaller(at: place, orDrop: what) else { return false }
        guard stand() == place else {
            logger.debug(.ui, "\(what) answered after the caller moved on; not opened")
            return false
        }
        return true
    }
}
