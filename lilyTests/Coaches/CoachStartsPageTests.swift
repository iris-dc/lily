import SwiftUI
import Testing
@testable import lily

/// What makes a page of starts draw again, and what it draws while the pages move: a page is the same while
/// its model and week are, a grid while its starts and the choice in it are, and neither is rebuilt by a move.
@MainActor
struct CoachStartsPageTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()

    /// The week on screen changing leaves every page what it was: the pager, drawn again with each move,
    /// rebuilds none. Another week, or another page's model, is another page.
    @Test func aPageIsTheSameWhateverWeekIsOnScreen() {
        let viewModel = harness.makeViewModel()
        let week = viewModel.week
        let page = CoachStartsPage(model: viewModel, week: week)

        viewModel.showNextWeek()
        #expect(viewModel.week != week && CoachStartsPage(model: viewModel, week: week) == page)
        #expect(CoachStartsPage(model: viewModel, week: week.next) != page)
        #expect(CoachStartsPage(model: harness.makeViewModel(), week: week) != page)
    }

    /// What a page draws is drawn again when its week's starts or the choice in them changed, and for nothing
    /// else: a week read elsewhere and a start chosen in another week hand it what it had.
    @Test func whatAPageDrawsIsTheSameWhileItsStartsAndItsChoiceAre() async throws {
        let viewModel = await harness.makeLoadedViewModel()
        let week = viewModel.week
        let state = viewModel.state
        let drawn = CoachStartsPageContent(model: viewModel, week: week, state: state, chosen: nil)

        viewModel.showNextWeek()
        await viewModel.load()
        let other = week.choice(Harness.tuesdayAtFour.addingTimeInterval(7 * .day))
        #expect(drawn == CoachStartsPageContent(model: viewModel, week: week, state: viewModel.state(of: week), chosen: other))
        #expect(drawn != CoachStartsPageContent(model: viewModel, week: week, state: state, chosen: Harness.tuesdayAtFour))
        #expect(drawn != CoachStartsPageContent(model: viewModel, week: week, state: .loading, chosen: nil))
    }

    /// A grid is drawn again when its starts change or the choice in it does, and for nothing else: the same
    /// starts read again, and whatever its buttons do, leave it as it stands.
    @Test func aGridIsDrawnAgainOnlyForItsStartsAndTheChoiceInIt() async throws {
        let viewModel = await harness.makeLoadedViewModel()
        let grid = try #require(viewModel.grid)
        let format = SessionTimeFormat(calendar: viewModel.calendar)
        let drawn = starts(grid, format: format)

        #expect(drawn == CoachStartsGrid(grid: grid, chosen: nil, format: format, listsDays: false) { viewModel.select($0) })
        #expect(drawn != starts(grid, chosen: Harness.tuesdayAtFour, format: format))
        #expect(drawn != CoachStartsGrid(grid: grid, chosen: nil, format: format, listsDays: true) { _ in })
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false)])
        harness.coaching.changes.recordChange()
        await viewModel.load()
        let taken = try #require(viewModel.grid)
        #expect(taken != grid && drawn != starts(taken, format: format))
    }

    private func starts(_ grid: WeekGrid, chosen: Date? = nil, format: SessionTimeFormat) -> CoachStartsGrid {
        CoachStartsGrid(grid: grid, chosen: chosen, format: format, listsDays: false) { _ in }
    }

    /// A start chosen in one week is a choice of that week's grid alone: the grids of the other weeks draw
    /// nothing for it, so choosing rebuilds one page.
    @Test func aStartIsTheChoiceOfItsOwnWeekOnly() async {
        let viewModel = await harness.makeLoadedViewModel()
        let week = viewModel.week

        #expect(week.choice(nil) == nil && week.choice(Harness.tuesdayAtFour) == Harness.tuesdayAtFour)
        #expect(week.next.choice(Harness.tuesdayAtFour) == nil && week.previous.choice(Harness.tuesdayAtFour) == nil)
        #expect(week.choice(week.end) == nil && week.choice(week.start) == week.start, "a week ends where the next begins")
    }

    /// Building a grid takes longer than a frame: while the pages move a page keeps what it draws, whatever
    /// was read for its week meanwhile, and takes that up once they stand.
    @Test func aPageTakesUpWhatWasReadOnceThePagesStand() async throws {
        let viewModel = await harness.makeLoadedViewModel()
        let read = CoachScheduleState.grid(try #require(viewModel.grid))

        #expect(CoachStartsPage.drawing(read, over: .loading, whilePagesMove: true) == .loading)
        #expect(CoachStartsPage.drawing(read, over: .loading, whilePagesMove: false) == read)
        #expect(CoachStartsPage.drawing(.failed, over: read, whilePagesMove: true) == read)
    }

    /// The rows fade under the head of the day columns by as much as has scrolled under it, up to the fade's
    /// height: at rest, and pulled down to refresh, nothing is dimmed, and no row is cut by the edge.
    @Test func theUpperFadeIsAsTallAsWhatScrolledUnderTheHead() {
        #expect(ScrollEdgeFades.top(scrolledBy: 0, limit: 32) == 0)
        #expect(ScrollEdgeFades.top(scrolledBy: -40, limit: 32) == 0, "pulled down")
        #expect(ScrollEdgeFades.top(scrolledBy: 9, limit: 32) == 9)
        #expect(ScrollEdgeFades.top(scrolledBy: 200, limit: 32) == 32)
    }
}
