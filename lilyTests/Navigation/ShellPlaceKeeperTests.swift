import SwiftUI
import Testing
@testable import lily

/// The check around a wait whose answer opens a screen: the answer is for the caller who asked, in the session
/// they asked in, and on the place they asked from.
@MainActor
struct ShellPlaceKeeperTests {
    private let navigation = AppNavigation()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()

    private var places: ShellPlaceKeeper {
        ShellPlaceKeeper(identity: identity, navigation: navigation, logger: logger)
    }

    private func dropped(_ fragment: String) -> Int {
        logger.count(in: .cache, at: .debug, mentioning: "The answer", fragment)
    }

    private func movedOn() -> Int {
        logger.count(in: .ui, at: .debug, mentioning: "The answer", "after the caller moved on")
    }

    @Test func aPlaceStandsWhileNothingMoved() {
        navigation.showCoaches(.mySessions)
        let asked = places.stand()

        #expect(asked.userID == TestFixtures.user.id && asked.tab == .coaches && asked.pane == .mySessions)
        #expect(places.stillStands(asked, orDrop: "The answer") && places.isStillCaller(at: asked, orDrop: "The answer"))
        #expect(logger.messages(in: .cache).isEmpty && logger.messages(in: .ui).isEmpty, "nothing is dropped, nothing said")
    }

    /// A sign-out, and whoever signs in next, are not the caller who asked.
    @Test func anotherCallerIsNotTheOneWhoAsked() {
        let asked = places.stand()

        identity.currentUserID = nil
        #expect(!places.isStillCaller(at: asked, orDrop: "The answer") && !places.stillStands(asked, orDrop: "The answer"))
        identity.currentUserID = "u-next"
        #expect(!places.stillStands(asked, orDrop: "The answer"))
        #expect(dropped("previous caller dropped") == 3 && movedOn() == 0)

        let guest = ShellPlaceKeeper(identity: FakeIdentityProvider(), navigation: navigation, logger: logger)
        let askedAsGuest = guest.stand()
        #expect(askedAsGuest.userID == nil && guest.stillStands(askedAsGuest, orDrop: "A guest's"))
        #expect(!places.stillStands(askedAsGuest, orDrop: "The answer"), "a guest's answer is not for who signed in since")
    }

    /// The same person signed out and in again: the same user in another shell, whose screens went with the
    /// session that ended.
    @Test func theSamePersonInANewSessionIsNotTheCallerWhoAsked() {
        navigation.showCoaches(.mySessions)
        let asked = places.stand()

        navigation.sessionDidEnd()
        navigation.showCoaches(.mySessions)

        #expect(places.stand().tab == asked.tab && places.stand().path == asked.path, "the premise: the same place by value")
        #expect(!places.isStillCaller(at: asked, orDrop: "The answer") && !places.stillStands(asked, orDrop: "The answer"))
        #expect(dropped("session that ended dropped") == 2 && dropped("previous caller") == 0)
    }

    /// The Premium offer covers the tabs as the profile sheet does: an answer asked for under it opens nothing
    /// that would pull the offer down.
    @Test func aPlaceCoveredByThePremiumOfferNoLongerStands() async {
        navigation.selectedTab = .home
        let asked = places.stand()

        await navigation.offerPremium(.milestone)

        #expect(!places.stillStands(asked, orDrop: "The answer"))
        #expect(places.isStillCaller(at: asked, orDrop: "The answer"))
    }

    /// Everything the caller can leave a place by: another tab, a page pushed on the stack or popped off it,
    /// another pane of the Coaches root, the profile sheet raised over the tabs.
    @Test func aPlaceTheCallerLeftNoLongerStands() {
        navigation.showCoaches(.coaching, pushing: SessionDestination(bookingID: "b1", role: .coach))
        let asked = places.stand()
        let leaves: [(String, (AppNavigation) -> Void)] = [
            ("another tab", { $0.selectedTab = .home }),
            ("a page over it", { $0.pushOnCoaches(CoachingDestination.schedule) }),
            ("back", { $0.popCoachesToRoot() }),
            ("another pane", { $0.coachesSegment = .find }),
            ("the profile", { $0.isProfilePresented = true }),
            ("a landing", { $0.showCoaches(.mySessions) })
        ]

        for (name, leave) in leaves {
            let moved = AppNavigation()
            moved.showCoaches(.coaching, pushing: SessionDestination(bookingID: "b1", role: .coach))
            let keeper = ShellPlaceKeeper(identity: identity, navigation: moved, logger: logger)
            #expect(keeper.stillStands(asked, orDrop: "The answer"), "the premise: the same place (\(name))")
            leave(moved)
            #expect(!keeper.stillStands(asked, orDrop: "The answer"), "left by \(name)")
            #expect(keeper.isStillCaller(at: asked, orDrop: "The answer"), "which a landing does not ask (\(name))")
        }
        #expect(movedOn() == leaves.count && logger.messages(in: .cache).isEmpty)
    }

    /// Only the stack on screen is the place: a page pushed on a tab the caller is not looking at moves nothing,
    /// and a place left and come back to stands again.
    @Test func theStackThatIsNotOnScreenSaysNothing() {
        navigation.selectedTab = .home
        let asked = places.stand()

        navigation.pushOnCoaches(CoachingDestination.schedule)
        navigation.chatPath.append("room")
        #expect(places.stillStands(asked, orDrop: "The answer"))

        navigation.selectedTab = .coaches
        #expect(!places.stillStands(asked, orDrop: "The answer"))
        navigation.selectedTab = .home
        #expect(places.stillStands(asked, orDrop: "The answer"), "back where they asked")
    }

    /// A view model built without its routes leads nowhere: nothing stands for it, and each answer it drops
    /// is in the log, where a button that does nothing is looked for.
    @Test func whatLeadsNowhereHoldsNoPlaceAndSaysSo() {
        let logger = SpyLogger()
        let nowhere = NoPlace(logger: logger)
        let asked = nowhere.stand()

        #expect(!nowhere.stillStands(asked, orDrop: "The answer") && !nowhere.isStillCaller(at: asked, orDrop: "The answer"))
        #expect(logger.count(in: .ui, at: .warning) == 2)
        #expect(logger.hasLine(in: .ui, at: .warning, mentioning: "The answer", "without its place check"))
    }

    /// The pane of the Coaches root is part of the place only for a caller who stands on that tab: under any
    /// other tab the root may change pane by itself (the own-coach read answering "no coach"), which moves
    /// nothing the caller looks at.
    @Test func thePaneOfTheCoachesRootCountsOnlyOnItsTab() {
        navigation.selectedTab = .home
        let asked = places.stand()
        #expect(asked.pane == nil)

        navigation.coachesSegment = .coaching
        #expect(places.stillStands(asked, orDrop: "The answer"), "the root changed pane under another tab")
    }
}
