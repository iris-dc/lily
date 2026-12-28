import Foundation
import Testing
@testable import lily

@MainActor
final class InMemorySessionStore: SessionStore {
    var stored: StoredSession?
    func load() -> StoredSession? { stored }
    func save(_ session: StoredSession) { stored = session }
    func clear() { stored = nil }
    var owedSignOuts: [String: Date] = [:]
    func loadOwedSignOuts() -> [String: Date] { owedSignOuts }
    func saveOwedSignOuts(_ owed: [String: Date]) { owedSignOuts = owed }
    var owedDeviceSweeps: [String: Date] = [:]
    func loadOwedDeviceSweeps() -> [String: Date] { owedDeviceSweeps }
    func saveOwedDeviceSweeps(_ owed: [String: Date]) { owedDeviceSweeps = owed }
}

@MainActor
final class FakeIdentityProvider: IdentityProvider {
    var currentUserID: String?

    init(currentUserID: String? = nil) {
        self.currentUserID = currentUserID
    }
}

/// What the session harnesses share: the controller and the held sleep its deadlines wait on.
@MainActor
protocol SessionStand {
    var controller: SessionController { get }
    var deadline: HeldSleep { get }
}

extension SessionStand {
    /// Lets the deadline of the attempt in flight pass, once its timer is waiting: released a turn early, a
    /// timer that had not started its wait would never be let go.
    func passTheDeadline(sourceLocation: SourceLocation = #_sourceLocation) async {
        await settle(until: { !deadline.held.isEmpty }, sourceLocation: sourceLocation)
        deadline.release()
    }

    /// Waits out whatever request has not ended yet, the ones queued behind it included.
    func theRequestsEnd() async {
        while let work = controller.flight?.work {
            _ = await work.value
            await Task.yield()
        }
    }
}

/// Builds a controller with fakes wired in; returns the collaborators for assertions. An attempt's deadline sleeps
/// on `deadline`, which holds until a test lets it pass, and the pause between two mails is read from `clock`.
@MainActor
struct SessionHarness: SessionStand {
    let auth = FakeAuthService()
    let store = InMemorySessionStore()
    let logger = SpyLogger()
    let deadline = HeldSleep()
    let clock = DateClock()
    let errorCenter: ErrorCenter
    let controller: SessionController

    init() {
        errorCenter = ErrorCenter(logger: logger)
        let deadline = deadline, clock = clock
        controller = SessionController(authService: auth,
                                       sessionStore: store,
                                       errorCenter: errorCenter,
                                       logger: logger,
                                       sleep: { try await deadline.sleep(for: $0) },
                                       now: { clock.now })
    }

    /// A second controller over the same doubles, for a test that seeds the store before the controller reads it.
    func makeController() -> SessionController {
        SessionController(authService: auth,
                          sessionStore: store,
                          errorCenter: errorCenter,
                          logger: logger,
                          sleep: { [deadline] in try await deadline.sleep(for: $0) },
                          now: { [clock] in clock.now })
    }

    /// Moves the clock past the pause between two mails, so the next one may be asked for.
    func passTheMailPause() {
        clock.advance(by: AppConfig.Auth.mailPause)
    }
}

/// Builds a list view model over fakes. Every collaborator not given is created here, in the body: a main-actor
/// default argument would be evaluated off the actor.
@MainActor
func makeEventListViewModel(scope: EventScope = .upcoming,
                            repository: FakeEventRepository,
                            identity: FakeIdentityProvider? = nil,
                            locationService: (any LocationService)? = nil,
                            changes: ChangeTracker? = nil,
                            errorCenter: ErrorCenter? = nil,
                            recorder: SpyInteractionRecorder? = nil,
                            logger: SpyLogger? = nil,
                            now: @escaping () -> Date = { .now },
                            sleep: @escaping Sleep = systemSleep,
                            initialFilter: EventFilter = EventFilter(),
                            filterStore: (any EventFilterStore)? = nil,
                            snapshots: (any ListSnapshotStore)? = nil) -> EventListViewModel {
    EventListViewModel(scope: scope,
                       repository: repository,
                       identity: identity ?? FakeIdentityProvider(),
                       locationService: locationService ?? MockLocationService(),
                       changes: changes ?? ChangeTracker(),
                       errorCenter: errorCenter ?? ErrorCenter(logger: SpyLogger()),
                       recorder: recorder ?? SpyInteractionRecorder(),
                       logger: logger ?? SpyLogger(),
                       now: now,
                       sleep: sleep,
                       initialFilter: initialFilter,
                       filterStore: filterStore ?? NoOpEventFilterStore(),
                       snapshots: snapshots ?? NoOpListSnapshotStore())
}

