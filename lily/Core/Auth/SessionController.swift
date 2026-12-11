import Foundation
import Observation

/// Owns the session state machine. Views read `state`; all mutations go through the methods below. The state starts
/// from the cached choice (the guest, or the user last seen signed in), so the first frame is the right screen with no
/// network answer awaited; `restore()` then verifies the cache with the pool and settles any disagreement. The email
/// sign-up and confirmation steps are in `SessionController+EmailConfirmation.swift`.
@Observable
final class SessionController {
    private(set) var state: SessionState
    /// Provider currently mid sign-in, so a button can say its sign-in is running without a second source of truth.
    private(set) var authenticatingProvider: AuthProvider.Kind?
    private var isSigningOut = false
    /// Set while the delete-account flow runs (`beginAccountDeletion()`): the deletion job's global sign-out makes
    /// racing 401s expected, so an expired-session report must not end the session under the locked sheet or raise
    /// the popup; the flow ends the session itself through `endDeletedSession()`. Stored here, set only by the
    /// `+AccountDeletion` extension, which holds the methods.
    var isDeletingAccount = false
    /// The email of a registration made in this process whose sign-in has not landed yet. The sign-in that lands for
    /// it is the new account's, whether it follows the sign-up at once or the form's own sign-in after that one failed.
    var registeredEmail: String?
    /// The one check of the cached session against the pool; a second `restore()` joins it instead of asking again.
    private var restoreCheck: Task<Void, Never>?
    /// Held weakly: an observer lives as long as its owner, never because it registered here.
    private var observers: [WeakSessionObserver] = []

    let authService: any AuthService
    private let sessionStore: any SessionStore
    private let errorCenter: ErrorCenter
    let logger: any Logging

    init(authService: any AuthService,
         sessionStore: any SessionStore,
         errorCenter: ErrorCenter,
         logger: any Logging) {
        self.authService = authService
        self.sessionStore = sessionStore
        self.errorCenter = errorCenter
        self.logger = logger
        state = Self.state(cached: sessionStore.load())
    }

    /// Verifies the cached session with the pool, once per process (a later call joins the check), and settles the
    /// answer over the state the first frame showed: a pool without a session ends a cached one like a sign-out, a pool
    /// session the cache missed signs in, and a check that could not be made keeps the cache; the pool refusing to
    /// refresh the token later ends the session through `endExpiredSession()`.
    func restore() async {
        if restoreCheck == nil {
            restoreCheck = Task { await verifyCachedSession() }
        }
        await restoreCheck?.value
    }

    /// The screen the first frame shows: a sign-out marker reads as signed out, since the pool is told on `restore()`.
    private static func state(cached: StoredSession?) -> SessionState {
        switch cached {
        case .signedIn(let session): .signedIn(session.user)
        case .guest: .guest
        case .signingOut, nil: .signedOut
        }
    }

    private func verifyCachedSession() async {
        let cached = state
        let verified: AuthSession?
        do {
            verified = try await authService.restoreSession()
        } catch {
            logger.info(.auth, "Could not verify the cached session, keeping it: \(error)")
            return
        }
        guard state == cached else {
            logger.debug(.auth, "Session changed during the restore check; the check's answer is dropped")
            // The service writes the store while it checks; a guest choice made meanwhile must be what the next launch reads.
            if state == .guest { sessionStore.save(.guest) }
            return
        }
        switch (verified, cached) {
        case (let session?, .signedIn(let user)) where session.user == user:
            logger.debug(.auth, "Session verified for user \(user.id)")
        case (let session?, _):
            logger.info(.auth, "Session restored for user \(session.user.id)")
            state = .signedIn(session.user)
            notifyObservers { $0.sessionDidRestore() }
        case (nil, .signedIn(let user)):
            // The service signed the pool out where that was due; only the session on the device is left to end.
            logger.warning(.auth, "Cached session dropped: the pool has no session for user \(user.id)")
            await holdingSignOutSlot { await endLocalSession() }
        case (nil, _):
            logger.info(.auth, cached == .guest ? "Restored guest mode" : "No stored session")
        }
    }

    /// Provider sign-in. Returns `true` on success; failures are reported through the shared error popup.
    @discardableResult
    func signIn(with provider: AuthProvider) async -> Bool {
        await authenticating(provider.kind, busy: .failed) { await performSignIn(with: provider) } == .signedIn
    }

    /// Email sign-in; `.confirmationRequired` (the account never entered its code) shows no popup, the form takes over.
    func signIn(withEmail credentials: EmailCredentials) async -> EmailAuthResult {
        await authenticating(.email, busy: .failed) { await performSignIn(with: .email(credentials)) }
    }

    /// Refused while a user is signed in: the landing stays up for an instant after a registration on it, and
    /// entering as a guest then would write the guest choice over the session that just began.
    func continueAsGuest() {
        guard !state.isSignedIn else {
            logger.debug(.auth, "Ignored entering as a guest: a user is signed in")
            return
        }
        logger.info(.auth, "Continuing as guest")
        sessionStore.save(.guest)
        state = .guest
    }

    /// Registers per-user state to be cleared when the session ends. `Core/Auth` never has to know what it is.
    func addObserver(_ observer: any SessionObserver) {
        observers.append(WeakSessionObserver(observer))
    }

    /// Ends the session on the device, then at the pool; the local part comes first, so a late duplicate cannot undo a
    /// choice made meanwhile. `preparation` is the caller's own (a sheet to lower): it runs beside the observers'
    /// last word and the session ends once both are done, so what shows the end waits for neither after the other.
    func signOut(after preparation: (() async -> Void)? = nil) async {
        await holdingSignOutSlot {
            guard await endLocalSession(after: preparation) else { return }
            await signOutOfPool()
        }
    }

