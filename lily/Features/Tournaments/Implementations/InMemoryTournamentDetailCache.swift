import Foundation

/// The details in memory for the signed-in session, bounded: the least recently stored goes first. Cleared with the
/// session, so one account's rosters never open for the next.
final class InMemoryTournamentDetailCache: TournamentDetailCache, SessionObserver {
    private var details: [String: TournamentDetail] = [:]
    /// The ids by recency of their last store, the oldest first.
    private var order: [String] = []
    private let limit: Int
    private let logger: any Logging

    init(logger: any Logging, limit: Int = AppConfig.Tournaments.detailCacheLimit) {
        self.logger = logger
        self.limit = limit
    }

    func detail(id: String) -> TournamentDetail? {
        details[id]
    }

    func store(_ detail: TournamentDetail) {
        details[detail.id] = detail
        order.removeAll { $0 == detail.id }
        order.append(detail.id)
        while order.count > limit {
            let evicted = order.removeFirst()
            details[evicted] = nil
            logger.debug(.cache, "Tournament \(evicted) left the detail cache (over \(limit) kept)")
        }
    }

    func remove(id: String) {
        details[id] = nil
        order.removeAll { $0 == id }
    }

    @discardableResult
    func removePrivate(hostedIn groupID: String) -> [String] {
        let gone = details.values.map(\.tournament).filter { !$0.isPublic && $0.group?.id == groupID }.map(\.id)
        gone.forEach(remove)
        if !gone.isEmpty {
            logger.debug(.cache, "\(gone.count) tournaments of group \(groupID) left the detail cache with the membership")
        }
        return gone
    }

    func sessionDidEnd() {
        logger.debug(.cache, "Tournament detail cache cleared with the session (\(details.count) details)")
        details.removeAll()
        order.removeAll()
    }
}

/// The cache of a view model built without one (previews, tests): keeps nothing.
final class NoOpTournamentDetailCache: TournamentDetailCache {
    func detail(id: String) -> TournamentDetail? { nil }

    func store(_ detail: TournamentDetail) {}

    func remove(id: String) {}

    func removePrivate(hostedIn groupID: String) -> [String] { [] }
}
