import Foundation

/// Who signs the user in, who hands the API client the token to send, who reports a refresh token the pool
/// refuses and who knows that an account's devices are owed a sweep after its sign-out everywhere: Cognito for
/// all four, or the mock and nobody.
struct AuthWiring {
    let service: any AuthService
    let tokenProvider: (any AuthTokenProvider)?
    let expiry: (any SessionExpiryReporter)?
    let deviceSweeps: (any DeviceSweepDebts)?
}

/// The data layer comes as a set: everything talks to the same backend, or everything stays in memory, so a mock run
/// (previews, UI tests, `-mock-events`) never posts a statistic, registers a device or meets the permission alert.
struct Repositories {
    let events: any EventRepository
    let profile: any ProfileRepository
    let feedback: any FeedbackRepository
    let interactions: any InteractionRecorder & SessionObserver
    let groups: GroupRepositories
    let coaches: CoachRepositories
    let devices: any DeviceRepository
    let pushRegistrar: any PushRegistrar
    let premium: PremiumWiring
    let photos: PhotoWiring

    static func remote(baseURL: URL,
                       realtimeEndpoint: URL?,
                       identity: any IdentityProvider,
                       tokenProvider: (any AuthTokenProvider)?,
                       logger: any Logging) -> Repositories {
        let client = URLSessionAPIClient(baseURL: baseURL, identity: identity, tokenProvider: tokenProvider, logger: logger)
        return Repositories(events: RemoteEventRepository(client: client),
                            profile: RemoteProfileRepository(client: client),
                            feedback: RemoteFeedbackRepository(client: client),
                            interactions: RemoteInteractionRecorder(client: client, identity: identity, logger: logger),
                            groups: .remote(client: client,
                                            realtimeEndpoint: realtimeEndpoint,
                                            identity: identity,
                                            tokenProvider: tokenProvider,
                                            logger: logger),
                            coaches: .remote(client: client, logger: logger),
                            devices: RemoteDeviceRepository(client: client),
                            pushRegistrar: SystemPushRegistrar(logger: logger),
                            premium: .remote(client: client, logger: logger),
                            photos: .device(logger: logger))
    }

    #if DEBUG
    /// `systemPush` keeps the real permission prompt and token (`-system-push`); the registry stays in memory.
    /// `eventsFailFirst` makes the events mock refuse its first list load (`-mock-events-fail`); `deletedUser` makes
    /// the chat, event, tournament and inbox mocks serve the deleted-flagged fixtures (`-mock-deleted-user`);
    /// `sharedVenue` adds two games on the spot of an existing one (`-mock-shared-venue`), `hostedGame` one the
    /// caller hosts with other people in it (`-mock-hosted-game`, or `-mock-begun-game` for one that began);
    /// `asksInterests` starts a mock profile without an answer about interests (`-mock-interests`); `coaching` says
    /// whether the mock caller is a coach with requests waiting (`-mock-coach`) and whether the review prompt is
    /// raised (`-mock-review-prompt`); `premium` is the Premium scene the run starts in (`-mock-premium`).
    static func mock(identity: any IdentityProvider,
                     logger: any Logging,
                     autoReplies: Bool = false,
                     mockPicker: Bool = false,
                     systemPush: Bool = false,
                     eventsFailFirst: Bool = false,
                     deletedUser: Bool = false,
                     sharedVenue: Bool = false,
                     hostedGame: MockHostedGame? = nil,
                     asksInterests: Bool = false,
                     coaching: MockCoachOptions = MockCoachOptions(),
                     premium: MockPremiumScene? = nil) -> Repositories {
        let events = MockEventRepository(identity: identity,
                                         logger: logger,
                                         failsFirstLoad: eventsFailFirst,
                                         deletedHost: deletedUser,
                                         sharedVenue: sharedVenue,
                                         hostedGame: hostedGame)
        // One bucket for the mock world: the profile, the coaches and the people of the other mocks draw from it.
        let photoStore = MockPhotoStore()
        photoStore.withoutPhoto = [MockChatFixtures.deletedUserID]
        events.photos = photoStore
        let profiles = MockProfileRepository(identity: identity,
                                             logger: logger,
                                             asksInterests: asksInterests,
                                             startingName: coaching.callerName,
                                             photos: photoStore)
        // The coaches world first: the inbox, chat and moderation mocks answer from it. It reads the caller's
        // name off the profiles, as the backend stores a coach under the account's name.
        let coachWorld = MockCoachRepository(identity: identity,
                                             logger: logger,
                                             profiles: profiles,
                                             callerIsCoach: coaching.callerIsCoach)
        coachWorld.photos = photoStore
        let groups = GroupRepositories.mock(identity: identity,
                                            logger: logger,
                                            events: events,
                                            profiles: profiles,
                                            coaching: coachWorld,
                                            photos: photoStore,
                                            autoReplies: autoReplies,
                                            mockPicker: mockPicker,
                                            deletedFixtures: deletedUser)
        return Repositories(events: events,
                            profile: profiles,
                            feedback: MockFeedbackRepository(logger: logger),
                            interactions: NoOpInteractionRecorder(),
                            groups: groups,
                            coaches: .mock(world: coachWorld, raisesReviewPrompt: coaching.raisesReviewPrompt),
                            devices: MockDeviceRepository(identity: identity, logger: logger),
                            pushRegistrar: systemPush ? SystemPushRegistrar(logger: logger) : MockPushRegistrar(logger: logger),
                            premium: .mock(identity: identity, logger: logger, scene: premium),
                            photos: .mock(store: photoStore, mockPicker: mockPicker, logger: logger))
    }
    #endif
}

