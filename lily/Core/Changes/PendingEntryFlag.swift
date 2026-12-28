import Foundation

/// "Registered on this device and not shown its entry page yet", one flag per user under `list`. It is kept with
/// the session's snapshots and goes with them: a hint, and where it is lost the account is not asked.
struct PendingEntryFlag {
    let list: String
    let snapshots: any ListSnapshotStore

    func isPending(_ userID: String) -> Bool {
        snapshots.load(Bool.self, for: key(for: userID)) ?? false
    }

    func set(_ isPending: Bool, for userID: String) {
        snapshots.save(isPending, for: key(for: userID))
    }

    private func key(for userID: String) -> ListSnapshotKey {
        ListSnapshotKey(list: list, userID: userID)
    }
}
