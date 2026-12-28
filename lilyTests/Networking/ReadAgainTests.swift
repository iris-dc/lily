import Foundation
import Synchronization
import Testing
@testable import lily

/// A read the backend asks to be made again (`409 TRY_AGAIN`: a positioned listing turned away at once while the
/// backend is flooded, a row a write holds) is made once more by the client, after the wait the answer names. A
/// write is never repeated here: its one repeat is its screen's.
@MainActor
struct ReadAgainTests {
    private let logger = SpyLogger()
    private let pause = HeldSleep()
    nonisolated private static let busy = #"{"code":"TRY_AGAIN","message":"Try again"}"#
    nonisolated private static let profile = #"{"userId":"u-1","displayName":"Jane","createdAt":"2026-09-01T10:00:00Z"}"#

    private func makeClient(_ backend: StubBackend) -> URLSessionAPIClient {
        URLSessionAPIClient(session: backend.makeSession(),
                            baseURL: backend.baseURL,
                            identity: FakeIdentityProvider(),
                            tokenProvider: nil,
                            sendsLocalUserHeader: false,
                            appVersion: AppVersion(marketing: "1.0", build: "42"),
                            logger: logger,
                            sleep: { [pause] in try await pause.sleep(for: $0) })
    }

    /// Busy for the first `refusals` requests, each naming `retryAfter` when given, then the profile.
    private func backend(busyFor refusals: Int, retryAfter: String? = nil) -> StubBackend {
        let asked = Mutex(0)
        return StubBackend { _ in
            let count = asked.withLock { value in
                value += 1
                return value
            }
            guard count <= refusals else { return .success(StubURLProtocol.Response(status: 200, json: Self.profile)) }
            let headers = retryAfter.map { [AppConfig.API.Headers.retryAfter: $0] } ?? [:]
            return .success(StubURLProtocol.Response(status: 409, json: Self.busy, headers: headers))
        }
    }

    private func read(_ client: URLSessionAPIClient) async throws -> Profile {
        try await client.send(APIRequest<Profile>.get(AppConfig.API.Paths.profile))
    }

    @Test func aListingTurnedAwayIsReadOnceMoreAfterTheSecondItNames() async throws {
        let backend = backend(busyFor: 1, retryAfter: "1")
        let client = makeClient(backend)

        let reading = Task { try await read(client) }
        await settle(until: { pause.held == [.seconds(1)] })
        #expect(backend.requests.count == 1, "nothing is asked again before the wait is over")
        pause.release()

        #expect(try await reading.value.displayName == "Jane")
        #expect(backend.requests.count == 2)
        #expect(logger.count(in: .network, at: .info, mentioning: "asked to be read again") == 1)
    }

    @Test func aRefusalThatNamesNoWaitIsReadAgainAfterTheUsualPause() async throws {
        let backend = backend(busyFor: 1)
        let client = makeClient(backend)

        let reading = Task { try await read(client) }
        await settle(until: { pause.held == [AppConfig.API.tryAgainDelay] })
        pause.release()

        #expect(try await reading.value.displayName == "Jane")
    }

    @Test func aSecondRefusalIsTheAnswer() async {
        let backend = backend(busyFor: 2, retryAfter: "1")
        let client = makeClient(backend)

        let reading = Task { try await read(client) }
        await settle(until: { pause.held == [.seconds(1)] })
        pause.release()

        let result = await reading.result
        #expect(backend.requests.count == 2)
        #expect(throws: APIError.self) { try result.get() }
    }

    /// A wait longer than the app sits out is the caller's to hear of, at once.
    @Test func aWaitTooLongToSitOutIsNotSatOut() async {
        let backend = backend(busyFor: 1, retryAfter: "60")
        let client = makeClient(backend)

        do {
            _ = try await read(client)
            Issue.record("the read was answered")
        } catch {
            #expect((error as? APIError)?.appError(fallback: .unknown) == .tryAgainLater(retryAfter: 60))
        }
        #expect(backend.requests.count == 1 && pause.requested.isEmpty)
    }

    @Test func aWriteIsNeverRepeatedByTheClient() async {
        let backend = backend(busyFor: 1, retryAfter: "1")
        let client = makeClient(backend)

        do {
            _ = try await client.send(APIRequest<Profile>.post(AppConfig.API.Paths.profile))
            Issue.record("the write was answered")
        } catch {
            #expect((error as? APIError)?.appError(fallback: .unknown) == .tryAgainLater(retryAfter: 1))
        }
        #expect(backend.requests.count == 1 && pause.requested.isEmpty)
    }

    @Test func anyOtherRefusalOfAReadIsNotReadAgain() async {
        let backend = StubBackend(status: 409, json: #"{"code":"EVENT_FULL","message":"Full"}"#)
        let client = makeClient(backend)

        await #expect(throws: APIError.self) { try await read(client) }
        #expect(backend.requests.count == 1 && pause.requested.isEmpty)

        let throttled = StubBackend(status: 429,
                                    json: #"{"code":"RATE_LIMITED","message":"Slow"}"#,
                                    headers: [AppConfig.API.Headers.retryAfter: "1"])
        await #expect(throws: APIError.self) { try await read(makeClient(throttled)) }
        #expect(throttled.requests.count == 1 && pause.requested.isEmpty, "a throttle is never answered with another request")
    }
}
