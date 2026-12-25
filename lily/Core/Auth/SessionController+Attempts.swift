import Foundation

/// What an attempt does once the pool has answered: the sign-in itself, the undoing of one that landed after its
/// answer was dropped, the report of a failure, and the pause between two mails to one address. The slot and
/// its deadline (`authenticating`) are in `SessionController+Slot.swift`.
extension SessionController {
    /// A sign-in whose answer was dropped (its form went, its step was left) signs nobody in: it is signed out
    /// of the pool again, and what the user chose meanwhile stands.
    func performSignIn(with provider: AuthProvider) async -> EmailAuthResult {
        let via = "via \(provider.kind.rawValue)"
        guard !Task.isCancelled else {
            logger.info(.auth, "Sign-in \(via) not started: its attempt was given up")
            return .failed
        }
        logger.info(.auth, "Sign-in started \(via)")
        do {
            let session = try await authService.signIn(with: provider)
            guard !Task.isCancelled else {
                await undoLateSignIn(of: session.user)
                return .failed
            }
            logger.info(.auth, "Sign-in succeeded \(via) for user \(session.user.id)")
            adoptSignIn(of: session.user, by: provider)
            return .signedIn
        } catch AppError.emailNotConfirmed {
            logger.info(.auth, "Sign-in needs email confirmation")
            return .confirmationRequired
        } catch {
            return report(error, during: "Sign-in \(via)", fallback: .authFailed(provider: provider.kind))
        }
    }

    /// The next request waits for this one to end (`launch`), so the sign-out here never meets a newer sign-in
    /// at the pool. The service wrote the store as it signed in and out again; a guest choice made meanwhile is
    /// written back over that, and a signed-out store stays as the service left it, with the marker of a
    /// sign-out that failed, which the next launch finishes.
    private func undoLateSignIn(of user: AuthUser) async {
        logger.warning(.auth, "Sign-in landed for user \(user.id) after it was given up: signing out again")
        do {
            try await authService.signOut(.unasked)
        } catch {
            logger.warning(.auth, "The sign-out after a sign-in that landed late failed: \(error)")
        }
        if state == .guest { sessionStore.save(.guest) }
    }

    /// Logs a failed step and shows it, except a cancellation (the user backed out): that is logged quietly.
    /// Always `.failed`.
    @discardableResult
    func report(_ error: any Error, during step: String, fallback: AppError = .unknown) -> EmailAuthResult {
        if AppError.isCancellation(error) {
            logger.info(.auth, "\(step) cancelled")
            return .failed
        }
        let wrapped = AppError.wrapping(error)
        let shown = wrapped == .unknown ? fallback : wrapped
        if shown.isExpectedOfAuthentication {
            logger.warning(.auth, "\(step) refused: \(error)")
        } else {
            logger.error(.auth, "\(step) failed: \(error)")
        }
        errorCenter.report(shown)
        return .failed
    }

    /// When a mail of `kind` to `address` may be asked for again, `nil` when it may now: each mail is one of the
    /// pool's daily allowance, and a code asked for a moment ago is still on its way. Every address has its own
    /// pause, so asking for another does not free the first.
    func nextMailDate(_ kind: AuthMail, to address: String) -> Date? {
        guard let asked = mailsAsked[SentAuthMail(kind: kind, address: Self.mailbox(address))] else { return nil }
        let free = asked.addingTimeInterval(AppConfig.Auth.mailPause)
        return free > now() ? free : nil
    }

    /// The whole seconds left of that wait, `nil` when there is none.
    func secondsBeforeNextMail(_ kind: AuthMail, to address: String) -> Int? {
        nextMailDate(kind, to: address).map { Int($0.timeIntervalSince(now()).rounded(.up)) }
    }

    /// Only the mails still inside their pause are kept, so the list holds half a minute's addresses at most.
    func noteMail(_ kind: AuthMail, to address: String) {
        let asked = now()
        mailsAsked = mailsAsked.filter { asked.timeIntervalSince($0.value) < AppConfig.Auth.mailPause }
        mailsAsked[SentAuthMail(kind: kind, address: Self.mailbox(address))] = asked
    }

    /// A code that was taken is spent: the next mail of its kind to that address is a new request, not a repeat.
    func forgetMail(_ kind: AuthMail, to address: String) {
        mailsAsked[SentAuthMail(kind: kind, address: Self.mailbox(address))] = nil
    }

    /// The pool reads an address whatever its case.
    static func mailbox(_ address: String) -> String {
        address.trimmed.lowercased()
    }
}

private extension AppError {
    /// What a sign-in form expects to be told: details to put right, a limit to wait out, no connection, a
    /// provider that is not there yet.
    var isExpectedOfAuthentication: Bool {
        switch self {
        case .invalidCredentials, .invalidConfirmationCode, .tooManyAttempts, .network, .providerUnavailable, .emailTaken:
            true
        case .recovery(let failure): failure != .resetFailed
        default: false
        }
    }
}
