import Foundation

/// What the mock auth service knows beyond its launch arguments, so the password reset, its dead ends, an address
/// that has an account and one whose account is switched off can be walked without a pool. All of it works under
/// every mock behaviour but `-mock-auth-fail`.
nonisolated extension AppConfig.Auth {
    /// The code the mock's password reset refuses as expired; `mockConfirmationCode` is the one it takes.
    static let mockExpiredCode = "000000"
    /// The code the mock answers too late, as a pool behind a stalled connection: the step's deadline releases
    /// the form, and the call stays out.
    static let mockStalledCode = "999999"
    /// How long that code's call stays out whatever its caller does: URLSession's minute, tried twice, as a
    /// call to the pool that gets no answer.
    static let mockStall: Duration = .seconds(120)
    /// An address whose account is confirmed: a sign-up for it is refused as taken.
    static let mockTakenEmail = "taken@\(mockEmailDomain)"
    /// An address whose account the pool holds switched off: its sign-in and its reset are refused as that,
    /// whatever the password.
    static let mockDisabledEmail = "suspended@\(mockEmailDomain)"
}
