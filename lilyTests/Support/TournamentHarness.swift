import Foundation
@testable import lily

/// The collaborators every tournament view model shares, over fakes: one identity, one fake repository, one error
/// center every failure funnels into. Collaborators are created in the body: a main-actor default argument would run
/// off the actor.
@MainActor
final class TournamentHarness: LoadsGroups {
    /// `nonisolated`: read by `@Test(arguments:)` off the actor.
    nonisolated static let now = TestFixtures.offTheHour

    let repository = FakeTournamentRepository()
    let groupRepository = FakeGroupRepository()
    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    let changes = ChangeTracker()
    /// The store's own tracker; `changes` is the one the tournament view models bump.
    let groupChanges = ChangeTracker()
    let logger = SpyLogger()
    let recorder = SpyInteractionRecorder()
    /// No tournament view model touches it since the chat opens in place; `openChat`'s test pins exactly that.
    let navigation = AppNavigation()
    let errorCenter: ErrorCenter
    let groups: MyGroupsStore
    /// Told of the rooms a detail ended on this device (a chat left after the start).
    let rooms = SpyRoomEnding()
    private let recordedTournaments = Recorded<Tournament>()
    private let recordedDetails = Recorded<TournamentDetail>()
    /// The stay of the app and the moment a detail view model reads; a test moves them as the app would.
    var stay = 0
    var moment = TournamentHarness.now

    var presentedError: AppError? { errorCenter.current?.error }
    /// What the view models handed on: every `Tournament` from a detail's `onChange`, every `TournamentDetail` from a
    /// create's `onCreated` or an edit's `onChange`.
    var sink: (tournaments: [Tournament], details: [TournamentDetail]) {
        (recordedTournaments.values, recordedDetails.values)
    }

    init() {
        errorCenter = ErrorCenter(logger: logger)
        groups = MyGroupsStore(repository: groupRepository,
                               identity: identity,
                               changes: groupChanges,
                               errorCenter: errorCenter,
                               logger: logger)
        repository.organizerUserID = TestFixtures.user.id
    }

    func logs(_ level: LogLevel? = nil) -> [String] {
        logger.messages(in: .tournaments, at: level)
    }

    func makeListViewModel(scope: TournamentScope,
                           locationService: (any LocationService)? = nil,
                           now: (() -> Date)? = nil,
                           preloader: (any TournamentDetailPreloading)? = nil) -> TournamentListViewModel {
        TournamentListViewModel(scope: scope,
                                repository: repository,
                                identity: identity,
                                locationService: locationService ?? MockLocationService(),
                                changes: changes,
                                errorCenter: errorCenter,
                                logger: logger,
                                now: now ?? { Self.now },
                                preloader: preloader ?? NoOpTournamentDetailPreloader())
    }

    /// `onChange` records the tournament in `sink.tournaments`, then does what a stack root would: the given closure
    /// (Home passes its Mine list's `replace`), else the `changes` bump `GroupDestinations` hands every other root.
    func makeDetailViewModel(for destination: TournamentDestination,
                             pushOptIn: (any PushOptIn)? = nil,
                             cache: (any TournamentDetailCache)? = nil,
                             onChange: (@MainActor (Tournament) -> Void)? = nil) -> TournamentDetailViewModel {
        let recorded = recordedTournaments
        let changes = self.changes
        let places = ShellPlaceKeeper(over: navigation, identity: identity, logger: logger)
        let roomOpener = RoomChatOpener(groupRepository: groupRepository, myGroups: groups, places: places)
        return TournamentDetailViewModel(destination: destination,
                                         repository: repository,
                                         roomOpener: roomOpener,
                                         rooms: rooms,
                                         myGroups: groups,
                                         identity: identity,
                                         changes: changes,
                                         errorCenter: errorCenter,
                                         recorder: recorder,
                                         logger: logger,
                                         tryAgainDelay: .zero,
                                         now: { [weak self] in self?.moment ?? Self.now },
                                         stay: { [weak self] in self?.stay ?? 0 },
                                         pushOptIn: pushOptIn ?? NoPushOptIn(),
                                         cache: cache ?? NoOpTournamentDetailCache(),
                                         onChange: { tournament in
                                             recorded.record(tournament)
                                             if let onChange { onChange(tournament) } else { changes.recordChange() }
                                         })
    }

    /// A detail view model with its tournament loaded: the fixture detail is stored under the destination's id first.
    func loadedDetailViewModel(_ tournament: Tournament,
                               entries: [TournamentEntry] = [.fixture()],
                               for destination: TournamentDestination,
                               pushOptIn: (any PushOptIn)? = nil) async -> TournamentDetailViewModel {
        repository.details[destination.id] = .fixture(tournament: tournament, entries: entries)
        let viewModel = makeDetailViewModel(for: destination, pushOptIn: pushOptIn)
        await viewModel.load()
        return viewModel
    }

    func makeCreateViewModel(locationService: (any LocationService)? = nil,
                             geocoder: (any GeocodingService)? = nil,
                             lockedGroup: EventGroupRef? = nil,
                             pushOptIn: (any PushOptIn)? = nil) -> CreateTournamentViewModel {
        CreateTournamentViewModel(repository: repository,
                                  identity: identity,
                                  locationService: locationService ?? MockLocationService(),
                                  geocoder: geocoder ?? MockGeocodingService(),
                                  groups: groups,
                                  errorCenter: errorCenter,
                                  logger: logger,
                                  now: { Self.now },
                                  pushOptIn: pushOptIn ?? NoPushOptIn(),
                                  lockedGroup: lockedGroup,
                                  tryAgainDelay: .zero,
                                  onCreated: recordedDetails.record)
    }

    func makeEditViewModel(for tournament: Tournament) -> EditTournamentViewModel {
        EditTournamentViewModel(tournament: tournament,
                                repository: repository,
                                errorCenter: errorCenter,
                                logger: logger,
                                tryAgainDelay: .zero,
                                now: { Self.now },
                                onChange: recordedDetails.record)
    }
}