    /// The pool refused to refresh the token mid-session (expired or revoked): the session ends like a sign-out and the
    /// shared popup says why, once, unless a 401 already put it up. With nobody signed in there is nothing to end.
    func endExpiredSession() async {
        guard !isDeletingAccount else {
            logger.debug(.auth, "Expired session reported during account deletion; the delete flow ends the session")
            return
        }
        guard let user = state.user else {
            logger.debug(.auth, "Expired token reported with nobody signed in")
            return
        }
        logger.warning(.auth, "Session expired for user \(user.id): the pool refused to refresh the token")
        await holdingSignOutSlot {
            guard await endLocalSession() else { return }
            if errorCenter.current?.error != .sessionExpired { errorCenter.report(AppError.sessionExpired) }
            await signOutOfPool()
        }
    }

    /// The local session is already cleared, so the pool's refusal is only logged. Internal for `+AccountDeletion`.
    func signOutOfPool() async {
        do {
            try await authService.signOut()
        } catch {
            logger.warning(.auth, "Remote sign-out failed, local session already cleared: \(error)")
        }
    }

    /// Runs `body` as the one sign-out in flight; a second caller is turned away and does nothing. Internal for
    /// `+AccountDeletion`.
    func holdingSignOutSlot(_ body: () async -> Void) async {
        guard !isSigningOut else {
            logger.debug(.auth, "Ignored sign-out: another sign-out is in progress")
            return
        }
        isSigningOut = true
        defer { isSigningOut = false }
        await body()
    }

    /// Ends the session on the device: observers get a last word while the user is still signed in (a device to
    /// unregister), then the store and the state clear before anyone is told it ended. `false` when the session changed
    /// hands during that last word (a sign-in landed meanwhile), which stands.
    @discardableResult
    private func endLocalSession(after preparation: (() async -> Void)? = nil) async -> Bool {
        let ending = state
        let prepared = preparation.map { work in Task { await work() } }
        await notifySessionWillEnd()
        await prepared?.value
        return settleEndedSession(from: ending, saying: ending.user.map { "Signed out user \($0.id)" } ?? "Signed out")
    }

    /// The end's common tail after the observers' last word: the store clears, the state flips, `message` is logged
    /// and observers are told it ended, in that order; `false` when the session changed hands during the last word
    /// (a sign-in landed meanwhile), which stands. Internal for `+AccountDeletion`.
    func settleEndedSession(from ending: SessionState, saying message: String) -> Bool {
        guard state == ending else {
            logger.debug(.auth, "Session changed while it was ending; the sign-out stands down")
            return false
        }
        sessionStore.clear()
        state = .signedOut
        logger.info(.auth, message)
        notifySessionEnded()
        return true
    }

    /// Each observer's last word, one after another. Internal for `+AccountDeletion`, whose end asks for the word
    /// that stays off the network.
    func notifySessionWillEnd(_ lastWord: (any SessionObserver) async -> Void = { await $0.sessionWillEnd() }) async {
        for entry in observers {
            if let observer = entry.observer { await lastWord(observer) }
        }
    }

    private func notifySessionEnded() {
        notifyObservers { $0.sessionDidEnd() }
    }

    /// Observers whose owner is gone are dropped on the way, so the list never grows past the live ones.
    private func notifyObservers(_ tell: (any SessionObserver) -> Void) {
        observers.removeAll { $0.observer == nil }
        for entry in observers {
            if let observer = entry.observer { tell(observer) }
        }
    }

    /// Runs `attempt` holding the single in-flight authentication slot; `busy` without a popup when another holds it.
    func authenticating<Outcome>(_ kind: AuthProvider.Kind,
                                 busy: Outcome,
                                 _ attempt: () async -> Outcome) async -> Outcome {
        guard authenticatingProvider == nil else {
            logger.debug(.auth, "Ignored authentication via \(kind.rawValue): another attempt is in progress")
            return busy
        }
        authenticatingProvider = kind
        defer { authenticatingProvider = nil }
        return await attempt()
    }

    /// The observers are told whether the sign-in is the one a registration made here was waiting for.
    func performSignIn(with provider: AuthProvider) async -> EmailAuthResult {
        let via = "via \(provider.kind.rawValue)"
        logger.info(.auth, "Sign-in started \(via)")
        do {
            let session = try await authService.signIn(with: provider)
            logger.info(.auth, "Sign-in succeeded \(via) for user \(session.user.id)")
            let overShell = state.showsShell
            let isNewAccount = takeRegistration(completedBy: provider)
            state = .signedIn(session.user)
            notifyObservers { $0.sessionDidSignIn(overShell: overShell, isNewAccount: isNewAccount) }
            return .signedIn
        } catch AppError.emailNotConfirmed {
            logger.info(.auth, "Sign-in needs email confirmation")
            return .confirmationRequired
        } catch {
            return report(error, during: "Sign-in \(via)", fallback: .authFailed(provider: provider.kind))
        }
    }

    /// Logs a failed step and shows it, except a cancellation (the user backed out): that is logged quietly. Always `.failed`.
    @discardableResult
    func report(_ error: any Error, during step: String, fallback: AppError = .unknown) -> EmailAuthResult {
        if error is CancellationError {
            logger.info(.auth, "\(step) cancelled")
            return .failed
        }
        let wrapped = AppError.wrapping(error)
        if case .providerUnavailable = wrapped {
            logger.warning(.auth, "\(step) refused: \(error)")
        } else {
            logger.error(.auth, "\(step) failed: \(error)")
        }
        errorCenter.report(wrapped == .unknown ? fallback : wrapped)
        return .failed
    }
}

private struct WeakSessionObserver {
    weak var observer: (any SessionObserver)?

    init(_ observer: any SessionObserver) {
        self.observer = observer
    }
}
