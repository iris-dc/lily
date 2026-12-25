import Foundation
import Testing
@testable import lily

/// The mock's password reset, its sign-up that waits for a code and its documented address: the pool's rules a UI
/// walk and a debug run stand on.
@MainActor
struct MockAuthServiceResetTests {
    private let code = AppConfig.Auth.mockConfirmationCode
    private let taken = AppConfig.Auth.mockTakenEmail
    private let email = TestFixtures.credentials.email
    private let newPassword = "brand-new-password"

    private func makeService(_ behavior: MockAuthBehavior = .succeed,
                             sleep: @escaping Sleep = systemSleep) -> (MockAuthService, InMemorySessionStore) {
        let store = InMemorySessionStore()
        return (MockAuthService(behavior: behavior, delay: .zero, store: store, sleep: sleep), store)
    }

    private func credentials(_ email: String, _ password: String) -> AuthProvider {
        .email(EmailCredentials(email: email, password: password))
    }

    // MARK: The reset

    /// Any address is answered as sent and takes the mock's one code; from then on no other password signs it in.
    @Test func aResetForAnyAddressTakesTheMockCodeAndNoEarlierPasswordSignsInAfterIt() async throws {
        let (service, store) = makeService()
        let address = "nobody.yet@example.com"

        try await service.resetPassword(email: address)
        try await service.confirmResetPassword(email: address, code: code, newPassword: newPassword)

        #expect(store.stored == nil, "confirming a reset is not signing in")
        await #expect(throws: AppError.invalidCredentials) {
            try await service.signIn(with: credentials(address, "the-old-password"))
        }
        let session = try await service.signIn(with: credentials(address.uppercased(), newPassword))
        #expect(store.stored == .signedIn(session))
    }

    /// The code is spent by the reset it made, as the pool's is: a second use reads as expired, and a new
    /// request mails it again.
    @Test func theCodeIsSpentWhenItSetsAPasswordAndANewRequestMailsItAgain() async throws {
        let (service, _) = makeService()
        try await service.resetPassword(email: email)
        try await service.confirmResetPassword(email: email, code: code, newPassword: newPassword)

        await #expect(throws: AppError.recovery(.codeExpired)) {
            try await service.confirmResetPassword(email: email, code: code, newPassword: "yet-another-password")
        }
        _ = try await service.signIn(with: credentials(email, newPassword))

        try await service.resetPassword(email: email)
        try await service.confirmResetPassword(email: email, code: code, newPassword: "yet-another-password")
        _ = try await service.signIn(with: credentials(email, "yet-another-password"))
    }

    /// The pool's answers in its order: a wrong code does not match, the right one with no reset asked for is
    /// expired, and so is the code the mock documents as past its time.
    @Test func aResetNobodyAskedForHasNoCodeToTake() async throws {
        let (service, _) = makeService()

        await #expect(throws: AppError.invalidConfirmationCode) {
            try await service.confirmResetPassword(email: email, code: "654321", newPassword: newPassword)
        }
        await #expect(throws: AppError.recovery(.codeExpired)) {
            try await service.confirmResetPassword(email: email, code: code, newPassword: newPassword)
        }
        try await service.resetPassword(email: email)
        await #expect(throws: AppError.recovery(.codeExpired)) {
            try await service.confirmResetPassword(email: email, code: AppConfig.Auth.mockExpiredCode, newPassword: newPassword)
        }
    }

    /// The same rule as sign-up's, so the mock refuses what the pool would; the code is not spent by it.
    @Test func aNewPasswordThePoolWouldRefuseIsNotAcceptedAndSpendsNothing() async throws {
        let (service, _) = makeService()
        try await service.resetPassword(email: email)

        for refused in ["short", "trailing-space ", String(repeating: "a", count: AppConfig.Auth.maximumPasswordLength + 1)] {
            await #expect(throws: AppError.recovery(.passwordNotAccepted)) {
                try await service.confirmResetPassword(email: email, code: code, newPassword: refused)
            }
        }

        _ = try await service.signIn(with: credentials(email, "any-password-still-works"))
        try await service.confirmResetPassword(email: email, code: code, newPassword: newPassword)
    }

    @Test func underConfirmationTheResetTakesThatBehavioursCode() async throws {
        let (service, _) = makeService(.requireConfirmation(code: "424242"))
        try await service.resetPassword(email: email)

        await #expect(throws: AppError.invalidConfirmationCode) {
            try await service.confirmResetPassword(email: email, code: code, newPassword: newPassword)
        }
        try await service.confirmResetPassword(email: email, code: "424242", newPassword: newPassword)
    }

    @Test func failureBehaviorFailsTheResetToo() async {
        let (service, _) = makeService(.fail(.network))

        await #expect(throws: AppError.network) { try await service.resetPassword(email: taken) }
        await #expect(throws: AppError.network) {
            try await service.confirmResetPassword(email: taken, code: code, newPassword: newPassword)
        }
    }

    /// The stalled code's call stays out on both code steps whatever its caller does, as a call Amplify has
    /// sent hears no cancellation, and ends by itself as a lost connection.
    @Test func theStalledCodeStaysOutPastItsCallersCancellationAndEndsAsALostConnection() async {
        let held = HeldSleep()
        let (service, _) = makeService(sleep: { try await held.sleep(for: $0) })
        let stalled = AppConfig.Auth.mockStalledCode

        let reset = Task { try await service.confirmResetPassword(email: email, code: stalled, newPassword: newPassword) }
        let confirmation = Task { try await service.confirmSignUp(email: email, code: stalled) }
        await settle(until: { held.held.count == 2 })
        #expect(held.held == [AppConfig.Auth.mockStall, AppConfig.Auth.mockStall])

        reset.cancel()
        confirmation.cancel()
        await drain()
        #expect(held.held.count == 2, "a cancelled caller ends nothing")

        held.release()
        await #expect(throws: AppError.network) { try await reset.value }
        await #expect(throws: AppError.network) { try await confirmation.value }
    }

    // MARK: A sign-up that waits for its code

    /// The pool's behaviour for an account whose code was never entered: taken to a second sign-up, told as
    /// unconfirmed to its own password alone, mailed no reset code, and signed in once its code is entered.
    @Test func aSignUpLeftAtItsCodeHoldsTheAddressUntilItsCodeIsEntered() async throws {
        let (service, store) = makeService(.requireConfirmation(code: code))
        #expect(try await service.signUp(email: email, password: newPassword) == .confirmationRequired)

        await #expect(throws: AppError.emailTaken) { try await service.signUp(email: email.uppercased(), password: "another-1") }
        await #expect(throws: AppError.invalidCredentials) { try await service.signIn(with: credentials(email, "a-wrong-guess")) }
        await #expect(throws: AppError.emailNotConfirmed) { try await service.signIn(with: credentials(email, newPassword)) }
        #expect(store.stored == nil)

        try await service.resetPassword(email: email)
        await #expect(throws: AppError.recovery(.codeExpired)) {
            try await service.confirmResetPassword(email: email, code: code, newPassword: "another-one")
        }

        try await service.resendConfirmationCode(email: email)
        try await service.confirmSignUp(email: email, code: code)
        let session = try await service.signIn(with: credentials(email, newPassword))
        #expect(store.stored == .signedIn(session))
    }

    /// The confirmation's code is spent too: an account confirmed once needs no more confirming.
    @Test func onceConfirmedTheAddressNeedsNoMoreConfirming() async throws {
        let (service, _) = makeService(.requireConfirmation(code: code))
        _ = try await service.signUp(email: email, password: newPassword)
        try await service.confirmSignUp(email: email, code: code)

        await #expect(throws: AppError.recovery(.alreadyConfirmed)) { try await service.resendConfirmationCode(email: email) }
        await #expect(throws: AppError.recovery(.alreadyConfirmed)) { try await service.confirmSignUp(email: email, code: code) }
        await #expect(throws: AppError.invalidCredentials) { try await service.signIn(with: credentials(email, "someone-elses")) }
    }

    // MARK: The address with a confirmed account

    @Test func theTakenAddressRefusesASignUpAndAConfirmationAndSignsIn() async throws {
        let (service, store) = makeService(.requireConfirmation(code: code))

        await #expect(throws: AppError.emailTaken) { try await service.signUp(email: taken.uppercased(), password: newPassword) }
        await #expect(throws: AppError.recovery(.alreadyConfirmed)) { try await service.resendConfirmationCode(email: taken) }
        await #expect(throws: AppError.recovery(.alreadyConfirmed)) { try await service.confirmSignUp(email: taken, code: code) }

        let session = try await service.signIn(with: credentials(taken, "its-owners-password"))
        #expect(store.stored == .signedIn(session))
    }

    /// Every other address signs up as before, under each behaviour.
    @Test func anyOtherAddressSignsUpAsItDid() async throws {
        let (plain, _) = makeService()
        let (confirming, _) = makeService(.requireConfirmation(code: code))

        #expect(try await plain.signUp(email: "a@b.co", password: newPassword) == .signedUp)
        #expect(try await confirming.signUp(email: "a@b.co", password: newPassword) == .confirmationRequired)
    }
}
