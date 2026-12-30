import Foundation

/// The limits of the email form's steps and of the pool behind them: how long a step's answer is waited for, how
/// far apart two mails are, what the pool refuses in a password whatever its policy, and what a password reset
/// still owes.
nonisolated extension AppConfig.Auth {
    /// The pool refuses a longer password, whatever its policy. Counted in UTF-16 units, as the backend's
    /// lengths are: the pool does not say which unit it counts.
    static let maximumPasswordLength = 256
    /// How long the email form waits for one step's answer, the requests that follow its first included (a
    /// reset is up to eight). Past it the page is released and told so; a request the pool was asked stays
    /// out, since nothing on the device can end it (`Cognito.maxRetryCount`).
    static let stepDeadline: Duration = .seconds(20)

    /// The deadline of a step's answer once the pool is asked through `provider`: the email form's steps are
    /// requests and have one; a provider that opens a sheet of its own, where a person types, has none. The
    /// wait before that, for a turn behind a sign-out or an earlier request, is held to `stepDeadline`
    /// whatever the provider (`SessionController.authenticating`).
    static func stepDeadline(for provider: AuthProvider.Kind) -> Duration? {
        provider == .email ? stepDeadline : nil
    }

    /// White space as the pool reads it at a password's ends: the ASCII kind. Any other character may begin
    /// or end one, a no-break space included.
    static let passwordEdgeWhitespace: Set<Unicode.Scalar> = [" ", "\t", "\n", "\u{0B}", "\u{0C}", "\r"]
    /// How long a new mail to an address waits after the last one asked for it: every mail is one of the pool's
    /// daily allowance.
    static let mailPause: TimeInterval = 30
    /// How often the seconds left of that pause are drawn again.
    static let mailPauseTick: Duration = .seconds(1)
}

nonisolated extension AppConfig.Cognito {
    /// How often the SDK repeats a pool call that failed on its way: the one network preference the pool's
    /// calls honour. A call that gets no answer ends by URLSession's own minute and is tried once more, and
    /// neither the app nor a cancellation ends it sooner.
    static let maxRetryCount: UInt32 = 1
    /// Amplify takes this with the retry count and reads it only for a Hosted UI's token exchange, which the
    /// app does not have: URLSession's own value, so it changes nothing. It bounds no call to the pool.
    static let hostedUIRequestTimeout: TimeInterval = 60
    /// How long the pool honours a refresh token (rose's `refreshTokenDays`): a sign-out everywhere owed for
    /// longer has nothing left to end.
    static let refreshTokenLifetime: TimeInterval = 30 * .day
    /// What Amplify's suggestion says of a request the pool's web ACL refused, which has no error of its own.
    static let webACLRefusalMark = "web ACL"
    /// What the pool's refusal says of an account it holds switched off, which has no error of its own: Laurel
    /// disables the pool user at a suspension and for the length of an account deletion.
    static let disabledAccountMark = "User is disabled"
}

nonisolated extension AppConfig.Storage.Keys {
    /// The accounts whose earlier sessions are still to be ended after a password reset (`SessionStore`).
    static let owedSignOuts = "lily.session.owedSignOuts"
    /// The accounts whose devices are all still to be taken off them after a sign-out everywhere (`SessionStore`).
    static let owedDeviceSweeps = "lily.session.owedDeviceSweeps"
    /// Set once this install has run (`InstallRecord`): what a fresh install lacks and an update keeps.
    static let installHasRun = "lily.install.hasRun"
}
