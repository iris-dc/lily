import Foundation

/// The weeks of a coach's starts to pick one from, as the view that draws them reads them: one week on screen,
/// the weeks around it a page away. The schedule behind "Book a session" and the page where a session's new
/// time is picked draw the same grid over different questions.
protocol CoachStartsPicking: AnyObject {
    /// The calendar the grid is drawn in: the device's week and zone.
    var calendar: Calendar { get }
    /// The zone the coach's hours are local to: a week in which the device's clock differs from it says whose
    /// clock the times are on.
    var coachZone: TimeZone { get }
    /// The weeks the page pages through, in order: from the week that holds today to the last that begins
    /// within the booking horizon. The week on screen is always one of them.
    var weeks: [WeekSpan] { get }
    /// The week on screen.
    var week: WeekSpan { get }
    /// What a week holds: nothing yet, its grid, no start at all, or why there is nothing. A week that was read
    /// ahead holds its grid before it comes on screen.
    func state(of week: WeekSpan) -> CoachScheduleState
    /// The start the caller chose, which stays chosen while its week is off screen; `nil` while nothing is
    /// chosen.
    var selectedStart: Date? { get }
    var canShowPreviousWeek: Bool { get }
    var canShowNextWeek: Bool { get }
    /// A tap on a cell: a free start is chosen, the chosen one let go again; nothing else is a choice.
    func select(_ cell: WeekGrid.Cell)
    /// Brings one of `weeks` on screen: the one the pages came to rest on.
    func show(_ week: WeekSpan)
    func showPreviousWeek()
    func showNextWeek()
    /// Pull-to-refresh and Try again: the week on screen is read again.
    func reload() async
}

extension CoachStartsPicking {
    /// Whether the device's clock differs from the coach's during `week`, so that week says whose clock its
    /// times are on.
    func showsOwnZone(in week: WeekSpan) -> Bool {
        week.isOnAnotherClock(than: coachZone)
    }

    /// The week the pages lead on to; `nil` on the last one.
    var nextWeek: WeekSpan? { canShowNextWeek ? week.next : nil }

    /// The week that holds the chosen start; `nil` while nothing is chosen.
    var chosenWeek: WeekSpan? {
        selectedStart.map { WeekSpan(containing: $0, calendar: calendar) }
    }

    func showNextWeek() {
        guard canShowNextWeek else { return }
        show(week.next)
    }

    func showPreviousWeek() {
        guard canShowPreviousWeek else { return }
        show(week.previous)
    }
}
