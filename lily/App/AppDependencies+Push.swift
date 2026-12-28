import Foundation

/// The push collaborators, built as one value so `AppDependencies` gains a single stored property: the coordinator
/// over the registrar and device repository the data layer chose (system or mock) and the game opener it shares with
/// the inbox; the tournament opener behind a match reminder's tap is the coordinator's alone. `confirmSession` is
/// the session's check against the pool, which a tapped notification joins before it opens anything; `sweeps` is
/// who knows that a sign-out everywhere left the account's devices to be taken off it.
struct PushDependencies {
    let registrar: any PushRegistrar
    let devices: any DeviceRepository
    let opener: EventOpener
    /// The per-device mutes the coordinator registers and Settings' Notifications screen flips.
    let notificationPreferences: NotificationPreferences
    let coordinator: PushCoordinator

    init(registrar: any PushRegistrar,
         devices: any DeviceRepository,
         sweeps: (any DeviceSweepDebts)?,
         events: any EventRepository,
         tournaments: any TournamentRepository,
         tournamentDetails: any TournamentDetailCache,
         identity: any IdentityProvider,
         confirmSession: @escaping () async -> Void,
         navigation: AppNavigation,
         errorCenter: ErrorCenter,
         defaults: UserDefaults,
         languageCode: @escaping () -> String,
         logger: any Logging) {
        let places = AppDependencies.makePlaces(identity: identity, navigation: navigation, logger: logger)
        let opener = EventOpener(events: events,
                                 navigation: navigation,
                                 places: places,
                                 errorCenter: errorCenter,
                                 logger: logger)
        let tournamentOpener = TournamentOpener(tournaments: tournaments,
                                                navigation: navigation,
                                                places: places,
                                                cache: tournamentDetails,
                                                errorCenter: errorCenter,
                                                logger: logger)
        self.opener = opener
        self.registrar = registrar
        self.devices = devices
        let preferences = NotificationPreferences(defaults: defaults)
        notificationPreferences = preferences
        coordinator = PushCoordinator(registrar: registrar,
                                      devices: devices,
                                      sweeps: sweeps,
                                      preferences: preferences,
                                      identity: identity,
                                      confirmSession: confirmSession,
                                      opener: opener,
                                      tournamentOpener: tournamentOpener,
                                      defaults: defaults,
                                      languageCode: languageCode,
                                      logger: logger)
    }
}

extension AppDependencies {
    var pushCoordinator: PushCoordinator { push.coordinator }
    var eventOpener: EventOpener { push.opener }
    var notificationPreferences: NotificationPreferences { push.notificationPreferences }

    /// Settings' Notifications screen over the registrar's status, this device's mutes and the coordinator's sync.
    func makeNotificationsViewModel() -> NotificationsViewModel {
        NotificationsViewModel(registrar: push.registrar,
                               preferences: push.notificationPreferences,
                               optIn: pushCoordinator,
                               pushSync: pushCoordinator,
                               logger: logger)
    }
}
