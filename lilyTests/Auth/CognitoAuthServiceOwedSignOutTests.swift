import Foundation
import Testing
@testable import lily

/// The ending of earlier sessions a password reset owes when the sign-out everywhere did not land: remembered
/// without the address, tried again at the account's next sign-in and at the user's own sign-out of it, never at
/// a launch, struck with a deleted account and dropped once it has nothing left to end. The sign-out as the app
/// runs it, through the controller, is in `SessionControllerOwedSignOutTests`.
@MainActor
struct CognitoAuthServiceOwedSignOutTests {
    private typealias Harness = CognitoAuthServiceTests.Harness

    private let email = TestFixtures.credentials.email
    private let newPassword = "brand-new-password"
    private let code = "123456"
    private var provider: AuthProvider { .email(EmailCredentials(email: email, password: newPassword)) }

    /// A reset whose sign-out everywhere the pool did not take; the pool takes the next one unless a test says otherwise.
    private func harnessOwingAfterAReset() async throws -> Harness {
        let harness = Harness()
        harness.client.signOutEverywhereError = .network
        try await harness.service.confirmResetPassword(email: email, code: code, newPassword: newPassword)
        harness.client.signOutEverywhereError = nil
        return harness
    }

    /// The calls the client saw since `count` of them.
    private func calls(of harness: Harness, after count: Int) -> [String] {
        Array(harness.client.calls.dropFirst(count))
    }

    // MARK: The debt

    @Test func aResetWhoseEndingDidNotLandRemembersItIsOwedWithoutTheAddress() async throws {
        let harness = try await harnessOwingAfterAReset()

        let owed = harness.store.owedSignOuts
        #expect(owed.count == 1 && owed.values.first == harness.clock.now)
        let key = try #require(owed.keys.first)
        #expect(key.count == 64 && key.allSatisfy(\.isHexDigit), "a digest")
        #expect(!key.localizedCaseInsensitiveContains("jane") && !key.contains("@"))
    }

    /// The debt is on the device before the ending is tried, so a reset given up, or a process killed, right
    /// after the pool took the password still owes it.
    @Test func aResetGivenUpBeforeItsEndingWasTriedStillOwesIt() async throws {
        let harness = Harness()

        let reset = Task { try await harness.service.confirmResetPassword(email: email, code: code, newPassword: newPassword) }
        reset.cancel()
        try await reset.value

        #expect(harness.client.calls == ["confirmResetPassword"], "a reset given up asks the pool for nothing more")
        #expect(harness.store.owedSignOuts.count == 1)
    }

    // MARK: The next sign-in

    /// The retry: signed in, signed out everywhere, signed in again; the debt is struck and the next sign-in is plain.
    @Test func theNextSignInEndsTheEarlierSessionsThenSignsInAgainAndOwesNothingAfter() async throws {
        let harness = try await harnessOwingAfterAReset()
        let before = harness.client.calls.count

        let session = try await harness.service.signIn(with: provider)

        #expect(calls(of: harness, after: before) == ["signIn", "signOutEverywhere", "signIn"])
        #expect(harness.store.owedSignOuts.isEmpty)
        #expect(harness.client.signedIn && harness.store.stored == .signedIn(session))
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Earlier sessions ended at a sign-in") == 1)

        try await harness.service.signOut(.userSignedOut(account: email))
        let later = harness.client.calls.count
        _ = try await harness.service.signIn(with: provider)
        #expect(calls(of: harness, after: later) == ["signIn"], "nothing is owed any more")
    }

