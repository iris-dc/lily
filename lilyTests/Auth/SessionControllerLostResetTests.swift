import Foundation
import Testing
@testable import lily

/// A reset whose answer never came back. The pool may have taken the password all the same, so the ending of the
/// account's earlier sessions is owed from before the request leaves, and only a refusal that proves nothing was
/// set takes that back. Run through the controller over the real service, as the app runs it: the popup of a
/// reset that took long sends the user to a plain sign-in, and that sign-in is what has to pay.
@MainActor
struct SessionControllerLostResetTests {
    private let email = TestFixtures.credentials.email
    private let newPassword = "brand-new-password"
    private var newCredentials: EmailCredentials { EmailCredentials(email: email, password: newPassword) }

    private func reset(_ harness: PoolSessionHarness) async -> PasswordResetOutcome {
        await harness.controller.confirmPasswordReset(email: email, code: "123456", newPassword: newPassword)
    }

    /// No answer, a code the pool calls expired (what a request that landed and was repeated is told), a limit
    /// (which can turn away the repeat of a request that landed), a failure that cannot be read: the password
    /// may be set. The sign-in with it ends the earlier sessions on the way.
    @Test(arguments: [CognitoClientError.network, .codeExpired, .limitExceeded, .other("unreadable")])
    func aSignInAfterAResetOfUnknownOutcomeEndsTheEarlierSessions(failure: CognitoClientError) async {
        let harness = PoolSessionHarness()
        harness.client.confirmResetError = failure
        #expect(await reset(harness) == .failed)
        #expect(harness.store.owedSignOuts.count == 1, "the pool may have taken the password")
        harness.client.confirmResetError = nil
        harness.errorCenter.dismiss()
        let before = harness.client.calls.count

        #expect(await harness.controller.signIn(withEmail: newCredentials) == .signedIn)

        #expect(harness.calls(after: before) == ["signIn", "signOutEverywhere", "signIn"])
        #expect(harness.store.owedSignOuts.isEmpty)
    }

    /// A code that did not match, a password or a parameter the pool refused: what was typed decides those, so
    /// nothing was set, nothing is owed, and the next sign-in is plain.
    @Test(arguments: [CognitoClientError.codeMismatch, .userNotFound, .invalidPassword, .invalidParameter])
    func aResetThePoolRefusedOutrightLeavesNoDebt(refusal: CognitoClientError) async {
        let harness = PoolSessionHarness()
        harness.client.confirmResetError = refusal

        #expect(await reset(harness) == .failed)

        #expect(harness.store.owedSignOuts.isEmpty)
        harness.client.confirmResetError = nil
        let before = harness.client.calls.count
        _ = await harness.controller.signIn(withEmail: TestFixtures.credentials)
        #expect(harness.calls(after: before) == ["signIn"])
    }

    /// What the account owed before a refused reset it owes after it, since the day that debt began.
    @Test func aMismatchedCodeLeavesAnOlderDebtInPlace() async {
        let harness = PoolSessionHarness()
        harness.client.confirmResetError = .network
        #expect(await reset(harness) == .failed)
        let older = harness.store.owedSignOuts
        #expect(older.count == 1)
        harness.clock.advance(by: .hour)
        harness.client.confirmResetError = .codeMismatch

        #expect(await reset(harness) == .failed)

        #expect(harness.store.owedSignOuts == older, "the older debt, with the date it began")
    }

    /// A refused reset writes one account's key: what another account owes, and since when, is not its to touch.
    @Test func aRefusedResetOfOneAccountLeavesAnotherAccountsDebt() async {
        let harness = PoolSessionHarness()
        let other = "someone.else@example.com"
        harness.client.confirmResetError = .network
        _ = await harness.controller.confirmPasswordReset(email: other, code: "123456", newPassword: newPassword)
        let owedByTheOther = harness.store.owedSignOuts
        #expect(owedByTheOther.count == 1)
        harness.errorCenter.dismiss()
        harness.clock.advance(by: .hour)
        harness.client.confirmResetError = .codeMismatch

        #expect(await reset(harness) == .failed)

        #expect(harness.store.owedSignOuts == owedByTheOther, "the other account's debt, with the date it began")
    }

    /// The debt is on the device before the request leaves, so a process killed while it is out still owes;
    /// the reset that then lands pays it at once.
    @Test func theDebtIsWrittenBeforeThePoolIsAsked() async {
        let harness = PoolSessionHarness()
        harness.client.holdsRequests = true
        let controller = harness.controller, email = email, newPassword = newPassword
        let asking = Task { await controller.confirmPasswordReset(email: email, code: "123456", newPassword: newPassword) }
        await settle(until: { harness.client.isHolding })

        #expect(harness.store.owedSignOuts.count == 1)
        #expect(harness.client.calls == ["confirmResetPassword"])

        harness.client.releaseRequests()
        #expect(await asking.value == .signedIn)
        #expect(harness.store.owedSignOuts.isEmpty, "paid right after the reset")
    }

    @Test func noLineOfItCarriesTheAddressOrThePassword() async {
        let harness = PoolSessionHarness()
        harness.client.confirmResetError = .network
        _ = await reset(harness)
        harness.client.confirmResetError = .codeMismatch
        _ = await reset(harness)

        for line in harness.logger.entries.map(\.message) {
            #expect(!line.localizedCaseInsensitiveContains(email) && !line.contains(newPassword), "leaked in: \(line)")
        }
    }
}
