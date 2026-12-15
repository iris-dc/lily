import CoreGraphics

/// Where the list's part starts in Explore's column, with what stood on screen when that was measured, so the
/// screen can tell a move the filter's section made from any other.
nonisolated struct ExploreListTop: Equatable, Sendable {
    /// What a measure was taken under.
    struct Standing: Equatable, Sendable {
        let state: EventListScreenState
        let showsFilterSection: Bool
    }

    /// How far down the scroll content the list's part starts, under the filter's section and the header.
    var minY: CGFloat = 0
    /// Nothing before the first measure.
    var standing: Standing?

    /// Whether the screen was last measured standing with no filter's section: one that shows now arrives in the
    /// open, where something else stood. Not before the first measure, while the screen is only being built.
    var stoodWithoutFilterSection: Bool {
        standing.map { !$0.showsFilterSection } ?? false
    }

    /// Whether `next` moved for the filter's section alone: the same state on screen, the section come or gone.
    /// The column animates that move and the measure of it arrives an update later, so it takes the same
    /// animation, or what is centred under the header would jump while the header slides. Any other measure cuts,
    /// as the first one does.
    func movedForFilterSection(to next: ExploreListTop) -> Bool {
        guard let standing, let nextStanding = next.standing else { return false }
        return standing.state == nextStanding.state && standing.showsFilterSection != nextStanding.showsFilterSection
    }
}
