import SwiftUI
import Testing
@testable import lily

/// The ways out of the become-a-coach flow's end through the composition root. With the coach stored the
/// caller stands on the Coaching pane under the end; a link, a tapped notification or a shortcut may land
/// under the flow before the caller leaves it, and each way out still leads where it says.
@MainActor
struct CoachWizardExitTests {
    /// The flow of a caller who just became a coach, standing on its end over the Coaching pane.
    private func makeFinishedFlow() async -> (dependencies: AppDependencies, wizard: CoachWizardModel) {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myCoach.loadIfStale()
        let wizard = dependencies.makeCoachWizardModel()
        wizard.editor.draft.toggle(.tennis)
        wizard.editor.draft.displayName = "Ada Lovelace"
        wizard.editor.draft.headline = "Club coach for adults"
        wizard.editor.draft.put(CoachOffer(name: "Lesson", minutes: 60))
        wizard.editor.draft.venueName = "Tennisplätze Monbijoupark"
        wizard.editor.draft.area.pickSpot(AppConfig.Location.mockCenter)
        await wizard.submit()
        #expect(wizard.isDone && dependencies.navigation.showsCoachesRoot(.coaching), "the premise: led on under the end")
        return (dependencies, wizard)
    }

    /// What lands under the flow while its end stands, as each route leaves the shell.
    private static let landings: [(name: String, land: (AppNavigation) -> Void)] = [
        ("a coach's link", { $0.showCoaches(.find, pushing: CoachDestination(id: MockCoachFixtures.martaID)) }),
        ("a notice of the caller's own booking", { $0.showCoaches(.mySessions) }),
        ("a shortcut to another tab", { $0.selectedTab = .home }),
        ("a notification's page on Chats", { $0.openFromNotification("a game") })
    ]

    @Test func openMyCoachingLandsOnTheCoachingPaneWhateverLandedUnderTheFlow() async {
        for (name, land) in Self.landings {
            let (dependencies, wizard) = await makeFinishedFlow()
            land(dependencies.navigation)
            #expect(!dependencies.navigation.showsCoachesRoot(.coaching), "the premise: \(name) took the tab")

            wizard.finish(.coaching)

            #expect(wizard.isLeaving && dependencies.navigation.showsCoachesRoot(.coaching), "after \(name)")
        }
    }

    @Test func blockSingleDaysLandsOnTheScheduleOverTheCoachingPaneWhateverLandedUnderTheFlow() async {
        for (name, land) in Self.landings {
            let (dependencies, wizard) = await makeFinishedFlow()
            let navigation = dependencies.navigation
            land(navigation)

            wizard.finish(.schedule)

            #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .coaching, "after \(name)")
            #expect(navigation.coachesPath == NavigationPath([CoachingDestination.schedule]), "the schedule alone, after \(name)")
        }
    }

    /// The landing made at the submit still stands: the button leaves onto it as it is, and nothing is shown
    /// anew under the flow as it goes.
    @Test func aLandingThatStillStandsIsLeftAsItIs() async {
        let (dependencies, wizard) = await makeFinishedFlow()
        let navigation = dependencies.navigation
        let (landings, stacks) = (navigation.coachesLanding, navigation.coachesStack)

        wizard.finish(.coaching)

        #expect(navigation.showsCoachesRoot(.coaching), "the pane the submit led to")
        #expect(navigation.coachesLanding == landings && navigation.coachesStack == stacks, "as it stood")
    }
}
