import Foundation

/// Why a session ends at the pool, which decides what becomes of the sign-out everywhere its account may still
/// owe after a password reset. `account` is the address of the user whose session it was: the caller names it,
/// because the stored session is gone by the time the pool is told.
nonisolated enum SessionEnding: Hashable, Sendable {
    /// The user signed out: what the account owes is paid on the way.
    case userSignedOut(account: String?)
    /// The account was deleted on this device: the backend ends its sessions, nothing is owed any more.
    case accountDeleted(account: String?)
    /// The session ended without the user asking (it expired, a sign-in landed too late): what is owed stays owed.
    case unasked
}
