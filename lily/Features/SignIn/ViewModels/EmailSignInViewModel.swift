import Foundation
import Observation

nonisolated enum EmailAuthMode: Hashable, Sendable {
    case signIn, signUp
    /// Entering the emailed code after a sign-up, or after a sign-in refused as unconfirmed.
    case confirm
    /// Entering the reset's emailed code and a new password.
    case resetPassword

    var title: String {
        switch self {
        case .signIn: AppBranding.signInSheetTitle
        case .signUp: AppBranding.signUpSheetTitle
        case .confirm: AppBranding.confirmEmailTitle
        case .resetPassword: AppBranding.PasswordReset.title
        }
    }

    var submitLabel: String {
        switch self {
        case .signIn: AppBranding.signInAction
        case .signUp: AppBranding.signUpAction
        case .confirm: AppBranding.confirmAction
        case .resetPassword: AppBranding.PasswordReset.submitAction
        }
    }

    var toggleLabel: String {
        switch self {
        case .signIn: AppBranding.signUpPrompt
        case .signUp: AppBranding.signInPrompt
        case .confirm, .resetPassword: AppBranding.backToSignInAction
        }
    }

    var toggled: EmailAuthMode { self == .signIn ? .signUp : .signIn }

    /// What a step's page holds, so the form draws by these and never by a list of modes.
    var asksForEmail: Bool { self == .signIn || self == .signUp }
    var asksForPassword: Bool { asksForEmail || self == .resetPassword }
    var asksForCode: Bool { !asksForEmail }
    /// The password is being chosen rather than recalled, so the field offers a new one. The rule under the field
    /// shows wherever a password is asked for: the sign-in's submit waits for it too.
    var choosesPassword: Bool { self == .signUp || self == .resetPassword }
    /// The step that carries the "Forgot password?" action.
    var offersPasswordReset: Bool { self == .signIn }
    /// The step that makes an account, under which the documents it agrees to are named.
    var showsAgreement: Bool { self == .signUp }
    /// The mail whose code a code step takes.
    var mail: AuthMail { self == .resetPassword ? .passwordReset : .confirmation }
}

@Observable
final class EmailSignInViewModel {
    var email = "" {
        didSet { if email != oldValue { fieldChanged() } }
    }
    var password = "" {
        didSet { if password != oldValue { fieldChanged() } }
    }
    var code = "" {
        didSet { if code != oldValue { fieldChanged() } }
    }
    var mode: EmailAuthMode = .signIn
    private(set) var isSubmitting = false
    private(set) var isResending = false
    /// The "Forgot password?" request is out.
    private(set) var isRequestingReset = false
    /// The in-flight submit, resend or reset request, kept so a dismissed form can cancel it.
    private(set) var submitTask: Task<Void, Never>?
    /// The address a code step was entered with: the step's calls and its subtitle keep to it, whatever the email
    /// field holds since.
    private var codeEmail: String?

    private let session: SessionController

    init(session: SessionController) {
        self.session = session
    }

    var isBusy: Bool { isSubmitting || isResending || isRequestingReset }

    /// While a code step's call is out nobody leaves the page: the pool's answer changes the account whatever
    /// becomes of the form, so the form stays to hear it.
    var holdsThePage: Bool { isBusy && mode.asksForCode }

    var canSubmit: Bool {
        guard !isBusy else { return false }
        switch mode {
        case .signIn, .signUp: return CredentialsValidator.isValidEmail(email) && CredentialsValidator.isValidPassword(password)
        case .confirm: return isCodeComplete
        case .resetPassword: return isCodeComplete && CredentialsValidator.isValidPassword(password)
        }
    }

    var subtitle: String {
        switch mode {
        case .signIn, .signUp: AppBranding.emailSignInSubtitle
        case .confirm: AppBranding.confirmEmailSubtitle(email: stepEmail)
        case .resetPassword: AppBranding.PasswordReset.subtitle(email: stepEmail)
        }
    }

    /// What the reset step says of a code that does not come: the pool says "sent" for every address and mails
    /// only the confirmed ones.
    var missingCodeHelp: String? {
        mode == .resetPassword ? AppBranding.PasswordReset.missingCodeHelp : nil
    }

    /// When the step's code may be asked for again, `nil` when it may now: a mail asked for a moment ago is still
    /// on its way (`AppConfig.Auth.mailPause`).
    var resendFreeAt: Date? {
        mode.asksForCode ? session.nextMailDate(mode.mail, to: stepEmail) : nil
    }

    var canResend: Bool { !isBusy && resendFreeAt == nil }

    /// "Resend code", with the seconds left of the wait while there is one.
    var resendLabel: String {
        guard mode.asksForCode, let seconds = session.secondsBeforeNextMail(mode.mail, to: stepEmail) else {
            return AppBranding.resendCodeAction
        }
        return AppBranding.resendCodeAction(inSeconds: seconds)
    }

    var passwordPlaceholder: String {
        mode == .resetPassword ? AppBranding.PasswordReset.newPasswordPlaceholder : AppBranding.passwordFieldPlaceholder
    }

    /// The rule under the password: the length it needs, or what else the pool would refuse in the one typed.
    var passwordHint: String {
        switch CredentialsValidator.passwordFault(in: password) {
        case .edgeWhitespace: AppBranding.passwordEdgeSpaceHint
        case .tooLong: AppBranding.passwordTooLongHint(maximumLength: AppConfig.Auth.maximumPasswordLength)
        case .tooShort, nil: AppBranding.passwordHint(minimumLength: AppConfig.Auth.minimumPasswordLength)
        }
    }

