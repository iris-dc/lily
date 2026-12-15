import SwiftUI

/// How tall a column of a scrolling page stands when what it holds grows shorter. A page that stands at its
/// end and loses a card, folds a section or shortens a list would be pulled down by the scroll view in one
/// frame. The column keeps the height that keeps the page where it is and gives it up along the motion its
/// cards settle in, so the page glides to its new end; at rest it is as tall as what it holds, and the page
/// never stands on empty room. Where nothing may move the column keeps nothing: the page cuts to its new end.
nonisolated enum FootHold {
    /// The height the column stands at while it gives nothing up. What it holds needs `natural`; it stood
    /// `stood` high before; `reach` is how tall it must be for its foot to stand at the foot of the screen as
    /// the page is scrolled now (`nil` while that is not known, or while nothing is to be kept); and the page
    /// keeps `under` under the column, which the column need not make up for.
    static func height(natural: CGFloat, stood: CGFloat, reach: CGFloat?, under: CGFloat) -> CGFloat {
        guard let reach else { return natural }
        return max(natural, min(stood, reach - under))
    }

    /// The height it stands at while it gives a held height up: from `held`, the height it rested at, down to
    /// `natural` as `given` goes from none (0) to all (1). Where the page is scrolled is not asked: the page
    /// moves as the column shortens, and a height that followed the page would run ahead of the cards.
    static func height(natural: CGFloat, held: CGFloat, given: CGFloat) -> CGFloat {
        guard held > natural else { return natural }
        return natural + (held - natural) * (1 - min(max(given, 0), 1))
    }
}

/// What a held column remembers from one layout to the next, and the height it stands at by it.
nonisolated struct HeldFoot: Equatable, Sendable {
    /// How tall the column was last laid out.
    private(set) var stood: CGFloat = 0
    /// How tall it was last laid out while it gave nothing up: what a height is given up from.
    private(set) var rested: CGFloat = 0

    /// How tall the column stands over what needs `natural`. `given` is how much of a held height is given
    /// up: none while the column stands, then from none to all along the settle.
    func height(natural: CGFloat, reach: CGFloat?, under: CGFloat, given: CGFloat) -> CGFloat {
        given > 0
            ? FootHold.height(natural: natural, held: rested, given: given)
            : FootHold.height(natural: natural, stood: stood, reach: reach, under: under)
    }

    /// The column was laid out `height` high with `given` of a held height given up.
    mutating func placed(at height: CGFloat, given: CGFloat) {
        stood = height
        if given <= 0 { rested = height }
    }
}

/// The releases of a held height that are under way. A change that comes while one runs starts another, which
/// ends at once since the height is already on its way: only the end of the last one under way hands the
/// column back to what it holds, or the first run would be cut short where it had got to.
nonisolated struct FootReleases: Equatable, Sendable {
    private(set) var underWay = 0

    mutating func begin() {
        underWay += 1
    }

    /// One has ended; whether none is left under way.
    mutating func end() -> Bool {
        underWay = max(underWay - 1, 0)
        return underWay == 0
    }
}

/// Lays its one view out from its top at the height `HeldFoot` gives it, remembering how tall it stood. The
/// view is measured by the proposals the page makes for the column and placed by the column's width, as a
/// scrolling page places the column itself: a list is measured no more often under the column than without it.
struct HeldFootLayout: Layout {
    /// How tall the column must be for its foot to stand at the foot of the scroll view, as it is scrolled now;
    /// `nil` where the column keeps nothing.
    let reach: CGFloat?
    /// What the page keeps under the column.
    var under: CGFloat = 0
    /// How much of a held height is given up: animated from none to all while the column's cards settle.
    var given: CGFloat = 0

    var animatableData: CGFloat {
        get { given }
        set { given = newValue }
    }

    func makeCache(subviews: Subviews) -> HeldFoot { HeldFoot() }

    /// Kept through a change of what the column holds: that change is what the height is held against.
    func updateCache(_ cache: inout HeldFoot, subviews: Subviews) {}

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout HeldFoot) -> CGSize {
        guard let column = subviews.first else { return .zero }
        let natural = column.sizeThatFits(proposal)
        let height = cache.height(natural: natural.height, reach: reach, under: under, given: given)
        return CGSize(width: natural.width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout HeldFoot) {
        cache.placed(at: bounds.height, given: given)
        let column = ProposedViewSize(width: bounds.width, height: nil)
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: column)
    }
}
