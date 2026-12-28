import Foundation

/// Hands the API client the credential to send. Read per request, so a token refreshed or dropped meanwhile is picked up.
protocol AuthTokenProvider {
    /// The signed-in user's Cognito access token, or why there is none (`AccessToken`): the API client sends a
    /// signed-in caller's request only with one. A session the pool no longer holds, or refuses to refresh, is
    /// also reported once through `SessionExpiryReporter`, so the session ends.
    func accessToken() async -> AccessToken
    /// A token refreshed at the pool even when the current one is still valid. The realtime connection asks for
    /// it (a reconnect before expiry, a 401 at connect), and the REST client once for a token the backend
    /// refused; every other read is `accessToken()`, which refreshes only an expired token.
    func freshAccessToken() async -> AccessToken
    /// The backend refused a token the pool had just refreshed: no further refresh mends that, so the session
    /// is reported as over, as a refresh the pool refuses is.
    func reportTokenRefusedByBackend()
}
