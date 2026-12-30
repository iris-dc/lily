import Foundation
import Observation

/// Owns the session state machine. Views read `state`; all mutations go through the methods below. The state starts
/// from the cached choice (the guest, or the user last seen signed in), so the first frame is the right screen with no
/// network answer awaited; `restore()` then verifies the cache with the pool and settles any disagreement. The email
/// sign-up and confirmation steps are in `SessionController+EmailConfirmation.swift`, the password reset in
/// `SessionController+PasswordReset.swift`, the one authentication slot and the request behind it in
/// `SessionController+Slot.swift`, and what an attempt does once the pool has answered (the sign-in, a late
/// answer's undoing, the report, the pause between mails) in `SessionController+Attempts.swift`.
@Observable
final class SessionController {
    private(set) var state: SessionState
    /// Provider whose attempt a caller is waiting on, so a button can say its sign-in is running without a second
    /// source of truth. Set by the slot (`SessionController+Slot.swift`) alone.
    var authenticatingProvider: AuthProvider.Kind?
    /// The request that has not ended yet, and which one the pool has been asked: the slot's, in its file.
    @ObservationIgnored var flight: AuthFlight?
    @ObservationIgnored var sentFlight: UUID?
    /// When the pool was last asked for each mail: the next of its kind to that address waits
    /// (`AppConfig.Auth.mailPause`).
    var mailsAsked: [SentAuthMail: Date] = [:]
    /// The address of a sign-up made here whose answer the form never heard (it came after the form was
    /// released, or was lost on its way): the account may stand, so its next sign-up goes on to the sign-in.
    @ObservationIgnored var unheardSignUp: String?
    /// Read by the slot's file, which holds a request made meanwhile to its turn's deadline.
    private(set) var isSigningOut = false
    /// The requests asked for while a sign-out runs: each waits for it to be over before the pool is asked.
    @ObservationIgnored private var heldBySignOut: [CheckedContinuation<Void, Never>] = []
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
    let sessionStore: any SessionStore
    let errorCenter: ErrorCenter
    let logger: any Logging
    /// What an attempt's deadline waits on, and the clock a mail's pause is read from.
    let sleep: Sleep
    let now: () -> Date

    init(authService: any AuthService,
         sessionStore: any SessionStore,
         errorCenter: ErrorCenter,
         logger: any Logging,
         sleep: @escaping Sleep = systemSleep,
         now: @escaping () -> Date = Date.init) {
        self.authService = authService
        self.sessionStore = sessionStore
        self.errorCenter = errorCenter
        self.logger = logger
        self.sleep = sleep
        self.now = now
        state = Self.state(cached: sessionStore.load())
    }

    /// Verifies the cached session with the pool, once per process (a later call joins the check), and settles the
    /// answer over the state the first frame showed: a pool without a session ends a cached one like a sign-out, a pool
    /// session the cache missed signs in, and a check that could not be made keeps the cache; a session that loses
    /// its token later is ended through `endExpiredSession()`.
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
        guard !isSigningOut else {
            logger.debug(.auth, "A sign-out is running; the restore check's answer is dropped")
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
        await authenticating(.signIn(provider), busy: .failed) { await self.performSignIn(with: provider) } == .signedIn
    }

    /// Email sign-in; `.confirmationRequired` (the account never entered its code) shows no popup, the form takes over.
    func signIn(withEmail credentials: EmailCredentials) async -> EmailAuthResult {
        let provider = AuthProvider.email(credentials)
        return await authenticating(.signIn(provider), busy: .failed) { await self.performSignIn(with: provider) }
    }

