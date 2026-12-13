import Foundation

nonisolated extension SessionPack {
    /// The share of the pack's sessions still to book, between nothing and all of it, whatever the counts say:
    /// what a meter of the pack fills on either side's card.
    var leftShare: Double {
        guard sessions > 0 else { return 0 }
        return min(max(Double(remaining) / Double(sessions), 0), 1)
    }
}
