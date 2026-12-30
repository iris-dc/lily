import Foundation
@testable import lily

/// Scripted auth service with call recording; `holdsRequests` parks every call but the sign-out until released, and
/// a call cancelled while parked learns of it then. With `answersCancelledCalls` the confirmation's and the reset's
/// calls answer all the same, as the pool does once a request has left: the caller then has to notice its own
/// cancellation. The sign-out has a hold of its own (`holdsSignOut`), so a test can act while the pool is being told.
@MainActor
final class FakeAuthService: AuthService, HoldsRequests {
    let hold = RequestHold()
    var answersCancelledCalls = false
    var restoreResult: Result<AuthSession?, AppError> = .success(nil)
    private(set) var restoreCount = 0
    var signInResult: Result<AuthSession, AppError> = .success(TestFixtures.session)
    var signUpOutcome: SignUpOutcome = .signedUp
    var signUpError: AppError?
    var confirmError: AppError?
    var resendError: AppError?
    var resetError: AppError?
    var confirmResetError: AppError?
    var signOutError: AppError?
    private(set) var signInProviders: [AuthProvider] = []
    private(set) var signUpRequests: [EmailCredentials] = []
    private(set) var confirmations: [ConfirmationRequest] = []
    private(set) var resendEmails: [String] = []
    private(set) var resetEmails: [String] = []
    private(set) var resetConfirmations: [ResetConfirmation] = []
    /// Why each session was ended at the pool, in order.
    private(set) var signOutEndings: [SessionEnding] = []
    var signOutCount: Int { signOutEndings.count }
    /// The sign-ins and the sign-outs in the order the pool was asked, for what must follow what.
    private(set) var calls: [String] = []
    /// While true, `signOut(_:)` parks after recording the call until `releaseSignOut()`, and answers (or throws
    /// `signOutError`) only then, as a pool that takes its time to end a session does.
    var holdsSignOut: Bool {
        get { signOutHold.isEnabled }
        set { signOutHold.isEnabled = newValue }
    }
    /// A sign-out parked right now.
    var isHoldingSignOut: Bool { signOutHold.isHolding }
    private let signOutHold = RequestHold()

    struct ConfirmationRequest: Equatable {
        let email: String
        let code: String
    }

    struct ResetConfirmation: Equatable {
        let email: String
        let code: String
        let newPassword: String
    }

    func restoreSession() async throws -> AuthSession? {
        restoreCount += 1
        await hold.wait()
        return try restoreResult.get()
    }

    func signIn(with provider: AuthProvider) async throws -> AuthSession {
        signInProviders.append(provider)
        calls.append("signIn")
        try await held()
        return try signInResult.get()
    }

    func signUp(email: String, password: String) async throws -> SignUpOutcome {
        signUpRequests.append(EmailCredentials(email: email, password: password))
        try await held()
        if let signUpError { throw signUpError }
        return signUpOutcome
    }

    func confirmSignUp(email: String, code: String) async throws {
        confirmations.append(ConfirmationRequest(email: email, code: code))
        try await held()
        if let confirmError { throw confirmError }
    }

    func resendConfirmationCode(email: String) async throws {
        resendEmails.append(email)
        try await held()
        if let resendError { throw resendError }
    }

    func resetPassword(email: String) async throws {
        resetEmails.append(email)
        try await held()
        if let resetError { throw resetError }
    }

    func confirmResetPassword(email: String, code: String, newPassword: String) async throws {
        resetConfirmations.append(ResetConfirmation(email: email, code: code, newPassword: newPassword))
        try await held()
        if let confirmResetError { throw confirmResetError }
    }

    private func held() async throws {
        await hold.wait()
        if !answersCancelledCalls { try Task.checkCancellation() }
    }

    func signOut(_ ending: SessionEnding) async throws {
        signOutEndings.append(ending)
        calls.append("signOut")
        await signOutHold.wait()
        if let signOutError { throw signOutError }
    }

    /// Lets every parked sign-out answer and stops holding new ones.
    func releaseSignOut() {
        signOutHold.release()
    }
}
