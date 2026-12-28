import Foundation

/// The realtime endpoint of a real backend: the debug `-realtime-endpoint` argument first, else what `GET /api/me`
/// answered, else the compiled-in constant, which names none today (so a backend that names none, a local Laurel
/// among them, gets catch-up only). An account not read yet is asked for here, joining the read under way, so a
/// slow or failed `GET /api/me` at launch does not leave the connection off until the next foreground. What the
/// account names is followed only to a host an Events API can live on (`AppSyncEndpoints.isTrusted`): the
/// access token goes with the socket.
final class RemoteRealtimeEndpointProvider: RealtimeEndpointProvider {
    private let override: URL?
    private let me: MeStore
    private let logger: any Logging

    init(override: URL?, me: MeStore, logger: any Logging) {
        self.override = override
        self.me = me
        self.logger = logger
    }

    func endpoint() async -> URL? {
        if override == nil, me.account == nil { await me.loadIfNeeded() }
        return override ?? trustedAccountEndpoint ?? AppConfig.Realtime.productionEndpoint
    }

    /// The account's endpoint, or nothing when it names a host the token must not travel to. The line names no
    /// part of the address: it is the backend's text.
    private var trustedAccountEndpoint: URL? {
        guard let named = me.realtimeEndpoint else { return nil }
        guard AppSyncEndpoints.isTrusted(named) else {
            logger.warning(.chat, "The account names a realtime endpoint on a host the app does not connect to; catch-up only")
            return nil
        }
        return named
    }

    /// The account names the endpoint; until it is read, no endpoint means only that nobody knows yet.
    var mayLearnEndpoint: Bool {
        override == nil && me.account == nil && AppConfig.Realtime.productionEndpoint == nil
    }
}
