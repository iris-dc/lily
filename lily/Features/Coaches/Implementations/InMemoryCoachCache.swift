import Foundation
import Observation

/// The coaches in memory for the session, bounded: the least recently stored goes first. Cleared with the session,
/// so the next caller's pages start from their own reads. Observable through the coaches it holds: a page that
/// reads one it lacks is told when one is stored.
@Observable
final class InMemoryCoachCache: CoachCache, SessionObserver {
    private var coaches: [String: Coach] = [:]
    /// The ids by recency of their last store, the oldest first.
    @ObservationIgnored private var order: [String] = []
    private let limit: Int
    private let logger: any Logging

    init(logger: any Logging, limit: Int = AppConfig.Coaches.pageCacheLimit) {
        self.logger = logger
        self.limit = limit
    }

    func coach(id: String) -> Coach? {
        coaches[id]
    }

    func store(_ coach: Coach) {
        coaches[coach.id] = coach
        order.removeAll { $0 == coach.id }
        order.append(coach.id)
        while order.count > limit {
            let evicted = order.removeFirst()
            coaches[evicted] = nil
            logger.debug(.cache, "Coach \(evicted) left the coach cache (over \(limit) kept)")
        }
    }

    func remove(id: String) {
        coaches[id] = nil
        order.removeAll { $0 == id }
    }

    func sessionDidEnd() {
        logger.debug(.cache, "Coach cache cleared with the session (\(coaches.count) coaches)")
        coaches.removeAll()
        order.removeAll()
    }
}
