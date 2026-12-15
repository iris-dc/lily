import Foundation

/// The repositories of the coaches feature, built together in `Repositories` so a mock run stays in memory
/// throughout: the four boundaries answer from the Laurel backend, or from one mock world.
struct CoachRepositories {
    /// The anonymous reads: the list, a coach's page, slots and reviews.
    let coaches: any CoachRepository
    /// The caller's own coach, its schedule and per-date hours.
    let myCoach: any MyCoachRepository
    let bookings: any BookingRepository
    /// Session packs: asking for one, the caller's packs on each side and the answers.
    let packs: any PackRepository
    /// Whether the review prompt is raised over the shell by itself: always against the backend, and in a mock run
    /// only when the launch asks for it, so no other walk of the mock world meets a sheet.
    var raisesReviewPrompt = true

    /// `logger` is where the packs boundary says that the backend serves no packs yet.
    static func remote(client: any APIClient, logger: any Logging) -> CoachRepositories {
        CoachRepositories(coaches: RemoteCoachRepository(client: client),
                          myCoach: RemoteMyCoachRepository(client: client),
                          bookings: RemoteBookingRepository(client: client),
                          packs: RemotePackRepository(client: client, logger: logger))
    }

    /// One mock world behind all four, so a request holds its time on the coach's slots and a review moves the
    /// rating; the inbox, chat and moderation mocks read the same world.
    static func mock(world: MockCoachRepository, raisesReviewPrompt: Bool = false) -> CoachRepositories {
        CoachRepositories(coaches: world,
                          myCoach: world,
                          bookings: world,
                          packs: world,
                          raisesReviewPrompt: raisesReviewPrompt)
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
    /// The one source of the caller's packs, the ones they asked for and the ones asked of them as a coach.
    /// Built here, for the booking writer: a write on a pack's session moves that pack's count. The pack
    /// writes are in `PackDependencies`, which holds this same store.
    let myPacks: MyPacksStore
    /// What the booking writes answered for the caller as a coach, which the Coaching pane shows at once.
    let coachAnswers: CoachAnswerLedger
    /// Where every screen sends a booking write: the booking writer, which also keeps what it answers for the
    /// coach's side.
    let bookingWriter: any BookingWriting
    /// The review sheet's one presentation and the prompt that raises it.
    let reviewPrompt: ReviewPrompt
    /// Where a notice about a booking or a pack leads.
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
        let myPacks = MyPacksStore(repository: repositories.packs,
                                   identity: identity,
                                   changes: changes,
                                   errorCenter: errorCenter,
                                   logger: logger)
        self.myPacks = myPacks
        let coachAnswers = CoachAnswerLedger(logger: logger)
        self.coachAnswers = coachAnswers
        let writer = BookingWriter(repository: repositories.bookings,
                                   store: myBookings,
                                   packs: myPacks,
                                   changes: changes,
                                   identity: identity,
                                   errorCenter: errorCenter,
                                   logger: logger)
        bookingWriter = CoachSideBookingWriter(writer: writer, answers: coachAnswers, identity: identity, changes: changes)
        reviewPrompt = ReviewPrompt(bookings: myBookings,
                                    identity: identity,
                                    snapshots: snapshots,
                                    probe: WindowPresentationProbe(),
                                    raisesPrompt: repositories.raisesReviewPrompt && navigation.shows(.coaches),
                                    logger: logger)
        bookingNotices = BookingNoticeOpener(coach: myCoach, changes: changes, navigation: navigation, logger: logger)
        let ahead = Self.makeFetchAhead(of: repositories.coaches, identity: identity, changes: changes, logger: logger)
        (cache, preloader) = (ahead.cache, ahead.preloader)
        // The review is the shell's second sheet: a route that lowers the profile sheet lowers it too.
        navigation.lowersReviewSheet = { [reviewPrompt] in reviewPrompt.lower() }
    }

    /// The session's cache of coaches and the fetch-ahead that fills it.
    private static func makeFetchAhead(of repository: any CoachRepository,
                                       identity: any IdentityProvider,
                                       changes: ChangeTracker,
                                       logger: any Logging) -> (cache: InMemoryCoachCache, preloader: CoachPreloader) {
        let cache = InMemoryCoachCache(logger: logger)
        return (cache, CoachPreloader(repository: repository, cache: cache, identity: identity, changes: changes, logger: logger))
    }

    /// Everything here that holds state for the signed-in user; `SessionController` tells them when the session
    /// ends. The fetch-ahead and the cache it fills are told in one turn, so their order decides nothing. The
    /// caller's packs are told through `PackDependencies`, once.
    var sessionObservers: [any SessionObserver] { [myBookings, myCoach, reviewPrompt, preloader, cache, coachAnswers] }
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

    /// What a notice about a booking or a pack of sessions reaches, wired once the coaches collaborators exist: a
    /// tapped notification opens its pane, and a notice that arrives live in the inbox makes everything of coaches
    /// stale, so My sessions and the Coaching pane show what it says; so does a session's or a pack's row that
    /// arrives for a conversation that is not open. The profile's rename is wired here too.
    func wireBookingNotices() {
        push.coordinator.bookingNotices = coaches.bookingNotices
        push.coordinator.packNotices = packNotices
        let changes = coaches.changes
        groups.inbox.onLiveItem = { item in
            if item.booking != nil || item.pack != nil { changes.recordChange() }
        }
        groups.realtime.coachChanges = changes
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
                           geocoder: geocoder,
                           onChange: lists.coaches.replace,
                           onConversation: { [navigation] in navigation.pushOnCoaches(ChatDestination(group: $0)) })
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
                               offerID: destination.offerID,
                               repository: coachRepository,
                               writer: bookingWriter,
                               bookings: myBookings,
                               packs: myPacks,
                               changes: coachChanges,
                               errorCenter: errorCenter,
                               messaging: makeSessionMessenger(),
                               logger: logger,
                               onBooked: { [navigation] _ in navigation.showCoaches(.mySessions) })
    }

    /// My sessions: the bookings store as an agenda, the cancel of a booking, the fetch-ahead of the cards'
    /// coaches, and where the cards lead: the session's own page and the conversation with its coach, both on
    /// the tab's stack.
    func makeMySessionsViewModel() -> MySessionsViewModel {
        MySessionsViewModel(store: myBookings,
                            writer: bookingWriter,
                            logger: logger,
                            preloader: coachPreloader,
                            routes: MySessionsViewModel.Routes(messaging: makeSessionMessenger(),
                                                               identity: identity,
                                                               navigation: navigation))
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

    /// The become-a-coach flow. With the coach stored the caller lands on the Coaching pane, at the tab's root,
    /// under the flow's end, which offers the notification permission and leads on to the pane or to the
    /// schedule over it, where single days are blocked.
    func makeCoachWizardModel() -> CoachWizardModel {
        CoachWizardModel(editor: makeCoachProfileEditor(),
                         logger: logger,
                         notifications: makeNotificationsViewModel(),
                         onDone: { [navigation] _ in navigation.showCoaches(.coaching) },
                         onSchedule: { [navigation] in navigation.pushOnCoaches(CoachingDestination.schedule) })
    }

    /// Find's filter as last set, forgotten on a fresh start (`-reset-session`) like Explore's.
    static func makeCoachFilterStore(startsFresh: Bool, defaults: UserDefaults, logger: any Logging) -> any CoachFilterStore {
        let store = UserDefaultsCoachFilterStore(defaults: defaults, logger: logger)
        if startsFresh { store.clear() }
        return store
    }
}
