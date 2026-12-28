import Foundation
import Testing
@testable import lily

/// A signed-in user's request and its token, end to end: the real API client on a stubbed backend, the real
/// Cognito service over a scripted pool, and the session controller as the composition root wires them. What
/// the pool says of the token decides whether the request is sent at all, and what the backend says of a token
/// the pool still stands by decides whether the session goes on.
@MainActor
struct SignedInRequestTokenTests {
    private let root = PoolBackedRoot()
    /// A route the backend answers to guests too: sent without a token it would be answered, as a guest's.
    private let events = APIRequest<[SportEvent]>.get(AppConfig.API.Paths.events)

    private func send(to backend: StubBackend) async throws -> [SportEvent] {
        try await root.makeAPIClient(on: backend).send(events, failingWith: .eventsUnavailable)
    }

    /// Nothing ended, nothing said: the user is where they were.
    private func theSessionStands() async -> Bool {
        await drain()
        return root.session.state == .signedIn(TestFixtures.user) && root.pool.signOutCount == 0
            && root.dependencies.errorCenter.current == nil
    }

    // MARK: No token to send

    /// The access token's hour is over and the pool cannot be asked for a moment (no route, a limit, a fault of
    /// its own): the request is not sent as a guest's, the caller hears a lost connection and the session stands.
    @Test(arguments: [CognitoClientError.network, .limitExceeded, .other("InternalErrorException")])
    func aRequestIsNotSentWhileThePoolCannotGiveAToken(failure: CognitoClientError) async {
        let backend = StubBackend(json: ContractSamples.eventList)
        root.pool.tokenResult = .failure(failure)

        await #expect(throws: AppError.network) { try await send(to: backend) }

        #expect(backend.requests.isEmpty, "the guest's list must not be taken for the user's")
        #expect(await theSessionStands())
    }

    /// The pool holds no session for the user any more, or refuses to refresh it: the request is not sent, and
    /// the session ends with its one popup instead of standing behind it.
    @Test(arguments: [Result<String?, CognitoClientError>.success(nil), .failure(.sessionExpired)])
    func aRequestIsNotSentOnceThePoolGaveTheSessionUpAndTheSessionEnds(answer: Result<String?, CognitoClientError>) async {
        let backend = StubBackend(json: ContractSamples.eventList)
        root.pool.tokenResult = answer

        await #expect(throws: AppError.sessionExpired) { try await send(to: backend) }
        await settle(until: { root.hasEndedAsExpired })

        #expect(backend.requests.isEmpty)
        #expect(root.logger.count(in: .auth, at: .warning, mentioning: TestFixtures.user.id, "expired") == 1)
    }

    // MARK: A token the backend refuses

    /// The pool holds a token for good that the backend no longer takes (a device clock set back): one refresh
    /// and one repeat, and the user notices nothing.
    @Test func aTokenTheBackendRefusesIsRefreshedAndTheRequestRepeated() async throws {
        let backend = StubBackend(acceptingBearer: "fresh-access-token", json: ContractSamples.eventList)

        let answer = try await send(to: backend)

        #expect(answer.map(\.id) == ["evt_01J"])
        #expect(backend.credentials == ["Bearer access-token", "Bearer fresh-access-token"])
        #expect(root.pool.freshTokenRequestCount == 1)
        #expect(await theSessionStands())
    }

    /// The account was deleted elsewhere: the pool goes on refreshing and the backend refuses every token. The
    /// session ends, with a way to sign in, instead of standing behind "Session expired" for the token's hour.
    @Test func aRefreshedTokenTheBackendRefusesTooEndsTheSession() async {
        let backend = StubBackend(acceptingBearer: "none", json: ContractSamples.eventList)

        await #expect(throws: AppError.sessionExpired) { try await send(to: backend) }
        await settle(until: { root.hasEndedAsExpired })

        #expect(backend.credentials == ["Bearer access-token", "Bearer fresh-access-token"])
        #expect(root.logger.count(in: .auth, at: .warning, mentioning: TestFixtures.user.id, "expired") == 1)
        #expect(root.logger.count(in: .auth, at: .warning, mentioning: "backend refused a token") == 1)
    }

    /// The backend refuses the token and the pool refuses to refresh it: the pool's own word ends the session,
    /// and nothing is sent a second time.
    @Test func aRefusedTokenThePoolWillNotRefreshEndsTheSession() async {
        let backend = StubBackend(acceptingBearer: "none", json: ContractSamples.eventList)
        root.pool.freshTokenResult = .failure(.sessionExpired)

        await #expect(throws: AppError.sessionExpired) { try await send(to: backend) }
        await settle(until: { root.hasEndedAsExpired })

        #expect(backend.credentials == ["Bearer access-token"])
    }

    /// The backend refuses the token while the pool cannot be asked: nothing says the session is over.
    @Test func aRefusedTokenThatCannotBeRefreshedJustNowKeepsTheSession() async {
        let backend = StubBackend(acceptingBearer: "none", json: ContractSamples.eventList)
        root.pool.freshTokenResult = .failure(.network)

        await #expect(throws: AppError.network) { try await send(to: backend) }

        #expect(backend.credentials == ["Bearer access-token"])
        #expect(await theSessionStands())
    }

    /// While the account is being deleted its tokens are refused on purpose, and the refusal is the answer the
    /// delete flow waits for: it reaches the caller, and the session is the flow's to end.
    @Test func refusalsDuringAnAccountDeletionReachTheCallerAndEndNothing() async {
        let backend = StubBackend(acceptingBearer: "none", json: ContractSamples.eventList)
        root.session.beginAccountDeletion()

        await #expect(throws: AppError.sessionExpired) { try await send(to: backend) }

        #expect(backend.requests.count == 2)
        #expect(await theSessionStands())
    }
}
