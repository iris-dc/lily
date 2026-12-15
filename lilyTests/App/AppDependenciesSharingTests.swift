import Foundation
import Testing
@testable import lily

/// The composition root's share presenter, which every share control asks for the system's sheet.
@MainActor
struct AppDependenciesSharingTests {
    /// One presenter for the app's lifetime: the root hands it down in the environment, which must not change
    /// from one pass of the root's body to the next.
    @Test func theRootKeepsOneSharePresenter() {
        let dependencies = makeMockDependencies()

        let first = dependencies.sharePresenter as AnyObject
        let second = dependencies.sharePresenter as AnyObject

        #expect(first === second)
    }

    /// A coach's page made by the root says what its bar's share does from the first frame, and its own sheet
    /// hands on the same link under the same name.
    @Test func aPageAndItsSheetShareOneLinkUnderOneName() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await dependencies.myCoach.loadIfStale()
        let own = try #require(dependencies.myCoach.coach)
        let marta = try #require(MockCoachFixtures.coaches(now: .now, callerIsCoach: true)[MockCoachFixtures.martaID])

        let hers = dependencies.makeCoachPageViewModel(for: CoachDestination(coach: marta))
        let mine = dependencies.makeCoachPageViewModel(for: CoachDestination(coach: own))
        let sheet = try #require(dependencies.makeCoachShareViewModel(for: marta))

        #expect(hers.share == .link(sheet.shareRequest) && mine.share == .sheet)
        #expect(sheet.shareRequest.link == CoachShareLink(coachID: marta.id).url)
        #expect(sheet.shareRequest.subject.contains(marta.id))
    }
}
