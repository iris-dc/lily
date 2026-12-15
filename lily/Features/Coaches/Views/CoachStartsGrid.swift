import SwiftUI

/// The starts of one week as a person picks from them: a free start is a button that chooses it, a taken one
/// says so and does nothing, the chosen one stands in the accent. Seven columns while a time fits a column; day
/// by day at the accessibility type sizes. Equatable, and wrapped in `equatable()` by what draws it: it is
/// drawn again only when its grid or the choice in it changed, so a page that slides, a week read elsewhere
/// and a start chosen in another week leave it as it stands. It reads nothing of its surroundings by itself,
/// so nothing else can ask for it to be drawn again.
struct CoachStartsGrid: View, Equatable {
    let grid: WeekGrid
    /// The chosen start, where it is one of this week's.
    let chosen: Date?
    let format: SessionTimeFormat
    /// Day by day, not in seven columns: the accessibility type sizes.
    let listsDays: Bool
    let onSelect: (WeekGrid.Cell) -> Void

    private typealias Copy = AppBranding.Coaches.Schedule

    /// The closure is the page's and acts through its model.
    nonisolated static func == (lhs: CoachStartsGrid, rhs: CoachStartsGrid) -> Bool {
        lhs.grid == rhs.grid && lhs.chosen == rhs.chosen && lhs.listsDays == rhs.listsDays
            && lhs.format.calendar == rhs.format.calendar && lhs.format.locale == rhs.format.locale
    }

    var body: some View {
        cells
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachWeekGrid)
    }

    @ViewBuilder private var cells: some View {
        if listsDays {
            CoachWeekDaysView(grid: grid, format: format) { slot($0, day: $1, row: $2) }
        } else {
            CoachWeekGridView(grid: grid, format: format) { slot($0, day: $1, row: $2) }
        }
    }

    /// A free start is a button that chooses it; a taken one says so and does nothing; the rest is a closed cell.
    @ViewBuilder
    private func slot(_ cell: WeekGrid.Cell, day: Int, row: ClockTime) -> some View {
        switch cell {
        case .free(let start):
            let isChosen = start == chosen
            Button {
                onSelect(cell)
            } label: {
                CoachSlotCell(look: isChosen ? .chosen : .free, label: format.cellTime(start))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken(start))
            .accessibilityAddTraits(isChosen ? .isSelected : [])
            .accessibilityIdentifier(AccessibilityIdentifiers.coachSlot(day: day, time: row.wireText, isFree: true))
        case .taken(let start):
            CoachSlotCell(look: .taken, label: format.cellTime(start))
                .accessibilityElement()
                .accessibilityLabel(AppBranding.Groups.caption([spoken(start), Copy.taken]))
                .accessibilityIdentifier(AccessibilityIdentifiers.coachSlot(day: day, time: row.wireText, isFree: false))
        case .closed, .open, .requested, .booked, .proposed:
            CoachSlotCell(look: .closed)
                .accessibilityHidden(true)
        }
    }

    /// A start as VoiceOver reads its cell: the day and the full time.
    private func spoken(_ start: Date) -> String {
        [format.day(start), format.time(start)].joined(separator: Copy.dayTimeSeparator)
    }
}
