import Foundation
import Testing
@testable import lily

/// The token a signed-in caller's request needs: nothing is sent without one, and one the backend refuses is
/// renewed at the pool once before the session is given up.
@MainActor
struct URLSessionAPIClientTokenTests {
    private let logger = SpyLogger()
    private let identity = FakeIdentityProvider(currentUserID: "u-1")
    private let tokens = FakeAuthTokenProvider(token: "eyJ.old")
    private static let refused = APIError.http(status: 401, body: nil)

    private var profile: APIRequest<Profile> { .get(AppConfig.API.Paths.profile) }

    private func makeClient(_ backend: StubBackend, tokenProvider: FakeAuthTokenProvider?) -> URLSessionAPIClient {
        URLSessionAPIClient(session: backend.makeSession(),
                            baseURL: backend.baseURL,
                            identity: identity,
                            tokenProvider: tokenProvider,
                            sendsLocalUserHeader: false,
                            appVersion: AppVersion(marketing: "1.0", build: "42"),
                            logger: logger)
    }

    /// Answers a profile to a request bearing `accepted` and a bare 401 to every other credential.
    private func backend(accepting accepted: String) -> StubBackend {
        StubBackend(acceptingBearer: accepted, json: ContractSamples.profile())
    }

    // MARK: No token for a signed-in caller

    /// The backend's anonymous routes would answer a bare request as a guest's, and the app would keep that
    /// answer as the caller's: so nothing goes out, and the caller is told what kept the token away.
    @Test(arguments: [(AccessToken.unavailable, AppError.network), (.noSession, .sessionExpired)])
    func aSignedInCallerWithoutATokenSendsNothing(answer: AccessToken, told: AppError) async {
        let backend = StubBackend(json: ContractSamples.eventList)
        tokens.token = nil
        tokens.withoutToken = answer
        let client = makeClient(backend, tokenProvider: tokens)
        let events = APIRequest<[SportEvent]>.get(AppConfig.API.Paths.events)

        await #expect(throws: told) { try await client.send(events, failingWith: .eventsUnavailable) }

        #expect(backend.requests.isEmpty, "a guest's answer must never be taken for the caller's")
        #expect(tokens.requestCount == 1 && tokens.freshRequestCount == 0 && tokens.refusalReportCount == 0)
        #expect(logger.count(in: .network, at: .warning, mentioning: "GET /api/events", "not sent") == 1)
    }

    /// A pool that could not be asked is a transport failure to every caller of `send`, as a lost connection is.
    @Test func aPoolThatCouldNotBeAskedIsATransportFailure() async {
        let backend = StubBackend(json: ContractSamples.profile())
        tokens.token = nil
        tokens.withoutToken = .unavailable

        await #expect(throws: URLError.self) { try await makeClient(backend, tokenProvider: tokens).send(profile) }
        #expect(backend.requests.isEmpty)
    }

    // MARK: A token the backend refuses

