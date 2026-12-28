import Foundation
@testable import lily

/// Scripted pool: every answer is a field, every call is recorded. A `.done` sign-in flips `signedIn` like the real one.
/// `calls` names the sign-ins, the reset's calls and the sign-outs in the order they came, for what must follow what.
/// `holdsRequests` parks the email form's calls once they are recorded, until released; a held call answers
/// whatever became of its caller, as Amplify's do: it hears no cancellation.
@MainActor
final class FakeCognitoClient: CognitoClient, HoldsRequests {
    let hold = RequestHold()
    var signedIn = false
    var tokenResult: Result<String?, CognitoClientError> = .success("access-token")
    var freshTokenResult: Result<String?, CognitoClientError> = .success("fresh-access-token")
    var user = CognitoUser(sub: "sub-1")
    var emailResult: Result<String?, CognitoClientError> = .success(TestFixtures.credentials.email)
    var signInResult: Result<CognitoSignInStep, CognitoClientError> = .success(.done)
    var signUpResult: Result<CognitoSignUpStep, CognitoClientError> = .success(.confirmationRequired)
    var confirmError: CognitoClientError?
    var resendError: CognitoClientError?
    var resetError: CognitoClientError?
    var confirmResetError: CognitoClientError?
    var signOutError: CognitoClientError?
    var signOutEverywhereError: CognitoClientError?
    /// Runs inside `signOut()` before it answers, so a test can act while the pool is being asked.
    var onSignOut: @MainActor () -> Void = {}
    /// Runs inside `accessToken()` before it answers, so a test can act while the token is being checked.
    var onAccessToken: @MainActor () -> Void = {}
    /// Runs inside `isSignedIn()` before it answers, so a test can act while the pool is first asked; with
    /// `isSignedInError` the pool cannot say.
    var onIsSignedIn: @MainActor () -> Void = {}
    var isSignedInError: CognitoClientError?
    private(set) var signIns: [EmailCredentials] = []
    private(set) var signUps: [EmailCredentials] = []
    private(set) var languageCodes: [String] = []
    private(set) var confirmations: [FakeAuthService.ConfirmationRequest] = []
    private(set) var resendEmails: [String] = []
    private(set) var resetEmails: [String] = []
    private(set) var resetConfirmations: [FakeAuthService.ResetConfirmation] = []
    private(set) var signOutCount = 0
    private(set) var signOutEverywhereCount = 0
    private(set) var freshTokenRequestCount = 0
    private(set) var calls: [String] = []

    func isSignedIn() async throws -> Bool {
        onIsSignedIn()
        if let isSignedInError { throw isSignedInError }
        return signedIn
    }

    func accessToken() async throws -> String? {
        onAccessToken()
        return try tokenResult.get()
    }

    func freshAccessToken() async throws -> String? {
        freshTokenRequestCount += 1
        return try freshTokenResult.get()
    }

    func currentUser() async throws -> CognitoUser { user }

    func fetchEmail() async throws -> String? { try emailResult.get() }

    func signIn(username: String, password: String) async throws -> CognitoSignInStep {
        signIns.append(EmailCredentials(email: username, password: password))
        calls.append("signIn")
        await hold.wait()
        let step = try signInResult.get()
        if step == .done { signedIn = true }
        return step
    }

    func signUp(email: String, password: String, languageCode: String) async throws -> CognitoSignUpStep {
        signUps.append(EmailCredentials(email: email, password: password))
        languageCodes.append(languageCode)
        await hold.wait()
        return try signUpResult.get()
    }

    func confirmSignUp(email: String, code: String) async throws {
        confirmations.append(FakeAuthService.ConfirmationRequest(email: email, code: code))
        await hold.wait()
        if let confirmError { throw confirmError }
    }

    func resendCode(email: String, languageCode: String) async throws {
        resendEmails.append(email)
        languageCodes.append(languageCode)
        await hold.wait()
        if let resendError { throw resendError }
    }

    func resetPassword(email: String, languageCode: String) async throws {
        resetEmails.append(email)
        languageCodes.append(languageCode)
        calls.append("resetPassword")
        await hold.wait()
        if let resetError { throw resetError }
    }

    func confirmResetPassword(email: String, code: String, newPassword: String) async throws {
        resetConfirmations.append(FakeAuthService.ResetConfirmation(email: email, code: code, newPassword: newPassword))
        calls.append("confirmResetPassword")
        await hold.wait()
        if let confirmResetError { throw confirmResetError }
    }

    /// A refused sign-out keeps the credentials, as Amplify's `.failed` (a failed keychain delete) does.
    func signOut() async throws {
        signOutCount += 1
        calls.append("signOut")
        onSignOut()
        if let signOutError { throw signOutError }
        signedIn = false
    }

    /// The pool's refusal still ends the session on the device, as Amplify's partial sign-out does.
    func signOutEverywhere() async throws {
        signOutEverywhereCount += 1
        calls.append("signOutEverywhere")
        signedIn = false
        if let signOutEverywhereError { throw signOutEverywhereError }
    }
}

