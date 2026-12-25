import Foundation

/// The email sign-up and its confirmation step. Sign-in itself and the session state stay in the main file; the slot
/// (`authenticating`), `performSignIn`, `report` and `registeredEmail` are shared with it.
extension SessionController {
    /// Holds the authentication slot for the whole sign-up, so a provider tap cannot interleave with it. An address
    /// that has an account already is refused with one popup, whoever made that account and whether or not it was
    /// ever confirmed: the form returns to sign-in, where the password is reset. The one exception is the address
    /// of a sign-up made here whose answer the form never heard: that account is the user's own, so the sign-up
    /// goes on to its sign-in with the password typed, which leads an unconfirmed account to its code.
    @discardableResult
    func signUp(email: String, password: String) async -> EmailAuthResult {
        let credentials = EmailCredentials(email: email, password: password)
        return await authenticating(.signUp(credentials), busy: .failed) { await self.performSignUp(credentials) }
    }

    private func performSignUp(_ credentials: EmailCredentials) async -> EmailAuthResult {
        let email = credentials.email
        do {
            let outcome = try await authService.signUp(email: email, password: credentials.password)
            unheardSignUp = answerIsHeard ? nil : Self.mailbox(email)
            switch outcome {
            case .signedUp:
                logger.info(.auth, "Sign-up succeeded")
                registeredEmail = email
                return await performSignIn(with: .email(credentials))
            case .confirmationRequired:
                logger.info(.auth, "Sign-up needs email confirmation")
                noteMail(.confirmation, to: email)
                return .confirmationRequired
            }
        } catch AppError.emailTaken where unheardSignUp == Self.mailbox(email) {
            logger.info(.auth, "Sign-up refused as taken for an address signed up here unheard: going on to its sign-in")
            registeredEmail = email
            return await performSignIn(with: .email(credentials))
        } catch AppError.emailTaken {
            report(AppError.emailTaken, during: "Sign-up")
            return Task.isCancelled ? .failed : .accountExists
        } catch {
            // A request lost on its way may have made the account all the same.
            if AppError.wrapping(error) == .network { unheardSignUp = Self.mailbox(email) }
            return report(error, during: "Sign-up")
        }
    }

    /// Confirms the emailed code, then signs in with the password the form kept. An account that is confirmed
    /// already (an earlier confirmation landed and its answer was lost) goes on to that sign-in the same way.
    /// `.confirmedButSignInFailed` when only the sign-in did not land (it reports itself, so one popup): the form
    /// returns to sign-in instead of offering a second confirm.
    @discardableResult
    func confirmSignUp(email: String, code: String, password: String) async -> ConfirmOutcome {
        let credentials = EmailCredentials(email: email, password: password)
        return await authenticating(.confirmation(credentials, code: code), busy: .failed) {
            do {
                try await self.authService.confirmSignUp(email: email, code: code)
                self.logger.info(.auth, "Email confirmed")
            } catch AppError.recovery(.alreadyConfirmed) {
                self.logger.info(.auth, "Email was confirmed already, going on to the sign-in")
            } catch {
                self.report(error, during: "Confirmation")
                return .failed
            }
            self.registeredEmail = email
            self.forgetMail(.confirmation, to: email)
            let signIn = await self.performSignIn(with: .email(credentials))
            guard signIn == .signedIn else {
                self.logger.info(.auth, "Email confirmed, the sign-in after it did not land: the form returns to sign-in")
                return .confirmedButSignInFailed
            }
            return .signedIn
        }
    }

    /// Whether `provider` signs in the email a registration made here is waiting for, which is then forgotten, so the
    /// account is told as new once. The pool reads an email whatever its case, so a retyped one is the same account.
    func takeRegistration(completedBy provider: AuthProvider) -> Bool {
        guard case .email(let credentials) = provider, let registeredEmail,
              credentials.email.trimmed.lowercased() == registeredEmail.trimmed.lowercased() else { return false }
        self.registeredEmail = nil
        return true
    }

    /// A new confirmation code for `email`, unless the last one was asked for a moment ago (`secondsBeforeNextMail`):
    /// asked before the slot is taken, and again once the request's turn has come, since a mail may have been
    /// asked for while it waited.
    @discardableResult
    func resendConfirmationCode(email: String) async -> CodeResendOutcome {
        guard !pausesResend(to: email) else { return .failed }
        return await authenticating(.resend(email: email), busy: .failed) {
            guard !self.pausesResend(to: email) else { return .failed }
            do {
                try await self.authService.resendConfirmationCode(email: email)
                self.logger.info(.auth, "Confirmation code resent")
                self.noteMail(.confirmation, to: email)
                return .sent
            } catch {
                self.report(error, during: "Resend")
                return AppError.wrapping(error) == .recovery(.alreadyConfirmed) && !Task.isCancelled ? .alreadyConfirmed : .failed
            }
        }
    }

    private func pausesResend(to email: String) -> Bool {
        guard secondsBeforeNextMail(.confirmation, to: email) != nil else { return false }
        logger.debug(.auth, "Ignored a resend: the last code was asked for a moment ago")
        return true
    }
}
