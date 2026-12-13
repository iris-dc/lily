import Foundation

/// A week of a coach's starts to pick one from, as the view that draws it reads it. The schedule behind "Book a
/// session" and the page where a session's new time is picked draw the same grid over different questions.
protocol CoachStartsPicking: AnyObject {
    /// The calendar the grid is drawn in: the device's week and zone.
    var calendar: Calendar { get }
    var week: WeekSpan { get }
    /// What the week on screen holds: nothing yet, its grid, no start at all, or why there is nothing.
    var state: CoachScheduleState { get }
    /// The start the caller chose; `nil` while nothing is chosen.
    var selectedStart: Date? { get }
    /// Whether the device's clock differs from the coach's during the week on screen, so the page says whose
    /// clock the times are on.
    var showsOwnZone: Bool { get }
    var canShowPreviousWeek: Bool { get }
    var canShowNextWeek: Bool { get }
    /// A tap on a cell: a free start is chosen, the chosen one let go again; nothing else is a choice.
    func select(_ cell: WeekGrid.Cell)
    func showPreviousWeek()
    func showNextWeek()
    /// Pull-to-refresh and Try again: the week on screen is read again.
    func reload() async
}

extension CoachStartsPicking {
    func isSelected(_ cell: WeekGrid.Cell) -> Bool {
        guard let selectedStart else { return false }
        return cell == .free(startsAt: selectedStart)
    }
}
