import Amplify
import AWSCognitoAuthPlugin
import AWSPluginsCore
import Foundation

/// `CognitoClient` over Amplify: the only file that sees Amplify's types. Amplify is process-wide and refuses a second
/// `configure`, so one shared task configures it on the first call, never at construction: the composition root builds
/// this client in unit tests too, and nothing there may reach Amplify.
final class AmplifyCognitoClient: CognitoClient {
    private static var configuring: Task<Void, any Error>?
    private let logger: any Logging

    init(logger: any Logging) {
        self.logger = logger
    }

    func isSignedIn() async throws -> Bool {
        try await ready()
        return try await mapped { try await Amplify.Auth.fetchAuthSession().isSignedIn }
    }

    /// Amplify refreshes the tokens itself when they are due; a signed-out session yields no token rather than an error.
    func accessToken() async throws -> String? {
        try await accessToken(options: nil)
    }

    /// `forceRefresh` makes Amplify go to the pool even for a token that is still valid, which the realtime reconnect
    /// before expiry needs: without it the same token would come back and the connection would be renewed for nothing.
    func freshAccessToken() async throws -> String? {
        try await accessToken(options: AuthFetchSessionRequest.Options(forceRefresh: true))
    }

    private func accessToken(options: AuthFetchSessionRequest.Options?) async throws -> String? {
        try await ready()
        return try await mapped {
            let session = try await Amplify.Auth.fetchAuthSession(options: options)
            guard session.isSignedIn, let tokens = session as? AuthCognitoTokensProvider else { return nil }
            return try tokens.getCognitoTokens().get().accessToken
        }
    }

    func currentUser() async throws -> CognitoUser {
        try await ready()
        return try await mapped {
            return CognitoUser(sub: try await Amplify.Auth.getCurrentUser().userId)
        }
    }

    func fetchEmail() async throws -> String? {
        try await ready()
        return try await mapped { try await Amplify.Auth.fetchUserAttributes().first { $0.key == .email }?.value }
    }

    func signIn(username: String, password: String) async throws -> CognitoSignInStep {
        try await ready()
        return try await mapped {
            // Amplify answers `invalidState` to a sign-in while a session exists; a stale one must not lock the user out.
            if try await Amplify.Auth.fetchAuthSession().isSignedIn {
                logger.info(.auth, "Signing out a stale Cognito session before sign-in")
                _ = await Amplify.Auth.signOut()
            }
            return Self.step(of: try await Amplify.Auth.signIn(username: username, password: password).nextStep)
        }
    }

    func signUp(email: String, password: String, languageCode: String) async throws -> CognitoSignUpStep {
        try await ready()
        return try await mapped {
            let options = AuthSignUpRequest.Options(userAttributes: [AuthUserAttribute(.email, value: email)],
                                                    pluginOptions: AWSAuthSignUpOptions(metadata: Self.metadata(languageCode)))
            let result = try await Amplify.Auth.signUp(username: email, password: password, options: options)
            return result.isSignUpComplete ? .done : .confirmationRequired
        }
    }

    func confirmSignUp(email: String, code: String) async throws {
        try await ready()
        try await mapped { _ = try await Amplify.Auth.confirmSignUp(for: email, confirmationCode: code) }
    }

    func resendCode(email: String, languageCode: String) async throws {
        try await ready()
        try await mapped {
            let options = AuthResendSignUpCodeRequest.Options(
                pluginOptions: AWSAuthResendSignUpCodeOptions(metadata: Self.metadata(languageCode)))
            _ = try await Amplify.Auth.resendSignUpCode(for: email, options: options)
        }
    }

    func resetPassword(email: String, languageCode: String) async throws {
        try await ready()
        try await mapped {
            let options = AuthResetPasswordRequest.Options(
                pluginOptions: AWSAuthResetPasswordOptions(metadata: Self.metadata(languageCode)))
            _ = try await Amplify.Auth.resetPassword(for: email, options: options)
        }
    }

    func confirmResetPassword(email: String, code: String, newPassword: String) async throws {
        try await ready()
        try await mapped {
            try await Amplify.Auth.confirmResetPassword(for: email, with: newPassword, confirmationCode: code)
        }
    }

    /// The client metadata the pool's Custom Message trigger reads the mail's language from.
    private static func metadata(_ languageCode: String) -> [String: String] {
        [AppConfig.Cognito.localeMetadataKey: languageCode]
    }

    func signOut() async throws {
        try await signOut(everywhere: false)
    }

    func signOutEverywhere() async throws {
        try await signOut(everywhere: true)
    }

    private func signOut(everywhere: Bool) async throws {
        try await ready()
        let options = AuthSignOutRequest.Options(globalSignOut: everywhere)
        let result = await Amplify.Auth.signOut(options: options) as? AWSCognitoSignOutResult
        if let failure = Self.failure(of: result, everywhere: everywhere) { throw failure }
        if case .partial = result, !everywhere { logger.warning(.auth, "Cognito sign-out completed locally only") }
    }

