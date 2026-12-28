import Foundation
import Testing
@testable import lily

@MainActor
struct CognitoAuthServiceTests {
    private let credentials = TestFixtures.credentials
    /// The user the fake client describes: `sub` as id and the email attribute; the name is the backend's, not the pool's.
    private let expectedUser = AuthUser(id: "sub-1", email: TestFixtures.credentials.email)

    // MARK: Restore

    @Test func restoreWithoutACognitoSessionIsNilAndDropsAStaleCache() async throws {
        let harness = Harness()
        harness.store.stored = .signedIn(TestFixtures.session)

        #expect(try await harness.service.restoreSession() == nil)

        #expect(harness.store.stored == nil)
        #expect(harness.logger.messages(in: .auth).contains { $0.contains("Dropping cached session") })
    }

    @Test func restoreKeepsTheGuestChoice() async throws {
        let harness = Harness()
        harness.store.stored = .guest

        #expect(try await harness.service.restoreSession() == nil)
        #expect(harness.store.stored == .guest)
    }

    @Test func restoreWithASessionPrefersTheCachedUser() async throws {
        let harness = Harness()
        harness.client.signedIn = true
        harness.store.stored = .signedIn(TestFixtures.session)

        #expect(try await harness.service.restoreSession() == TestFixtures.session)
    }

    @Test func restoreWithASessionAndNoCacheLoadsAndCachesTheUser() async throws {
        let harness = Harness()
        harness.client.signedIn = true

        let session = try await harness.service.restoreSession()

        #expect(session?.user == expectedUser)
        #expect(harness.store.stored == .signedIn(AuthSession(user: expectedUser)))
    }

    // MARK: Sign-in

    @Test func emailSignInLoadsTheUserAndCachesTheSession() async throws {
        let harness = Harness()

        let session = try await harness.service.signIn(with: .email(credentials))

        #expect(session.user == expectedUser)
        #expect(harness.client.signIns == [credentials])
        #expect(harness.store.stored == .signedIn(session))
    }

    @Test func aPoolWithoutAnEmailAttributeLeavesTheUserWithoutOne() async throws {
        let harness = Harness()
        harness.client.emailResult = .success(nil)
        harness.client.user = CognitoUser(sub: "sub-2")

        let session = try await harness.service.signIn(with: .email(credentials))

        #expect(session.user == AuthUser(id: "sub-2", email: nil))
    }

    /// The pool accepted the sign-in, so a failure to read the user afterwards signs the pool out again: the app must
    /// never sit as a guest over a pool session, and the next launch must not sign in a user the app never reported.
    @Test func aFailedUserLoadAfterSignInSignsThePoolOutAgain() async {
        let harness = Harness()
        harness.client.emailResult = .failure(.network)

        await #expect(throws: AppError.network) { try await harness.service.signIn(with: .email(credentials)) }

        #expect(harness.client.signOutCount == 1)
        #expect(!harness.client.signedIn)
        #expect(harness.store.stored == nil)
        #expect(harness.logger.messages(in: .auth, at: .warning).contains { $0.contains("signing out") })
        #expect(!harness.logger.entries.contains { $0.message.contains(credentials.email) }, "no email in the log")
    }

    @Test func aFailedUserLoadOnRestoreSignsThePoolOutAgain() async {
        let harness = Harness()
        harness.client.signedIn = true
        harness.client.emailResult = .failure(.network)

        await #expect(throws: AppError.network) { try await harness.service.restoreSession() }

        #expect(harness.client.signOutCount == 1)
        #expect(harness.store.stored == nil)
    }

    @Test func unconfirmedSignInAsksForConfirmation() async {
        let harness = Harness()
        harness.client.signInResult = .success(.confirmationRequired)

        await #expect(throws: AppError.emailNotConfirmed) { try await harness.service.signIn(with: .email(credentials)) }
        #expect(harness.store.stored == nil)
    }