/// The data-layer factories `makeDefault` reads the launch arguments through. The mock side of each is built into
/// debug builds alone, like the arguments that ask for it: a Release build holds no path to the mock world.
extension AppDependencies {
    /// The Cognito service doubles as the token provider and reports a refresh token the pool refuses; the mock has no
    /// token to offer. `-mock-user-id` is read only with the mock: a Cognito user is whoever the pool says.
    /// `defaults` hold the note that tells a fresh install, whose keychain may still hold the last one's session.
    static func makeAuthService(arguments: [String],
                                store: any SessionStore,
                                language: LanguageStore,
                                defaults: UserDefaults,
                                logger: any Logging) -> AuthWiring {
        #if DEBUG
        if let behavior = mockAuthBehavior(from: arguments) {
            logger.info(.auth, "Launch argument requested mock auth: \(behavior)")
            let userID = AppConfig.LaunchArguments.value(following: AppConfig.LaunchArguments.mockUserID, in: arguments)
            if let userID { logger.info(.auth, "Launch argument set the mock user id to \(userID)") }
            let mock = MockAuthService(behavior: behavior, store: store, userIDOverride: userID)
            return AuthWiring(service: mock, tokenProvider: nil, expiry: nil, deviceSweeps: nil)
        }
        #endif
        let cognito = CognitoAuthService(client: AmplifyCognitoClient(logger: logger),
                                         store: store,
                                         install: makeInstallRecord(defaults: defaults, logger: logger),
                                         languageCode: { language.language.code },
                                         logger: logger)
        return AuthWiring(service: cognito, tokenProvider: cognito, expiry: cognito, deviceSweeps: cognito)
    }

    #if DEBUG
    /// The mock behaviour a launch asks for, `nil` for the real pool. `-mock-auth-fail` and `-mock-auth-confirm` imply
    /// the mock, so the UI tests can add one of them to a launch that already carries `-mock-auth`.
    static func mockAuthBehavior(from arguments: [String]) -> MockAuthBehavior? {
        let flags = AppConfig.LaunchArguments.self
        if arguments.contains(flags.mockAuthFail) { return .fail(.network) }
        if arguments.contains(flags.mockAuthConfirm) {
            return .requireConfirmation(code: AppConfig.Auth.mockConfirmationCode)
        }
        return arguments.contains(flags.mockAuth) ? .succeed : nil
    }

