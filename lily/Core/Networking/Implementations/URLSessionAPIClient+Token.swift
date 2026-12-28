import Foundation

/// Which token a request carries, and the one renewal a token the backend refused gets.
extension URLSessionAPIClient {
    /// The token for `caller`'s request, read per request and never logged. Asked only while the app's session has
    /// a user, not by what Amplify's keychain holds: a token left behind by a rolled-back sign-in must not
    /// personalise what the app shows as a guest. A guest's request carries none, and none exists while auth is
    /// mocked (no provider). A signed-in caller's request is never sent without one: the backend's anonymous
    /// routes would answer it as a guest's, and the app would keep that answer as the caller's. It fails as what
    /// kept the token away: a transport failure where the pool could not be asked, a refused token where the
    /// pool holds no session.
    func token(for caller: String?, endpoint: String) async throws -> String? {
        guard caller != nil, let tokenProvider else { return nil }
        switch await tokenProvider.accessToken() {
        case .token(let token):
            return token
        case .unavailable:
            logger.warning(.network, "\(endpoint) not sent: no access token to be had for the signed-in caller just now")
            throw URLError(.userAuthenticationRequired)
        case .noSession:
            logger.warning(.network, "\(endpoint) not sent: the pool has no session for the signed-in caller")
            throw APIError.http(status: AppConfig.API.unauthorizedStatus, body: nil)
        }
    }

    /// The token to repeat a refused request with. The pool can hold for good a token the backend refuses (a
    /// device clock set back, an account deleted elsewhere), so the refused token is renewed at the pool, once
    /// for every request refused with it. Throws `refusal` where there is nothing to renew (a guest, mocked
    /// auth), where the pool gave the session up (its own report ends the session) and where the caller is no
    /// longer the app's user: a token renewed for whoever is signed in by then is not the caller's to send.
    func renewedToken(insteadOf refused: String?,
                      for caller: String?,
                      after refusal: APIError,
                      endpoint: String) async throws -> String {
        guard let refused, let tokenProvider else { throw refusal }
        logger.info(.auth, "\(endpoint) was refused its token: renewing it at the pool once")
        let answer = await renewal(of: refused, by: tokenProvider)
        guard identity.currentUserID == caller else {
            logger.info(.network, "\(endpoint) not repeated: its caller is no longer the signed-in user")
            throw refusal
        }
        switch answer {
        case .token(let renewed):
            return renewed
        case .unavailable:
            logger.warning(.network, "\(endpoint) not repeated: its token could not be renewed just now")
            throw URLError(.userAuthenticationRequired)
        case .noSession:
            throw refusal
        }
    }

    /// Requests refused with the same token share one renewal, those refused once it has landed included. A
    /// renewal that brought no token is forgotten, so the next request refused tries again.
    private func renewal(of refused: String, by tokenProvider: any AuthTokenProvider) async -> AccessToken {
        if let renewal, renewal.refused == refused { return await renewal.task.value }
        let task = Task { await tokenProvider.freshAccessToken() }
        renewal = (refused, task)
        let answer = await task.value
        if answer.value == nil, renewal?.task == task { renewal = nil }
        return answer
    }
}
