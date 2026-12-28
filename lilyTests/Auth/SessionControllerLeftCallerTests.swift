import Foundation
import Testing
@testable import lily

/// A caller that goes away while its request is out, and an answer that lands in the very turn the deadline
/// passes. The pool's client hears no cancellation, so the request goes on; the slot must not wait for it, and an
/// answer that did come is the caller's. Over the real service and a scripted client that holds its calls.
@MainActor
struct SessionControllerLeftCallerTests {
    private let credentials = TestFixtures.credentials

    /// A sign-in the client holds, with its caller waiting under the deadline.
    private func signInWaiting(_ harness: PoolSessionHarness) async -> Task<EmailAuthResult, Never> {
        harness.client.holdsRequests = true
        let controller = harness.controller, credentials = credentials
        let signIn = Task { await controller.signIn(withEmail: credentials) }
        await settle(until: { harness.client.isHolding && !harness.deadline.held.isEmpty })
        return signIn
    }

    /// Whether the cancelled caller left no deadline waiting. A caller still held to one is let go at the end, so
    /// a slot kept shows as a failed expectation instead of a test that never ends.
    private func isFreeOfItsDeadline(_ signIn: Task<EmailAuthResult, Never>, _ harness: PoolSessionHarness) async -> Bool {
        await drain(yields: 200)
        let isFree = harness.deadline.held.isEmpty
        harness.deadline.release()
        return await signIn.value == .failed && isFree
    }

    // MARK: A caller that went away

    /// The sheet is closed on a stalled connection and opened again: the next tap must find the slot free, not
    /// be turned away without a word until the first caller's deadline.
    @Test func aCallerThatWentAwayGivesTheSlotBackAtOnce() async {
        let harness = PoolSessionHarness()
        let signIn = await signInWaiting(harness)

        signIn.cancel()
        await drain()

        #expect(harness.controller.authenticatingProvider == nil, "the slot is free before any deadline passed")
        #expect(harness.controller.flight != nil, "the request the pool was asked is still out")
        #expect(harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "given up with its form") == 1)
        #expect(await isFreeOfItsDeadline(signIn, harness), "its deadline went with it")
        harness.client.releaseRequests()
        await harness.theRequestsEnd()
    }

    /// The same tap after the form came back: it holds the slot, waits its turn behind the request still out,
    /// and is the one that signs in; the first one's sign-in is undone.
    @Test func theNextCallerWaitsBehindTheRequestOfTheOneThatWentAway() async {
        let harness = PoolSessionHarness()
        let first = await signInWaiting(harness)
        first.cancel()
        await drain()
        harness.deadline.release()
        _ = await first.value

        let controller = harness.controller, credentials = credentials
        let second = Task { await controller.signIn(withEmail: credentials) }
        await settle(until: { harness.controller.authenticatingProvider == .email })
        #expect(harness.client.signIns.count == 1, "the pool is never asked two things at once")
        harness.client.releaseRequests()

        #expect(await second.value == .signedIn)
        #expect(harness.client.calls == ["signIn", "signOut", "signIn"], "the first is undone before the second is sent")
        #expect(harness.controller.state.isSignedIn && harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .debug, mentioning: "another attempt is in progress") == 0)
    }

    /// A provider's own sheet has no deadline to end the wait: a caller that goes away ends it all the same.
    @Test func aCallerWithoutADeadlineThatWentAwayGivesTheSlotBackToo() async {
        let harness = SessionHarness()
        harness.auth.holdsRequests = true
        let controller = harness.controller
        let signIn = Task { await controller.signIn(with: .apple) }
        await settle(until: { harness.auth.isHolding })

        signIn.cancel()
        await drain()

        #expect(harness.controller.authenticatingProvider == nil)
        harness.auth.releaseRequests()
        #expect(await signIn.value == false)
        await harness.theRequestsEnd()
        #expect(harness.controller.state == .signedOut && harness.errorCenter.current == nil)
    }

    // MARK: An answer in the deadline's own turn

    /// The pool refuses in the very turn the deadline passes: the refusal's own popup stands, nothing is said
    /// of an answer that is taking long, and nothing is logged as never sent.
    @Test func aRefusalInTheDeadlinesOwnTurnKeepsItsOwnPopup() async {
        let harness = PoolSessionHarness()
        harness.client.signInResult = .failure(.notAuthorized)
        let signIn = await signInWaiting(harness)

        harness.deadline.release()
        harness.client.releaseRequests()

        #expect(await signIn.value == .failed)
        #expect(harness.errorCenter.current?.error == .invalidCredentials)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "no answer within the deadline") == 0)
        #expect(harness.logger.count(in: .auth, mentioning: "never sent") == 0)
        #expect(harness.controller.flight == nil && harness.controller.authenticatingProvider == nil)
    }

    /// The sign-in lands in that turn: the caller is told it signed in, and no popup follows it.
    @Test func aSignInInTheDeadlinesOwnTurnIsToldToItsCaller() async {
        let harness = PoolSessionHarness()
        let signIn = await signInWaiting(harness)

        harness.deadline.release()
        harness.client.releaseRequests()

        #expect(await signIn.value == .signedIn)
        #expect(harness.controller.state.isSignedIn && harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "no answer within the deadline") == 0)
    }
}
