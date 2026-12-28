import Foundation

/// The email form's identifiers and what the mock pool knows, mirrored by hand from `AccessibilityIdentifiers` and
/// `AppConfig.Auth` like `MockIDs` (the test target cannot import the app): a rename there must be mirrored here.
enum AuthIDs {
    static let email = "auth-email"
    static let password = "auth-password"
    static let passwordReveal = "auth-password-reveal"
    static let passwordShown = "auth-password-shown"
    static let code = "auth-confirmation-code"
    static let submit = "auth-submit"
    static let toggle = "auth-mode-toggle"
    static let resend = "auth-resend-code"
    static let forgotPassword = "auth-forgot-password"
    static let codeHelp = "auth-code-help"
    static let agreement = "auth-agreement"
    static let back = "auth-back"
    /// The one code the mock mails, the one its reset refuses as expired, and the one it never answers.
    static let mailedCode = "123456"
    static let expiredCode = "000000"
    static let stalledCode = "999999"
    /// An address whose account is confirmed.
    static let takenEmail = "taken@example.com"
    /// An address whose account is switched off, and the address its popup names for an appeal.
    static let disabledEmail = "suspended@example.com"
    static let supportEmail = "support@iskra.red"
}
