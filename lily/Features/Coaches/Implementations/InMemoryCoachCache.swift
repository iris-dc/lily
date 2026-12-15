import Foundation
import Observation

/// The coaches in memory for the session, bounded: the least recently stored goes first, and what its area is
/// called goes with it. Cleared with the session, so the next caller's pages start from their own reads.
/// Observable through the coaches and the names it holds: a page that reads one it lacks is told when one is
/// stored.
@Observable
final class InMemoryCoachCache: CoachCache, SessionObserver {
    private var coaches: [String: Coach] = [:]
    /// What the surroundings of a kept coach's spot are called, by the coach's id, with the spot asked about.
    private var areaNames: [String: NamedArea] = [:]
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
            areaNames[evicted] = nil
            logger.debug(.cache, "Coach \(evicted) left the coach cache (over \(limit) kept)")
        }
    }

    func remove(id: String) {
        coaches[id] = nil
        areaNames[id] = nil
        order.removeAll { $0 == id }
    }

    func areaName(of coach: Coach) -> String? {
        guard let named = areaNames[coach.id], named.coordinate == coach.coordinate else { return nil }
        return named.name
    }

    func store(areaName name: String, of coach: Coach) {
        guard coaches[coach.id] != nil else { return }
        areaNames[coach.id] = NamedArea(coordinate: coach.coordinate, name: name)
    }

    func sessionDidEnd() {
        logger.debug(.cache, "Coach cache cleared with the session (\(coaches.count) coaches)")
        coaches.removeAll()
        areaNames.removeAll()
        order.removeAll()
    }
}
