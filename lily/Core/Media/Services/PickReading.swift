import Foundation

/// Reads what the photo library handed over, one pick after the other, in the order they were chosen. A pick
/// whose bytes cannot be had (a picture still in iCloud with no connection) is counted beside the ones that
/// could. Cancelled, it answers nothing: the page that asked is gone and its stack has moved on.
enum PickReading {
    /// The pictures that could be read, in the order picked, and how many picks gave none.
    nonisolated struct Outcome: Equatable, Sendable {
        let pictures: [Data]
        let unread: Int
    }

    static func read<Pick>(_ picks: [Pick], bytes: (Pick) async -> Data?) async -> Outcome? {
        var pictures: [Data] = []
        for pick in picks {
            if let data = await bytes(pick) { pictures.append(data) }
        }
        guard !Task.isCancelled else { return nil }
        return Outcome(pictures: pictures, unread: picks.count - pictures.count)
    }
}
