import CoreGraphics

/// The packing arithmetic behind `HoneycombLayout`, kept pure because `LayoutSubviews` cannot be built in a test and
/// two circles a few points into each other is the kind of bug that hides in exactly this code.
nonisolated enum HoneycombArrangement {
    struct Metrics: Equatable, Sendable {
        /// Circles in a wide row; the rows between hold one fewer.
        var columns: Int
        var diameter: CGFloat
    }

    /// Row pitch over circle pitch in a hexagonal packing: `sin 60°`.
    private static let rowPitchFraction: CGFloat = 0.75.squareRoot()
    /// A honeycomb needs two columns for the rows between to hold a circle.
    private static let fewestColumns = 2
    /// More columns than any window holds; it keeps a huge width convertible to a count.
    private static let mostColumns = 1_000

    /// As many columns as circles of `targetDiameter` fit across `width` with `gap` between them, never fewer than
    /// `minimumColumns`, and the diameter that fills the width exactly with that many (none when the width cannot
    /// hold the gaps); a width that is not finite, or nothing to count by, gives the fewest columns at the target
    /// diameter.
    static func metrics(width: CGFloat, targetDiameter: CGFloat, gap: CGFloat, minimumColumns: Int) -> Metrics {
        let fewest = max(minimumColumns, fewestColumns)
        let step = targetDiameter + gap
        guard width.isFinite, step > 0 else { return Metrics(columns: fewest, diameter: max(0, targetDiameter)) }
        let fitting = Int(min(max(0, (width + gap) / step), CGFloat(mostColumns)))
        let columns = max(fewest, fitting)
        return Metrics(columns: columns, diameter: max(0, (width - gap * CGFloat(columns - 1)) / CGFloat(columns)))
    }

    /// The width a wide row takes.
    static func width(of metrics: Metrics, gap: CGFloat) -> CGFloat {
        CGFloat(metrics.columns) * metrics.diameter + CGFloat(metrics.columns - 1) * gap
    }

    /// How many circles each row holds for `count` circles in order: wide and narrow rows in turn, the last one short
    /// when the circles run out.
    static func rowLengths(count: Int, columns: Int) -> [Int] {
        let wide = max(columns, fewestColumns)
        var lengths: [Int] = []
        var remaining = count
        while remaining > 0 {
            let capacity = lengths.count.isMultiple(of: 2) ? wide : wide - 1
            lengths.append(min(capacity, remaining))
            remaining -= capacity
        }
        return lengths
    }

    /// One circle and a row pitch per further row; nothing for no circles or circles of no size.
    static func height(count: Int, metrics: Metrics, gap: CGFloat) -> CGFloat {
        let rows = rowLengths(count: count, columns: metrics.columns).count
        guard rows > 0, metrics.diameter > 0 else { return 0 }
        return metrics.diameter + CGFloat(rows - 1) * (metrics.diameter + gap) * rowPitchFraction
    }

    /// The top-leading corner of each circle's square, in order. A narrow row sits half a step in, between the circles
    /// above it; a short last row moves in by whole steps only, as near the centre as that allows, because half a
    /// step more would put its circles straight under the row above, closer than a diameter.
    static func origins(count: Int, metrics: Metrics, gap: CGFloat) -> [CGPoint] {
        let wide = max(metrics.columns, fewestColumns)
        let step = metrics.diameter + gap
        var origins: [CGPoint] = []
        for (row, length) in rowLengths(count: count, columns: wide).enumerated() {
            let isWide = row.isMultiple(of: 2)
            let capacity = isWide ? wide : wide - 1
            let inset = (isWide ? 0 : step / 2) + CGFloat((capacity - length) / 2) * step
            for column in 0..<length {
                origins.append(CGPoint(x: inset + CGFloat(column) * step, y: CGFloat(row) * step * rowPitchFraction))
            }
        }
        return origins
    }
}
