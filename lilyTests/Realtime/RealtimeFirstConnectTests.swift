import Foundation
import Testing
@testable import lily

/// A connection that cannot start or does not last: retried along the backoff table, a bounded number of times
/// where nothing could start, and the table started over only by a connection that lasted.
@MainActor
struct RealtimeFirstConnectTests {
    private let userChannel = RealtimeChannel.user(sub: TestFixtures.user.id)
    private let table = AppConfig.Realtime.reconnectBackoffSeconds
    private let jitter = 1 + AppConfig.Realtime.reconnectJitter

    /// The waits a reconnect is sleeping on: the renewal's wait is hours long and none of this suite's business.
    private func reconnectWaits(_ harness: RealtimeHarness) -> [Double] {
        harness.sleep.held.map(\.seconds).filter { $0 < 100 }
    }

    private func releaseReconnect(_ harness: RealtimeHarness) {
        harness.sleep.release { $0.seconds < 100 }
    }

    /// The socket acknowledges and ends at once, round after round: each round waits the table's next entry and
    /// the last entry from then on, never the first again. A connection that lasted starts the table over.
    @Test func aConnectionThatDropsRightAfterOpeningWalksTheBackoffTable() async {
        let harness = RealtimeHarness()
        await harness.connect()

        for (round, wait) in (table + [table[table.count - 1]]).enumerated() {
            harness.transport.finish(userChannel, throwing: .connectionLost)
            await settle(until: { reconnectWaits(harness) == [wait * jitter] })
            releaseReconnect(harness)
            await settle(until: { harness.transport.connectCount == round + 2 && harness.controller.state == .connected })
        }
        await settle(until: { harness.groups.requestedScopes.count == table.count + 2 })
        #expect(harness.groups.requestedScopes.count == table.count + 2, "one Mine load a round, each a wait apart")

        harness.clock.advance(by: AppConfig.Realtime.stableConnectionAge)
        harness.transport.finish(userChannel, throwing: .connectionLost)
        await settle(until: { reconnectWaits(harness) == [table[0] * jitter] })
    }

    /// The pool could not be asked when the app came to the front: the connect is tried again with a refreshed
    /// token along the table, and the token that then answers connects.
    @Test func aFirstConnectWithoutATokenRetriesAlongTheBackoff() async {
        let tokens = FakeAuthTokenProvider(token: nil)
        tokens.freshTokens = [nil, "eyJ.token"]
        let harness = RealtimeHarness(tokens: tokens)

        await harness.connect()
        #expect(harness.controller.state == .disconnected && reconnectWaits(harness) == [table[0] * jitter])
        #expect(harness.chatLogs(.info).contains("Chat reconnecting in 1s (no token)"))

        releaseReconnect(harness)
        await settle(until: { reconnectWaits(harness) == [table[1] * jitter] })
        #expect(harness.transport.connectCount == 0 && tokens.freshRequestCount == 1)

        releaseReconnect(harness)
        await settle(until: { harness.controller.state == .connected })
        #expect(harness.transport.connectCount == 1 && harness.controller.reconnectsWithoutToken == 0)
    }

    /// The account that names the endpoint was not read when the app came to the front: asked again along the
    /// table, with the token as it is, and connected once the endpoint is known.
    @Test func aFirstConnectWithoutAnEndpointRetriesWhileItMayBeLearned() async {
        let tokens = FakeAuthTokenProvider(token: "eyJ.token")
        let harness = RealtimeHarness(tokens: tokens)
        harness.endpoint.url = nil
        harness.endpoint.mayLearnEndpoint = true

        await harness.connect()
        #expect(harness.controller.state == .unavailable && reconnectWaits(harness) == [table[0] * jitter])
        #expect(harness.chatLogs(.info).contains("Chat reconnecting in 1s (no endpoint)"))

        harness.endpoint.url = URL(string: "https://realtime.test/event")
        harness.endpoint.mayLearnEndpoint = false
        releaseReconnect(harness)
        await settle(until: { harness.controller.state == .connected })
        #expect(harness.transport.connectCount == 1 && tokens.freshRequestCount == 0, "no token was what lacked")
    }

    @Test func aBackendThatNamesNoEndpointIsNotAskedAgain() async {
        let harness = RealtimeHarness()
        harness.endpoint.url = nil

        await harness.connect()

        #expect(harness.controller.state == .unavailable && harness.sleep.held.isEmpty)
        #expect(harness.endpoint.requestCount == 1)
    }

    /// An endpoint that never comes is asked for a bounded number of times, then the next foreground asks again.
    @Test func retriesForAnEndpointStopAtTheBound() async {
        let bound = AppConfig.Realtime.maxReconnectsWithoutToken
        let harness = RealtimeHarness()
        harness.endpoint.url = nil
        harness.endpoint.mayLearnEndpoint = true
        await harness.connect()

        for attempt in 1...bound {
            await settle(until: { !reconnectWaits(harness).isEmpty })
            releaseReconnect(harness)
            await settle(until: { harness.endpoint.requestCount == attempt + 1 })
        }
        await harness.yield()

        #expect(harness.sleep.held.isEmpty && harness.endpoint.requestCount == bound + 1)
        #expect(harness.chatLogs(.warning).contains("No endpoint after \(bound) reconnects; waiting for the next foreground"))

        await harness.controller.suspend()
        await harness.controller.resume()
        #expect(harness.endpoint.requestCount == bound + 2, "the next foreground asks again")
    }
}