    /// What a sign-out's result means to its caller; the decision itself is `SignOutVerdict`'s, on plain values.
    static func failure(of result: AWSCognitoSignOutResult?, everywhere: Bool) -> CognitoClientError? {
        let verdict: SignOutVerdict
        switch result {
        case .complete:
            verdict = .complete
        case .partial(revokeTokenError: _, globalSignOutError: let refusal, hostedUIError: _):
            verdict = .partial(globalRefusal: refusal.map { CognitoClientError(amplify: $0.error) })
        case .failed(let error):
            verdict = .failed(CognitoClientError(amplify: error))
        case .none:
            verdict = .unreadable
        }
        return verdict.failure(everywhere: everywhere)
    }

    private func ready() async throws {
        if Self.configuring == nil {
            Self.configuring = Task { try Self.configure() }
        }
        do {
            try await Self.configuring?.value
        } catch {
            throw CognitoClientError.other("Amplify configuration failed: \(error)")
        }
    }

    private static func configure() throws {
        // Of these two the pool's calls honour the retry count alone (two tries instead of the SDK's three);
        // the timeout reaches only a Hosted UI's session, so a call without an answer is still URLSession's minute.
        let network = AWSCognitoNetworkPreferences(maxRetryCount: AppConfig.Cognito.maxRetryCount,
                                                   timeoutIntervalForRequest: AppConfig.Cognito.hostedUIRequestTimeout)
        try Amplify.add(plugin: AWSCognitoAuthPlugin(networkPreferences: network))
        let plugin = try JSONDecoder().decode(JSONValue.self, from: AmplifyConfigurationBuilder.cognitoPluginJSON())
        let auth = AuthCategoryConfiguration(plugins: [AmplifyConfigurationBuilder.pluginKey: plugin])
        try Amplify.configure(AmplifyConfiguration(auth: auth))
    }

    private func mapped<Value>(_ operation: () async throws -> Value) async throws -> Value {
        do {
            return try await operation()
        } catch {
            throw CognitoClientError(amplify: error)
        }
    }

    /// Only the case name goes into `.otherStep`: the associated values carry the code's delivery destination.
    static func step(of nextStep: AuthSignInStep) -> CognitoSignInStep {
        switch nextStep {
        case .done: .done
        case .confirmSignUp: .confirmationRequired
        default: .otherStep(Mirror(reflecting: nextStep).children.first?.label ?? String(describing: nextStep))
        }
    }
}

/// Amplify's errors as the app's: the one table between the two, kept reachable so each of its rows is tested.
nonisolated extension CognitoClientError {
    /// What no row names becomes `.other` with its kind, the one line the log gets about why: Amplify's case
    /// and what rides along, the pool's condition or an error's type. Never the description: for a service
    /// error it is the pool's own message, which quotes the value it refused, and the user name is the email.
    init(amplify error: any Error) {
        guard let authError = error as? AuthError else {
            self = error is URLError ? .network : .other(String(describing: type(of: error)))
            return
        }
        switch authError {
        // An account switched off is refused as "not authorized" like a wrong password: the pool's words tell them apart.
        case .notAuthorized(let words, _, _) where words.contains(AppConfig.Cognito.disabledAccountMark):
            self = .userDisabled
        case .notAuthorized: self = .notAuthorized
        case .sessionExpired, .signedOut: self = .sessionExpired
        // A request the pool's web ACL refused has no error of its own: Amplify's suggestion is what names it.
        case .service(_, let suggestion, _) where suggestion.contains(AppConfig.Cognito.webACLRefusalMark):
            self = .limitExceeded
        case .service, .unknown, .validation, .configuration, .invalidState:
            self = Self(underlying: authError.underlyingError, kind: Self.kind(of: authError))
        }
    }

    private init(underlying: (any Error)?, kind: String) {
        if let cognitoError = underlying as? AWSCognitoAuthError {
            self = Self.named(cognitoError) ?? .other("\(kind): \(cognitoError)")
        } else if underlying is URLError {
            self = .network
        } else {
            self = .other(underlying.map { "\(kind): \(type(of: $0))" } ?? kind)
        }
    }

    /// Amplify's case by name, with nothing of what it carries.
    private static func kind(of error: AuthError) -> String {
        switch error {
        case .configuration: "configuration"
        case .service: "service"
        case .unknown: "unknown"
        case .validation: "validation"
        case .notAuthorized: "notAuthorized"
        case .invalidState: "invalidState"
        case .signedOut: "signedOut"
        case .sessionExpired: "sessionExpired"
        }
    }

    /// The pool's conditions the app tells apart; `nil` for every other, which stays unnamed.
    private static func named(_ error: AWSCognitoAuthError) -> CognitoClientError? {
        switch error {
        case .userNotFound: .userNotFound
        case .userNotConfirmed: .userNotConfirmed
        case .usernameExists, .aliasExists: .usernameExists
        case .invalidPassword: .invalidPassword
        case .codeMismatch: .codeMismatch
        case .codeExpired: .codeExpired
        case .limitExceeded, .limitExceededException, .requestLimitExceeded, .failedAttemptsLimitExceeded: .limitExceeded
        case .invalidParameter: .invalidParameter
        case .network: .network
        default: nil
        }
    }
}
