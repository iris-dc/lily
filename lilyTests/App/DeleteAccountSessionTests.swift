import Foundation
import Testing
@testable import lily

/// The delete flow over what it really stands on: the real API client on a stubbed backend, the real Cognito
/// service over a scripted pool and the root's session controller. A 401 on the delete request is the deletion
/// only where the backend says so itself; a session that is merely over ends as an expired one.
@MainActor
struct DeleteAccountSessionTests {
    private let root = PoolBackedRoot()
    private static let tombstone = #"{"code":"UNAUTHENTICATED","message":"This account was deleted"}"#

    private func makeFlow(on backend: StubBackend) -> DeleteAccountViewModel {
        DeleteAccountViewModel(repository: RemoteMeRepository(client: root.makeAPIClient(on: backend)),
                               session: root.session,
                               errorCenter: root.dependencies.errorCenter,
                               logger: root.logger)
    }

    /// The page stood open past the access token's hour and the pool refuses a new one: nothing is sent, the
    /// account stands, and the person reads "Session expired", not "Your account was deleted".
    @Test(arguments: [Result<String?, CognitoClientError>.success(nil), .failure(.sessionExpired)])
    func aPoolThatGaveTheSessionUpEndsItAsExpiredAndClaimsNoDeletion(answer: Result<String?, CognitoClientError>) async {
        let backend = StubBackend(status: 202)
        root.pool.tokenResult = answer
        let flow = makeFlow(on: backend)

        await flow.confirmDeletion()

        #expect(backend.requests.isEmpty, "no delete went out")
        #expect(!flow.isDeleted && !flow.isLocked)
        #expect(root.hasEndedAsExpired)
        #expect(!root.session.isDeletingAccount)
    }

    /// The backend takes neither the token nor its renewal and says nothing of a deletion.
    @Test func aBackendThatRefusesEveryTokenEndsTheSessionAsExpiredAndClaimsNoDeletion() async {
        let backend = StubBackend(acceptingBearer: "none", json: "")
        let flow = makeFlow(on: backend)

        await flow.confirmDeletion()

        #expect(backend.credentials == ["Bearer access-token", "Bearer fresh-access-token"])
        #expect(!flow.isDeleted && !flow.isLocked)
        #expect(root.hasEndedAsExpired)
    }

    /// A replay that finds the job completed is answered by the caller gate, which names the deletion: the
    /// acknowledgment shows, and the session waits for its tap.
    @Test func theGatesWordOnTheDeleteItselfIsTheDeletion() async {
        let backend = StubBackend(status: 401, json: Self.tombstone)
        let flow = makeFlow(on: backend)

        await flow.confirmDeletion()

        #expect(flow.isDeleted && flow.stage == .deleted)
        #expect(root.session.state == .signedIn(TestFixtures.user), "only the acknowledgment ends the session")
        #expect(root.dependencies.errorCenter.current == nil && root.pool.signOutCount == 0)

        await flow.acknowledge()
        #expect(root.session.state == .signedOut && root.dependencies.errorCenter.current == nil)
    }
}
