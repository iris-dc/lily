import Foundation

/// Composition root. The only place that knows concrete implementations.
final class AppDependencies {
    let logger: any Logging
    let errorCenter: ErrorCenter
    let authService: any AuthService
    /// Source of the Bearer token the API client sends; `nil` while auth is mocked.
    let tokenProvider: (any AuthTokenProvider)?
    let sessionController: SessionController
    /// The user the API client and the event screens act for; answers from `sessionController`.
    let identity: any IdentityProvider
    let eventRepository: any EventRepository
    let profileRepository: any ProfileRepository
    /// The caller's profile (name, bio, interests), loaded once per session; see `AppDependencies+Profile.swift`.
    let profile: ProfileStore
    /// Whether the interests page is due for the signed-in account; lazy like `lists`, built where it registers as a
    /// session observer.
    private(set) lazy var interestsPrompt = InterestsPrompt(profile: profile,
                                                            identity: identity,
                                                            snapshots: listSnapshots,
                                                            logger: logger)
    /// Where the contact form on Profile sends its messages; see `AppDependencies+Feedback.swift`.
    let feedbackRepository: any FeedbackRepository
    /// The backend's and the store's side of Premium, and the caller's state, welcome and Home cards over them;
    /// lazy like `coaches`. See `AppDependencies+Premium.swift`.
    let premiumWiring: PremiumWiring
    private(set) lazy var premium = makePremiumDependencies()
    /// The photo loader and the way a picked photo is prepared and sent; see `AppDependencies+Photos.swift`.
    let photos: PhotoDependencies
    /// Where the event screens report their taps; the root view flushes it when the app goes to the background.
    let interactionRecorder: any InteractionRecorder
    let locationService: any LocationService
    /// Turns a typed place into a spot (and back) for the event forms; see `AppDependencies+Events.swift`.
    let geocoder: any GeocodingService
    /// Explore's filter between launches; see `AppDependencies+Events.swift`.
    let eventFilterStore: any EventFilterStore
    /// Find's filter between launches; see `AppDependencies+Coaches.swift`.
    let coachFilterStore: any CoachFilterStore
    /// `-freeze-aurora`: every aurora stays on its first frame; see `AppDependencies+Knobs.swift`.
    let freezesAurora: Bool
    /// The language the copy is in and the user's choice behind it; the root view re-renders from it.
    let language: LanguageStore
    /// The currency prices are typed in and the price cap is judged in; see `AppDependencies+Currency.swift`.
    let currency: CurrencyStore
    let eventChanges = ChangeTracker()
    /// Counts the app's stays in the foreground; the root view tells it. See `AppStays`.
    let stays = AppStays()
    /// Groups, chat, inbox and moderation collaborators; see `AppDependencies+Groups.swift`.
    let groups: GroupDependencies
    /// The coaches, own-coach and bookings boundaries; see `AppDependencies+Coaches.swift`.
    let coachRepositories: CoachRepositories
    /// The caller's bookings, their own coach, the booking writes and the coach change counter; lazy like `lists`,
    /// built where its stores register as session observers.
    private(set) lazy var coaches = makeCoachDependencies()
    /// The caller's coach's photos while they are managed, kept for the app's lifetime: an upload goes on while
    /// its page is left. See `AppDependencies+CoachPhotos.swift`.
    private(set) lazy var coachPhotos = makeCoachPhotosModel()
    /// The packs boundary, the caller's packs and the pack writes; lazy like `coaches`, whose change counter
    /// they share. See `AppDependencies+Packs.swift`.
    private(set) lazy var packs = makePackDependencies()
    /// The device registration and the game behind a tapped reminder; see `AppDependencies+Push.swift`.
    let push: PushDependencies
    /// Where the tabs' lists and Mine keep their last answer for the next launch's first frame; see `AppDependencies+Shell.swift`.
    let listSnapshots: any ListSnapshotStore
    /// Shell-wide navigation, read by every feature; a session observer, so the next user never lands on the previous
    /// one's screens.
    let navigation = AppNavigation()
    /// The group chat invite link the app was opened with, until its sheet is done with it; lazy because it reads the
    /// navigation and the logger, and built at the end of `init`, where it registers as a session observer.
    private(set) lazy var inviteLinks = InviteLinkRouter(navigation: navigation, logger: logger)
    /// The Home and Explore lists, kept for the app's lifetime (`ShellLists`); lazy because the factories read the
    /// stores above, built at the end of `init`, where it registers as a session observer.
    private(set) lazy var lists: ShellLists = makeShellLists()
    /// What Home reads when it shows, in a task of its own; see `AppDependencies+Shell.swift`.
    private(set) lazy var homeLoads = makeHomeLoads()
    /// What puts the system's share sheet up for every share control: one for the app's lifetime, so the
    /// environment it is handed down in never changes.
    private(set) lazy var sharePresenter: any SharePresenting = SharePresenter(stage: WindowShareStage(), logger: logger)
    private(set) lazy var cameraAccess: any CameraAccess = SystemCameraAccess(logger: logger)

