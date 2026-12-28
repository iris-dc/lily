import Foundation
import Testing
@testable import lily

/// Where a real backend's realtime endpoint comes from: the debug override, else the account, else the production
/// constant; the provider reads the loaded account, asks for one that was not read yet, and says while no endpoint
/// means only that nobody knows.
@MainActor
struct RemoteRealtimeEndpointProviderTests {
    private let repository = FakeMeRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let accountURL = URL(string: "https://abc.appsync-realtime-api.eu-central-1.amazonaws.com/event")!
    private let overrideURL = URL(string: "https://override.test/event")!

    private func makeStore() -> MeStore {
        MeStore(repository: repository, identity: identity, logger: logger)
    }

    @Test func theEndpointComesFromTheAccountUnlessOverridden() async {
        repository.meResult = .success(.fixture(realtimeEndpoint: accountURL))
        let me = makeStore()
        await me.loadIfNeeded()

        #expect(await RemoteRealtimeEndpointProvider(override: nil, me: me, logger: logger).endpoint() == accountURL)
        #expect(await RemoteRealtimeEndpointProvider(override: overrideURL, me: me, logger: logger).endpoint() == overrideURL)
        #expect(repository.meCallCount == 1, "a loaded account is read, never fetched again")
    }

    /// The account's read failed at launch: asking for the endpoint asks for the account, and until it answers no
    /// endpoint means "not known yet", which the connection retries; an override needs no account at all.
    @Test func anAccountNotReadYetIsAskedForAndTheEndpointMayStillBeLearned() async {
        repository.meResult = .failure(.network)
        let me = makeStore()
        let provider = RemoteRealtimeEndpointProvider(override: nil, me: me, logger: logger)

        #expect(await provider.endpoint() == nil && repository.meCallCount == 1)
        #expect(provider.mayLearnEndpoint)

        repository.meResult = .success(.fixture(realtimeEndpoint: accountURL))
        #expect(await provider.endpoint() == accountURL && repository.meCallCount == 2)
        #expect(!provider.mayLearnEndpoint)

        let overridden = RemoteRealtimeEndpointProvider(override: overrideURL, me: makeStore(), logger: logger)
        #expect(await overridden.endpoint() == overrideURL && !overridden.mayLearnEndpoint && repository.meCallCount == 2)
    }

    @Test func anAccountThatNamesNoEndpointLeavesNothingToLearn() async {
        repository.meResult = .success(.fixture())
        let me = makeStore()
        let provider = RemoteRealtimeEndpointProvider(override: nil, me: me, logger: logger)

        _ = await provider.endpoint()

        #expect(!provider.mayLearnEndpoint && repository.meCallCount == 1)
    }

    /// The token rides on the socket: an answer that names a host no Events API lives on is not followed, and the
    /// warning carries nothing of the address. The debug argument may still name any host.
    @Test(arguments: ["https://example.org/event", "https://abc.appsync-api.eu-central-1.amazonaws.com.example.org/event",
                      "http://abc.appsync-api.eu-central-1.amazonaws.com/event"])
    func anAccountNamingAHostTheAppDoesNotTrustGetsCatchUpOnly(address: String) async throws {
        let named: URL = try #require(URL(string: address))
        repository.meResult = .success(.fixture(realtimeEndpoint: named))
        let me = makeStore()
        await me.loadIfNeeded()
        let provider = RemoteRealtimeEndpointProvider(override: nil, me: me, logger: logger)

        let endpoint = await provider.endpoint()

        #expect(endpoint == AppConfig.Realtime.productionEndpoint && !provider.mayLearnEndpoint)
        #expect(logger.count(in: .chat, at: .warning, mentioning: "realtime endpoint", "catch-up only") == 1)
        #expect(!logger.entries.contains { $0.message.contains("example.org") || $0.message.contains("amazonaws") })
        let overridden = RemoteRealtimeEndpointProvider(override: overrideURL, me: me, logger: logger)
        #expect(await overridden.endpoint() == overrideURL, "the debug argument is the developer's own word")
    }

    @Test func anAccountNamingNoEndpointFallsToTheProductionConstant() async {
        repository.meResult = .success(.fixture())
        let me = makeStore()
        await me.loadIfNeeded()

        #expect(await RemoteRealtimeEndpointProvider(override: nil, me: me, logger: logger).endpoint()
                == AppConfig.Realtime.productionEndpoint, "no endpoint is compiled in: the account names it")
    }
}
