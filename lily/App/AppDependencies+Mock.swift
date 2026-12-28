import Foundation

#if DEBUG
extension AppDependencies {
    /// Isolated in-memory wiring for previews and tests, built into debug builds alone like the mock world it hands
    /// out and the previews that ask for it. A preview names no `defaults` and gets a suite of its own, so mock
    /// sessions never bleed into the real app; a test hands over a suite that goes with it.
    static func makeMock(defaults: UserDefaults? = nil) -> AppDependencies {
        let logger = OSLogLogger()
        let defaults = defaults
            ?? UserDefaults(suiteName: AppConfig.Storage.previewSuitePrefix + UUID().uuidString) ?? .standard
        let store = UserDefaultsSessionStore(defaults: defaults, logger: logger)
        let identity = SessionIdentityProvider()
        let repositories = Repositories.mock(identity: identity, logger: logger)
        return AppDependencies(logger: logger,
                               sessionStore: store,
                               authService: MockAuthService(delay: .zero, store: store),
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
                               premium: repositories.premium,
                               photos: repositories.photos,
                               defaults: defaults)
    }
}

/// What a mock run asks of the coaches world, read from the launch arguments: whether the mock caller is a coach
/// with requests waiting (`-mock-coach`), and whether the review prompt is raised (`-mock-review-prompt`).
struct MockCoachOptions {
    var callerIsCoach = false
    var raisesReviewPrompt = false

    init(callerIsCoach: Bool = false, raisesReviewPrompt: Bool = false) {
        self.callerIsCoach = callerIsCoach
        self.raisesReviewPrompt = raisesReviewPrompt
    }

    /// The name the mock account starts under: a caller who is a coach already has one of their own, as every
    /// coach on the backend does; anyone else starts under the backend's default.
    var callerName: String {
        callerIsCoach ? AppBranding.Groups.Create.mockOwnerName : AppConfig.DisplayName.backendDefault
    }

    init(arguments: [String], logger: any Logging) {
        callerIsCoach = arguments.contains(AppConfig.LaunchArguments.mockCoach)
        if callerIsCoach { logger.info(.coaches, "Launch argument made the mock caller a coach") }
        raisesReviewPrompt = arguments.contains(AppConfig.LaunchArguments.mockReviewPrompt)
        if raisesReviewPrompt { logger.info(.coaches, "Launch argument asked for the review prompt over the shell") }
    }
}
#endif
