import Foundation

/// What the pool's refusals mean to the app, call by call: most calls share one table.
nonisolated extension CognitoClientError {
    /// `preventUserExistenceErrors` is on in the pool, so a missing user already reads as "not authorized" there too.
    var appError: AppError {
        switch self {
        case .notAuthorized, .userNotFound, .invalidPassword: .invalidCredentials
        case .userDisabled: .recovery(.accountDisabled)
        case .userNotConfirmed: .emailNotConfirmed
        case .usernameExists: .emailTaken
        case .codeMismatch: .invalidConfirmationCode
        case .codeExpired: .recovery(.codeExpired)
        case .limitExceeded: .tooManyAttempts
        case .network: .network
        case .sessionExpired: .sessionExpired
        case .invalidParameter, .other: .authFailed(provider: .email)
        }
    }

    /// A sign-up: a refused parameter is the address or the password as typed, which the form's own rules let
    /// through, so it reads as details to check rather than a failed sign-in.
    var signUpError: AppError {
        self == .invalidParameter ? .invalidCredentials : appError
    }

    /// On a confirm the pool says "not authorized" of an account that is confirmed already.
    var confirmationError: AppError {
        self == .notAuthorized ? .recovery(.alreadyConfirmed) : appError
    }

    /// On a resend it refuses the request as an invalid parameter for one.
    var resendError: AppError {
        self == .invalidParameter ? .recovery(.alreadyConfirmed) : appError
    }

    /// Setting the new password: beside the reset's own table, a refused parameter is the password (the code and
    /// the address were the pool's own), refused before the policy is read, with the code not spent.
    var confirmResetError: AppError {
        self == .invalidParameter ? .recovery(.passwordNotAccepted) : passwordResetError
    }

    /// Whether this refusal of a new password proves the pool set none: the code did not match, or the password
    /// or a parameter was refused. Those depend on what was typed, so every try of the request was answered the
    /// same. Every other failure may follow a password that was set: no answer at all, a code the pool calls
    /// expired, which is also what a request that landed and was repeated is told, and a limit, which depends on
    /// the time and on earlier attempts and so can turn away the repeat of a request that landed.
    var provesNoPasswordWasSet: Bool {
        switch self {
        case .codeMismatch, .userNotFound, .invalidPassword, .invalidParameter: true
        case .notAuthorized, .userDisabled, .userNotConfirmed, .usernameExists, .codeExpired, .limitExceeded,
             .network, .sessionExpired, .other: false
        }
    }

    /// The two reset calls, where nobody is signing in: an unknown address reads as a code that did not match, as
    /// the pool itself answers it, an account switched off is told so, and what the user cannot put right is
    /// one failure.
    var passwordResetError: AppError {
        switch self {
        case .codeMismatch, .userNotFound: .invalidConfirmationCode
        case .codeExpired: .recovery(.codeExpired)
        case .invalidPassword: .recovery(.passwordNotAccepted)
        case .limitExceeded: .tooManyAttempts
        case .network: .network
        case .userDisabled: .recovery(.accountDisabled)
        case .notAuthorized, .userNotConfirmed, .usernameExists, .invalidParameter, .sessionExpired, .other:
            .recovery(.resetFailed)
        }
    }
}
