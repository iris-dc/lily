import Foundation

/// Tiny on-device persistence for the session choice. Treated as a hint, never as the source of truth.
protocol SessionStore {
    func load() -> StoredSession?
    func save(_ session: StoredSession)
    func clear()
    /// The accounts whose sessions everywhere are still to be ended after a password reset, each by a digest of
    /// its address (never the address) with the time the ending came to be owed. Kept beside the session, not in
    /// it: `clear()` leaves them, because an ending dropped unpaid would leave the old password's sessions alive.
    func loadOwedSignOuts() -> [String: Date]
    func saveOwedSignOuts(_ owed: [String: Date])
}
