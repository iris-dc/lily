import Testing
@testable import lily

/// The composition root reads the cached session before any frame: the state and the start tab follow it.
@MainActor
struct AppDependenciesSessionTests {
    private let arguments = [AppConfig.LaunchArguments.mockEvents, AppConfig.LaunchArguments.mockAuth]

    @Test func aCachedUserStartsSignedInOnHome() {
        let defaults = makeTestDefaults()
        UserDefaultsSessionStore(defaults: defaults, logger: SpyLogger()).save(.signedIn(TestFixtures.session))

        let dependencies = AppDependencies.makeDefault(arguments: arguments, defaults: defaults)

        #expect(dependencies.sessionController.state == .signedIn(TestFixtures.user))
        #expect(dependencies.navigation.selectedTab == .home)
    }

    @Test func aGuestAndANewcomerStartOnExplore() {
        let guestDefaults = makeTestDefaults()
        UserDefaultsSessionStore(defaults: guestDefaults, logger: SpyLogger()).save(.guest)
        let guest = AppDependencies.makeDefault(arguments: arguments, defaults: guestDefaults)
        let newcomer = AppDependencies.makeDefault(arguments: arguments, defaults: makeTestDefaults())

        #expect(guest.sessionController.state == .guest && guest.navigation.selectedTab == .explore)
        #expect(newcomer.sessionController.state == .signedOut && newcomer.navigation.selectedTab == .explore)
    }

    /// The root's closure end to end: the Cognito service's report ends the session, the navigation resets and the
    /// popup says why. Over the mock data layer and in-memory stores, so nothing reaches Amplify or the Caches folder.
    @Test func aDeadRefreshTokenMidSessionSignsTheUserOutThroughTheRoot() async {
        let root = PoolBackedRoot()
        root.pool.tokenResult = .failure(.sessionExpired)
        let dependencies = root.dependencies
        #expect(dependencies.sessionController.state == .signedIn(TestFixtures.user))
        #expect(dependencies.navigation.selectedTab == .home)
        let generation = dependencies.navigation.shellGeneration

        #expect(await dependencies.tokenProvider?.accessToken() == .noSession)
        await settle(until: { dependencies.sessionController.state == .signedOut && root.pool.signOutCount == 1 })

        #expect(root.store.stored == nil)
        #expect(dependencies.errorCenter.current?.error == .sessionExpired)
        #expect(dependencies.navigation.selectedTab == .explore)
        #expect(dependencies.navigation.shellGeneration == generation + 1)
    }
}
