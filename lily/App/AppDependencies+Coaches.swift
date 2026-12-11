import Foundation

/// The repositories of the coaches feature, built together in `Repositories` so a mock run stays in memory
/// throughout: the three boundaries answer from the Laurel backend, or from one mock world.
struct CoachRepositories {
    /// The anonymous reads: the list, a coach's page, slots and reviews.
    let coaches: any CoachRepository
    /// The caller's own coach, its schedule and per-date hours.
    let myCoach: any MyCoachRepository
    let bookings: any BookingRepository
    /// Whether the review prompt is raised over the shell by itself: always against the backend, and in a mock run
    /// only when the launch asks for it, so no other walk of the mock world meets a sheet.
    var raisesReviewPrompt = true

    static func remote(client: any APIClient) -> CoachRepositories {
        CoachRepositories(coaches: RemoteCoachRepository(client: client),
                          myCoach: RemoteMyCoachRepository(client: client),
                          bookings: RemoteBookingRepository(client: client))
    }

    /// One mock world behind all three, so a request holds its time on the coach's slots and a review moves the
    /// rating; the inbox, chat and moderation mocks read the same world.
    static func mock(world: MockCoachRepository, raisesReviewPrompt: Bool = false) -> CoachRepositories {
        CoachRepositories(coaches: world, myCoach: world, bookings: world, raisesReviewPrompt: raisesReviewPrompt)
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

/// The collaborators of the coaches feature that live for the app's lifetime, held as one value so `AppDependencies`
/// gains a single stored property however many the feature needs.
struct CoachDependencies {
    /// Counts changes made anywhere to coaches, their slots, bookings and reviews; the stores here, the list, a
    /// coach's page and the dashboard reload on it.
    let changes = ChangeTracker()
    /// The one source of the caller's bookings as the person who booked.
    let myBookings: MyBookingsStore
    /// The one source of the caller's own coach.
    let myCoach: MyCoachStore
    /// Where every screen sends a booking write.
    let bookingWriter: BookingWriter
    /// The review sheet's one presentation and the prompt that raises it.
    let reviewPrompt: ReviewPrompt
    /// Where a notice about a booking leads.
    let bookingNotices: BookingNoticeOpener
    /// The coaches read this session, which a coach's page starts from, and what fills it ahead of a tap on a
    /// booking's card.
    let cache: InMemoryCoachCache
    let preloader: CoachPreloader

    /// `snapshots` is where the caller's coach keeps its last answer for the first frame of the next launch, and
    /// the review prompt what it asked about; the identity must already answer for the cached session, since the
    /// store reads the caller to pick it.
    init(repositories: CoachRepositories,
         identity: any IdentityProvider,
         navigation: AppNavigation,
         errorCenter: ErrorCenter,
         logger: any Logging,
         snapshots: any ListSnapshotStore = NoOpListSnapshotStore()) {
        let myBookings = MyBookingsStore(repository: repositories.bookings,
                                         identity: identity,
                                         changes: changes,
                                         errorCenter: errorCenter,
                                         logger: logger)
        self.myBookings = myBookings
        myCoach = MyCoachStore(repository: repositories.myCoach,
                               identity: identity,
                               changes: changes,
                               errorCenter: errorCenter,
                               logger: logger,
                               snapshots: snapshots)
        bookingWriter = BookingWriter(repository: repositories.bookings,
                                      store: myBookings,
                                      changes: changes,
                                      identity: identity,
                                      errorCenter: errorCenter,
                                      logger: logger)
        reviewPrompt = ReviewPrompt(bookings: myBookings,
                                    identity: identity,
                                    snapshots: snapshots,
                                    probe: WindowPresentationProbe(),
                                    raisesPrompt: repositories.raisesReviewPrompt && navigation.shows(.coaches),
                                    logger: logger)
        bookingNotices = BookingNoticeOpener(coach: myCoach, changes: changes, navigation: navigation, logger: logger)
        let cache = InMemoryCoachCache(logger: logger)
        self.cache = cache
        preloader = CoachPreloader(repository: repositories.coaches,
                                   cache: cache,
                                   identity: identity,
                                   changes: changes,
                                   logger: logger)
        // The review is the shell's second sheet: a route that lowers the profile sheet lowers it too.
        navigation.lowersReviewSheet = { [reviewPrompt] in reviewPrompt.lower() }
    }

    /// Everything here that holds state for the signed-in user; `SessionController` tells them when the session
    /// ends. The fetch-ahead and the cache it fills are told in one turn, so their order decides nothing.
    var sessionObservers: [any SessionObserver] { [myBookings, myCoach, reviewPrompt, preloader, cache] }
}

/// What a coaching screen takes from the composition root: the three boundaries for its own reads, the two stores
/// and the booking writes behind their protocols, and the change counter its lists reload on.
extension AppDependencies {
    var coachRepository: any CoachRepository { coachRepositories.coaches }
    var myCoachRepository: any MyCoachRepository { coachRepositories.myCoach }
    var bookingRepository: any BookingRepository { coachRepositories.bookings }
    var coachChanges: ChangeTracker { coaches.changes }
    var myBookings: any BookingsStore { coaches.myBookings }
    var myCoach: any CoachProfileStore { coaches.myCoach }
    var bookingWriter: any BookingWriting { coaches.bookingWriter }
    var reviewPrompt: ReviewPrompt { coaches.reviewPrompt }
    var bookingNotices: any BookingNoticeOpening { coaches.bookingNotices }
    var coachCache: any CoachCache { coaches.cache }
    var coachPreloader: any CoachPreloading { coaches.preloader }

    /// What a notice about a booking reaches, wired once the coaches collaborators exist: a tapped notification
    /// opens its pane, and a notice that arrives live in the inbox makes everything of coaches stale, so My sessions
    /// and the Coaching pane show what it says. The profile's rename is wired here too.
    func wireBookingNotices() {
        push.coordinator.bookingNotices = coaches.bookingNotices
        let changes = coaches.changes
        groups.inbox.onLiveItem = { item in
            if item.booking != nil { changes.recordChange() }
        }
        // A coach is listed under the account's name: a rename makes the caller's own coach stale.
        profile.onRenamed = { [myCoach = coaches.myCoach] in myCoach.markStale() }
    }

    func makeCoachDependencies() -> CoachDependencies {
        CoachDependencies(repositories: coachRepositories,
                          identity: identity,
                          navigation: navigation,
                          errorCenter: errorCenter,
                          logger: logger,
                          snapshots: listSnapshots)
    }

    /// Find's list, which `ShellLists` keeps for the app's lifetime: it starts from the filter as the user last left
    /// it and from the last answer kept on the device, judges a price cap in the user's currency, and puts every
    /// coach it holds into the session's cache.
    func makeCoachListViewModel(snapshots: any ListSnapshotStore = NoOpListSnapshotStore()) -> CoachListViewModel {
        let currency = currency
        return CoachListViewModel(repository: coachRepository,
                                  identity: identity,
                                  locationService: locationService,
                                  changes: coachChanges,
                                  errorCenter: errorCenter,
                                  logger: logger,
                                  currencyCode: { currency.currencyCode },
                                  filterStore: coachFilterStore,
                                  snapshots: snapshots,
                                  cache: coachCache)
    }

    /// A coach's page, which starts from the opener's copy of the coach or else the session's cache; the coach as
    /// just read goes back to Find's list, so the card behind the page is right.
    func makeCoachPageViewModel(for destination: CoachDestination) -> CoachPageViewModel {
        CoachPageViewModel(destination: destination,
                           repository: coachRepository,
                           bookings: myBookings,
                           identity: identity,
                           conversations: makeConversationStarter(),
                           changes: coachChanges,
                           errorCenter: errorCenter,
                           recorder: interactionRecorder,
                           logger: logger,
                           cache: coachCache,
                           onChange: lists.coaches.replace)
    }

    /// The pushed list of all of a coach's reviews, continuing from what the page had loaded.
    func makeCoachReviewsViewModel(for destination: CoachReviewsDestination) -> CoachReviewsViewModel {
        CoachReviewsViewModel(destination: destination,
                              repository: coachRepository,
                              identity: identity,
                              changes: coachChanges,
                              errorCenter: errorCenter,
                              logger: logger)
    }

    /// The review of one finished session, behind the prompt, "Rate" and "Write a review" alike.
    func makeCoachReviewViewModel(for booking: Booking) -> CoachReviewViewModel {
        CoachReviewViewModel(booking: booking, writer: bookingWriter, bookings: myBookings, logger: logger)
    }

    /// The schedule page of a coach. A request that went through lands the caller on My sessions, at the tab's root.
    func makeCoachScheduleViewModel(for destination: CoachScheduleDestination) -> CoachScheduleViewModel {
        CoachScheduleViewModel(coach: destination.coach,
                               repository: coachRepository,
                               writer: bookingWriter,
                               bookings: myBookings,
                               changes: coachChanges,
                               errorCenter: errorCenter,
                               logger: logger,
                               onBooked: { [navigation] _ in navigation.showCoaches(.mySessions) })
    }

    /// My sessions: the bookings store as an agenda, the cancel of a booking, and the fetch-ahead of the cards'
    /// coaches.
    func makeMySessionsViewModel() -> MySessionsViewModel {
        MySessionsViewModel(store: myBookings, writer: bookingWriter, logger: logger, preloader: coachPreloader)
    }

    /// The caller's coach profile as a draft: a new one for the wizard, the stored one for the editors behind the
    /// dashboard. The name is the profile's and is written through it; a price is typed in the user's currency.
    func makeCoachProfileEditor() -> CoachProfileEditor {
        let currency = currency
        let services = CoachProfileEditor.Services(location: locationService,
                                                   geocoder: geocoder,
                                                   currencyCode: { currency.currencyCode })
        return CoachProfileEditor(store: myCoach, names: profile, services: services, errorCenter: errorCenter, logger: logger)
    }

    /// The become-a-coach flow. With the coach stored the caller lands on the Coaching pane, at the tab's root.
    func makeCoachWizardModel() -> CoachWizardModel {
        CoachWizardModel(editor: makeCoachProfileEditor(),
                         logger: logger,
                         onDone: { [navigation] _ in navigation.showCoaches(.coaching) })
    }

    /// The Coaching pane: the coach's bookings, their answers and cancels, and the chat with whoever booked, which
    /// is pushed on the tab's path: the pane is the stack's root, and a landing must find the chat on the path.
    func makeCoachingDashboardViewModel() -> CoachingDashboardViewModel {
        CoachingDashboardViewModel(repository: bookingRepository,
                                   identity: identity,
                                   writer: bookingWriter,
                                   store: myCoach,
                                   conversations: makeConversationStarter(),
                                   changes: coachChanges,
                                   errorCenter: errorCenter,
                                   logger: logger,
                                   onConversation: { [navigation] in navigation.pushOnCoaches(ChatDestination(group: $0)) })
    }

    /// The coach's own schedule page. A tap on a requested half hour lands on the Coaching pane, where the
    /// requests stand first.
    func makeCoachingScheduleViewModel() -> CoachingScheduleViewModel {
        CoachingScheduleViewModel(repository: myCoachRepository,
                                  store: myCoach,
                                  changes: coachChanges,
                                  errorCenter: errorCenter,
                                  logger: logger,
                                  onOpenRequest: { [navigation] _ in navigation.showCoaches(.coaching) })
    }

    /// Find's filter as last set, forgotten on a fresh start (`-reset-session`) like Explore's.
    static func makeCoachFilterStore(startsFresh: Bool, defaults: UserDefaults, logger: any Logging) -> any CoachFilterStore {
        let store = UserDefaultsCoachFilterStore(defaults: defaults, logger: logger)
        if startsFresh { store.clear() }
        return store
    }
}
