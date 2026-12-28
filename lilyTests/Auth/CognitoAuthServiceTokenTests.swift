import Foundation
import Testing
@testable import lily

/// The token read of the Cognito service: what it answers where there is no token, and when it reports the
/// session as over.
@MainActor
struct CognitoAuthServiceTokenTests {
    @Test func accessTokenComesFromTheClient() async {
        let harness = CognitoAuthServiceTests.Harness()
        #expect(await harness.service.accessToken() == .token("access-token"))
    }

    /// The realtime reconnect and a token the backend refused ask the pool for a new one; the answer, or why
    /// there is none, is the client's.
    @Test func freshAccessTokenForcesARefreshAndNeverThrows() async {
        let harness = CognitoAuthServiceTests.Harness()
        #expect(await harness.service.freshAccessToken() == .token("fresh-access-token"))
        #expect(harness.client.freshTokenRequestCount == 1)

        harness.client.freshTokenResult = .failure(.network)
        #expect(await harness.service.freshAccessToken() == .unavailable)
        #expect(harness.logger.messages(in: .auth, at: .warning).contains { $0.contains("No fresh access token") })
    }

    /// The answer says why there is no token, so the API client knows what to tell its caller, and a log line
    /// remembers the pool's own word.
    @Test func aRefusedRefreshIsNoSessionAndLoggedNeverThrown() async {
        let harness = CognitoAuthServiceTests.Harness()
        harness.client.tokenResult = .failure(.sessionExpired)

        #expect(await harness.service.accessToken() == .noSession)
        #expect(harness.logger.messages(in: .auth, at: .warning).contains { $0.contains("No access token") })
    }

    /// The first refusal is reported (the root ends the session); the parallel requests that hit the same dead token say
    /// nothing more, and a token that comes back arms the report again.
    @Test func aDeadRefreshTokenReportsTheExpiryOnceUntilATokenComesBack() async {
        let harness = CognitoAuthServiceTests.Harness()
        var reports = 0
        harness.service.onSessionExpired = { reports += 1 }
        harness.client.tokenResult = .failure(.sessionExpired)
        harness.client.freshTokenResult = .failure(.sessionExpired)

        #expect(await harness.service.accessToken() == .noSession)
        #expect(await harness.service.accessToken() == .noSession)
        #expect(await harness.service.freshAccessToken() == .noSession)
        #expect(reports == 1)
        #expect(harness.logger.messages(in: .auth, at: .warning).contains { $0.contains("No access token") })

        harness.client.tokenResult = .success("access-token")
        #expect(await harness.service.accessToken() == .token("access-token"))
        harness.client.tokenResult = .failure(.sessionExpired)
        #expect(await harness.service.accessToken() == .noSession)
        #expect(reports == 2)
    }

    /// A pool that could not be asked, or failed in a way that may pass, keeps the session: nothing is reported,
    /// and the answer tells the API client that the session is not known to be over.
    @Test(arguments: [CognitoClientError.network, .limitExceeded, .other("x"), .notAuthorized])
    func aTokenFetchThatFailsForAnotherReasonIsUnavailableAndReportsNoExpiry(failure: CognitoClientError) async {
        let harness = CognitoAuthServiceTests.Harness()
        var reports = 0
        harness.service.onSessionExpired = { reports += 1 }
        harness.client.tokenResult = .failure(failure)
        harness.client.freshTokenResult = .failure(failure)

        #expect(await harness.service.accessToken() == .unavailable)
        #expect(await harness.service.freshAccessToken() == .unavailable)
        #expect(reports == 0)
    }

    /// A pool with no session at all for a user the app holds signed in is the session's end as much as a
    /// refused refresh is: a signed-in caller's request is not sent without a token, so nothing else would end it.
    @Test func aPoolWithoutASessionIsNoSessionAndReportedOnce() async {
        let harness = CognitoAuthServiceTests.Harness()
        var reports = 0
        harness.service.onSessionExpired = { reports += 1 }
        harness.client.tokenResult = .success(nil)

        #expect(await harness.service.accessToken() == .noSession)
        #expect(await harness.service.accessToken() == .noSession)

        #expect(reports == 1)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "No access token", "the pool has no session") == 2)
    }

    /// The backend's word against the pool's: a token the pool had just refreshed was refused, so the session is
    /// reported as over, once, like a refresh the pool refuses.
    @Test func aRefreshedTokenTheBackendRefusedIsReportedAsTheSessionsEndOnce() async {
        let harness = CognitoAuthServiceTests.Harness()
        var reports = 0
        harness.service.onSessionExpired = { reports += 1 }
        #expect(await harness.service.freshAccessToken() == .token("fresh-access-token"))

        harness.service.reportTokenRefusedByBackend()
        harness.service.reportTokenRefusedByBackend()

        #expect(reports == 1)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "backend refused a token") == 2)
    }

    /// No answer of a token read gives the token away when it is written into a line.
    @Test func anAnswerNeverDescribesItsToken() {
        #expect(!"\(AccessToken.token("eyJ.secret"))".contains("eyJ.secret"))
        #expect(!String(reflecting: AccessToken.token("eyJ.secret")).contains("eyJ.secret"))
        #expect(AccessToken.token("eyJ.secret").value == "eyJ.secret")
        #expect(AccessToken.unavailable.value == nil && AccessToken.noSession.value == nil)
    }
}
