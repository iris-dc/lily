import Foundation
import SwiftUI
import Testing
@testable import lily

/// A link that opens the app while the launch's session check is still out: the first frame stands on the cached
/// session, and the link is routed only once the check has settled, whichever way, and once. Over the mock data
/// layer, with an auth service and a session store of the test's own.
@MainActor
struct AppDependenciesOpenedLinkTests {
    private static let marta = URL(string: "https://iskra.red/coach/mock-coach-marta")!
    private static let martaPage = CoachDestination(id: MockCoachFixtures.martaID)
    private static let invite = URL(string: "https://iskra.red/join#\(MockGroupChatFixtures.morningRunnersToken)")!

    private let auth = FakeAuthService()
    private let store = InMemorySessionStore()
    private let logger = SpyLogger()

    /// The root over what the device kept (`cached`), with the pool's answer to the session check held back.
    private func launch(cached: StoredSession?, pool: AuthSession?) -> AppDependencies {
        store.stored = cached
        auth.restoreResult = .success(pool)
        auth.holdsRequests = true
        let identity = SessionIdentityProvider()
        let repositories = Repositories.mock(identity: identity, logger: logger)
        return AppDependencies(logger: logger,
                               sessionStore: store,
                               authService: auth,
                               identity: identity,
                               eventRepository: repositories.events,
                               profileRepository: repositories.profile,
                               feedbackRepository: repositories.feedback,
                               interactionRecorder: repositories.interactions,
                               locationService: MockLocationService(),
                               geocoder: MockGeocodingService(),
                               groupRepositories: repositories.groups,
                               coachRepositories: repositories.coaches,
                               pushRegistrar: repositories.pushRegistrar,
                               deviceRepository: repositories.devices,
                               premium: .mock(identity: identity, logger: logger),
                               photos: .mock(store: MockPhotoStore(), logger: logger),
                               listSnapshots: InMemoryListSnapshotStore(),
                               defaults: makeTestDefaults())
    }

    /// The system's hand-over of `url`, then the pool's answer, then whatever the link's task has left to do.
    private func open(_ url: URL, in dependencies: AppDependencies, twice: Bool = false) async {
        dependencies.receiveLink(url)
        if twice { dependencies.receiveLink(url) }
        await settle(until: { auth.hold.isHolding })
        #expect(dependencies.navigation.coachesPath.isEmpty && dependencies.inviteLinks.pending == nil,
                "nothing is routed while the check is out")
        auth.releaseRequests()
        await dependencies.sessionController.restore()
        await drain()
    }

    /// The cached session expired: the check ends it, the shell resets under the landing, and the coach's page
    /// stands on its tab for whoever comes in, as it does for a launch that was never signed in.
    @Test func aCoachLinkOutlivesACachedSessionThePoolNoLongerHas() async {
        let dependencies = launch(cached: .signedIn(TestFixtures.session), pool: nil)
        #expect(dependencies.sessionController.state == .signedIn(TestFixtures.user))

        await open(Self.marta, in: dependencies)

        #expect(dependencies.sessionController.state == .signedOut && auth.restoreCount == 1)
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .find)
        #expect(dependencies.navigation.coachesPath == NavigationPath([Self.martaPage]))

        dependencies.sessionController.continueAsGuest()
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesPath.count == 1)
    }

    /// A session the cache missed is signed in by the check and starts on Home: the link is routed after that,
    /// so the coach's page is what shows.
    @Test func aCoachLinkIsRoutedAfterARestoredSessionTookItsStartTab() async {
        let dependencies = launch(cached: nil, pool: TestFixtures.session)
        #expect(dependencies.sessionController.state == .signedOut)

        await open(Self.marta, in: dependencies)

        #expect(dependencies.sessionController.state == .signedIn(TestFixtures.user))
        #expect(dependencies.navigation.selectedTab == .coaches)
        #expect(dependencies.navigation.coachesPath == NavigationPath([Self.martaPage]))
    }

    /// The usual launch: the cache was right. The link is routed once, also when the system hands it over
    /// both as a URL and as a user activity.
    @Test func aCoachLinkIsRoutedOnceForAVerifiedSession() async {
        let dependencies = launch(cached: .signedIn(TestFixtures.session), pool: TestFixtures.session)

        await open(Self.marta, in: dependencies, twice: true)

        #expect(dependencies.sessionController.state == .signedIn(TestFixtures.user) && auth.restoreCount == 1)
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesLanding == 1)
        #expect(dependencies.navigation.coachesPath == NavigationPath([Self.martaPage]), "one page, landed once")
    }

    /// An invite link has the same shape: routed before the check, it went with the cached session the check
    /// ended. Routed after it, it waits behind the sign-in for whoever signs in.
    @Test func anInviteLinkOutlivesACachedSessionThePoolNoLongerHas() async {
        let dependencies = launch(cached: .signedIn(TestFixtures.session), pool: nil)

        await open(Self.invite, in: dependencies, twice: true)

        let state = dependencies.sessionController.state
        #expect(state == .signedOut && dependencies.inviteLinks.pending?.id == 1, "kept, and kept once")
        #expect(dependencies.inviteLinks.pending?.link.token == MockGroupChatFixtures.morningRunnersToken)
        #expect(dependencies.inviteLinks.needsSignIn(in: state) && dependencies.inviteLinks.joinable(in: state) == nil)
    }

    /// With the check answered a link waits for nothing: it is routed by the time the call returns.
    @Test func aLinkAfterTheCheckIsRoutedAtOnce() async {
        let dependencies = launch(cached: .signedIn(TestFixtures.session), pool: TestFixtures.session)
        auth.releaseRequests()
        await dependencies.sessionController.restore()

        #expect(await dependencies.openLink(Self.marta))
        #expect(dependencies.navigation.coachesPath == NavigationPath([Self.martaPage]))
        #expect(await dependencies.openLink(Self.invite))
        #expect(dependencies.inviteLinks.joinable(in: dependencies.sessionController.state) != nil)
        #expect(await dependencies.openLink(URL(string: "https://example.com/coach/x")!) == false)
        #expect(auth.restoreCount == 1)
    }
}
