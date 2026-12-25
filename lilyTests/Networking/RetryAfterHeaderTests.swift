import Foundation
import Testing
@testable import lily

/// `Retry-After` is a number a server names, and the app computes with it: it sleeps it out, adds it to a date and
/// says it as minutes or hours. It is read as whole seconds alone and no further than a week; anything else is no
/// header, so no value a server can send reaches a conversion it does not fit.
@MainActor
struct RetryAfterHeaderTests {
    private let logger = SpyLogger()

    private func makeClient(_ backend: StubBackend) -> URLSessionAPIClient {
        URLSessionAPIClient(session: backend.makeSession(),
                            baseURL: backend.baseURL,
                            identity: FakeIdentityProvider(),
                            tokenProvider: nil,
                            sendsLocalUserHeader: false,
                            appVersion: AppVersion(marketing: "1.0", build: "42"),
                            logger: logger)
    }

    private static let hostile = ["inf", "+inf", "-inf", "infinity", "Infinity", "nan", "NaN", "1e30", "1e3", "0x10",
                                  String(repeating: "9", count: 40), "-5", "+5", "5.5", "5,5", "5, 10", "5 s", "٥",
                                  "Wed, 21 Oct 2026 07:28:00 GMT", "", " ", "604801"]

    @Test(arguments: hostile)
    func whatIsNoCountOfSecondsIsNoHeader(value: String) {
        #expect(APIError.retryAfterSeconds(value) == nil)
    }

    @Test(arguments: [("0", 0.0), ("7", 7), (" 12 ", 12), ("007", 7), ("90", 90), ("86400", 86_400), ("604800", 604_800)])
    func wholeSecondsUpToAWeekAreKept(value: String, seconds: Double) {
        #expect(APIError.retryAfterSeconds(value) == seconds)
        #expect(seconds <= AppConfig.Waits.longest)
    }

    @Test func noHeaderIsNoWait() {
        #expect(APIError.retryAfterSeconds(nil) == nil)
    }

    /// Over the wire: a 429 with such a header is a throttle that names no wait, so the screens fall back to their
    /// own pause, and nothing later adds infinity to a date or counts it in minutes.
    @Test(arguments: ["inf", "nan", "1e30", String(repeating: "9", count: 40), "-5"])
    func aThrottleWithAHostileHeaderNamesNoWait(value: String) async {
        let body = #"{"code":"RATE_LIMITED","message":"Slow down"}"#
        let backend = StubBackend(status: 429, json: body, headers: [AppConfig.API.Headers.retryAfter: value])

        let expected = APIError.http(status: 429, body: APIErrorBody(code: "RATE_LIMITED", message: "Slow down"))
        await #expect(throws: expected) {
            try await makeClient(backend).send(APIRequest<Profile>.get(AppConfig.API.Paths.profile))
        }
        #expect(expected.appError(fallback: .unknown) == .rateLimited(retryAfter: nil))
    }

    /// A `TRY_AGAIN` with such a header is the plain lost race: the short pause and one repeat, no wait to sit out.
    @Test(arguments: ["inf", "nan", "1e30", String(repeating: "9", count: 40), "-5"])
    func aLostRaceWithAHostileHeaderIsThePlainOne(value: String) async {
        let body = #"{"code":"TRY_AGAIN","message":"Try again"}"#
        let backend = StubBackend(status: 409, json: body, headers: [AppConfig.API.Headers.retryAfter: value])

        do {
            _ = try await makeClient(backend).send(APIRequest<Profile>.get(AppConfig.API.Paths.profile))
            Issue.record("the request was answered")
        } catch {
            #expect((error as? APIError)?.appError(fallback: .unknown) == .tryAgain)
        }
    }

    /// The wait the backend does send with a held send still travels whole.
    @Test func aHeldSendsWaitStillTravels() async {
        let body = #"{"code":"TRY_AGAIN","message":"Try again"}"#
        let backend = StubBackend(status: 409, json: body, headers: [AppConfig.API.Headers.retryAfter: "12"])

        do {
            _ = try await makeClient(backend).send(APIRequest<Profile>.get(AppConfig.API.Paths.profile))
            Issue.record("the request was answered")
        } catch {
            #expect((error as? APIError)?.appError(fallback: .unknown) == .tryAgainLater(retryAfter: 12))
        }
    }
}
