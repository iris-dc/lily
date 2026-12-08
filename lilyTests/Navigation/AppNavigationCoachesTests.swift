import Foundation
import SwiftUI
import Testing
@testable import lily

/// The Coaches stack and the shell's two sheets: what a pane opens stands on the path a landing judges the stack
/// by, and whatever shows a screen under or beside the shell's sheets lowers the review as it lowers the profile.
@MainActor
struct AppNavigationCoachesTests {
    private let navigation = AppNavigation()
    private let logger = SpyLogger()

    /// The Coaching pane is the stack's root: its chat must be on the path, or a landing takes the root for the
    /// top and keeps a stack whose chat still hides the tab bar.
    @Test func aPageOpenedByAPaneStandsOnThePathSoALandingStartsANewStack() {
        navigation.showCoaches(.coaching)
        let stack = navigation.coachesStack

        navigation.pushOnCoaches(ChatDestination(group: .fixture()))
        #expect(navigation.coachesPath.count == 1)
        navigation.showCoaches(.coaching)

        #expect(navigation.coachesPath.isEmpty && navigation.coachesStack == stack + 1)
        #expect(navigation.coachesSegment == .coaching && navigation.keepsTabBarWhole)
    }

    /// The pane's chat circle goes through the composition root onto the path.
    @Test func theCoachingPanesChatIsPushedOnThePath() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let pane = dependencies.makeCoachingDashboardViewModel()
        await pane.loadIfStale()
        let request = try #require(pane.agenda.requests.first)

        await pane.openChat(with: request)
        #expect(dependencies.navigation.coachesPath.count == 1)
        await dependencies.bookingNotices.open(for: .coach, bookingID: request.id, from: "the conversation")

        #expect(dependencies.navigation.coachesPath.isEmpty && dependencies.navigation.coachesStack == 1)
        #expect(dependencies.navigation.coachesSegment == .coaching)
    }

    @Test func everyRouteThatLowersTheProfileSheetLowersTheReview() throws {
        var lowered = 0
        navigation.lowersReviewSheet = { lowered += 1 }
        let routes: [(String, () -> Void)] = [
            ("a page on Home", { navigation.openInHome("page") }),
            ("a page on Chats", { navigation.openInChat("page") }),
            ("a chat", { navigation.open(chat: .fixture()) }),
            ("the inbox", { navigation.openInbox() }),
            ("a notification's page", { navigation.openFromNotification("page") }),
            ("a landing on Coaches", { navigation.showCoaches(.mySessions) }),
        ]
        for (index, route) in routes.enumerated() {
            navigation.isProfilePresented = true
            route.1()
            #expect(lowered == index + 1 && !navigation.isProfilePresented, "\(route.0)")
        }

        let router = InviteLinkRouter(navigation: navigation, logger: logger, takesLinks: true)
        navigation.isProfilePresented = true
        router.receive(try #require(GroupChatInviteLink.url(carrying: GroupChatInviteLink.fixtureToken)))
        #expect(lowered == routes.count + 1 && !navigation.isProfilePresented, "an invite link")
    }

    /// Through the composition root: a review that is up goes down when a notification's page is shown, and the
    /// session stays asked about.
    @Test func aReviewThatIsUpGoesDownForAScreenShownUnderIt() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let session = try #require(dependencies.myBookings.bookings.first { $0.canReview })
        dependencies.reviewPrompt.open(session)
        #expect(dependencies.reviewPrompt.presented == session)

        dependencies.navigation.openFromNotification("a game")

        #expect(dependencies.reviewPrompt.presented == nil)
    }
}
