import Foundation
import Testing
@testable import lily

/// A scripted registrar: the permission as the test sets it, a token or a refusal, and counts of what was asked.
@MainActor
final class FakePushRegistrar: PushRegistrar {
    var status: PushAuthorization = .authorized
    /// What the prompt answers; granting also moves `status`.
    var grants = true
    var token = String(repeating: "cd", count: 32)
    var tokenError: PushRegistrationError?
    private(set) var requestCount = 0
    private(set) var tokenRequestCount = 0
    /// How often the system was told to deliver nothing, and to remove what it had delivered.
    private(set) var stopCount = 0
    private(set) var removedDeliveredCount = 0
    /// Whether the system delivers to the app: on once a token is handed out, off once it is told to stop.
    private(set) var delivers = false

    func authorization() async -> PushAuthorization {
        status
    }

    func requestAuthorization() async -> Bool {
        requestCount += 1
        if grants { status = .authorized } else { status = .denied }
        return grants
    }

    func deviceToken() async throws -> String {
        tokenRequestCount += 1
        if let tokenError { throw tokenError }
        delivers = true
        return token
    }

    func stopDelivery() {
        stopCount += 1
        delivers = false
    }

    func removeDelivered() {
        removedDeliveredCount += 1
    }
}

/// Records registrations and removals and fails them on demand. While `holdsRequests`, `register` and `unregister`
/// record the call and then suspend until `releaseRequests()`.
@MainActor
final class FakeDeviceRepository: DeviceRepository, HoldsRequests {
    var registerError: AppError?
    var unregisterError: AppError?
    /// Runs once a registration is recorded, before it is answered: where a test lets the session change meanwhile.
    var onRegister: () -> Void = {}
    let hold = RequestHold()
    private(set) var registrations: [DeviceRegistrationPayload] = []
    private(set) var unregisteredTokens: [String] = []
    /// How often the account's devices were swept at once, the time each sweep named, and what refuses it.
    private(set) var sweepCount = 0
    private(set) var sweptBefore: [Date] = []
    var sweepError: AppError?
    /// What was asked, in order: `register`, `unregister`, `sweep`.
    private(set) var calls: [String] = []

    func register(_ payload: DeviceRegistrationPayload) async throws -> DeviceRegistration {
        if let registerError { throw registerError }
        registrations.append(payload)
        calls.append("register")
        onRegister()
        try await hold.waitOrThrow()
        return DeviceRegistration(token: payload.token.lowercased(), environment: payload.environment, registeredAt: .now)
    }

    func unregister(token: String) async throws -> DeviceRemoval {
        if let unregisterError { throw unregisterError }
        unregisteredTokens.append(token)
        calls.append("unregister")
        try await hold.waitOrThrow()
        return DeviceRemoval(token: token, removed: true)
    }

    func unregisterAll(before moment: Date) async throws {
        if let sweepError { throw sweepError }
        sweepCount += 1
        sweptBefore.append(moment)
        calls.append("sweep")
        try await hold.waitOrThrow()
    }
}

/// The sweeps a sign-out everywhere left owed, by user id as the coordinator asks, each with the time its
/// sessions ended (`endedAt`, an hour before the harness's clock unless a test says otherwise).
@MainActor
final class FakeDeviceSweepDebts: DeviceSweepDebts {
    var owing: Set<String> = []
    var endedAt = PushHarness.now.addingTimeInterval(-.hour)
    private(set) var settled: [String] = []
    private(set) var settledMoments: [Date] = []

    func owedDeviceSweep(of userID: String) -> Date? { owing.contains(userID) ? endedAt : nil }

    func settleDeviceSweep(of userID: String, endedAt moment: Date) {
        owing.remove(userID)
        settled.append(userID)
        settledMoments.append(moment)
    }
}

