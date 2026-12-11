import SwiftUI

/// Lays the drawn pages of the map's panel in one row by `MapPanelPaging`: each at the page's width, bottoms on
/// one line, the row as wide as it is offered and as tall as the tallest page in sight (the shown one and the two
/// whose edges show beside it).
struct MapPanelPagesLayout: Layout {
    let count: Int
    let shown: Int
    /// The index of the first subview: only the pages around the shown one are drawn.
    let first: Int
    /// The finger's sideways travel while it pages.
    let pull: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let page = pageProposal(for: proposal, in: width)
        let inSight = subviews.enumerated().filter { abs(first + $0.offset - shown) <= 1 }
        let height = inSight.map { $0.element.sizeThatFits(page).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let paging = MapPanelPaging(count: count, width: bounds.width)
        let page = pageProposal(for: proposal, in: bounds.width)
        for (offset, subview) in subviews.enumerated() {
            let origin = paging.origin(of: first + offset, shown: shown, pull: pull)
            subview.place(at: CGPoint(x: bounds.minX + origin, y: bounds.maxY), anchor: .bottomLeading, proposal: page)
        }
    }

    private func pageProposal(for proposal: ProposedViewSize, in width: CGFloat) -> ProposedViewSize {
        ProposedViewSize(width: MapPanelPaging(count: count, width: width).pageWidth, height: proposal.height)
    }
}
