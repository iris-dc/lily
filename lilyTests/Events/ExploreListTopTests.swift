import CoreGraphics
import Testing
@testable import lily

/// Which measures of where Explore's list part starts take the filter section's animation (`ExploreListTop`): the
/// ones the section's coming or going made, under a state that stayed.
struct ExploreListTopTests {
    private func top(_ minY: CGFloat, _ state: EventListScreenState, section: Bool) -> ExploreListTop {
        ExploreListTop(minY: minY, standing: .init(state: state, showsFilterSection: section))
    }

    /// Reset under an empty or a failed list: the section leaves, the state stays, and what is centred under the
    /// header moves with the header.
    @Test(arguments: [EventListScreenState.empty, .failed, .loading, .filteredOut])
    func theSectionLeavingUnderAStateThatStaysMovesWithIt(state: EventListScreenState) {
        let narrowed = top(180, state, section: true)
        let reset = top(96, state, section: false)

        #expect(narrowed.movedForFilterSection(to: reset))
        #expect(reset.movedForFilterSection(to: narrowed), "and so does its coming")
    }

    /// The header growing (a carousel arrived) is no move of the section's.
    @Test func aMeasureUnderTheSameSectionCuts() {
        #expect(!top(96, .empty, section: false).movedForFilterSection(to: top(240, .empty, section: false)))
        #expect(!top(180, .empty, section: true).movedForFilterSection(to: top(320, .empty, section: true)))
    }

    /// Another state is another scroll, fading in: its first measure is no slide to follow.
    @Test func aMeasureUnderAnotherStateCuts() {
        #expect(!top(180, .filteredOut, section: true).movedForFilterSection(to: top(96, .list, section: false)))
    }

    /// A section that shows where the screen was measured without one arrives in the open, and comes in last; a
    /// screen that is only being built, or stood with its section, shows it at once.
    @Test func aSectionArrivesInTheOpenOnlyWhereTheScreenStoodWithoutOne() {
        #expect(top(96, .filteredOut, section: false).stoodWithoutFilterSection)
        #expect(!top(180, .loading, section: true).stoodWithoutFilterSection)
        #expect(!ExploreListTop().stoodWithoutFilterSection, "nothing stood before the first measure")
    }

    @Test func theFirstMeasureCuts() {
        #expect(!ExploreListTop().movedForFilterSection(to: top(180, .empty, section: true)))
        #expect(ExploreListTop().minY == 0)
    }
}
