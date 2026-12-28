import Foundation

/// What an account's sign-out everywhere leaves for the backend's device registry: the phones it signed out
/// still stand under the account there and would go on being sent its notifications. Kept by whoever ended the
/// sessions, with the time they ended; read and settled by the push round of the account's next session here,
/// which takes the devices registered before that time off the account and registers this one again.
protocol DeviceSweepDebts: AnyObject {
    /// When the sessions of `userID`, the signed-in account, were ended everywhere, while the devices that stood
    /// under it then are still to be taken off it; `nil` when no sweep is owed.
    func owedDeviceSweep(of userID: String) -> Date?
    /// The sweep of the sessions ended at `moment` landed for `userID`, the signed-in account. A sign-out
    /// everywhere noted since is another sweep and stays owed.
    func settleDeviceSweep(of userID: String, endedAt moment: Date)
}
