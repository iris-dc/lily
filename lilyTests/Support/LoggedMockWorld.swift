import Foundation
@testable import lily

/// The mock world with the mock Apple user signed in, writing to `logger`: for a suite that counts what the app
/// read in the app's own log. As the launch arguments build it, `coaching` saying whether the caller is a coach
/// (optional because a main-actor default value cannot be built in the parameter list).
@MainActor
func makeSignedInMockDependencies(logger: SpyLogger, coaching: MockCoachOptions? = nil) async -> AppDependencies {
    let defaults = makeTestDefaults()
    let store = UserDefaultsSessionStore(defaults: defaults, logger: logger)
    let identity = SessionIdentityProvider()
    let world = Repositories.mock(identity: identity, logger: logger, coaching: coaching ?? MockCoachOptions())
    let dependencies = AppDependencies(logger: logger,
                                       sessionStore: store,
                                       authService: MockAuthService(delay: .zero, store: store),
                                       identity: identity,
                                       eventRepository: world.events,
                                       profileRepository: world.profile,
                                       feedbackRepository: world.feedback,
                                       interactionRecorder: world.interactions,
                                       locationService: MockLocationService(),
                                       geocoder: MockGeocodingService(),
                                       groupRepositories: world.groups,
                                       coachRepositories: world.coaches,
                                       pushRegistrar: world.pushRegistrar,
                                       deviceRepository: world.devices,
                                       premium: .mock(identity: identity, logger: logger),
                                       photos: .mock(store: MockPhotoStore(), logger: logger),
                                       defaults: defaults)
    await dependencies.sessionController.signIn(with: .apple)
    return dependencies
}