/// A coordinator over fakes, with its own relay and defaults suite so nothing leaks between tests.
@MainActor
final class PushHarness {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)

    let registrar = FakePushRegistrar()
    let devices = FakeDeviceRepository()
    let sweeps = FakeDeviceSweepDebts()
    let events = FakeEventRepository()
    let tournaments = FakeTournamentRepository()
    /// What the tournament opener keeps of the detail it fetched for the screen it pushes.
    let tournamentDetails = InMemoryTournamentDetailCache(logger: SpyLogger())
    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    let navigation = AppNavigation()
    /// The pause every coordinator and relay built here waits on, held and released by the test.
    let sleep: HeldSleep
    let relay: PushEventRelay
    let defaults = makeTestDefaults()
    /// This device's mutes, over the same defaults the coordinator stores its registration in.
    private(set) lazy var preferences = NotificationPreferences(defaults: defaults)
    let logger = SpyLogger()
    let clock = DateClock(PushHarness.now)
    /// What the coordinator registers as the device's language; a test changes it to see a registration repeated.
    var languageCode = "en"
    /// The session check a tap waits for; answered already unless a test hands in a session's own.
    var confirmSession: () async -> Void = {}
    let errorCenter: ErrorCenter
    /// Built with the harness, so the relay's tap handler is set before a test taps.
    private(set) lazy var coordinator: PushCoordinator = makeCoordinator()

    init() {
        let sleep = HeldSleep()
        self.sleep = sleep
        relay = PushEventRelay { try await sleep.sleep(for: $0) }
        errorCenter = ErrorCenter(logger: logger)
        _ = coordinator
    }

    /// `sleep` as the seam the coordinator and the relay take.
    var pause: Sleep {
        { [sleep] in try await sleep.sleep(for: $0) }
    }

    /// Another coordinator over the same defaults, as a relaunch would build; a relay or repository of its own on
    /// request.
    func makeCoordinator(relay: PushEventRelay? = nil, devices: (any DeviceRepository)? = nil) -> PushCoordinator {
        PushCoordinator(registrar: registrar,
                        devices: devices ?? self.devices,
                        sweeps: sweeps,
                        preferences: preferences,
                        identity: identity,
                        confirmSession: { [weak self] in await self?.confirmSession() },
                        opener: makeOpener(),
                        tournamentOpener: makeTournamentOpener(),
                        relay: relay ?? self.relay,
                        defaults: defaults,
                        appVersion: AppVersion(marketing: "1.0", build: "42"),
                        languageCode: { [weak self] in self?.languageCode ?? "en" },
                        sleep: pause,
                        logger: logger,
                        now: { [clock] in clock.now })
    }

    func makeOpener() -> EventOpener {
        EventOpener(events: events,
                    navigation: navigation,
                    places: ShellPlaceKeeper(over: navigation, identity: identity, logger: logger),
                    errorCenter: errorCenter,
                    logger: logger)
    }

    func makeTournamentOpener() -> TournamentOpener {
        TournamentOpener(tournaments: tournaments,
                         navigation: navigation,
                         places: ShellPlaceKeeper(over: navigation, identity: identity, logger: logger),
                         cache: tournamentDetails,
                         errorCenter: errorCenter,
                         logger: logger)
    }

    func logs(_ level: LogLevel? = nil) -> [String] {
        logger.messages(in: .push, at: level)
    }
}

/// Counts how often a view model offered the reminder permission. `onOffer` runs first, so a test can read the view
/// model's state at the moment of the offer; with `holdsRequests` the offer then waits, as the system prompt does.
@MainActor
final class SpyPushOptIn: PushOptIn, HoldsRequests {
    var onOffer: () -> Void = {}
    private(set) var offerCount = 0
    let hold = RequestHold()

    func offerReminders() async {
        onOffer()
        offerCount += 1
        await hold.wait()
    }
}

/// Records the syncs a flipped mute asks for.
@MainActor
final class FakePushSyncing: PushSyncing {
    private(set) var syncCount = 0

    func sync() async {
        syncCount += 1
    }
}

/// Records the permission offers the screen's enable button makes.
@MainActor
final class FakePushOptIn: PushOptIn {
    private(set) var offerCount = 0

    func offerReminders() async {
        offerCount += 1
    }
}