    /// Refused while a user is signed in: the landing stays up for an instant after a registration on it, and
    /// entering as a guest then would write the guest choice over the session that just began. A sign-in still
    /// on its way with nobody waiting for it is dropped: the guest chose otherwise.
    func continueAsGuest() {
        guard !state.isSignedIn else {
            logger.debug(.auth, "Ignored entering as a guest: a user is signed in")
            return
        }
        dropUnansweredAttempt()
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
    /// The pool is told whose session it was: the store is empty by then, and an account that still owes the
    /// ending of its earlier sessions pays it here.
    func signOut(after preparation: (() async -> Void)? = nil) async {
        await holdingSignOutSlot {
            let account = state.user?.email
            guard await endLocalSession(after: preparation) else { return }
            await signOutOfPool(.userSignedOut(account: account))
        }
    }

    /// No token will be had for the session any more (the pool holds none or refused to refresh it, or the backend
    /// refused the one the pool had just refreshed): the session ends like a sign-out and the shared popup says
    /// why, once, unless a 401 already put it up. With nobody signed in there is nothing to end.
    func endExpiredSession() async {
        guard !isDeletingAccount else {
            logger.debug(.auth, "Expired session reported during account deletion; the delete flow ends the session")
            return
        }
        guard let user = state.user else {
            logger.debug(.auth, "Expired token reported with nobody signed in")
            return
        }
        logger.warning(.auth, "Session expired for user \(user.id): no token is to be had for it any more")
        await holdingSignOutSlot {
            guard await endLocalSession() else { return }
            if errorCenter.current?.error != .sessionExpired { errorCenter.report(AppError.sessionExpired) }
            await signOutOfPool(.unasked)
        }
    }

    /// The local session is already cleared, so the pool's refusal is only logged. Internal for `+AccountDeletion`.
    func signOutOfPool(_ ending: SessionEnding) async {
        do {
            try await authService.signOut(ending)
        } catch {
            logger.warning(.auth, "Remote sign-out failed, local session already cleared: \(error)")
        }
    }

    /// Runs `body` as the one sign-out in flight; a second caller is turned away and does nothing. Nobody signs in
    /// while it runs: a request still out is given up as it begins, and one asked for meanwhile is sent once it is
    /// over (`signOutInFlightEnds()`). So every observer hears a session's end before the next session begins, and
    /// the pool hears the sign-out before the next sign-in. Internal for `+AccountDeletion`.
    func holdingSignOutSlot(_ body: () async -> Void) async {
        guard !isSigningOut else {
            logger.debug(.auth, "Ignored sign-out: another sign-out is in progress")
            return
        }
        isSigningOut = true
        defer {
            isSigningOut = false
            let waiting = heldBySignOut
            heldBySignOut = []
            waiting.forEach { $0.resume() }
        }
        giveUpAttemptStillOut()
        await body()
    }

    /// Returns once no sign-out is in flight. Internal for the slot's file.
    func signOutInFlightEnds() async {
        while isSigningOut {
            await withCheckedContinuation { heldBySignOut.append($0) }
        }
    }

    /// Ends the session on the device: observers get a last word while the user is still signed in (a device to
    /// unregister), then the store and the state clear before anyone is told it ended. `false` when a choice to
    /// browse was made during that last word, which stands.
    @discardableResult
    private func endLocalSession(after preparation: (() async -> Void)? = nil) async -> Bool {
        let ending = state
        let prepared = preparation.map { work in Task { await work() } }
        await notifySessionWillEnd()
        await prepared?.value
        return settleEndedSession(from: ending, saying: ending.user.map { "Signed out user \($0.id)" } ?? "Signed out")
    }

    /// The end's common tail after the observers' last word: the store clears, the state flips, `message` is logged
    /// and observers are told it ended, in that order. No sign-in lands while a sign-out runs, so the state can
    /// have changed during the last word only by a choice to browse: that stands and the pool is left alone
    /// (`false`), and the observers are told the end all the same, since each of them had its last word.
    /// Internal for `+AccountDeletion`.
    func settleEndedSession(from ending: SessionState, saying message: String) -> Bool {
        let ended = state == ending
        if ended {
            sessionStore.clear()
            state = .signedOut
            logger.info(.auth, message)
        } else {
            logger.debug(.auth, "Session changed while it was ending; the choice made meanwhile stands")
        }
        notifySessionEnded()
        return ended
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

    /// A sign-in that landed for `user`: the state flips and the observers are told whether it is the one a
    /// registration made here was waiting for. Never inside a sign-out: a request waits for one in flight before
    /// it is sent, and one sent earlier was given up as the sign-out began. Internal for the attempts' file.
    func adoptSignIn(of user: AuthUser, by provider: AuthProvider) {
        let overShell = state.showsShell
        let isNewAccount = takeRegistration(completedBy: provider)
        state = .signedIn(user)
        notifyObservers { $0.sessionDidSignIn(overShell: overShell, isNewAccount: isNewAccount) }
    }
}

private struct WeakSessionObserver {
    weak var observer: (any SessionObserver)?

    init(_ observer: any SessionObserver) {
        self.observer = observer
    }
}
