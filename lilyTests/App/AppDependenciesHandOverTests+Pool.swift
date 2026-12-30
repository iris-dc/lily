import Foundation
import Testing
@testable import lily

/// The stretch of a sign-out a person can act in: the session has ended on the device, the landing takes
/// touches, and the pool is still being told.
extension AppDependenciesHandOverTests {
    /// Every observer has had its last word and heard the end, and the sign-out is parked at the pool. The disk
    /// cache sweeps on a queue of its own, so this waits on the clock, not on main-actor yields.
    private func poolIsBeingTold(_ auth: FakeAuthService) async throws {
        let deadline = ContinuousClock.now + .seconds(10)
        while !auth.isHoldingSignOut, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(2)) }
        #expect(auth.isHoldingSignOut)
    }

    /// Somebody else signs in on the landing while the pool is still being told that the first account left.
    /// No store holds anything of the first account by then; the request is sent once the pool has answered,
    /// and nothing of the first is there for the second, in memory or in the snapshots on disk.
    @Test func anotherAccountSigningInWhileThePoolIsBeingToldFindsNothingOfTheFirst() async throws {
        let auth = FakeAuthService()
        let dependencies = makeRoot(over: auth)
        let controller = dependencies.sessionController
        let first = try await registerFirstAccount(on: dependencies, over: auth)
        let traces = try await leaveTraces(in: dependencies)
        auth.signInResult = .success(AuthSession(user: MockUsers.user(for: .google)))
        auth.holdsSignOut = true

        let signingOut = Task { await controller.signOut() }
        try await poolIsBeingTold(auth)
        #expect(controller.state == .signedOut, "the session ended on the device: the landing is up")
        let left = leftovers(of: traces, in: dependencies)
        #expect(left.isEmpty, "and every store has let go of the first account: \(left)")
        let signingIn = Task { await controller.signIn(with: .google) }
        await drain()
        #expect(auth.calls == ["signIn", "signOut"], "nothing is asked while the pool is being told")
        #expect(controller.state == .signedOut)
        auth.releaseSignOut()
        await signingOut.value
        let signedIn = await signingIn.value

        let second = try #require(controller.state.user)
        #expect(signedIn && second.id != first.id && auth.calls == ["signIn", "signOut", "signIn"])
        expectNothingLeft(of: traces, in: dependencies)
        expectTheDevicesChoicesStay(in: dependencies)
    }
}
