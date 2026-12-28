import Foundation
import Testing
@testable import lily

/// The password reset at the pool, and the two answers that tell an account confirmed already.
@MainActor
struct CognitoAuthServiceResetTests {
    private typealias Harness = CognitoAuthServiceTests.Harness

    private let email = TestFixtures.credentials.email
    private let newPassword = "brand-new-password"
    private let code = "123456"

    // MARK: Asking for the reset

    @Test func aResetIsAskedOfThePoolInTheAppsLanguage() async throws {
        let harness = Harness(languageCode: "pl")

        try await harness.service.resetPassword(email: email)

        #expect(harness.client.resetEmails == [email])
        #expect(harness.client.languageCodes == ["pl"])
        #expect(harness.client.signIns.isEmpty && harness.store.stored == nil)
    }

    /// With `preventUserExistenceErrors` on the pool answers these itself as sent; the service keeps the answer the
    /// same should the pool ever name them, so the call tells nobody which addresses are registered.
    @Test(arguments: [CognitoClientError.userNotFound, .invalidParameter])
    func aResetForAnAddressThePoolMailsNoCodeToIsAnsweredAsSent(refusal: CognitoClientError) async throws {
        let harness = Harness()
        harness.client.resetError = refusal

        try await harness.service.resetPassword(email: email)

        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "answered as sent") == 1)
        #expect(harness.logger.messages(in: .auth, at: .warning).isEmpty)
        #expect(!harness.logger.entries.contains { $0.message.contains(email) }, "no email in the log")
    }

    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let requestRefusals: [(CognitoClientError, AppError)] = [
        (.limitExceeded, .tooManyAttempts), (.network, .network),
        (.notAuthorized, .recovery(.resetFailed)), (.userNotConfirmed, .recovery(.resetFailed)),
        (.sessionExpired, .recovery(.resetFailed)), (.other("InternalErrorException"), .recovery(.resetFailed)),
        (.userDisabled, .recovery(.accountDisabled)),
    ]

    @Test(arguments: requestRefusals)
    func aRefusedResetRequestBecomesItsOwnError(refusal: CognitoClientError, expected: AppError) async {
        let harness = Harness()
        harness.client.resetError = refusal

        await #expect(throws: expected) { try await harness.service.resetPassword(email: email) }
    }

    // MARK: Confirming it

    /// The pool keeps earlier refresh tokens through a reset, so the service signs in once with the new password and
    /// signs out everywhere: whoever was in under the old one is out, and nobody is signed in on this device yet.
    @Test func confirmSetsTheNewPasswordThenEndsTheSessionsTheAccountHad() async throws {
        let harness = Harness()

        try await harness.service.confirmResetPassword(email: email, code: code, newPassword: newPassword)

        #expect(harness.client.resetConfirmations
            == [FakeAuthService.ResetConfirmation(email: email, code: code, newPassword: newPassword)])
        #expect(harness.client.calls == ["confirmResetPassword", "signIn", "signOutEverywhere"])
        #expect(harness.client.signIns == [EmailCredentials(email: email, password: newPassword)])
        #expect(!harness.client.signedIn && harness.store.stored == nil, "confirming a reset signs nobody in")
        #expect(harness.store.owedSignOuts.isEmpty, "the ending landed, nothing is owed")
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Earlier sessions ended") == 1)
        for line in harness.logger.entries.map(\.message) {
            #expect(!line.contains(email) && !line.contains(newPassword) && !line.contains(code), "leaked in: \(line)")
        }
    }

    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let confirmRefusals: [(CognitoClientError, AppError)] = [
        (.codeMismatch, .invalidConfirmationCode), (.userNotFound, .invalidConfirmationCode),
        (.codeExpired, .recovery(.codeExpired)), (.invalidPassword, .recovery(.passwordNotAccepted)),
        (.limitExceeded, .tooManyAttempts), (.network, .network),
        (.notAuthorized, .recovery(.resetFailed)), (.userNotConfirmed, .recovery(.resetFailed)),
        (.usernameExists, .recovery(.resetFailed)), (.invalidParameter, .recovery(.passwordNotAccepted)),
        (.sessionExpired, .recovery(.resetFailed)), (.other("InternalErrorException"), .recovery(.resetFailed)),
        (.userDisabled, .recovery(.accountDisabled)),
    ]

    /// An address without an account reads as a code that did not match, as the pool answers it; a refused reset
    /// never goes on to a sign-in.
    @Test(arguments: confirmRefusals)
    func aRefusedResetBecomesItsOwnErrorAndNothingFollows(refusal: CognitoClientError, expected: AppError) async {
        let harness = Harness()
        harness.client.confirmResetError = refusal

        await #expect(throws: expected) {
            try await harness.service.confirmResetPassword(email: email, code: code, newPassword: newPassword)
        }

        #expect(harness.client.calls == ["confirmResetPassword"])
    }

    /// The password is set either way; the warning tells old sessions outlived the reset, and their ending stays
    /// owed (`CognitoAuthServiceOwedSignOutTests`). A failure on the way signs this device out of the pool, so no
    /// session is left there that the app never knew.
    @Test func aResetStandsWhenTheEarlierSessionsCouldNotBeEnded() async throws {
        let failedSignIn = Harness()
        failedSignIn.client.signInResult = .failure(.network)
        try await failedSignIn.service.confirmResetPassword(email: email, code: code, newPassword: newPassword)
        #expect(failedSignIn.client.calls == ["confirmResetPassword", "signIn", "signOut"])
        #expect(failedSignIn.logger.count(in: .auth, at: .warning, mentioning: "Earlier sessions not ended") == 1)
        #expect(failedSignIn.store.owedSignOuts.count == 1)

        let stoppedSignIn = Harness()
        stoppedSignIn.client.signInResult = .success(.otherStep("confirmSignInWithTOTPCode"))
        try await stoppedSignIn.service.confirmResetPassword(email: email, code: code, newPassword: newPassword)
        #expect(stoppedSignIn.client.signOutEverywhereCount == 0)
        #expect(stoppedSignIn.logger.count(in: .auth, at: .warning, mentioning: "Earlier sessions not ended") == 1)
        #expect(stoppedSignIn.store.owedSignOuts.count == 1)

        let refusedSignOut = Harness()
        refusedSignOut.client.signOutEverywhereError = .network
        try await refusedSignOut.service.confirmResetPassword(email: email, code: code, newPassword: newPassword)
        #expect(refusedSignOut.client.calls == ["confirmResetPassword", "signIn", "signOutEverywhere", "signOut"])
        #expect(!refusedSignOut.client.signedIn && refusedSignOut.store.stored == nil)
        #expect(refusedSignOut.logger.count(in: .auth, at: .warning, mentioning: "Earlier sessions not ended") == 1)
        #expect(refusedSignOut.logger.count(in: .auth, at: .info, mentioning: "Earlier sessions ended") == 0)
        #expect(refusedSignOut.store.owedSignOuts.count == 1)
    }

    // MARK: An account confirmed already

    /// The pool says "not authorized" to a confirm and "invalid parameter" to a resend for an account whose address
    /// is confirmed: a confirmation that landed before, whose answer was lost.
    @Test func anAccountConfirmedAlreadyIsToldSoOnAConfirmAndOnAResend() async {
        let harness = Harness()
        harness.client.confirmError = .notAuthorized
        harness.client.resendError = .invalidParameter

        await #expect(throws: AppError.recovery(.alreadyConfirmed)) {
            try await harness.service.confirmSignUp(email: email, code: code)
        }
        await #expect(throws: AppError.recovery(.alreadyConfirmed)) {
            try await harness.service.resendConfirmationCode(email: email)
        }
        #expect(harness.logger.messages(in: .auth, at: .warning).isEmpty, "an answer the caller asked for, not a failure")
    }

    /// Anywhere else a refused parameter is an unnamed failure, logged by its kind and never by the pool's text,
    /// which quotes the value it refused.
    @Test func aRefusedParameterElsewhereIsAnUnnamedFailureLoggedByItsKind() async {
        let harness = Harness()
        harness.client.signInResult = .failure(.invalidParameter)
        harness.client.confirmError = .invalidParameter

        await #expect(throws: AppError.authFailed(provider: .email)) {
            try await harness.service.signIn(with: .email(TestFixtures.credentials))
        }
        await #expect(throws: AppError.authFailed(provider: .email)) {
            try await harness.service.confirmSignUp(email: email, code: code)
        }

        #expect(harness.logger.count(in: .auth, at: .warning, mentioning: "refused a parameter") == 2)
        #expect(!harness.logger.entries.contains { $0.message.contains(email) }, "no email in the log")
    }
}
