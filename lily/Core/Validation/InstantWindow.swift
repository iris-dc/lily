import Foundation

/// The span around now an instant sent for a game, a tournament or a match may lie in, its two ends included. The
/// backend holds every such instant to its own (`backend`), the forms to a narrower one (`forms`).
nonisolated struct InstantWindow: Equatable, Sendable {
    let past: TimeInterval
    let future: TimeInterval

    /// What the pickers offer and the drafts accept.
    static let forms = InstantWindow(past: AppConfig.TimeWindow.past, future: AppConfig.TimeWindow.future)
    /// What the backend takes; the mocks refuse outside of it.
    static let backend = InstantWindow(past: AppConfig.TimeWindow.backendPast, future: AppConfig.TimeWindow.backendFuture)

    func earliest(now: Date) -> Date { now.addingTimeInterval(-past) }
    func latest(now: Date) -> Date { now.addingTimeInterval(future) }

    func admits(_ instant: Date, now: Date) -> Bool {
        instant >= earliest(now: now) && instant <= latest(now: now)
    }

    /// An absent instant passes, and so does one an edit sends back as stored (`isKept`): it is no new instant.
    func admits(_ instant: Date?, keeping stored: Date?, now: Date) -> Bool {
        guard let instant else { return true }
        return Self.isKept(instant, stored: stored) || admits(instant, now: now)
    }

    /// Whether `instant` is the stored one sent back unchanged, which the backend keeps however far from now it
    /// lies, as long as the stored one is in the kept range. The two are compared at the second, as it stores them.
    static func isKept(_ instant: Date, stored: Date?) -> Bool {
        guard let stored, stored >= AppConfig.TimeWindow.keptFrom, stored <= AppConfig.TimeWindow.keptUntil else {
            return false
        }
        return isSameSecond(instant, stored)
    }

    static func isSameSecond(_ lhs: Date, _ rhs: Date) -> Bool {
        lhs.timeIntervalSince1970.rounded(.down) == rhs.timeIntervalSince1970.rounded(.down)
    }

    /// The first time a picker offers for a new instant that may lie in the past: a little inside `earliest`.
    func pickerEarliest(now: Date) -> Date {
        earliest(now: now).addingTimeInterval(AppConfig.TimeWindow.pickerMargin)
    }
}
