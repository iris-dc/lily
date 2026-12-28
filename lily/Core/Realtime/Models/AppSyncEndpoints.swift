import Foundation

/// The two addresses of one AppSync Events API, derived from whichever form arrives (`GET /api/me` answers the HTTP
/// endpoint; the debug `-realtime-endpoint` argument may name either): on the AWS domain the socket host swaps
/// `appsync-api` for `appsync-realtime-api`; a custom domain serves both paths itself. The socket connects to
/// `wss://<socket host>/event/realtime`, and every authorization names the HTTP host.
nonisolated struct AppSyncEndpoints: Hashable, Sendable {
    let socketURL: URL
    /// The HTTP endpoint's host, named in the handshake's and every subscribe's authorization.
    let httpHost: String

    init?(endpoint: URL) {
        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false),
              let host = components.host, !host.isEmpty else { return nil }
        let names = AppConfig.Realtime.self
        if host.hasSuffix(names.awsDomainSuffix) {
            httpHost = host.replacingOccurrences(of: names.socketHostFragment, with: names.httpHostFragment)
            components.host = httpHost.replacingOccurrences(of: names.httpHostFragment,
                                                            with: names.socketHostFragment)
        } else {
            httpHost = host
        }
        components.scheme = names.socketScheme
        components.path = names.socketPath
        components.query = nil
        guard let socketURL = components.url else { return nil }
        self.socketURL = socketURL
    }
}

nonisolated extension AppSyncEndpoints {
    /// Whether an endpoint the backend named may be connected to. The access token rides on the socket's
    /// handshake and on every subscribe, so it goes only where `AppConfig.Realtime` says an Events API can live:
    /// a wrong value in the backend's configuration, or a forged answer, sends it nowhere.
    static func isTrusted(_ endpoint: URL) -> Bool {
        let names = AppConfig.Realtime.self
        guard let scheme = endpoint.scheme?.lowercased(), names.trustedEndpointSchemes.contains(scheme),
              let host = endpoint.host(percentEncoded: false)?.lowercased(), endpoint.user == nil else { return false }
        if host.hasSuffix("." + names.trustedOwnDomain) { return true }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard labels.count == 5, [names.httpHostFragment, names.socketHostFragment].contains(labels[1]),
              labels[3...].joined(separator: ".") == names.awsDomainSuffix else { return false }
        return [labels[0], labels[2]].allSatisfy { label in
            !label.isEmpty && label.unicodeScalars.allSatisfy(AppConfig.PlainName.characters.contains)
        }
    }
}