    /// Sign in <-> sign up; from a code step, back to sign in with the code dropped, and from the reset step the
    /// new password with it: the form no longer knows it to be an account's. A request of the step being left
    /// that is still on its way has its answer dropped, whether the form still waits for it or was released
    /// from it at its deadline.
    func toggleMode() {
        cancel()
        if mode == .resetPassword { password = "" }
        leaveCodeStep(for: mode.toggled)
    }

    /// A request still out answers for what was typed before: once the form was released from it, a change to
    /// a field drops its answer. One the form still waits for is the form's to hear (the session's rule).
    private func fieldChanged() {
        session.dropUnansweredAttempt()
    }

    /// The pool has accepted the code, so a second submit would be refused, and a failed sign-in has shown its own
    /// popup. Email and password stay, so one tap on Sign in finishes what the code started.
    private func returnToSignIn() {
        leaveCodeStep(for: .signIn)
    }

    private func leaveCodeStep(for next: EmailAuthMode) {
        code = ""
        codeEmail = nil
        mode = next
    }

    private func enterCodeStep(_ step: EmailAuthMode, for address: String) {
        code = ""
        codeEmail = address
        mode = step
    }

    /// Signs in, signs up, confirms or sets the new password with the form's fields. Ignored while the form is
    /// invalid or a call is running; the keyboard's return key can reach this even though the button is disabled.
    func submit() {
        guard canSubmit else { return }
        isSubmitting = true
        submitTask = Task {
            defer { isSubmitting = false }
            await authenticate()
        }
    }

    /// A new code for the step on screen: the confirmation's, or on the reset step the reset's. Not while the last
    /// one is a moment old. A confirmation with nothing left to confirm returns to sign-in, where one tap finishes.
    func resendCode() {
        guard canResend, mode.asksForCode else { return }
        isResending = true
        submitTask = Task {
            defer { isResending = false }
            if mode == .resetPassword {
                await session.requestPasswordReset(email: stepEmail)
            } else if await session.resendConfirmationCode(email: stepEmail) == .alreadyConfirmed {
                returnToSignIn()
            }
        }
    }

    /// "Forgot password?" on the sign-in step: asks for a reset code for the address in the email field and, once
    /// asked, moves to the step that takes the code and a new password. The password tried so far is dropped: from
    /// there the field is the new one's. Without a valid address the session says so and nothing is sent.
    func requestPasswordReset() {
        guard !isBusy, mode.offersPasswordReset else { return }
        let address = trimmedEmail
        isRequestingReset = true
        submitTask = Task {
            defer { isRequestingReset = false }
            guard await session.requestPasswordReset(email: address), !Task.isCancelled else { return }
            password = ""
            enterCodeStep(.resetPassword, for: address)
        }
    }

    /// Stops an in-flight call, for example when the form goes away before the provider answers, and drops the
    /// answer of one the form was released from at its deadline: nobody is left to hear it.
    func cancel() {
        submitTask?.cancel()
        submitTask = nil
        session.dropUnansweredAttempt()
    }

    private var trimmedEmail: String { email.trimmed }

    private var stepEmail: String {
        mode.asksForCode ? codeEmail ?? trimmedEmail : trimmedEmail
    }

    private var isCodeComplete: Bool {
        code.count == AppConfig.Cognito.confirmationCodeLength && code.allSatisfy(\.isNumber)
    }

    private func authenticate() async {
        let credentials = EmailCredentials(email: stepEmail, password: password)
        switch mode {
        case .signIn:
            let result = await session.signIn(withEmail: credentials)
            follow(result, for: credentials.email)
            if result == .confirmationRequired { await mailFreshCode(to: credentials.email) }
        case .signUp:
            follow(await session.signUp(email: credentials.email, password: credentials.password), for: credentials.email)
        case .confirm:
            let outcome = await session.confirmSignUp(email: credentials.email, code: code, password: credentials.password)
            if outcome == .confirmedButSignInFailed, !Task.isCancelled { returnToSignIn() }
        case .resetPassword:
            let outcome = await session.confirmPasswordReset(email: credentials.email,
                                                             code: code,
                                                             newPassword: credentials.password)
            if outcome == .resetWithoutSignIn, !Task.isCancelled { returnToSignIn() }
        }
    }

    /// The pool mails nothing when it refuses a sign-in as unconfirmed, and the sign-up's code may be days old:
    /// the step asks for a new one, so what it says of a code that was sent is true. Not within the pause after
    /// the last mail (the session's rule), and an account confirmed meanwhile returns to sign-in.
    private func mailFreshCode(to address: String) async {
        guard mode == .confirm, !Task.isCancelled else { return }
        if await session.resendConfirmationCode(email: address) == .alreadyConfirmed, !Task.isCancelled {
            returnToSignIn()
        }
    }

    /// Where an answered sign-in or sign-up leads: the code step for `address`, back to sign-in for an address that
    /// has an account already (the popup said so), or nowhere. An answer to a submit that was given up (its step
    /// was left) leads nowhere: the form is on another step by then.
    private func follow(_ result: EmailAuthResult, for address: String) {
        guard !Task.isCancelled else { return }
        switch result {
        case .confirmationRequired: enterCodeStep(.confirm, for: address)
        case .accountExists: mode = .signIn
        case .signedIn, .failed: break
        }
    }
}
