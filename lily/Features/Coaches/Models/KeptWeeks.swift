import Foundation

/// One read of a coach's starts: the weeks of the device its answer fills and the coach's dates it asks for.
nonisolated struct StartsRead: Hashable, Sendable {
    /// The week the read is for.
    let week: WeekSpan
    /// The week after it, where one request holds both.
    let following: WeekSpan?
    let from: CalendarDay
    let days: Int
    /// A read of a week that is not on screen: nobody waits for it, so its failure is told to nobody.
    let isAhead: Bool

    /// The weeks the answer fills, in order.
    var weeks: [WeekSpan] { following.map { [week, $0] } ?? [week] }
}

/// The starts a page of starts has read, week by week of the device's calendar, and what it reads next. An
/// answer is kept with the coach-changes version it was asked at: a change anywhere makes it stale, and a stale
/// week keeps its grid until it is read again. The week on screen is read with the week after it in one request
/// where the days one request may ask for hold both, so the neighbour is there before it slides in; a week kept
/// fresh is never asked for again. A failed read marks only a week on screen that has nothing to show.
nonisolated struct KeptWeeks: Sendable {
    private struct Answer: Sendable {
        let grid: WeekGrid
        /// The coach-changes version the answer was asked at.
        let version: Int
    }

    private var answers: [CalendarDay: Answer] = [:]
    private var failed: Set<CalendarDay> = []

    private static let staleVersion = -1

    /// What a page shows for a week: nothing yet, its grid, no start at all, or why there is nothing.
    func state(of week: WeekSpan) -> CoachScheduleState {
        if let answer = answers[week.first] { return answer.grid.isEmpty ? .empty : .grid(answer.grid) }
        return failed.contains(week.first) ? .failed : .loading
    }

    /// The grid kept for a week, fresh or stale.
    func grid(of week: WeekSpan) -> WeekGrid? {
        answers[week.first]?.grid
    }

    func isFresh(_ week: WeekSpan, at version: Int) -> Bool {
        answers[week.first]?.version == version
    }

    /// The read that brings the week on screen, `nil` while its answer is fresh. It brings `next`, the week the
    /// pages lead on to, in the same request where that one is not fresh either and the request may ask for the
    /// days of both.
    func read(showing week: WeekSpan, next: WeekSpan?, at version: Int, in coachZone: TimeZone) -> StartsRead? {
        guard !isFresh(week, at: version) else { return nil }
        if let next, !isFresh(next, at: version) {
            let both = week.query(through: next, in: coachZone)
            if AppConfig.Coaches.daysPerRequestRange.contains(both.days) {
                return StartsRead(week: week, following: next, from: both.from, days: both.days, isAhead: false)
            }
        }
        let one = week.query(in: coachZone)
        return StartsRead(week: week, following: nil, from: one.from, days: one.days, isAhead: false)
    }

    /// The read of a week off screen that the page leans on (the one the pages lead on to, the one that holds
    /// the choice), `nil` while there is no such week, while its answer is fresh, and while the week on screen
    /// is not: a read that failed for the week on screen is not followed by one nobody waits for.
    func readAhead(of ahead: WeekSpan?, showing week: WeekSpan, at version: Int, in coachZone: TimeZone) -> StartsRead? {
        guard let ahead, ahead != week, isFresh(week, at: version), !isFresh(ahead, at: version) else { return nil }
        let one = ahead.query(in: coachZone)
        return StartsRead(week: ahead, following: nil, from: one.from, days: one.days, isAhead: true)
    }

    /// Keeps an answer: each week of the read takes the starts that fall in it, up to `horizon`.
    mutating func keep(_ slots: [CoachSlot], of read: StartsRead, at version: Int, horizon: Date) {
        for week in read.weeks {
            answers[week.first] = Answer(grid: WeekGrid(slots: slots, span: week, horizon: horizon), version: version)
            failed.remove(week.first)
        }
    }

    /// A read failed. The week on screen offers a retry when it has nothing to show; a week read along with it,
    /// or ahead of it, is asked for again once it is the one on screen.
    mutating func fail(_ read: StartsRead) {
        guard !read.isAhead, answers[read.week.first] == nil else { return }
        failed.insert(read.week.first)
    }

    /// Pull-to-refresh and Try again: every kept answer is stale, its grid staying up until it is read again,
    /// and a week whose read failed is tried again.
    func renewed() -> KeptWeeks {
        var renewed = self
        renewed.answers = answers.mapValues { Answer(grid: $0.grid, version: Self.staleVersion) }
        renewed.failed = []
        return renewed
    }
}
