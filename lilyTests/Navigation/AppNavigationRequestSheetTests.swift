import Foundation
import SwiftUI
import Testing
@testable import lily

/// The sheet of a session request as the navigation knows it: it yields with the shell's sheets to whatever
/// shows a screen under or beside them, and the landing a request that was sent makes under its own sheet
/// lowers nothing. That landing asks My sessions to show the request, once; no other visit asks anything.
@MainActor
struct AppNavigationRequestSheetTests {
    private let navigation = AppNavigation()
    private let logger = SpyLogger()

    @Test func everyRouteThatLowersTheShellsSheetsLowersTheRequestsSheet() throws {
        var lowered = 0
        navigation.lowersRequestSheets = { lowered += 1 }
        let routes: [(String, () -> Void)] = [
            ("a page on Home", { navigation.openInHome("page") }),
            ("a page on Chats", { navigation.openInChat("page") }),
            ("a notification's page", { navigation.openFromNotification("page") }),
            ("a landing on Coaches", { navigation.showCoaches(.mySessions) }),
            ("a landing on Coaches with a page", { navigation.showCoaches(.mySessions, pushing: "page") }),
            ("a landing on the page that stands", { navigation.showCoaches(.mySessions, pushing: "page") }),
        ]
        for (index, route) in routes.enumerated() {
            route.1()
            #expect(lowered == index + 1, "\(route.0)")
        }

        let router = InviteLinkRouter(navigation: navigation, logger: logger, takesLinks: true)
        router.receive(try #require(GroupChatInviteLink.url(carrying: GroupChatInviteLink.fixtureToken)))
        #expect(lowered == routes.count + 1, "an invite link")
    }

    /// The landing alone: the pane from its root, as any landing there, with every sheet left where it stands.
    @Test func theLandingAloneLowersNothing() {
        var lowered = 0
        navigation.lowersRequestSheets = { lowered += 1 }
        navigation.lowersReviewSheet = { lowered += 1 }
        navigation.pushOnCoaches(CoachDestination(id: "coach-1"))
        navigation.pushOnCoaches("schedule")
        navigation.isProfilePresented = true
        let stack = navigation.coachesStack

        navigation.landOnCoaches(.mySessions)

        #expect(lowered == 0 && navigation.isProfilePresented)
        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .mySessions)
        #expect(navigation.coachesPath.isEmpty && navigation.coachesStack == stack + 1 && navigation.keepsTabBarWhole)

        let withoutCoaches = AppNavigation(tabs: AppTab.shown(coaches: false, chat: true))
        withoutCoaches.landOnCoaches(.mySessions, for: .session(id: "booking-1"))
        #expect(withoutCoaches.selectedTab == .explore && withoutCoaches.coachesLanding == 0, "nothing moves without the tab")
        #expect(withoutCoaches.coachesLandedFor == nil)
    }

    /// The navigation holds the hosts of the tab's sheets, to lower them; they do not hold it back.
    @Test func theNavigationAndTheHostsOfItsSheetsGoAwayTogether() {
        weak var navigation: AppNavigation?
        weak var session: SessionRequestSheetHost?
        weak var pack: PackRequestSheetHost?
        do {
            let made = AppNavigation()
            let hosts = CoachDependencies.makeRequestSheets(over: made, logger: logger)
            (navigation, session, pack) = (made, hosts.0, hosts.1)
            #expect(navigation != nil && session != nil && pack != nil)
        }
        #expect(navigation == nil && session == nil && pack == nil)
    }

    /// A landing made for a request that went through carries it, under the sheet or with none up, until
    /// the pane has shown its card: once.
    @Test func aLandingMadeForARequestAsksThePaneToShowItOnce() {
        navigation.landOnCoaches(.mySessions, for: .session(id: "booking-1"))
        #expect(navigation.coachesLandedFor == .session(id: "booking-1") && navigation.coachesSegment == .mySessions)
        navigation.coachesRequestShown()
        #expect(navigation.coachesLandedFor == nil, "shown, it is not asked for again")

        navigation.showCoaches(.mySessions, for: .pack(id: "pack-1"))
        #expect(navigation.coachesLandedFor == .pack(id: "pack-1"))
    }

    /// Every other way to My sessions asks for nothing and drops what an earlier landing asked: the tab's
    /// own landing, a notice's with its page, the pane chosen by hand, the next caller.
    @Test func anOrdinaryVisitAsksNothing() {
        let visits: [(String, () -> Void)] = [
            ("a landing on the pane", { navigation.showCoaches(.mySessions) }),
            ("the landing alone", { navigation.landOnCoaches(.mySessions) }),
            ("a notice's landing with its page", { navigation.showCoaches(.mySessions, pushing: "page") }),
            ("another pane chosen", { navigation.coachesSegment = .find }),
            ("the session's end", { navigation.sessionDidEnd() }),
        ]
        for (name, visit) in visits {
            #expect(navigation.coachesLandedFor == nil, "nothing is asked before \(name)")
            visit()
            #expect(navigation.coachesLandedFor == nil, "\(name) asks nothing")
            navigation.landOnCoaches(.mySessions, for: .session(id: "booking-1"))
            visit()
            #expect(navigation.coachesLandedFor == nil, "\(name) drops what was asked")
        }
    }
}