/// A `UserDefaults` suite of its own, removed with its last reference: tests that build the composition root never
/// share a stored session, and a unit run leaves no sessions, choices or filters in the simulator's container (cfprefsd
/// keeps an empty plist per suite behind).
final class TestDefaults: UserDefaults {
    let suiteName: String

    /// Not a parameterless `init?()`: it would override `UserDefaults.init()`, which is not failable.
    init?(id: UUID) {
        suiteName = "lily.tests.\(id.uuidString)"
        super.init(suiteName: suiteName)
    }

    deinit {
        // Through the standard instance, never `self`: a change posts a notification holding its receiver.
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }
}

func makeTestDefaults() -> UserDefaults {
    TestDefaults(id: UUID())!
}

/// The mock composition root the App suites start from: reset, mock auth and mock events, signed out.
@MainActor
func makeMockDependencies(extraArguments: [String] = []) -> AppDependencies {
    AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.resetSession,
                                            AppConfig.LaunchArguments.mockAuth,
                                            AppConfig.LaunchArguments.mockEvents] + extraArguments,
                                defaults: makeTestDefaults())
}

/// The previews' root (`AppDependencies.makeMock`) over a suite of its own that goes with it, so a unit run leaves
/// no `lily.preview.<uuid>` plist behind and never writes a test's choices into the host app's own defaults.
@MainActor
func makePreviewDependencies() -> AppDependencies {
    AppDependencies.makeMock(defaults: makeTestDefaults())
}

/// `makeMockDependencies` with the mock Apple user signed in.
@MainActor
func makeSignedInMockDependencies(extraArguments: [String] = []) async -> AppDependencies {
    let dependencies = makeMockDependencies(extraArguments: extraArguments)
    await dependencies.sessionController.signIn(with: .apple)
    return dependencies
}

/// Upper bound on the yields the `settle` helpers spend before they give up and fail.
private let settleYieldLimit = 1_000

/// Yields to the main actor until `condition` holds, so a held request is observably in flight (or observably
/// dropped) before the test goes on. Bounded, so a regression fails at the call site instead of hanging.
@MainActor
func settle(until condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async {
    // A synchronous condition cannot throw, so the awaited form never does here.
    try? await settle(untilAsync: condition, sourceLocation: sourceLocation)
}

/// Gives fire-and-forget work every chance to run, so "nothing more happened" can be asserted.
@MainActor
func drain(yields: Int = 20) async {
    for _ in 0..<yields { await Task.yield() }
}

/// `settle(until:)` for a condition that has to be awaited, such as a page read from a repository.
@MainActor
func settle(untilAsync condition: () async throws -> Bool,
            sourceLocation: SourceLocation = #_sourceLocation) async throws {
    var yields = 0
    var settled = try await condition()
    while !settled && yields < settleYieldLimit {
        await Task.yield()
        yields += 1
        settled = try await condition()
    }
    #expect(settled, "condition still false after \(settleYieldLimit) yields", sourceLocation: sourceLocation)
}

/// Keeps the last saved filter and counts the saves, so a test can see what a view model wrote.
@MainActor
final class InMemoryEventFilterStore: EventFilterStore {
    var stored: EventFilter?
    private(set) var saveCount = 0

    init(stored: EventFilter? = nil) {
        self.stored = stored
    }

    func load() -> EventFilter? { stored }

    func save(_ filter: EventFilter) {
        stored = filter
        saveCount += 1
    }

    func clear() {
        stored = nil
    }
}

/// Hand-advanced clock so TTL tests never sleep.
@MainActor
final class ManualClock {
    private(set) var now = ContinuousClock.now

    func advance(by duration: Duration) {
        now = now.advanced(by: duration)
    }
}

/// Snapshots in memory, through the backend's coding like the file store, so a round trip is the real one; `seed`
/// leaves a snapshot as a previous run would have, and every save and clear is counted.
final class InMemoryListSnapshotStore: ListSnapshotStore {
    private var files: [String: Data] = [:]
    private(set) var saveCount = 0
    private(set) var clearCount = 0
    private let encoder = APIJSONCoding.makeEncoder()
    private let decoder = APIJSONCoding.makeDecoder()

    /// The file names held, as the file store would name them.
    var storedFiles: Set<String> { Set(files.keys) }

    func load<Value: Decodable>(_ type: Value.Type, for key: ListSnapshotKey) -> Value? {
        files[key.fileName].flatMap { try? decoder.decode(Value.self, from: $0) }
    }

    func save<Value: Encodable>(_ value: Value, for key: ListSnapshotKey) {
        seed(value, for: key)
        saveCount += 1
    }

    func seed<Value: Encodable>(_ value: Value, for key: ListSnapshotKey) {
        files[key.fileName] = try? encoder.encode(value)
    }

    func clear() {
        files = [:]
        clearCount += 1
    }

    func sessionDidEnd() {
        clear()
    }
}
