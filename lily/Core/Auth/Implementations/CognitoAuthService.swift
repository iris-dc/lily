import Foundation

/// `AuthService` over the Cognito user pool. Amplify holds the tokens; this keeps the signed-in user (id and email) in
/// the `SessionStore` so a relaunch starts signed in, with no round trip before the first frame. What the pool's
/// refusals mean on each call is in `CognitoClientError+AppError.swift`; the ending of earlier sessions a password
/// reset owes, and its repeats, in `CognitoAuthService+OwedSignOut.swift`; the token read and the report of a
/// session that lost its token in `CognitoAuthService+Token.swift`.
final class CognitoAuthService: AuthService, SessionExpiryReporter {
    /// Fired by the first token read that finds the session gone (the pool holds none, or refuses to refresh it)
    /// and by a refreshed token the backend refused, once until a token comes back.
    var onSessionExpired: () -> Void = {}
    /// Internal for the token's file, which sets it with each report and clears it with each token.
    var hasReportedExpiry = false
    /// Internal, with the store, the logger and the clock, for the owed sign-out's file and the token's.
    let client: any CognitoClient
    let store: any SessionStore
    /// Whether this install has run before: a pool session found by one that has not is the last install's.
    let install: any InstallRecord
    private let languageCode: () -> String
    let logger: any Logging
    let now: () -> Date

    /// `languageCode` is the app's language at the time of a sign-up, resend or reset, for the pool's mail.
    init(client: any CognitoClient,
         store: any SessionStore,
         install: any InstallRecord,
         languageCode: @escaping () -> String,
         logger: any Logging,
         now: @escaping () -> Date = Date.init) {
        self.client = client
        self.store = store
        self.install = install
        self.languageCode = languageCode
        self.logger = logger
        self.now = now
    }

    /// Whether the install is a fresh one is judged before the pool is asked, from what the device held when
    /// the app started: a choice made while the pool answers (a guest's, a sign-in) is this install's own. The
    /// run is noted only once the pool has answered and a session left by an earlier install is marked for its
    /// end, so a launch cut short before that judges again.
    func restoreSession() async throws -> AuthSession? {
        let isFreshInstall = install.isFirstRun && store.load() == nil
        guard try await mapped({ try await client.isSignedIn() }) else {
            dropStoreLeftWithoutAPoolSession()
            install.noteRun()
            return nil
        }
        if isFreshInstall { markSessionOfAnEarlierInstall() }
        install.noteRun()
        if await endsLeftoverPoolSession() { return nil }
        guard await refreshTokenIsAlive() else { return nil }
        switch store.load() {
        case .signedIn(let stored):
            return stored
        case .signingOut:
            // The sign-out in flight owns the marker: it clears it when Amplify answers, or the next launch finishes it.
            logger.info(.auth, "A sign-out landed during the session check; its marker stands")
            return nil
        case .guest, nil:
            return try await loadAndCacheSession()
        }
    }

    func signIn(with provider: AuthProvider) async throws -> AuthSession {
        guard case .email(let credentials) = provider else { throw AppError.providerUnavailable(provider: provider.kind) }
        var step = try await mapped { try await client.signIn(username: credentials.email, password: credentials.password) }
        if step == .done, owesSignOutEverywhere(credentials.email) {
            await payOwedSignOut(of: credentials.email, "at a sign-in")
            step = try await mapped { try await client.signIn(username: credentials.email, password: credentials.password) }
        }
        switch step {
        case .done:
            return try await loadAndCacheSession()
        case .confirmationRequired:
            throw AppError.emailNotConfirmed
        case .otherStep(let name):
            logger.warning(.auth, "Sign-in stopped at an unsupported step: \(name)")
            throw AppError.authFailed(provider: .email)
        }
    }

    func signUp(email: String, password: String) async throws -> SignUpOutcome {
        let step = try await mapped(as: \.signUpError) {
            try await client.signUp(email: email, password: password, languageCode: languageCode())
        }
        return switch step {
        case .done: .signedUp
        case .confirmationRequired: .confirmationRequired
        }
    }

    func confirmSignUp(email: String, code: String) async throws {
        try await mapped(as: \.confirmationError) { try await client.confirmSignUp(email: email, code: code) }
    }

    func resendConfirmationCode(email: String) async throws {
        try await mapped(as: \.resendError) { try await client.resendCode(email: email, languageCode: languageCode()) }
    }

    /// The pool answers "sent" for an address without an account, or without a confirmed one, while its
    /// `preventUserExistenceErrors` is on; its two refusals for those are answered the same way here, so neither
    /// tells which addresses are registered whatever the pool's setting. A limit, and an account in a state the
    /// pool does not reset, are still refused as themselves.
    func resetPassword(email: String) async throws {
        try await mapped(as: \.passwordResetError) {
            do {
                try await client.resetPassword(email: email, languageCode: languageCode())
            } catch CognitoClientError.userNotFound, CognitoClientError.invalidParameter {
                logger.info(.auth, "Password reset asked of an address the pool mails no code to; answered as sent")
            }
        }
    }

