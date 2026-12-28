import Foundation

/// The next free start of the coaches whose page was read a moment ago. A list card's start is the backend's
/// hint, which may trail a booking just made by up to `AppConfig.Coaches.nextFreeHintLifetime`; a coach's page
/// reads the calendar itself. So a list answered within that time of a page's read keeps the page's start for
/// that coach, and the card never offers again what was just taken.
nonisolated struct PageReadStarts: Sendable {
    private struct Read: Sendable {
        let nextFreeAt: Date?
        let at: Date
    }

    private var reads: [String: Read] = [:]

    mutating func note(_ coach: Coach, at moment: Date) {
        reads[coach.id] = Read(nextFreeAt: coach.nextFreeAt, at: moment)
    }

    /// `coaches` as the list answered them, each coach a page read lately with the start that page read. A
    /// read older than the hint may be is forgotten: the list's own start is as good by then.
    mutating func applied(to coaches: [Coach], at moment: Date) -> [Coach] {
        reads = reads.filter { moment.timeIntervalSince($0.value.at) < AppConfig.Coaches.nextFreeHintLifetime }
        guard !reads.isEmpty else { return coaches }
        return coaches.map { coach in
            guard let read = reads[coach.id], read.nextFreeAt != coach.nextFreeAt else { return coach }
            return coach.read(nextFreeAt: read.nextFreeAt, includingHours: true)
        }
    }

    mutating func reset() {
        reads = [:]
    }
}
