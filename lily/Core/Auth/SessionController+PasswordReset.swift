import Foundation

/// The way back into an account: the password reset. The slot (`authenticating`), `performSignIn` and `report` are
/// shared with the main file.
extension SessionController {
    /// Asks the pool to mail a reset code. `true` once asked: the form then takes the code and a new password. The
    /// pool answers the same for an address without an account, so `true` never says the address has one. A reset
    /// asked for a moment ago is not asked again (`secondsBeforeNextMail`): its code stands, and the answer is `true`.
    /// That is asked before the slot is taken and again once the request's turn has come.
    @discardableResult
    func requestPasswordReset(email: String) async -> Bool {
        guard CredentialsValidator.isValidEmail(email) else {
            logger.warning(.auth, "Password reset not asked: no valid address to mail a code to")
            errorCenter.report(AppError.recovery(.emailNeeded))
            return false
        }
        guard !pausesReset(for: email) else { return true }
        return await authenticating(.resetRequest(email: email), busy: false) { await self.askForReset(email: email) }
    }

    /// Sets the new password with the emailed code, then signs in with it. `.resetWithoutSignIn` when the pool took
    /// the password and nobody was signed in: the sign-in after it failed (it reports itself, so one popup), or the
    /// request was given up by then (its step was left, its form went away), which must not sign anyone in
    /// behind the user's back; a caller that went away is not kept for that answer. A lost answer is shown as
    /// the network failure it is and nothing else changes: the pool's answer to a repeat tells whether the
    /// first one landed (the code is then spent, and a new one sets the password again). An answer that takes
    /// longer than the step's deadline still signs in when it comes, while the user stays on the step; its
    /// popup says what to do if they do not (`RecoveryFailure.resetUnanswered`).
    func confirmPasswordReset(email: String, code: String, newPassword: String) async -> PasswordResetOutcome {
        let credentials = EmailCredentials(email: email, password: newPassword)
        return await authenticating(.newPassword(credentials, code: code), busy: .failed) {
            do {
                try await self.authService.confirmResetPassword(email: email, code: code, newPassword: newPassword)
            } catch {
                self.report(error, during: "Password reset", fallback: .recovery(.resetFailed))
                return .failed
            }
            self.logger.info(.auth, "Password reset confirmed")
            self.forgetMail(.passwordReset, to: email)
            guard !Task.isCancelled else {
                self.logger.info(.auth, "Password reset landed after it was given up: nobody is signed in")
                return .resetWithoutSignIn
            }
            let signIn = await self.performSignIn(with: .email(credentials))
            guard signIn == .signedIn else {
                self.logger.info(.auth, "Password reset confirmed, its sign-in did not land: the form returns to sign-in")
                return .resetWithoutSignIn
            }
            return .signedIn
        }
    }

    /// The pool's forgot-password for `email`, inside the slot.
    private func askForReset(email: String) async -> Bool {
        guard !pausesReset(for: email) else { return true }
        do {
            try await authService.resetPassword(email: email)
        } catch {
            report(error, during: "Password reset request", fallback: .recovery(.resetFailed))
            return false
        }
        logger.info(.auth, "Password reset asked")
        noteMail(.passwordReset, to: email)
        return !Task.isCancelled
    }

    private func pausesReset(for email: String) -> Bool {
        guard secondsBeforeNextMail(.passwordReset, to: email) != nil else { return false }
        logger.info(.auth, "Password reset not asked again: the last one was asked for a moment ago, its code stands")
        return true
    }
}
