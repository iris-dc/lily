import SwiftUI

/// What a how-full bar is filled with and how far: the accent, amber when nearly full, muted when full, over a
/// share held between nothing and all of the bar, whatever the count on the wire says.
enum CapacityFill {
    static func style(isFull: Bool, isNearlyFull: Bool) -> AnyShapeStyle {
        if isFull { return AnyShapeStyle(.secondary) }
        if isNearlyFull { return AnyShapeStyle(Color.lilySecondary) }
        return AnyShapeStyle(Color.lilyAccent)
    }

    /// `ratio` as a share of the bar's width; what is no number fills nothing.
    nonisolated static func share(_ ratio: Double) -> Double {
        guard !ratio.isNaN else { return 0 }
        return min(max(ratio, 0), 1)
    }
}