    init(logger: any Logging,
         sessionStore: any SessionStore,
         authService: any AuthService,
         tokenProvider: (any AuthTokenProvider)? = nil,
         sessionExpiry: (any SessionExpiryReporter)? = nil,
         deviceSweeps: (any DeviceSweepDebts)? = nil,
         identity: SessionIdentityProvider = SessionIdentityProvider(),
         eventRepository: any EventRepository,
         profileRepository: any ProfileRepository,
         feedbackRepository: any FeedbackRepository,
         interactionRecorder: any InteractionRecorder & SessionObserver,
         locationService: any LocationService,
         geocoder: any GeocodingService,
         groupRepositories: GroupRepositories,
         coachRepositories: CoachRepositories,
         pushRegistrar: any PushRegistrar,
         deviceRepository: any DeviceRepository,
         premium: PremiumWiring,
         photos: PhotoWiring,
         language: LanguageStore? = nil,
         currency: CurrencyStore? = nil,
         filterStores: FilterStores = FilterStores(),
         listSnapshots: any ListSnapshotStore = NoOpListSnapshotStore(),
         errorCenter: ErrorCenter? = nil,
         freezesAurora: Bool = false,
         defaults: UserDefaults = .standard) {
        (eventFilterStore, coachFilterStore) = (filterStores.events, filterStores.coaches)
        (self.freezesAurora, self.listSnapshots) = (freezesAurora, listSnapshots)
        // The stored choices as they are: launch arguments are `makeDefault`'s to read.
        let language = language ?? Self.makeLanguageStore(arguments: [], startsFresh: false, defaults: defaults, logger: logger)
        self.currency = currency ?? Self.makeCurrencyStore(startsFresh: false, defaults: defaults, logger: logger)
        let errorCenter = errorCenter ?? ErrorCenter(logger: logger)
        (self.logger, self.language, self.errorCenter) = (logger, language, errorCenter)
        (self.authService, self.tokenProvider) = (authService, tokenProvider)
        (self.identity, self.eventRepository) = (identity, eventRepository)
        (self.profileRepository, self.feedbackRepository) = (profileRepository, feedbackRepository)
        (self.interactionRecorder, self.coachRepositories) = (interactionRecorder, coachRepositories)
        (self.locationService, self.geocoder) = (locationService, geocoder)
        premiumWiring = premium
        self.photos = PhotoDependencies(wiring: photos, logger: logger)
        self.sessionController = SessionController(authService: authService,
                                                   sessionStore: sessionStore,
                                                   errorCenter: errorCenter,
                                                   logger: logger)
        // The repositories were built around `identity` before the controller existed; close the loop before the
        // stores are built, since they read the caller for the snapshot they start from.
        identity.session = sessionController
        profile = ProfileStore(repository: profileRepository, identity: identity, snapshots: listSnapshots, logger: logger)
        let groups = GroupDependencies(repositories: groupRepositories,
                                       identity: identity,
                                       tokenProvider: tokenProvider,
                                       errorCenter: errorCenter,
                                       logger: logger,
                                       snapshots: listSnapshots)
        self.groups = groups
        self.push = PushDependencies(registrar: pushRegistrar,
                                     devices: deviceRepository,
                                     sweeps: deviceSweeps,
                                     events: eventRepository,
                                     tournaments: groupRepositories.tournaments,
                                     tournamentDetails: groups.tournamentDetails,
                                     identity: identity,
                                     confirmSession: { [sessionController] in await sessionController.restore() },
                                     navigation: navigation,
                                     errorCenter: errorCenter,
                                     defaults: defaults,
                                     languageCode: { language.language.code },
                                     logger: logger)
        finishWiring(recorder: interactionRecorder, expiry: sessionExpiry)
    }