    @Test func unsupportedSignInStepFailsAndIsLogged() async {
        let harness = Harness()
        harness.client.signInResult = .success(.otherStep("confirmSignInWithTOTPCode"))

        await #expect(throws: AppError.authFailed(provider: .email)) {
            try await harness.service.signIn(with: .email(credentials))
        }
        #expect(harness.logger.messages(in: .auth, at: .warning).contains { $0.contains("confirmSignInWithTOTPCode") })
    }

    @Test(arguments: [AuthProvider.apple, .google])
    func providersAreNotAvailableYet(provider: AuthProvider) async {
        let harness = Harness()

        await #expect(throws: AppError.providerUnavailable(provider: provider.kind)) {
            try await harness.service.signIn(with: provider)
        }
        #expect(harness.client.signIns.isEmpty)
    }

    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let errorCases: [(CognitoClientError, AppError)] = [
        (.notAuthorized, .invalidCredentials), (.userNotFound, .invalidCredentials), (.invalidPassword, .invalidCredentials),
        (.userNotConfirmed, .emailNotConfirmed), (.usernameExists, .emailTaken),
        (.codeMismatch, .invalidConfirmationCode), (.codeExpired, .recovery(.codeExpired)),
        (.limitExceeded, .tooManyAttempts), (.network, .network), (.sessionExpired, .sessionExpired),
        (.other("InvalidParameterException"), .authFailed(provider: .email)), (.userDisabled, .recovery(.accountDisabled)),
    ]

    @Test(arguments: errorCases)
    func clientErrorsBecomeAppErrors(clientError: CognitoClientError, expected: AppError) async {
        let harness = Harness()
        harness.client.signInResult = .failure(clientError)
        harness.client.signUpResult = .failure(clientError)
        harness.client.confirmError = clientError
        harness.client.resendError = clientError

        await #expect(throws: expected) { try await harness.service.signIn(with: .email(credentials)) }
        await #expect(throws: expected) {
            try await harness.service.signUp(email: credentials.email, password: credentials.password)
        }
        // A confirm reads "not authorized" as an account that is confirmed already; every other row is shared.
        let confirmExpected: AppError = clientError == .notAuthorized ? .recovery(.alreadyConfirmed) : expected
        await #expect(throws: confirmExpected) {
            try await harness.service.confirmSignUp(email: credentials.email, code: "123456")
        }
        await #expect(throws: expected) { try await harness.service.resendConfirmationCode(email: credentials.email) }
    }

    // MARK: Sign-up, confirm, resend, sign-out

    @Test func signUpReportsWhetherConfirmationIsNeeded() async throws {
        let harness = Harness()

        let (email, password) = (credentials.email, credentials.password)

        #expect(try await harness.service.signUp(email: email, password: password) == .confirmationRequired)
        harness.client.signUpResult = .success(.done)
        #expect(try await harness.service.signUp(email: email, password: password) == .signedUp)
        #expect(harness.client.signUps == [credentials, credentials])
    }

    @Test func signUpAndResendTellThePoolTheAppsLanguage() async throws {
        let harness = Harness(languageCode: "uk")

        _ = try await harness.service.signUp(email: credentials.email, password: credentials.password)
        try await harness.service.resendConfirmationCode(email: credentials.email)

        #expect(harness.client.languageCodes == ["uk", "uk"])
    }

    @Test func confirmAndResendReachTheClient() async throws {
        let harness = Harness()

        try await harness.service.confirmSignUp(email: credentials.email, code: "123456")
        try await harness.service.resendConfirmationCode(email: credentials.email)

        #expect(harness.client.confirmations == [FakeAuthService.ConfirmationRequest(email: credentials.email, code: "123456")])
        #expect(harness.client.resendEmails == [credentials.email])
    }

    /// The cached user is gone either way; the marker stays so the next launch finishes what the pool refused.
    @Test func aRefusedPoolSignOutLeavesThePendingMarkerAndNoCache() async throws {
        let harness = Harness()
        harness.store.stored = .signedIn(TestFixtures.session)
        harness.client.signOutError = .network

        await #expect(throws: AppError.network) { try await harness.service.signOut(.userSignedOut(account: nil)) }

        #expect(harness.store.stored == .signingOut)
        #expect(harness.client.signOutCount == 1)
    }

    /// `.authFailed` says nothing about why; the failure's kind is the one line that does, with no email in it.
    @Test func anUnnamedPoolFailureIsLoggedWithItsKind() async {
        let harness = Harness()
        harness.client.signInResult = .failure(.other("InvalidParameterException"))

        await #expect(throws: AppError.authFailed(provider: .email)) {
            try await harness.service.signIn(with: .email(credentials))
        }

        let warnings = harness.logger.messages(in: .auth, at: .warning)
        #expect(warnings.count == 1 && warnings.allSatisfy { $0.contains("InvalidParameterException") })
        #expect(!harness.logger.entries.contains { $0.message.contains(credentials.email) }, "no email in the log")
    }
}

extension CognitoAuthServiceTests {
    @MainActor struct Harness {
        let client = FakeCognitoClient()
        let store = InMemorySessionStore()
        /// An install that ran before, unless a test says it is a fresh one.
        let install = FakeInstallRecord()
        let logger = SpyLogger()
        /// The clock an owed sign-out everywhere is dated by.
        let clock = DateClock()
        let service: CognitoAuthService

        /// `languageCode` is what the service tells the pool, so a test can see it travel.
        init(languageCode: String = "en") {
            let clock = clock
            service = CognitoAuthService(client: client,
                                         store: store,
                                         install: install,
                                         languageCode: { languageCode },
                                         logger: logger,
                                         now: { clock.now })
        }
    }
}
