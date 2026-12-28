import Foundation
@testable import lily

/// The composition root over the real `CognitoAuthService` and a scripted pool, signed in from the cache, as a
/// launch finds a returning user: for what the root wires between a token read and the session's end. The data
/// layer is the mocks' and the stores are in memory, so nothing reaches Amplify or the Caches folder; a test
/// that needs requests on the wire asks for the real API client over a stubbed backend.
@MainActor
struct PoolBackedRoot {
    let pool = FakeCognitoClient()
    let store = InMemorySessionStore()
    let logger = SpyLogger()
    let cognito: CognitoAuthService
    let dependencies: AppDependencies

    init() {
        pool.signedIn = true
        store.stored = .signedIn(TestFixtures.session)
        cognito = CognitoAuthService(client: pool,
                                     store: store,
                                     install: FakeInstallRecord(),
                                     languageCode: { "en" },
                                     logger: logger)
        let identity = SessionIdentityProvider()
        let repositories = Repositories.mock(identity: identity, logger: logger)
        dependencies = AppDependencies(logger: logger,
                                       sessionStore: store,
                                       authService: cognito,
                                       tokenProvider: cognito,
                                       sessionExpiry: cognito,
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

    var session: SessionController { dependencies.sessionController }

    /// The API client as `Repositories.remote` builds it, for the root's user and the pool's tokens.
    func makeAPIClient(on backend: StubBackend) -> URLSessionAPIClient {
        URLSessionAPIClient(session: backend.makeSession(),
                            baseURL: backend.baseURL,
                            identity: dependencies.identity,
                            tokenProvider: cognito,
                            sendsLocalUserHeader: false,
                            logger: logger)
    }

    /// The session ended as an expired one does: signed out on the device and at the pool, with the one popup.
    var hasEndedAsExpired: Bool {
        session.state == .signedOut && pool.signOutCount == 1 && store.stored == nil
            && dependencies.errorCenter.current?.error == .sessionExpired
    }
}
