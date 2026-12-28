import Foundation

/// The token the API client and the realtime connection send, and the report of a session that lost it.
extension CognitoAuthService: AuthTokenProvider {
    /// Never throws: the answer says why there is no token. A pool that holds no session, or refuses to refresh
    /// the one it holds, is reported once through `onSessionExpired`; one that could not be asked, or failed
    /// in a way that may pass, reports nothing and ends nothing.
    func accessToken() async -> AccessToken {
        await token("access token") { try await client.accessToken() }
    }

    func freshAccessToken() async -> AccessToken {
        await token("fresh access token") { try await client.freshAccessToken() }
    }

    func reportTokenRefusedByBackend() {
        logger.warning(.auth, "The backend refused a token the pool had just refreshed: the session is over")
        reportExpiryOnce()
    }

    /// A token that comes back arms the report again, so a second expiry later in the same process is reported too.
    private func token(_ kind: String, _ fetch: () async throws -> String?) async -> AccessToken {
        do {
            guard let token = try await fetch() else {
                logger.warning(.auth, "No \(kind): the pool has no session")
                reportExpiryOnce()
                return .noSession
            }
            hasReportedExpiry = false
            return .token(token)
        } catch {
            logger.warning(.auth, "No \(kind): \(error)")
            guard case CognitoClientError.sessionExpired = error else { return .unavailable }
            reportExpiryOnce()
            return .noSession
        }
    }

    private func reportExpiryOnce() {
        guard !hasReportedExpiry else { return }
        hasReportedExpiry = true
        onSessionExpired()
    }
}
