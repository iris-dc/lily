import Foundation

/// `CoachLinkOpening` over the shell's navigation. A coach's page is a public read, so the link is honoured for
/// anyone, a guest included, as soon as it is handed over (the root hands over a link the app was opened with
/// once the launch's session check has settled): the shell's sheets go down and the page stands alone over
/// Find, on the Coaches tab, where Back leads to the other coaches. The page reads the coach itself and says so
/// when there is none. Under the landing the page waits on the tab for whoever comes in. A link to the coach whose page
/// already stands there shows it and pushes nothing (`AppNavigation.showCoaches(_:pushing:)`): the system may
/// hand one universal link over both as a URL and as a user activity. In a build without the Coaches tab a
/// link opens nothing. It keeps no state of its own.
struct CoachLinkRouter: CoachLinkOpening {
    let navigation: AppNavigation
    let logger: any Logging

    @discardableResult
    func receive(_ url: URL) -> Bool {
        guard let link = CoachShareLink(url: url) else { return false }
        guard navigation.shows(.coaches) else {
            logger.info(.coaches, "Link to coach \(link.coachID) ignored: coaches are switched off in this build")
            return false
        }
        navigation.showCoaches(.find, pushing: CoachDestination(id: link.coachID))
        logger.info(.coaches, "Link to coach \(link.coachID) opened their page")
        return true
    }
}