    @Test func aRefusedTokenIsRefreshedAndTheRequestRepeatedOnce() async throws {
        let backend = backend(accepting: "eyJ.new")
        tokens.freshTokens = ["eyJ.new"]
        let body = ProfileUpdateRequest(displayName: "Apple Tester")
        let update = APIRequest<Profile>.put(AppConfig.API.Paths.profile, body: body)

        let answer = try await makeClient(backend, tokenProvider: tokens).send(update)

        #expect(answer.displayName == "Apple Tester")
        #expect(backend.credentials == ["Bearer eyJ.old", "Bearer eyJ.new"])
        let written = Data(#"{"displayName":"Apple Tester"}"#.utf8)
        #expect(backend.requests.map(\.httpBody) == [written, written], "the repeat carries the whole request")
        #expect(tokens.freshRequestCount == 1 && tokens.refusalReportCount == 0)
        #expect(logger.count(in: .auth, at: .info, mentioning: "PUT /api/profile", "refused its token") == 1)
        #expect(!logger.entries.contains { $0.message.contains("eyJ.") }, "no token is ever logged")
    }

    /// The pool renews what the backend refuses: no further renewal mends that, so the session is reported as
    /// over and the request is not sent a third time.
    @Test func aSecond401EndsTheSession() async {
        let backend = backend(accepting: "nothing")
        tokens.freshTokens = ["eyJ.new"]
        let client = makeClient(backend, tokenProvider: tokens)

        await #expect(throws: AppError.sessionExpired) { try await client.send(profile, failingWith: .unknown) }

        #expect(backend.credentials == ["Bearer eyJ.old", "Bearer eyJ.new"])
        #expect(tokens.freshRequestCount == 1 && tokens.refusalReportCount == 1)
    }

    /// Every load of a screen is refused at once: the pool is asked for one new token, not one per request.
    @Test func concurrentRefusalsShareOneRefresh() async throws {
        let backend = backend(accepting: "eyJ.new")
        tokens.freshTokens = ["eyJ.new"]
        let client = makeClient(backend, tokenProvider: tokens)

        async let first = client.send(profile)
        async let second = client.send(profile)
        async let third = client.send(profile)
        _ = try await (first, second, third)

        #expect(tokens.freshRequestCount == 1)
        #expect(backend.credentials.filter { $0 == "Bearer eyJ.old" }.count == 3)
        #expect(backend.credentials.filter { $0 == "Bearer eyJ.new" }.count == 3)
        #expect(tokens.refusalReportCount == 0)
    }

    /// A request that was still on its way with the old token when the renewal landed takes that renewal.
    @Test func aRefusalThatComesAfterTheRenewalLandedTakesItsToken() async throws {
        let backend = backend(accepting: "eyJ.new")
        tokens.freshTokens = ["eyJ.new"]
        let client = makeClient(backend, tokenProvider: tokens)

        _ = try await client.send(profile)
        _ = try await client.send(profile)

        #expect(tokens.freshRequestCount == 1)
        let (old, new) = ("Bearer eyJ.old", "Bearer eyJ.new")
        #expect(backend.credentials == [old, new, old, new])
    }

    /// A renewal that brought no token says nothing of the session: the request fails as the transport failure
    /// it is, unrepeated, and the next one refused asks the pool again.
    @Test func aRenewalThatCouldNotBeMadeIsTriedAgainByTheNextRefusal() async throws {
        let backend = backend(accepting: "eyJ.new")
        tokens.withoutToken = .unavailable
        tokens.freshTokens = [nil, "eyJ.new"]
        let client = makeClient(backend, tokenProvider: tokens)

        await #expect(throws: AppError.network) { try await client.send(profile, failingWith: .unknown) }
        #expect(backend.requests.count == 1 && tokens.refusalReportCount == 0)

        _ = try await client.send(profile)

        #expect(tokens.freshRequestCount == 2)
        #expect(backend.credentials == ["Bearer eyJ.old", "Bearer eyJ.old", "Bearer eyJ.new"])
    }

    /// The pool gave the session up at the renewal: the provider's own report ends it, the client adds none.
    @Test func aRenewalThePoolRefusesLeavesTheRefusalAsItWas() async {
        let backend = backend(accepting: "eyJ.new")
        tokens.freshTokens = [nil]
        let client = makeClient(backend, tokenProvider: tokens)

        await #expect(throws: Self.refused) { try await client.send(profile) }

        #expect(backend.requests.count == 1 && tokens.freshRequestCount == 1 && tokens.refusalReportCount == 0)
    }

    /// A token renewed for whoever is signed in by then is not the caller's to send: the request made for one
    /// user is never repeated as another.
    @Test(arguments: [String?.none, "u-2"])
    func aRefusalIsNotRepeatedOnceItsCallerIsNoLongerTheUser(successor: String?) async {
        let backend = backend(accepting: "eyJ.new")
        tokens.freshTokens = ["eyJ.new"]
        tokens.onFreshRequest = { [identity] in identity.currentUserID = successor }
        let client = makeClient(backend, tokenProvider: tokens)

        await #expect(throws: Self.refused) { try await client.send(profile) }

        #expect(backend.credentials == ["Bearer eyJ.old"])
        #expect(tokens.refusalReportCount == 0)
        #expect(logger.count(in: .network, at: .info, mentioning: "not repeated", "no longer the signed-in user") == 1)
    }

    /// Without a token there is nothing to renew: a guest's 401 and a mocked session's are the caller's as they are.
    @Test func aRefusalOfARequestWithoutATokenIsNotRepeated() async {
        let guest = backend(accepting: "eyJ.new")
        identity.currentUserID = nil
        await #expect(throws: Self.refused) { try await makeClient(guest, tokenProvider: tokens).send(profile) }
        #expect(guest.requests.count == 1 && tokens.requestCount == 0 && tokens.freshRequestCount == 0)

        let mocked = backend(accepting: "eyJ.new")
        identity.currentUserID = "u-1"
        await #expect(throws: Self.refused) { try await makeClient(mocked, tokenProvider: nil).send(profile) }
        #expect(mocked.requests.count == 1)
    }

    /// Only a refused token is renewed: every other refusal is the caller's at once.
    @Test func anotherFailureIsNotRepeated() async {
        let backend = StubBackend(status: 403, json: #"{"code":"NOT_HOST","message":"m"}"#)
        let client = makeClient(backend, tokenProvider: tokens)

        await #expect(throws: APIError.self) { try await client.send(profile) }

        #expect(backend.requests.count == 1 && tokens.freshRequestCount == 0)
    }
}
