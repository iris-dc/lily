import Foundation
@testable import lily

/// Every collaborator of the realtime controller and the chat view model, over fakes: one transport, one cache, one
/// store, a held sleep and a hand-moved clock. Jitter is pinned to the top of its range (`random` answers the upper
/// bound), so every backoff a test waits for is exact.
@MainActor
final class RealtimeHarness {
    let transport = FakeRealtimeTransport()
    let endpoint = FakeRealtimeEndpointProvider()
    let chat = FakeChatRepository()
    let groups = FakeGroupRepository()
    let inboxRepository = FakeInboxRepository()
    let events = FakeEventRepository()
    let eventChanges = ChangeTracker()
    let tournaments = FakeTournamentRepository()
    let tournamentChanges = ChangeTracker()
    let coachChanges = ChangeTracker()
    let pasteboard = SpyPasteboard()
    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    let changes = ChangeTracker()
    let logger = SpyLogger()
    let sleep = HeldSleep()
    let clock = DateClock()
    let recorder = SpyInteractionRecorder()
    let unread = UnreadCenter()
    let outbox = ChatOutbox()
    let meRepository = FakeMeRepository()
    let moderation = FakeModerationRepository()
    let uploader = FakeAttachmentUploader()
    let preparer = FakeMediaPreparer()
    let attachmentCache = FakeAttachmentCache()
    let errorCenter: ErrorCenter
    let store: MyGroupsStore
    let inbox: InboxStore
    let me: MeStore
    let blocks: BlockListStore
    let cache: InMemoryChatHistoryCache
    let catchUp: ChatCatchUp
    let clearer: ChatHistoryClearer
    let attachmentLoader: AttachmentLoader
    let controller: RealtimeSessionController

    init(tokens: FakeAuthTokenProvider? = nil) {
        errorCenter = ErrorCenter(logger: logger)
        store = MyGroupsStore(repository: groups, identity: identity, changes: changes, errorCenter: errorCenter, logger: logger)
        inbox = InboxStore(repository: inboxRepository, identity: identity, errorCenter: errorCenter, logger: logger)
        me = MeStore(repository: meRepository, identity: identity, logger: logger)
        blocks = BlockListStore(repository: moderation, identity: identity, logger: logger)
        cache = InMemoryChatHistoryCache(logger: logger)
        catchUp = ChatCatchUp(repository: chat, cache: cache, logger: logger)
        attachmentLoader = AttachmentLoader(repository: chat, cache: attachmentCache, logger: logger)
        let sleep = self.sleep
        let clock = self.clock
        controller = RealtimeSessionController(transport: transport,
                                               endpointProvider: endpoint,
                                               tokenProvider: tokens,
                                               identity: identity,
                                               store: store,
                                               cache: cache,
                                               catchUp: catchUp,
                                               unread: unread,
                                               inbox: inbox,
                                               groupChanges: changes,
                                               tournamentChanges: tournamentChanges,
                                               groupRepository: groups,
                                               errorCenter: errorCenter,
                                               logger: logger,
                                               now: { clock.now },
                                               sleep: { try await sleep.sleep(for: $0) },
                                               random: { $0.upperBound })
        controller.coachChanges = coachChanges
        controller.onRoomRemoved = { [outbox] groupID in outbox.discardAll(in: groupID) }
        clearer = ChatHistoryClearer(repository: chat,
                                     cache: cache,
                                     outbox: outbox,
                                     realtime: controller,
                                     unread: unread,
                                     errorCenter: errorCenter,
                                     logger: logger)
    }

    /// The app is active with the test user signed in.
    func connect() async {
        await controller.setDesired(active: true, user: TestFixtures.user)
    }

    /// Mine as `count` member groups g1...gN.
    static func mine(_ count: Int) -> [SportGroup] {
        (1...count).map { .fixture(id: "g\($0)", role: .member) }
    }

    func chatLogs(_ level: LogLevel? = nil) -> [String] {
        logger.messages(in: .chat, at: level)
    }

    func makeChatViewModel(for group: SportGroup) -> ChatViewModel {
        ChatViewModel(group: group,
                      repository: chat,
                      groups: groups,
                      links: SystemRowLinks(events: events,
                                            tournaments: tournaments,
                                            eventChanges: eventChanges,
                                            tournamentChanges: tournamentChanges,
                                            coachChanges: coachChanges),
                      pasteboard: pasteboard,
                      cache: cache,
                      realtime: controller,
                      catchUp: catchUp,
                      unread: unread,
                      me: me,
                      blocks: blocks,
                      attachments: makeAttachmentComposer(for: group),
                      attachmentLoader: attachmentLoader,
                      identity: identity,
                      errorCenter: errorCenter,
                      outbox: outbox,
                      recorder: recorder,
                      logger: logger,
                      now: { [clock] in clock.now },
                      // A pause of no length (the lost race's, in these suites) is not held; every other wait is.
                      sleep: { [sleep] in if $0 > .zero { try await sleep.sleep(for: $0) } },
                      tryAgainDelay: .zero)
    }

    /// Mine holding `group`, its room cached as `room` when given, the controller connected and the chat built;
    /// `appear` opens it as the screen would.
    func openChat(for group: SportGroup, room: ChatRoomState? = nil, appear: Bool = true) async -> ChatViewModel {
        groups.result = .success([group])
        if let room { cache.store(room, for: group.id) }
        await connect()
        let viewModel = makeChatViewModel(for: group)
        if appear { await viewModel.appear() }
        return viewModel
    }

    func makeAttachmentComposer(for group: SportGroup,
                                maxPerMessage: Int = AppConfig.Chat.Attachments.maxPerMessage) -> AttachmentComposerModel {
        AttachmentComposerModel(groupID: group.id,
                                caps: .caps(for: group),
                                repository: chat,
                                uploader: uploader,
                                preparer: preparer,
                                cache: attachmentCache,
                                errorCenter: errorCenter,
                                logger: logger,
                                maxPerMessage: maxPerMessage)
    }

    /// `drain()` under the name the chat suites read off the harness.
    func yield() async {
        await drain()
    }

    /// Reads what the controller hands the room's consumers from now on.
    func sink(for groupID: String) -> EnvelopeSink {
        EnvelopeSink(groupID: groupID, controller: controller)
    }
}

/// What the room's consumers were handed, in order: a test that posts a foreign envelope before a valid one knows,
/// once the valid one is here, that the foreign one was judged.
@MainActor
final class EnvelopeSink {
    private(set) var received: [RealtimeEnvelope] = []
    private var reader: Task<Void, Never>?

    var messageIDs: [String] {
        received.compactMap { envelope in
            if case .message(let message) = envelope { message.id } else { nil }
        }
    }

    init(groupID: String, controller: RealtimeSessionController) {
        let stream = controller.news(for: groupID)
        reader = Task { @MainActor [weak self] in
            for await news in stream {
                if case .event(let envelope) = news { self?.received.append(envelope) }
            }
        }
    }

    deinit {
        reader?.cancel()
    }
}