    /// The Premium scene a mock run starts in (`-mock-premium <scene>`); none without the argument, or for a
    /// name this build does not know.
    static func mockPremiumScene(from arguments: [String]) -> MockPremiumScene? {
        AppConfig.LaunchArguments.value(following: AppConfig.LaunchArguments.mockPremium, in: arguments)
            .flatMap(MockPremiumScene.init(rawValue:))
    }
    #endif

    /// The geocoder follows the location service: deterministic under `-mock-location`, Apple's otherwise.
    static func makeGeocoder(arguments: [String], logger: any Logging) -> any GeocodingService {
        #if DEBUG
        if arguments.contains(AppConfig.LaunchArguments.mockLocation) { return MockGeocodingService() }
        #endif
        return CoreLocationGeocoder(logger: logger)
    }

    static func makeLocationService(arguments: [String], logger: any Logging) -> any LocationService {
        #if DEBUG
        if arguments.contains(AppConfig.LaunchArguments.mockLocation) { return MockLocationService() }
        #endif
        return CachedLocationService(upstream: CoreLocationService(logger: logger), logger: logger)
    }

    static func makeRepositories(arguments: [String],
                                 identity: any IdentityProvider,
                                 tokenProvider: (any AuthTokenProvider)?,
                                 logger: any Logging) -> Repositories {
        #if DEBUG
        if arguments.contains(AppConfig.LaunchArguments.mockEvents) {
            return makeMockRepositories(arguments: arguments, identity: identity, logger: logger)
        }
        #endif
        return .remote(baseURL: apiBaseURL(from: arguments, logger: logger),
                       realtimeEndpoint: realtimeEndpoint(from: arguments, logger: logger),
                       identity: identity,
                       tokenProvider: tokenProvider,
                       logger: logger)
    }

    #if DEBUG
    /// The mock world as the launch arguments ask for it (`-mock-events` and what narrows it).
    private static func makeMockRepositories(arguments: [String],
                                             identity: any IdentityProvider,
                                             logger: any Logging) -> Repositories {
        logger.info(.events, "Launch argument requested mock events")
        let autoReplies = arguments.contains(AppConfig.LaunchArguments.mockChatReplies)
        if autoReplies { logger.info(.chat, "Launch argument requested mock chat replies") }
        let mockPicker = arguments.contains(AppConfig.LaunchArguments.mockAttachmentPicker)
        if mockPicker { logger.info(.chat, "Launch argument requested the mock attachment picker") }
        let systemPush = arguments.contains(AppConfig.LaunchArguments.systemPush)
        if systemPush { logger.info(.push, "Launch argument kept the system push registrar") }
        let eventsFailFirst = arguments.contains(AppConfig.LaunchArguments.mockEventsFail)
        if eventsFailFirst { logger.info(.events, "Launch argument made the first mock events load fail") }
        let deletedUser = arguments.contains(AppConfig.LaunchArguments.mockDeletedUser)
        if deletedUser { logger.info(.groups, "Launch argument requested the deleted-user fixtures") }
        let sharedVenue = arguments.contains(AppConfig.LaunchArguments.mockSharedVenue)
        if sharedVenue { logger.info(.events, "Launch argument requested the shared-venue fixtures") }
        let hostedGame = MockHostedGame(arguments: arguments)
        if hostedGame != nil { logger.info(.events, "Launch argument requested the game the caller hosts") }
        let asksInterests = arguments.contains(AppConfig.LaunchArguments.mockInterests)
        if asksInterests { logger.info(.auth, "Launch argument left the mock profile's interests unanswered") }
        return .mock(identity: identity,
                     logger: logger,
                     autoReplies: autoReplies,
                     mockPicker: mockPicker,
                     systemPush: systemPush,
                     eventsFailFirst: eventsFailFirst,
                     deletedUser: deletedUser,
                     sharedVenue: sharedVenue,
                     hostedGame: hostedGame,
                     asksInterests: asksInterests,
                     coaching: MockCoachOptions(arguments: arguments, logger: logger),
                     premium: mockPremiumScene(from: arguments))
    }
    #endif
}
