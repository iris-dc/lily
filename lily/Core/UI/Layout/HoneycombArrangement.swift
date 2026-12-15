import CoreGraphics

/// The packing arithmetic behind `HoneycombLayout`, kept pure because `LayoutSubviews` cannot be built in a test and
/// two circles a few points into each other is the kind of bug that hides in exactly this code.
nonisolated enum HoneycombArrangement {
    struct Metrics: Equatable, Sendable {
        /// Circles in a wide row; the rows between hold one fewer.
        var columns: Int
        var diameter: CGFloat
    }

    /// Where a row the circles do not fill stands.
    enum ShortRow: Sendable {
        /// In the middle, exactly: for a list drawn whole. Where that puts its circles straight under those of the
        /// row above (an odd number of free places), the row stands a full step under it, so they keep their gap.
        case centred
        /// At the leading edge, where the next circles would follow: for a list that unfolds, so no circle moves
        /// when it does.
        case leading
    }

    /// Row pitch over circle pitch in a hexagonal packing: `sin 60°`.
    private static let rowPitchFraction: CGFloat = 0.75.squareRoot()
    /// A honeycomb needs two columns for the rows between to hold a circle.
    private static let fewestColumns = 2
    /// More columns than any window holds; it keeps a huge width convertible to a count.
    private static let mostColumns = 1_000

    /// How many circles a wide row may hold: no fewer than `fewest`, which wins, and no more than `most` where
    /// one is given.
    struct Columns: Equatable, Sendable {
        var fewest: Int
        var most: Int?

        func clamped(_ fitting: Int) -> Int {
            let floor = max(fewest, fewestColumns)
            return max(floor, min(fitting, most ?? mostColumns))
        }
    }

    /// As many columns as circles of `targetDiameter` fit across `width` with `gap` between them, never fewer than
    /// `minimumColumns`, and the diameter that fills the width exactly with that many (none when the width cannot
    /// hold the gaps); a width that is not finite, or nothing to count by, gives the fewest columns at the target
    /// diameter.
    static func metrics(width: CGFloat, targetDiameter: CGFloat, gap: CGFloat, minimumColumns: Int) -> Metrics {
        metrics(width: width, targetDiameter: targetDiameter, gap: gap, columns: Columns(fewest: minimumColumns))
    }

    /// The same within `columns`: a list that may hold no more than so many across takes larger circles on a
    /// width that would hold another of the target diameter.
    static func metrics(width: CGFloat, targetDiameter: CGFloat, gap: CGFloat, columns limits: Columns) -> Metrics {
        let step = targetDiameter + gap
        guard width.isFinite, step > 0 else {
            return Metrics(columns: limits.clamped(0), diameter: max(0, targetDiameter))
        }
        let fitting = Int(min(max(0, (width + gap) / step), CGFloat(mostColumns)))
        let columns = limits.clamped(fitting)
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

    /// One circle and a row pitch per further row, and what a centred last row stands lower by; nothing for no
    /// circles or circles of no size.
    static func height(count: Int, metrics: Metrics, gap: CGFloat, shortRow: ShortRow = .centred) -> CGFloat {
        let lengths = rowLengths(count: count, columns: metrics.columns)
        guard !lengths.isEmpty, metrics.diameter > 0 else { return 0 }
        let step = metrics.diameter + gap
        return metrics.diameter + CGFloat(lengths.count - 1) * step * rowPitchFraction
            + lastRowDrop(lengths: lengths, columns: metrics.columns, step: step, shortRow: shortRow)
    }

    /// The top-leading corner of each circle's square, in order. A narrow row sits half a step in, between the circles
    /// above it; where a row the circles do not fill stands is `shortRow`'s.
    static func origins(count: Int, metrics: Metrics, gap: CGFloat, shortRow: ShortRow = .centred) -> [CGPoint] {
        let wide = max(metrics.columns, fewestColumns)
        let step = metrics.diameter + gap
        let lengths = rowLengths(count: count, columns: wide)
        let drop = lastRowDrop(lengths: lengths, columns: wide, step: step, shortRow: shortRow)
        var origins: [CGPoint] = []
        for (row, length) in lengths.enumerated() {
            let free = places(inRow: row, columns: wide) - length
            let inset = (row.isMultiple(of: 2) ? 0 : step / 2) + stepsIn(free: free, shortRow: shortRow) * step
            let top = CGFloat(row) * step * rowPitchFraction + (row == lengths.count - 1 ? drop : 0)
            for column in 0..<length {
                origins.append(CGPoint(x: inset + CGFloat(column) * step, y: top))
            }
        }
        return origins
    }

    private static func places(inRow row: Int, columns wide: Int) -> Int {
        row.isMultiple(of: 2) ? wide : wide - 1
    }

    /// How many steps a row with `free` places moves in from where a full row starts: none at the leading edge,
    /// half of them in the middle.
    private static func stepsIn(free: Int, shortRow: ShortRow) -> CGFloat {
        switch shortRow {
        case .leading: 0
        case .centred: CGFloat(free) / 2
        }
    }

    /// How much lower than a row pitch a centred last row stands. With an odd number of free places the middle is
    /// half a step off the honeycomb, straight under the circles of the row above: a full step under them keeps
    /// the gap a row pitch would not. A row that stands alone has none above.
    private static func lastRowDrop(lengths: [Int], columns wide: Int, step: CGFloat, shortRow: ShortRow) -> CGFloat {
        guard shortRow == .centred, lengths.count > 1, let last = lengths.last else { return 0 }
        let free = places(inRow: lengths.count - 1, columns: max(wide, fewestColumns)) - last
        return free.isMultiple(of: 2) ? 0 : step * (1 - rowPitchFraction)
    }
}
