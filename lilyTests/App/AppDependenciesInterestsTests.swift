import Foundation
import Testing
@testable import lily

/// The interests wiring; the main suite is at its type-body limit.
@MainActor
struct AppDependenciesInterestsTests {
    /// The mock root with an account that just registered on the landing, as the sign-up form does it.
    private func makeRegisteredMockDependencies(extraArguments: [String] = []) async -> AppDependencies {
        let dependencies = makeMockDependencies(extraArguments: extraArguments)
        await dependencies.sessionController.signUp(email: "jane@example.com", password: "long-enough")
        return dependencies
    }

    /// A mock run asks nothing unless `-mock-interests` leaves the new account's answer open, as the backend does.
    @Test func mockInterestsLeavesTheMockProfileUnansweredSoThePageIsDue() async {
        let quiet = await makeRegisteredMockDependencies()
        await quiet.interestsPrompt.refresh()
        #expect(!quiet.interestsPrompt.isDue && quiet.profile.interests?.isEmpty == true)

        let asking = await makeRegisteredMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockInterests])
        await asking.interestsPrompt.refresh()
        #expect(asking.interestsPrompt.isDue && asking.profile.interests == nil)
    }

    /// An account that existed is never asked, whatever its profile says: the session controller tells the prompt a
    /// sign-in from a registration.
    @Test func anAccountThatSignsInIsNotAsked() async {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockInterests])
        await dependencies.interestsPrompt.refresh()

        #expect(!dependencies.interestsPrompt.coversShell)
    }

    /// The backend orders events, groups and tournaments by the interests, so a saved choice makes all three reload.
    @Test func aSavedChoiceMakesTheThreeKindsOfListsReload() async {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockInterests])
        let before = [dependencies.eventChanges.version, dependencies.groupChanges.version,
                      dependencies.tournamentChanges.version]
        let viewModel = dependencies.makeInterestsViewModel()
        viewModel.toggle(.padel)

        await viewModel.submit()

        let after = [dependencies.eventChanges.version, dependencies.groupChanges.version,
                     dependencies.tournamentChanges.version]
        #expect(after == before.map { $0 + 1 } && dependencies.profile.interests == [.padel])
    }

    /// A sign-out takes the page away with the session it was asking.
    @Test func thePromptIsASessionObserver() async {
        let dependencies = await makeRegisteredMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockInterests])
        await dependencies.interestsPrompt.refresh()
        #expect(dependencies.interestsPrompt.isDue)

        await dependencies.sessionController.signOut()

        #expect(!dependencies.interestsPrompt.isDue)
    }
}
