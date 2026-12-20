import Foundation
import Observation

/// Decides what Home says about Premium above its lists: that a subscription ran out, said once per subscription,
/// or thanks at a milestone of joined games, each milestone once and never two within `momentInterval`. Nothing
/// is said to a member, in a build without Premium, or to a guest. The count is this device's since the sign-in,
/// a game counted once however often it was joined, so a card may come late but never names a number the caller
/// has not reached.
@Observable
final class PremiumMoments: GameJoinNoting, SessionObserver {
    /// The caller's record, read from the device when they arrive.
    private var record = PremiumMomentsRecord()
    @ObservationIgnored private var recordUserID: String?

    private let store: PremiumStore
    private let identity: any IdentityProvider
    private let snapshots: any ListSnapshotStore
    private let logger: any Logging
    private let now: () -> Date
    private let isEnabled: Bool
    /// The joined games a caller the device kept nothing for starts from; a mock walk's seed.
    private let startingGames: Int

    init(store: PremiumStore,
         identity: any IdentityProvider,
         snapshots: any ListSnapshotStore,
         logger: any Logging,
         startingGames: Int = 0,
         isEnabled: Bool = AppConfig.FeatureFlags.premium,
         now: @escaping () -> Date = { .now }) {
        self.store = store
        self.identity = identity
        self.snapshots = snapshots
        self.logger = logger
        self.startingGames = startingGames
        self.isEnabled = isEnabled
        self.now = now
        read()
    }

    /// The card Home draws now, the ended subscription before a milestone.
    var card: PremiumHomeCard? {
        guard isEnabled, let record = current, let state = store.state, !state.premium else { return nil }
        if let lapsed = state.lapsed, record.closedLapse != lapsed.expiresAt {
            return .lapsed(trial: lapsed.trial ?? false)
        }
        return record.standingMilestone.map { .milestone(games: $0) }
    }

    /// A landed join: counted once per game, and at a milestone the card goes up, unless one went up within the
    /// interval; a milestone held back then is said at a later join. Past the last milestone nothing is counted.
    func noteJoinedGame(_ eventID: String) {
        guard isEnabled, var record = current else { return }
        if record.joinedGames < (AppConfig.Premium.milestones.last ?? 0), record.countedGames.insert(eventID).inserted {
            record.joinedGames += 1
        }
        let reached = AppConfig.Premium.milestones.last { $0 <= record.joinedGames && !record.shownMilestones.contains($0) }
        if let reached, record.standingMilestone == nil, !store.isPremium, isFree(record) {
            record.standingMilestone = reached
            record.shownMilestones = AppConfig.Premium.milestones.filter { $0 <= reached }
            record.lastShown = now()
            logger.info(.premium, "Milestone of \(reached) joined games reached; Home's card is up")
        }
        save(record)
    }

    /// The card was closed, or its offer opened: it does not come back.
    func close(_ card: PremiumHomeCard) {
        guard var record = current else { return }
        switch card {
        case .lapsed:
            record.closedLapse = store.state?.lapsed?.expiresAt
        case .milestone:
            record.standingMilestone = nil
        }
        save(record)
        logger.info(.premium, "Home's Premium card closed")
    }

    func sessionDidSignIn(overShell: Bool, isNewAccount: Bool) {
        read()
    }

    func sessionDidRestore() {
        read()
    }

    func sessionDidEnd() {
        record = PremiumMomentsRecord()
        recordUserID = nil
    }

    /// Whether enough time passed since the last milestone card.
    private func isFree(_ record: PremiumMomentsRecord) -> Bool {
        guard let last = record.lastShown else { return true }
        return now().timeIntervalSince(last) >= AppConfig.Premium.momentInterval
    }

    /// The record of whoever is signed in; `nil` for a guest, and for a caller whose record was not read.
    private var current: PremiumMomentsRecord? {
        guard let userID = identity.currentUserID, recordUserID == userID else { return nil }
        return record
    }

    /// Takes in what the device kept for the caller who just arrived.
    private func read() {
        guard let userID = identity.currentUserID, recordUserID != userID else { return }
        recordUserID = userID
        record = snapshots.load(PremiumMomentsRecord.self, for: key(for: userID))
            ?? PremiumMomentsRecord(joinedGames: startingGames)
    }

    private func save(_ record: PremiumMomentsRecord) {
        guard let userID = identity.currentUserID else { return }
        self.record = record
        snapshots.save(record, for: key(for: userID))
    }

    private func key(for userID: String) -> ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Lists.premiumMomentsSnapshot, userID: userID)
    }
}
