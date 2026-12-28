import Foundation

/// What a screen's copy of one thing was read for: the count of changes it reflects (`ChangeTracker`), the stay of
/// the app it was asked in (`AppStays`), and when. The copy is owed a read once any of the three moved on: a
/// change was recorded since; the app was in the background since, and what happened meanwhile reaches a screen
/// by no notice; or the copy is older than the lists' TTL, since a live event reaches only a room the app holds
/// subscribed. A screen asks on its own occasions (it appears, the app is on it again, its reader turns to
/// another part of it), never on a timer.
nonisolated struct ReadStamp: Equatable, Sendable {
    let version: Int
    let stay: Int
    let at: Date

    /// Why a copy stamped with this is owed a read at `current`, in a log's words; `nil` while it stands.
    func staleness(at current: ReadStamp, staleAfter: TimeInterval = AppConfig.Lists.staleAfter) -> String? {
        if version != current.version { return "changed elsewhere" }
        if stay != current.stay { return "read before the app's last return" }
        if current.at.timeIntervalSince(at) >= staleAfter { return "older than TTL" }
        return nil
    }
}
