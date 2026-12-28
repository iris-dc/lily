import Foundation
@testable import lily

@MainActor
final class SpyPasteboard: Pasteboard {
    private(set) var copied: [String] = []
    /// What was copied as a secret, with the time it may stay; it counts among `copied` too.
    private(set) var secrets: [(text: String, lifetime: TimeInterval)] = []

    func copy(_ text: String) {
        copied.append(text)
    }

    func copy(secret text: String, for lifetime: TimeInterval) {
        copied.append(text)
        secrets.append((text, lifetime))
    }
}

/// Counts calls made through a closure a struct suite hands out, since the suite cannot write back into itself.
@MainActor
final class CallCounter {
    private(set) var count = 0

    func increment() {
        count += 1
    }
}

/// The collaborators every groups and inbox view model shares, over fakes: one identity, one store, one inbox, one
/// error center every failure funnels into. Collaborators are created in the body: a main-actor default argument
/// would run off the actor.
@MainActor
final class GroupHarness {
    let repository = FakeGroupRepository()
    let invites = FakeInviteRepository()
    let inboxRepository = FakeInboxRepository()
    let events = FakeEventRepository()
    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    /// Answers no position until a test sets `result`, so Discover sends none by default.
    let location = FakeLocationService()
    let changes = ChangeTracker()
    let tournamentChanges = ChangeTracker()
    let eventChanges = ChangeTracker()
    let logger = SpyLogger()
    let recorder = SpyInteractionRecorder()
    let pasteboard = SpyPasteboard()
    /// The rooms a group's detail ended on this device.
    let rooms = SpyRoomEnding()
    let navigation = AppNavigation()
    let bookingNotices = SpyBookingNoticeOpener()
    let packNotices = SpyPackNoticeOpener()
    let sink = Recorded<SportGroup>()
    let errorCenter: ErrorCenter
    let store: MyGroupsStore
    let inbox: InboxStore

    var changed: [SportGroup] { sink.values }
    var presentedError: AppError? { errorCenter.current?.error }

    /// `snapshots` is where Mine keeps its last answer; a suite pinning that nothing is written passes an in-memory one.
    init(snapshots: (any ListSnapshotStore)? = nil) {
        errorCenter = ErrorCenter(logger: logger)
        store = MyGroupsStore(repository: repository,
                              identity: identity,
                              changes: changes,
                              errorCenter: errorCenter,
                              logger: logger,
                              snapshots: snapshots ?? NoOpListSnapshotStore())
        inbox = InboxStore(repository: inboxRepository, identity: identity, errorCenter: errorCenter, logger: logger)
    }

    func logs(_ level: LogLevel? = nil) -> [String] {
        logger.messages(in: .groups, at: level)
    }

    func inboxLogs(_ level: LogLevel? = nil) -> [String] {
        logger.messages(in: .inbox, at: level)
    }

    func tournamentLogs(_ level: LogLevel? = nil) -> [String] {
        logger.messages(in: .tournaments, at: level)
    }

    /// The shell's place check over the harness's navigation and its caller, whom a test moves.
    var places: ShellPlaceKeeper {
        ShellPlaceKeeper(over: navigation, identity: identity, logger: logger)
    }

    func makeInboxViewModel() -> InboxViewModel {
        let opener = EventOpener(events: events, navigation: navigation, places: places, errorCenter: errorCenter, logger: logger)
        return InboxViewModel(store: inbox,
                              repository: inboxRepository,
                              opener: opener,
                              myGroups: store,
                              groupRepository: repository,
                              tournamentChanges: tournamentChanges,
                              eventChanges: eventChanges,
                              bookingNotices: bookingNotices,
                              packNotices: packNotices,
                              identity: identity,
                              places: places,
                              navigation: navigation,
                              errorCenter: errorCenter,
                              logger: logger,
                              tryAgainDelay: .zero)
    }

    /// An `InboxViewModel` over an inbox holding `items`, already appeared.
    func openInbox(_ items: [InboxItem]) async -> InboxViewModel {
        inboxRepository.pages = [.fixture(items)]
        inboxRepository.items = items
        let viewModel = makeInboxViewModel()
        await viewModel.appear()
        return viewModel
    }

    /// The repository stores `group`, so writes and refetches answer from it until a test changes `result`.
    func makeGroupDetailViewModel(_ group: SportGroup,
                                  context: GroupDetailContext = .standalone,
                                  now: Date = Date(timeIntervalSince1970: 1_800_000_000)) -> GroupDetailViewModel {
        repository.result = .success([group])
        return GroupDetailViewModel(group: group,
                                    context: context,
                                    repository: repository,
                                    identity: identity,
                                    store: store,
                                    rooms: rooms,
                                    errorCenter: errorCenter,
                                    recorder: recorder,
                                    logger: logger,
                                    tryAgainDelay: .zero,
                                    now: { now })
    }

    /// The roster of `group`, stored in the repository like the detail's; what it hands on lands in `changed`.
    func makeMembersViewModel(group: SportGroup) -> MembersViewModel {
        repository.result = .success([group])
        return MembersViewModel(group: group,
                                repository: repository,
                                identity: identity,
                                errorCenter: errorCenter,
                                logger: logger,
                                tryAgainDelay: .zero,
                                onChange: sink.record)
    }

    func makeInvitePeopleViewModel(for group: SportGroup) -> InvitePeopleViewModel {
        makeInvitePeopleViewModel(for: .group(id: group.id))
    }

    func makeInvitePeopleViewModel(for target: InviteTarget) -> InvitePeopleViewModel {
        InvitePeopleViewModel(target: target, repository: invites, errorCenter: errorCenter, logger: logger, tryAgainDelay: .zero)
    }

    /// `snapshots` is optional because a main-actor default value cannot be built in the parameter list.
    func makeDiscoverGroupsViewModel(sleep: @escaping Sleep = systemSleep,
                                     snapshots: (any ListSnapshotStore)? = nil) -> DiscoverGroupsViewModel {
        DiscoverGroupsViewModel(changes: changes,
                                repository: repository,
                                identity: identity,
                                locationService: location,
                                errorCenter: errorCenter,
                                recorder: recorder,
                                logger: logger,
                                sleep: sleep,
                                snapshots: snapshots ?? NoOpListSnapshotStore())
    }
}