/// Answers a fixed token, or none, so the API client's header can be checked. Fresh tokens come from a script, one
/// per request, and fall back to `token` once the script is used up, so a reconnect can be handed a chosen `exp`.
/// Where there is no token the answer is `withoutToken`: the pool has no session, unless a test says it could not
/// be asked. `holdsRequests` parks every request until `releaseRequests()`, so a test can act while a token is
/// being fetched.
@MainActor
final class FakeAuthTokenProvider: AuthTokenProvider, HoldsRequests {
    var token: String?
    var freshTokens: [String?] = []
    var withoutToken = AccessToken.noSession
    /// Runs inside `freshAccessToken()` before it answers, so a test can act while a token is being renewed.
    var onFreshRequest: @MainActor () -> Void = {}
    let hold = RequestHold()
    private(set) var requestCount = 0
    private(set) var freshRequestCount = 0
    /// How often a refreshed token was reported as refused by the backend.
    private(set) var refusalReportCount = 0

    init(token: String? = nil) {
        self.token = token
    }

    func accessToken() async -> AccessToken {
        requestCount += 1
        await hold.wait()
        return answer(token)
    }

    func freshAccessToken() async -> AccessToken {
        freshRequestCount += 1
        onFreshRequest()
        await hold.wait()
        guard !freshTokens.isEmpty else { return answer(token) }
        return answer(freshTokens.removeFirst())
    }

    func reportTokenRefusedByBackend() {
        refusalReportCount += 1
    }

    private func answer(_ token: String?) -> AccessToken {
        token.map(AccessToken.token) ?? withoutToken
    }
}

/// Unsigned JWTs with a chosen expiry, for everything that reads `exp` off a token.
enum JWTFixtures {
    static func token(expiringAt date: Date, subject: String = TestFixtures.user.id) -> String {
        let payload = #"{"sub":"\#(subject)","exp":\#(Int(date.timeIntervalSince1970))}"#
        return "\(base64url(#"{"alg":"none"}"#)).\(base64url(payload)).signature"
    }

    private static func base64url(_ text: String) -> String {
        Data(text.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

/// Counts `sessionWillEnd()` and `sessionDidEnd()` calls; the closures let a test look at the controller at that moment.
@MainActor
final class SpySessionObserver: SessionObserver {
    private(set) var willEndCount = 0
    private(set) var endCount = 0
    private(set) var restoreCount = 0
    /// Each sign-in the controller told of, as whether the shell was already showing.
    private(set) var signInsOverShell: [Bool] = []
    /// Each sign-in the controller told of, as whether it completed a registration.
    private(set) var signInsOfNewAccounts: [Bool] = []
    var onSessionWillEnd: () -> Void = {}
    var onSessionEnd: () -> Void = {}
    var onSessionRestore: () -> Void = {}
    /// While true, `sessionWillEnd()` parks after recording the call until `releaseWillEnd()`, as a device unregistration
    /// that waits for the network would.
    var holdsWillEnd: Bool {
        get { willEndHold.isEnabled }
        set { willEndHold.isEnabled = newValue }
    }
    private let willEndHold = RequestHold()

    func releaseWillEnd() { willEndHold.release() }

    func sessionWillEnd() async {
        willEndCount += 1
        onSessionWillEnd()
        await willEndHold.wait()
    }

    func sessionDidRestore() {
        restoreCount += 1
        onSessionRestore()
    }

    func sessionDidSignIn(overShell: Bool, isNewAccount: Bool) {
        signInsOverShell.append(overShell)
        signInsOfNewAccounts.append(isNewAccount)
    }

    func sessionDidEnd() {
        endCount += 1
        onSessionEnd()
    }
}

/// An install's note as a test sets it: one that ran before unless told otherwise, on a device that can be read.
@MainActor
final class FakeInstallRecord: InstallRecord {
    var hasRun = true
    /// False for a device not unlocked since it started: nothing is read, nothing is written.
    var canBeRead = true

    var isFirstRun: Bool { canBeRead && !hasRun }

    func noteRun() {
        if canBeRead { hasRun = true }
    }
}

/// The controller over the real `CognitoAuthService` and a scripted pool, with the one store both read and
/// write, as in the app: for what only shows when the service writes the store the controller reads, and for
/// what must never reach the pool's client.
@MainActor
struct PoolSessionHarness: SessionStand {
    let client = FakeCognitoClient()
    let store = InMemorySessionStore()
    let install = FakeInstallRecord()
    let logger = SpyLogger()
    let deadline = HeldSleep()
    let clock = DateClock()
    let errorCenter: ErrorCenter
    let service: CognitoAuthService
    let controller: SessionController

    init() {
        errorCenter = ErrorCenter(logger: logger)
        let clock = clock
        service = CognitoAuthService(client: client,
                                     store: store,
                                     install: install,
                                     languageCode: { "en" },
                                     logger: logger,
                                     now: { clock.now })
        controller = Self.makeController(over: service, store: store, errorCenter: errorCenter, deadline: deadline)
    }

    /// A second controller over the same service and store, as the next launch builds one.
    func makeController() -> SessionController {
        Self.makeController(over: service, store: store, errorCenter: errorCenter, deadline: deadline)
    }

    private static func makeController(over service: CognitoAuthService,
                                       store: InMemorySessionStore,
                                       errorCenter: ErrorCenter,
                                       deadline: HeldSleep) -> SessionController {
        SessionController(authService: service,
                          sessionStore: store,
                          errorCenter: errorCenter,
                          logger: service.logger,
                          sleep: { try await deadline.sleep(for: $0) },
                          now: service.now)
    }

    /// The calls the client saw since `count` of them.
    func calls(after count: Int) -> [String] {
        Array(client.calls.dropFirst(count))
    }
}
