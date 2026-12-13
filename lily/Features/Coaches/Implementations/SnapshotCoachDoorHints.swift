import Foundation

/// The door hints with the session's snapshots (`ListSnapshotStore`), where the app's other per-caller device
/// hints live (the interests still to ask, the reviews already asked about): one small file per caller, swept
/// when the session ends and on a fresh start, and nothing at all in a mock run.
final class SnapshotCoachDoorHints: CoachDoorHints {
    private let snapshots: any ListSnapshotStore
    private let logger: any Logging

    /// What the device keeps for one caller.
    nonisolated private struct Hint: Codable {
        let cardPutAway: Bool
    }

    init(snapshots: any ListSnapshotStore, logger: any Logging) {
        self.snapshots = snapshots
        self.logger = logger
    }

    func isCardPutAway(for userID: String?) -> Bool {
        snapshots.load(Hint.self, for: key(for: userID))?.cardPutAway ?? false
    }

    func putCardAway(for userID: String?) {
        snapshots.save(Hint(cardPutAway: true), for: key(for: userID))
        logger.debug(.cache, "Coach door hint stored: the card was put away")
    }

    private func key(for userID: String?) -> ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Lists.coachDoorSnapshot, userID: userID)
    }
}
