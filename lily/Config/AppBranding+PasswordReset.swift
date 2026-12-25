import Foundation

nonisolated extension AppBranding {
    /// Copy of the way back into an account on the email form: the action on the sign-in step and the step that
    /// takes the mailed code and a new password. The step's subtitle is one plain line on what was mailed; the
    /// fields say what to do with it.
    enum PasswordReset {
        static var forgotAction: String { localized("Forgot password?") }
        static var title: String { localized("Reset your password") }
        static var submitAction: String { localized("Set new password") }
        static var newPasswordPlaceholder: String { localized("New password") }

        /// Worded for an address without an account too: the pool answers the same for both, and so does the page.
        static func subtitle(email: String) -> String {
            localized("If \(email) has an account, we sent it a code.")
        }

        /// Under the reset step's actions: the pool mails a reset code only to a confirmed address and says "sent"
        /// for every other, so the page names the way on for someone who waits in vain. An address whose sign-up was never
        /// finished is freed by the pool's own clean-up a day after it, to the hour or so.
        static var missingCodeHelp: String {
            localized("""
            No code? Check the address. If you never finished signing up with it, it frees up in about a day: \
            sign up again then.
            """)
        }
    }
}
