import Foundation
import Testing
@testable import lily

@MainActor
struct DeviceRepositoryTests {
    private let client = FakeAPIClient()
    private let token = String(repeating: "ab", count: 32)

    private var remote: RemoteDeviceRepository { RemoteDeviceRepository(client: client) }

    @Test func registerPutsThePayloadToTheDevicesRoute() async throws {
        let payload = DeviceRegistrationPayload(token: token,
                                                platform: "ios",
                                                environment: .sandbox,
                                                appVersion: "1.0 (42)",
                                                locale: "en",
                                                mutedKinds: ["event_reminder"])
        let stored = DeviceRegistration(token: token, environment: .sandbox, registeredAt: .now)
        client.responses = [stored]

        #expect(try await remote.register(payload) == stored)
        let request = try #require(client.requests.first)
        #expect(request.method == .put && request.path == "/api/me/devices")
        #expect(request.body as? DeviceRegistrationPayload == payload)
    }

    @Test func unregisterDeletesTheTokensRoute() async throws {
        client.responses = [DeviceRemoval(token: token, removed: true)]

        #expect(try await remote.unregister(token: token).removed)
        let request = try #require(client.requests.first)
        #expect(request.method == .delete && request.path == "/api/me/devices/\(token)" && request.body == nil)
    }

    /// The backend answers `204` with nothing in it, whether the account had devices or not. The sweep names
    /// the time the sessions ended as an ISO-8601 instant to the second in UTC, which the backend reads as the
    /// latest registration it removes.
    @Test func unregisterAllDeletesTheDevicesRouteBeforeTheNamedInstantAndReadsNoBody() async throws {
        client.responses = [NoContent.empty]

        try await remote.unregisterAll(before: Date(timeIntervalSince1970: 1_800_000_000.75))

        let request = try #require(client.requests.first)
        #expect(request.method == .delete && request.path == "/api/me/devices" && request.body == nil)
        #expect(request.queryItems == [URLQueryItem(name: "before", value: "2027-01-15T08:00:00Z")])
        #expect(client.requests.count == 1)
    }

    @Test func aRefusedSweepFallsBackToUnknownAndAnExpiredSessionIsItself() async {
        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.unknown) { try await remote.unregisterAll(before: .now) }

        client.error = APIError.http(status: 401, body: nil)
        await #expect(throws: AppError.sessionExpired) { try await remote.unregisterAll(before: .now) }
    }

    /// Only the route's own fallback; the shared mapping of `send(_:failingWith:)` has tests of its own.
    @Test func unnamedFailuresFallBackToUnknown() async {
        client.error = APIError.http(status: 400, body: APIErrorBody(code: "VALIDATION_FAILED", message: "m"))
        let payload = DeviceRegistrationPayload(token: "x",
                                                platform: "ios",
                                                environment: .sandbox,
                                                appVersion: "1",
                                                locale: "en",
                                                mutedKinds: [])

        await #expect(throws: AppError.unknown) { try await remote.register(payload) }
    }

    @Test func theMockRefusesGuestsAndRemembersRegistrations() async throws {
        let identity = FakeIdentityProvider()
        let mock = MockDeviceRepository(identity: identity, logger: SpyLogger())
        let payload = DeviceRegistrationPayload(token: token.uppercased(),
                                                platform: "ios",
                                                environment: .sandbox,
                                                appVersion: "1",
                                                locale: "en",
                                                mutedKinds: [])
        await #expect(throws: AppError.sessionExpired) { try await mock.register(payload) }

        identity.currentUserID = TestFixtures.user.id
        let registration = try await mock.register(payload)

        #expect(registration.token == token && mock.registrations == [payload])
        #expect(try await mock.unregister(token: token).removed)
        #expect(try await mock.unregister(token: token).removed == false)
    }

    /// Like the backend: a sweep takes the devices last registered before the instant it names and leaves the
    /// ones registered since; a guest is refused.
    @Test func theMockSweepsTheDevicesRegisteredBeforeTheInstantAndRefusesGuests() async throws {
        let identity = FakeIdentityProvider()
        let clock = DateClock()
        let mock = MockDeviceRepository(identity: identity, logger: SpyLogger(), now: { clock.now })
        await #expect(throws: AppError.sessionExpired) { try await mock.unregisterAll(before: clock.now) }
        func register(_ name: String) async throws {
            _ = try await mock.register(DeviceRegistrationPayload(token: name,
                                                                  platform: "ios",
                                                                  environment: .sandbox,
                                                                  appVersion: "1",
                                                                  locale: "en",
                                                                  mutedKinds: []))
        }

        identity.currentUserID = TestFixtures.user.id
        let later = String(repeating: "cd", count: 32)
        try await register(token)
        let ended = clock.now.addingTimeInterval(.minute)
        clock.now = ended.addingTimeInterval(.day)
        try await register(later)

        try await mock.unregisterAll(before: ended)
        #expect(mock.registrations.map(\.token) == [later], "the device registered since the sessions ended stays")

        try await mock.unregisterAll(before: clock.now.addingTimeInterval(1))
        try await mock.unregisterAll(before: clock.now.addingTimeInterval(1))
        #expect(mock.registrations.isEmpty)
    }

    /// Laurel's `push.devices.retention` is P90D: a removal or a sweep owed for longer has no row left.
    @Test func aDeviceRowLivesNinetyDaysAsAtTheBackend() {
        #expect(AppConfig.Push.deviceRowLifetime == 90 * 24 * 60 * 60)
    }
}
