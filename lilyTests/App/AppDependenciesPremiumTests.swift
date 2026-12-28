import Foundation
import Testing
@testable import lily

/// Premium's wiring per launch argument, and the mock pair end to end through the root's own store.
@MainActor
struct AppDependenciesPremiumTests {
    @Test func mockEventsSelectTheMockPairAndTheDefaultTheBackendWithTheAppStore() {
        let mocked = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: makeTestDefaults())
        #expect(mocked.premiumWiring.repository is MockPremiumRepository)
        #expect(mocked.premiumWiring.purchaser is MockPremiumPurchaser)
        #expect(makePreviewDependencies().premiumWiring.purchaser is MockPremiumPurchaser)

        let remote = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        #expect(remote.premiumWiring.repository is RemotePremiumRepository)
        #expect(remote.premiumWiring.purchaser is StoreKitPremiumPurchaser)
    }

    @Test func aSignedInMockCallerBuysAPlanAndIsPremiumUntilTheSessionEnds() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let store = dependencies.premium.store
        let plan = try #require(try await store.plans().first)

        guard case .bought = try await store.buy(plan) else {
            Issue.record("the mock store sells at once")
            return
        }
        #expect(store.isPremium)

        await dependencies.sessionController.signOut()
        #expect(store.state == nil, "the store is a session observer")
    }

    @Test func theMockPremiumSceneIsReadFromItsArgument() {
        let flag = AppConfig.LaunchArguments.mockPremium
        #expect(AppDependencies.mockPremiumScene(from: [flag, "welcome"]) == .welcome)
        #expect(AppDependencies.mockPremiumScene(from: [flag, "milestone"]) == .milestone)
        #expect(AppDependencies.mockPremiumScene(from: [flag, "lapsed"]) == .lapsed)
        #expect(AppDependencies.mockPremiumScene(from: [flag, "something-else"]) == nil)
        #expect(AppDependencies.mockPremiumScene(from: [flag]) == nil && AppDependencies.mockPremiumScene(from: []) == nil)
    }

    /// A mock run raises no welcome offer by itself, so no other walk meets one; its scene asks for it.
    @Test func onlyTheWelcomeSceneOffersAMockRegistrationTheOffer() {
        let mock = AppConfig.LaunchArguments.mockEvents
        let scene = AppConfig.LaunchArguments.mockPremium
        let plain = AppDependencies.makeDefault(arguments: [mock], defaults: makeTestDefaults())
        #expect(!plain.premiumWiring.offersWelcome && plain.premiumWiring.startingGames == 0)

        let welcome = AppDependencies.makeDefault(arguments: [mock, scene, "welcome"], defaults: makeTestDefaults())
        #expect(welcome.premiumWiring.offersWelcome)

        let milestone = AppDependencies.makeDefault(arguments: [mock, scene, "milestone"], defaults: makeTestDefaults())
        #expect(milestone.premiumWiring.startingGames == 9)
        #expect(AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults()).premiumWiring.offersWelcome)
    }

    /// Profile's card and the delete page's note: the offer for someone who is no member, the store's page for one.
    @Test func aMemberIsLedToTheStoresPageAndAnyoneElseToTheOffer() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let deletion = dependencies.makeDeleteAccountViewModel()
        await deletion.prepare()
        #expect(deletion.subscriptionWarning == .none, "no note for someone the backend says has no subscription")

        await dependencies.openPremiumFromProfile()
        #expect(dependencies.navigation.premiumOffer == .profile)
        dependencies.navigation.closePremiumOffer()

        let store = dependencies.premium.store
        _ = try await store.buy(try #require(try await store.plans().first))
        await dependencies.openPremiumFromProfile()
        #expect(dependencies.navigation.premiumOffer == nil, "a member manages the subscription with the store")
        #expect(deletion.subscriptionWarning == .subscribed, "the delete page reads the root's own store")
    }

    @Test func premiumIsSwitchedOffInARelease() {
        #expect(AppConfig.FeatureFlags.premium == (AppConfig.Build.configuration != .release))
    }
}
