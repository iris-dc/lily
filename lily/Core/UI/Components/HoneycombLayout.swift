import SwiftUI

/// Packs equal circles like a honeycomb across the width it is given: as many columns as circles of `targetDiameter`
/// fit, each row set half a step into the one above. The packing rules are `HoneycombArrangement`'s; this is the
/// `Layout` adapter, which proposes every subview the square its circle fills.
struct HoneycombLayout: Layout {
    var targetDiameter: CGFloat
    var gap: CGFloat = DesignTokens.Spacing.sm
    var minimumColumns = 2
    /// The most circles a wide row holds, where a list is to stand no more than so many across.
    var maximumColumns: Int?
    /// Where a row the circles do not fill stands; a list that unfolds keeps it at the leading edge.
    var shortRow: HoneycombArrangement.ShortRow = .centred

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        let metrics = metrics(in: width ?? .infinity)
        return CGSize(width: width ?? HoneycombArrangement.width(of: metrics, gap: gap),
                      height: HoneycombArrangement.height(count: subviews.count,
                                                          metrics: metrics,
                                                          gap: gap,
                                                          shortRow: shortRow))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let metrics = metrics(in: bounds.width)
        let side = ProposedViewSize(width: metrics.diameter, height: metrics.diameter)
        let radius = metrics.diameter / 2
        let origins = HoneycombArrangement.origins(count: subviews.count, metrics: metrics, gap: gap, shortRow: shortRow)
        for (subview, origin) in zip(subviews, origins) {
            subview.place(at: CGPoint(x: bounds.minX + origin.x + radius, y: bounds.minY + origin.y + radius),
                          anchor: .center,
                          proposal: side)
        }
    }

    private func metrics(in width: CGFloat) -> HoneycombArrangement.Metrics {
        HoneycombArrangement.metrics(width: width,
                                     targetDiameter: targetDiameter,
                                     gap: gap,
                                     columns: .init(fewest: minimumColumns, most: maximumColumns))
    }
}