    /// An attempt that fails again keeps the debt and still signs the user in: the next occasion tries again.
    @Test func aSignInWhoseEndingFailsAgainStillSignsInAndStaysOwing() async throws {
        let harness = try await harnessOwingAfterAReset()
        harness.client.signOutEverywhereError = .network
        let before = harness.client.calls.count

        let session = try await harness.service.signIn(with: provider)

        #expect(calls(of: harness, after: before) == ["signIn", "signOutEverywhere", "signIn"])
        #expect(harness.store.owedSignOuts.count == 1)
        #expect(harness.client.signedIn && harness.store.stored == .signedIn(session))
        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "Earlier sessions not ended at a sign-in") == 1)
    }

    /// The pool reads an address whatever its case, and so does the debt.
    @Test func theAddressIsTheSameAccountWhateverItsCase() async throws {
        let harness = try await harnessOwingAfterAReset()

        let retyped = EmailCredentials(email: " \(email.uppercased())", password: newPassword)
        _ = try await harness.service.signIn(with: .email(retyped))

        #expect(harness.store.owedSignOuts.isEmpty)
    }

    @Test func anotherAccountsSignInEndsNothing() async throws {
        let harness = try await harnessOwingAfterAReset()
        let before = harness.client.calls.count

        let other = EmailCredentials(email: "someone.else@example.com", password: "long-enough")
        _ = try await harness.service.signIn(with: .email(other))

        #expect(calls(of: harness, after: before) == ["signIn"])
        #expect(harness.store.owedSignOuts.count == 1)
    }

    /// Only the account itself can end its sessions: a sign-in the pool refused does not try.
    @Test func aRefusedSignInTriesNothing() async throws {
        let harness = try await harnessOwingAfterAReset()
        harness.client.signInResult = .failure(.notAuthorized)
        let before = harness.client.calls.count

        await #expect(throws: AppError.invalidCredentials) { try await harness.service.signIn(with: provider) }

        #expect(calls(of: harness, after: before) == ["signIn"])
        #expect(harness.store.owedSignOuts.count == 1)
    }

    // MARK: Launch and the session's end

    private func signedInAndOwing() async throws -> (Harness, AuthSession) {
        let harness = try await harnessOwingAfterAReset()
        harness.client.signOutEverywhereError = .network
        let session = try await harness.service.signIn(with: provider)
        harness.client.signOutEverywhereError = nil
        return (harness, session)
    }

    /// A launch pays nothing: ending the session the user is in, without a word, would be the harm. The session
    /// and the debt both stand, and the pool is asked for nothing.
    @Test func aLaunchThatFindsTheOwingAccountSignedInLeavesItsSessionAndTheDebt() async throws {
        let (harness, session) = try await signedInAndOwing()
        let before = harness.client.calls.count

        #expect(try await harness.service.restoreSession() == session)

        #expect(calls(of: harness, after: before).isEmpty && harness.client.freshTokenRequestCount == 0)
        #expect(harness.store.owedSignOuts.count == 1 && harness.store.stored == .signedIn(session))
    }

    /// The user's own sign-out names the account: its sessions end at the pool everywhere as this one ends.
    @Test func theUsersSignOutOfTheOwingAccountEndsItsSessionsEverywhere() async throws {
        let (harness, _) = try await signedInAndOwing()
        let before = harness.client.calls.count

        try await harness.service.signOut(.userSignedOut(account: email))

        #expect(calls(of: harness, after: before) == ["signOutEverywhere", "signOut"])
        #expect(harness.store.owedSignOuts.isEmpty && harness.store.stored == nil)
    }

    /// The account is named by the caller, not read from the store, which the controller has cleared by then.
    @Test func theSignOutPaysWithTheStoreAlreadyCleared() async throws {
        let (harness, _) = try await signedInAndOwing()
        harness.store.clear()
        let before = harness.client.calls.count

        try await harness.service.signOut(.userSignedOut(account: email))

        #expect(calls(of: harness, after: before) == ["signOutEverywhere", "signOut"])
        #expect(harness.store.owedSignOuts.isEmpty)
    }

    @Test func anotherAccountsSignOutEndsNothingElsewhere() async throws {
        let (harness, _) = try await signedInAndOwing()
        let before = harness.client.calls.count

        try await harness.service.signOut(.userSignedOut(account: "someone.else@example.com"))

        #expect(calls(of: harness, after: before) == ["signOut"])
        #expect(harness.store.owedSignOuts.count == 1)
    }

    /// A session that ended without the user asking (expired, a sign-in undone) pays nothing and owes on.
    @Test func anEndTheUserDidNotAskForLeavesTheDebt() async throws {
        let (harness, _) = try await signedInAndOwing()
        let before = harness.client.calls.count

        try await harness.service.signOut(.unasked)

        #expect(calls(of: harness, after: before) == ["signOut"])
        #expect(harness.store.owedSignOuts.count == 1)
    }

    /// The mark goes with an account deleted on this device, and nothing is asked of the pool for it.
    @Test func aDeletedAccountsMarkIsStruckWithoutARequest() async throws {
        let (harness, _) = try await signedInAndOwing()
        let before = harness.client.calls.count

        try await harness.service.signOut(.accountDeleted(account: email.uppercased()))

        #expect(calls(of: harness, after: before) == ["signOut"])
        #expect(harness.store.owedSignOuts.isEmpty)
    }

    // MARK: Its end

    /// Past the life of a refresh token the pool has ended those sessions itself.
    @Test func aDebtOlderThanARefreshTokenLivesIsDropped() async throws {
        let harness = try await harnessOwingAfterAReset()
        harness.clock.advance(by: AppConfig.Cognito.refreshTokenLifetime)
        let before = harness.client.calls.count

        _ = try await harness.service.signIn(with: provider)

        #expect(calls(of: harness, after: before) == ["signIn"])
        #expect(harness.store.owedSignOuts.isEmpty)
    }

    @Test func noLineOfItCarriesTheAddressOrThePassword() async throws {
        let (harness, _) = try await signedInAndOwing()
        _ = try await harness.service.restoreSession()
        try await harness.service.signOut(.userSignedOut(account: email))

        for line in harness.logger.entries.map(\.message) {
            #expect(!line.localizedCaseInsensitiveContains(email) && !line.contains(newPassword), "leaked in: \(line)")
        }
    }
}
