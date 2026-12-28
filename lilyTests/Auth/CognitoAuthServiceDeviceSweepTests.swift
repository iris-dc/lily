import Foundation
import Testing
@testable import lily

/// What a landed sign-out everywhere owes the backend's device registry: the phones it signed out still stand
/// under the account there, so the account's next session here is owed a sweep of every device. Noted where the
/// pool took the sign-out, read and struck only for the account that is signed in, and dropped once the
/// backend's own rows have expired. What the push round does with it is in `PushDeviceSweepTests`.
@MainActor
struct CognitoAuthServiceDeviceSweepTests {
    private typealias Harness = CognitoAuthServiceTests.Harness

    private let email = TestFixtures.credentials.email
    private let newPassword = "brand-new-password"
    /// The id the fake pool answers for whoever signs in.
    private let userID = "sub-1"
    private var provider: AuthProvider { .email(EmailCredentials(email: email, password: newPassword)) }

    private func reset(_ harness: Harness) async throws {
        try await harness.service.confirmResetPassword(email: email, code: "123456", newPassword: newPassword)
    }

    @Test func aResetWhoseSignOutEverywhereLandedOwesTheSweepToTheSignInThatFollows() async throws {
        let harness = Harness()

        try await reset(harness)

        #expect(harness.store.owedSignOuts.isEmpty && harness.store.owedDeviceSweeps.count == 1)
        let key = try #require(harness.store.owedDeviceSweeps.keys.first)
        #expect(key.count == 64 && key.allSatisfy(\.isHexDigit) && !key.contains("@"), "a digest, never the address")
        #expect(harness.service.owedDeviceSweep(of: userID) == nil, "nobody is signed in yet")

        _ = try await harness.service.signIn(with: provider)

        #expect(harness.service.owedDeviceSweep(of: userID) != nil)
        #expect(harness.service.owedDeviceSweep(of: "sub-2") == nil, "only the account that is signed in is answered for")
    }

    @Test func aSignOutEverywhereThatDidNotLandOwesNoSweepYet() async throws {
        let harness = Harness()
        harness.client.signOutEverywhereError = .network

        try await reset(harness)

        #expect(harness.store.owedSignOuts.count == 1 && harness.store.owedDeviceSweeps.isEmpty)
    }

    /// The retry at a sign-in: signed in, signed out everywhere, signed in again, and that session owes the sweep.
    @Test func theSignInThatPaysAnOwedSignOutEverywhereOwesTheSweepAtOnce() async throws {
        let harness = Harness()
        harness.client.signOutEverywhereError = .network
        try await reset(harness)
        harness.client.signOutEverywhereError = nil

        _ = try await harness.service.signIn(with: provider)

        #expect(harness.store.owedSignOuts.isEmpty && harness.service.owedDeviceSweep(of: userID) != nil)
    }

    /// The user's own sign-out pays the sign-out everywhere with nobody left to send the sweep: it waits for the
    /// account's next sign-in on this device.
    @Test func aSignOutThatEndedTheSessionsEverywhereLeavesTheSweepToTheNextSignIn() async throws {
        let harness = Harness()
        harness.client.signOutEverywhereError = .network
        try await reset(harness)
        _ = try await harness.service.signIn(with: provider)
        harness.client.signOutEverywhereError = nil
        #expect(harness.service.owedDeviceSweep(of: userID) == nil)

        try await harness.service.signOut(.userSignedOut(account: email))

        #expect(harness.store.owedDeviceSweeps.count == 1 && harness.service.owedDeviceSweep(of: userID) == nil)
        _ = try await harness.service.signIn(with: provider)
        #expect(harness.service.owedDeviceSweep(of: userID) != nil)
    }

    @Test func aSettledSweepIsOwedNoMoreAndOnlyTheSignedInAccountSettlesIt() async throws {
        let harness = Harness()
        try await reset(harness)
        _ = try await harness.service.signIn(with: provider)

        let ended = try #require(harness.service.owedDeviceSweep(of: userID))
        #expect(ended == harness.clock.now, "the sweep is owed from when the pool took the sign-out everywhere")

        harness.service.settleDeviceSweep(of: "sub-2", endedAt: ended)
        #expect(harness.service.owedDeviceSweep(of: userID) != nil)

        harness.service.settleDeviceSweep(of: userID, endedAt: ended)
        #expect(harness.service.owedDeviceSweep(of: userID) == nil && harness.store.owedDeviceSweeps.isEmpty)
    }

    /// The time is the sweep's reach, so it stays the time the sessions ended however long the debt stands, and
    /// a sweep that landed for an earlier ending does not settle a later one.
    @Test func theSweepKeepsTheTimeTheSessionsEndedAndALaterEndingIsNotSettledByAnEarlierSweep() async throws {
        let harness = Harness()
        try await reset(harness)
        let ended = harness.clock.now
        harness.clock.now = ended.addingTimeInterval(3 * .day)
        _ = try await harness.service.signIn(with: provider)
        #expect(harness.service.owedDeviceSweep(of: userID) == ended)

        harness.service.noteDeviceSweepOwed(by: email)
        harness.service.settleDeviceSweep(of: userID, endedAt: ended)
        #expect(harness.service.owedDeviceSweep(of: userID) == harness.clock.now, "the later ending's sweep stays owed")

        harness.service.settleDeviceSweep(of: userID, endedAt: harness.clock.now)
        #expect(harness.service.owedDeviceSweep(of: userID) == nil)
    }

    /// The address is compared as the pool reads it, whatever case it was typed in at the reset.
    @Test func theSweepFollowsTheAccountWhateverCaseItsAddressWasTypedIn() async throws {
        let harness = Harness()
        try await harness.service.confirmResetPassword(email: "  " + email.uppercased(),
                                                       code: "123456",
                                                       newPassword: newPassword)

        _ = try await harness.service.signIn(with: provider)

        #expect(harness.service.owedDeviceSweep(of: userID) != nil)
    }

    @Test func aSweepOwedLongerThanTheBackendKeepsADeviceIsDropped() async throws {
        let harness = Harness()
        try await reset(harness)
        _ = try await harness.service.signIn(with: provider)

        harness.clock.now = harness.clock.now.addingTimeInterval(AppConfig.Push.deviceRowLifetime - 1)
        #expect(harness.service.owedDeviceSweep(of: userID) != nil)

        harness.clock.now = harness.clock.now.addingTimeInterval(1)
        #expect(harness.service.owedDeviceSweep(of: userID) == nil && harness.store.owedDeviceSweeps.isEmpty)
    }

    /// The pool's service is what the root hands the push coordinator; the mock ends no sessions and owes none.
    @Test func theRootHandsThePoolsServiceOverAsTheSweepsLedgerAndTheMockNone() throws {
        let defaults = makeTestDefaults()
        let logger = SpyLogger()
        let language = AppDependencies.makeLanguageStore(arguments: [],
                                                         startsFresh: false,
                                                         defaults: defaults,
                                                         logger: logger) { _ in }
        func wiring(_ arguments: [String]) -> AuthWiring {
            AppDependencies.makeAuthService(arguments: arguments,
                                            store: InMemorySessionStore(),
                                            language: language,
                                            defaults: defaults,
                                            logger: logger)
        }

        let pool = wiring([])
        #expect(pool.deviceSweeps === pool.service as? CognitoAuthService && pool.deviceSweeps != nil)
        #expect(wiring([AppConfig.LaunchArguments.mockAuth]).deviceSweeps == nil)
    }
}