    /// The ending of the account's earlier sessions is owed from the moment the request may have landed: it is
    /// noted before the pool is asked, so an answer lost on its way and a process killed meanwhile still owe
    /// it. Only a refusal that proves no password was set takes it back, and only to what the account owed
    /// before this request: an older debt is never struck by a reset. An attempt given up meanwhile leaves it owed.
    func confirmResetPassword(email: String, code: String, newPassword: String) async throws {
        let owedBefore = signOutEverywhereOwedSince(email)
        noteSignOutEverywhereOwed(by: email)
        try await mapped(as: \.confirmResetError) {
            do {
                try await client.confirmResetPassword(email: email, code: code, newPassword: newPassword)
            } catch let refusal as CognitoClientError where refusal.provesNoPasswordWasSet {
                restoreSignOutEverywhereOwed(by: email, since: owedBefore)
                throw refusal
            }
        }
        guard !Task.isCancelled else { return }
        await endEarlierSessions(email: email, password: newPassword)
    }

    /// The marker is cleared only once the client returned, and only while it is still there: a guest choice or a new
    /// sign-in stored meanwhile stands. What the account still owes of a password reset is settled by why the
    /// session ends (`settleOwedSignOut(at:)`), before this device's session goes, which it does either way.
    func signOut(_ ending: SessionEnding) async throws {
        store.save(.signingOut)
        await settleOwedSignOut(at: ending)
        try await mapped { try await client.signOut() }
        clearPendingSignOut()
    }

    private func clearPendingSignOut() {
        if store.load() == .signingOut { store.clear() }
    }

    /// No pool session: a cached user is stale and a pending sign-out is complete, so both go; a guest choice stands.
    private func dropStoreLeftWithoutAPoolSession() {
        switch store.load() {
        case .signedIn:
            logger.info(.auth, "Dropping cached session: Cognito has none")
            store.clear()
        case .signingOut:
            logger.info(.auth, "Sign-out already complete at the pool, marker cleared")
            store.clear()
        case .guest, nil:
            break
        }
    }

    /// The keychain outlives the app, so a pool session met by an install that has never run is the last
    /// install's, and whoever removed the app believes they left. It is ended as a sign-out the pool was never
    /// told of, through the marker: a pool that cannot be reached now is asked again at the next launch, and
    /// nobody is signed in meanwhile. A choice stored while the pool was asked stands.
    private func markSessionOfAnEarlierInstall() {
        guard store.load() == nil else { return }
        logger.info(.auth, "Ending a pool session an earlier install left in the keychain: a fresh install starts signed out")
        store.save(.signingOut)
    }

    /// A sign-out marker or a guest choice next to a pool session means a sign-out never reached Amplify's keychain, or
    /// a sign-in was killed between the pool's acceptance and the user read. The pool session is ended and the stored
    /// choice stands, so a guest signs in again rather than waking up signed in.
    private func endsLeftoverPoolSession() async -> Bool {
        switch store.load() {
        case .signingOut:
            logger.info(.auth, "Finishing a sign-out interrupted before the pool was told")
            if await signOutOfPool(after: "an interrupted sign-out") { clearPendingSignOut() }
            return true
        case .guest:
            logger.info(.auth, "Ending a pool session left behind a guest choice")
            await signOutOfPool(after: "a guest choice")
            return true
        case .signedIn, nil:
            return false
        }
    }

    /// Amplify keeps `isSignedIn` true after the refresh token expired; only a token request tells. Any other failure
    /// (offline) keeps the session: the backend's 401 refuses the calls until the next token fetch tells.
    private func refreshTokenIsAlive() async -> Bool {
        do {
            _ = try await mapped { try await client.accessToken() }
            return true
        } catch AppError.sessionExpired {
            logger.warning(.auth, "Dropping cached session: the refresh token expired")
            if case .signedIn = store.load() { store.clear() }
            await signOutOfPool(after: "an expired refresh token")
            return false
        } catch {
            logger.info(.auth, "Could not check the session's token, keeping it: \(error)")
            return true
        }
    }

    /// Amplify has a session when this runs. When the user cannot be read, that session is signed out again before the
    /// error goes up, so the pool and the app never disagree about who is signed in.
    private func loadAndCacheSession() async throws -> AuthSession {
        do {
            let user = try await mapped { try await client.currentUser() }
            let email = try await mapped { try await client.fetchEmail() }
            let session = AuthSession(user: AuthUser(id: user.sub, email: email))
            store.save(.signedIn(session))
            return session
        } catch {
            logger.warning(.auth, "Could not load the signed-in user, signing out of the pool again: \(error)")
            await signOutOfPool(after: "a failed user load")
            throw error
        }
    }

    /// The compensating sign-out: the pool and the app must agree on who is signed in. Its own failure is logged
    /// because it is the one line that explains a later launch's silent sign-in. Answers whether the client returned.
    @discardableResult
    func signOutOfPool(after step: String) async -> Bool {
        do {
            try await mapped { try await client.signOut() }
            return true
        } catch {
            logger.warning(.auth, "Pool sign-out after \(step) failed too: \(error)")
            return false
        }
    }

    /// `reading` is what the pool's refusals mean on this call; most calls share one table.
    func mapped<Value>(as reading: (CognitoClientError) -> AppError = \.appError,
                       _ operation: () async throws -> Value) async throws -> Value {
        do {
            return try await operation()
        } catch let error as CognitoClientError {
            let failure = reading(error)
            // An unnamed failure says nothing about why; these two lines are what does. A refused parameter that
            // the call reads as an account confirmed already is an answer, not a failure.
            if case .other(let kind) = error { logger.warning(.auth, "Cognito call failed: \(kind)") }
            if error == .invalidParameter, failure != .recovery(.alreadyConfirmed) {
                logger.warning(.auth, "Cognito call failed: the pool refused a parameter")
            }
            throw failure
        }
    }
}
