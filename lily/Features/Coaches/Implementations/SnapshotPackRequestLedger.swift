import Foundation

/// `PackRequestKeeping` with the session's snapshots (`ListSnapshotStore`), where the app's other per-caller
/// device hints live: one small file per caller, swept when the session ends and on a fresh start, and nothing
/// at all in a mock run. An id is handed out again only while its request may still wait unseen: once the
/// caller's packs hold the pack under it as anything but a request that waits (approved, turned down, taken
/// back), the next request is a new one.
final class SnapshotPackRequestLedger: PackRequestKeeping {
    /// One request that went out: the id it went out under, and what it asked for.
    nonisolated private struct Entry: Codable, Equatable {
        let clientPackId: String
        /// The coach, the offer and its length, the count and the price, spelled so that the same ask reads
        /// the same after the file: no amount is parsed back.
        let ask: String

        init(_ request: PackRequest) {
            clientPackId = request.clientPackId
            ask = Self.ask(of: request)
        }

        static func ask(of request: PackRequest) -> String {
            let price = request.pack.price
            return [request.coachID, request.offer.id, String(request.offer.minutes), String(request.pack.sessions),
                    "\(price.amount)", price.currencyCode].joined(separator: separator)
        }

        private static let separator = "|"
    }

    private let snapshots: any ListSnapshotStore
    private let identity: any IdentityProvider
    private let packs: any PacksStore
    private let logger: any Logging

    init(snapshots: any ListSnapshotStore, identity: any IdentityProvider, packs: any PacksStore, logger: any Logging) {
        self.snapshots = snapshots
        self.identity = identity
        self.packs = packs
        self.logger = logger
    }

    func request(coachID: String, offer: CoachOffer, pack: OfferPack) -> PackRequest {
        let fresh = PackRequest(coachID: coachID, offer: offer, pack: pack)
        let ask = Entry.ask(of: fresh)
        guard let kept = entries.first(where: { $0.ask == ask }) else { return fresh }
        if let held = packs.pack(id: kept.clientPackId), !held.canWithdraw(as: .booker) {
            logger.info(.coaches, "Pack \(held.id) no longer waits; the next request of coach \(coachID) is a new one")
            settle(id: kept.clientPackId)
            return fresh
        }
        logger.info(.coaches, "Pack request \(kept.clientPackId) of coach \(coachID) is taken up again under its id")
        return PackRequest(coachID: coachID, offer: offer, pack: pack, clientPackId: kept.clientPackId)
    }

    func keep(_ request: PackRequest) {
        guard let key else { return }
        let entry = Entry(request)
        var kept = entries
        guard !kept.contains(entry) else { return }
        kept.removeAll { $0.ask == entry.ask }
        kept.append(entry)
        snapshots.save(Array(kept.suffix(AppConfig.Coaches.keptPackRequests)), for: key)
        logger.debug(.cache, "Pack request \(request.clientPackId) kept until it is known to have landed")
    }

    func settle(_ request: PackRequest) {
        settle(id: request.clientPackId)
    }

    private func settle(id: String) {
        let kept = entries
        let rest = kept.filter { $0.clientPackId != id }
        guard let key, rest.count != kept.count else { return }
        snapshots.save(rest, for: key)
        logger.debug(.cache, "Pack request \(id) is settled; its id is spent")
    }

    /// The signed-in caller's requests still to settle, the oldest first; a guest asks for no pack.
    private var entries: [Entry] {
        key.flatMap { snapshots.load([Entry].self, for: $0) } ?? []
    }

    private var key: ListSnapshotKey? {
        identity.currentUserID.map { ListSnapshotKey(list: AppConfig.Lists.packRequestsSnapshot, userID: $0) }
    }
}