    /// The start tab follows the cached session, so the shell's first frame is already on it; then everything that
    /// holds state for the signed-in user registers (`recorder` is the parameter's `SessionObserver` face, which the
    /// stored property lacks). The recorder flushes before the session ends, the rest clear after it; the snapshots
    /// last, after the stores and the tabs' lists wrote their cleared lists. Last, a token the pool refuses to refresh
    /// is wired to end the session (`AppDependencies+Session.swift`).
    private func finishWiring(recorder: any SessionObserver, expiry: (any SessionExpiryReporter)?) {
        navigation.selectedTab = AppNavigation.startTab(for: sessionController.state)
        let observers: [any SessionObserver] = groups.sessionObservers + coaches.sessionObservers + packs.sessionObservers
            + premium.sessionObservers
            + [navigation, inviteLinks, push.coordinator, recorder, profile, coachPhotos, interestsPrompt, lists, listSnapshots]
        observers.forEach(sessionController.addObserver)
        if AppConfig.FeatureFlags.premium { premium.store.listen() }
        wireGamesToMemberships()
        wireBookingNotices()
        wireSessionExpiry(expiry)
    }

    /// Production wiring: Cognito through Amplify, whose access token the API client sends, unless a launch argument
    /// asks for the mock. Launch arguments are read in debug builds only (`AppConfig.LaunchArguments.isHonored`); a
    /// release build ignores them, so nobody can start it as a guest or on mock data from the outside. `-reset-session`
    /// is judged once (`startsFresh(arguments:logger:)`) and handed to the store factories. `apply` moves the process-wide
    /// `AppLocale`; it is injectable so a test can build the default root without touching it.
    static func makeDefault(arguments: [String] = AppConfig.LaunchArguments.isHonored ? CommandLine.arguments : [],
                            defaults: UserDefaults = .standard,
                            apply: @escaping (AppLocale.Context) -> Void = AppLocale.set) -> AppDependencies {
        let (logger, identity) = (OSLogLogger(), SessionIdentityProvider())
        let startsFresh = startsFresh(arguments: arguments, logger: logger)
        let language = makeLanguageStore(arguments: arguments,
                                         startsFresh: startsFresh,
                                         defaults: defaults,
                                         logger: logger,
                                         apply: apply)
        let store = makeSessionStore(arguments: arguments, startsFresh: startsFresh, defaults: defaults, logger: logger)
        let auth = makeAuthService(arguments: arguments, store: store, language: language, defaults: defaults, logger: logger)
        let repositories = makeRepositories(arguments: arguments,
                                            identity: identity,
                                            tokenProvider: auth.tokenProvider,
                                            logger: logger)
        let snapshots = makeListSnapshotStore(arguments: arguments, startsFresh: startsFresh, logger: logger)
        return AppDependencies(logger: logger,
                               sessionStore: store,
                               authService: auth.service,
                               tokenProvider: auth.tokenProvider,
                               sessionExpiry: auth.expiry,
                               deviceSweeps: auth.deviceSweeps,
                               identity: identity,
                               eventRepository: repositories.events,
                               profileRepository: repositories.profile,
                               feedbackRepository: repositories.feedback,
                               interactionRecorder: repositories.interactions,
                               locationService: makeLocationService(arguments: arguments, logger: logger),
                               geocoder: makeGeocoder(arguments: arguments, logger: logger),
                               groupRepositories: repositories.groups,
                               coachRepositories: repositories.coaches,
                               pushRegistrar: repositories.pushRegistrar,
                               deviceRepository: repositories.devices,
                               premium: repositories.premium,
                               photos: repositories.photos,
                               language: language,
                               currency: makeCurrencyStore(startsFresh: startsFresh, defaults: defaults, logger: logger),
                               filterStores: makeFilterStores(startsFresh: startsFresh, defaults: defaults, logger: logger),
                               listSnapshots: snapshots,
                               errorCenter: makeErrorCenter(arguments: arguments, logger: logger),
                               freezesAurora: freezesAurora(arguments: arguments, logger: logger),
                               defaults: defaults).openingLaunchURL(from: arguments)
    }
}
