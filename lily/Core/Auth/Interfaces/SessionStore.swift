import Foundation

/// Tiny on-device persistence for the session choice. Treated as a hint, never as the source of truth.
protocol SessionStore {
    func load() -> StoredSession?
    func save(_ session: StoredSession)
    func clear()
    /// The accounts whose sessions everywhere are still to be ended after a password reset, each by a digest of
    /// its address (never the address) with the time the ending came to be owed. A mark stands for a reset that
    /// may have landed, not only for one that did: a new password sent whose answer never came owes too, so an
    /// address whose reset was only tried can be marked. Kept beside the session, not in it: `clear()` leaves
    /// them, because an ending dropped unpaid would leave the old password's sessions alive.
    func loadOwedSignOuts() -> [String: Date]
    func saveOwedSignOuts(_ owed: [String: Date])
    /// The accounts whose sessions were ended everywhere and whose devices are all still to be taken off them at
    /// the backend, by the same digest, each with the time its sessions ended. Kept through `clear()` like the
    /// owed sign-outs: the account pays it with its next session here.
    func loadOwedDeviceSweeps() -> [String: Date]
    func saveOwedDeviceSweeps(_ owed: [String: Date])
}
