import Foundation

/// What `SessionController` answers to an email sign-in or sign-up. `.confirmationRequired` is not a failure and shows
/// no popup: the form switches to the code step instead.
nonisolated enum EmailAuthResult: Hashable, Sendable {
    case signedIn
    case confirmationRequired
    /// A sign-up for an address that has an account already, confirmed or not (the app is not told which): the
    /// popup said so, and the form returns to sign-in, where the password can be reset.
    case accountExists
    case failed
}
