import Foundation
import Observation

/// The coach's own schedule page: one week of the device's calendar as a grid of half hours, open or closed, with
/// the requested and the booked ones over them and the ones a proposed new time holds
/// (`GET /api/me/coach/schedule`). A tap on an open or closed half
/// hour toggles it on its date: the date's new hours are computed here and written as that date's override, the
/// grid showing them at once. A date with hours of its own can be returned to the general ones. Answers are kept
/// per week and made stale by any change to coaches, as on the booking page; nothing polls.
///
/// A tap is computed from the week on screen, so the week must be the truth when it is: the grid takes taps only
/// while its answer is current (read at the counter's version, or brought to it by this screen's own write alone),
/// never while a read is owed (a rule was edited, a day is being reset, a write failed). Reads and writes go out
/// one after another in the order they were asked, so an answer is never applied over a write sent after it, and
/// the writes waiting behind one that failed are not sent: they were computed over hours that never landed.
@Observable
final class CoachingScheduleViewModel {
    /// What one load is for: the view's task restarts when either part moves.
    struct LoadKey: Hashable {
        let week: CalendarDay
        let version: Int
    }

    struct Answer {
        /// What the grid shows: the week as it was last read, with this screen's edits since.
        var schedule: CoachSchedule
        /// The coach-changes version the answer is good for; `staleVersion` while a read is owed.
        var version: Int
    }

    /// The grid of the week on screen, kept until its schedule or the minute changes.
    private struct BuiltGrid {
        let week: CalendarDay
        let minute: Int
        let grid: WeekGrid
    }

    /// The calendar the grid is drawn in: the device's week and zone.
    let calendar: Calendar
    private(set) var week: WeekSpan
    /// A tap would have split its day into more stretches than a date may keep; cleared by the next edit and by
    /// another week.
    private(set) var hitStretchLimit = false
    /// The hours the coach asked to see whole, beyond the ones that hold something; kept while the page lives.
    private(set) var expandedRows: [ClosedRange<ClockTime>] = []
    var answers: [CalendarDay: Answer] = [:]
    private var failed: Set<CalendarDay> = []
    /// The read or write asked for last; the next one waits for it.
    private var lastAsked: Task<Void, Never>?
    /// Bumped by a write that failed: the writes that were waiting behind it are not sent.
    private var writeEpoch = 0
    @ObservationIgnored private var builtGrid: BuiltGrid?
    /// How often a grid was built, pinned by a test: once per answer, not once per cell.
    @ObservationIgnored private(set) var gridBuilds = 0
    private var hasLoggedOpen = false

    private let repository: any MyCoachRepository
    private let store: any CoachProfileStore
    let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    let now: () -> Date
    private let onOpenRequest: @MainActor (Booking) -> Void

    init(repository: any MyCoachRepository,
         store: any CoachProfileStore,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         calendar: Calendar = .current,
         now: @escaping () -> Date = { .now },
         onOpenRequest: @escaping @MainActor (Booking) -> Void = { _ in }) {
        self.repository = repository
        self.store = store
        self.changes = changes
        self.errorCenter = errorCenter
        self.logger = logger
        self.calendar = calendar
        self.now = now
        self.onOpenRequest = onOpenRequest
        week = WeekSpan(containing: now(), calendar: calendar)
    }

    var loadKey: LoadKey { LoadKey(week: week.first, version: changes.version) }

    var state: CoachScheduleState {
        if let grid { return .grid(grid) }
        return failed.contains(week.first) ? .failed : .loading
    }

    /// The week on screen as a grid; `nil` until its schedule answered. Every cell asks for it, so it is built
    /// once per schedule and minute (a request whose start passed leaves the grid).
    var grid: WeekGrid? {
        guard let schedule = answers[week.first]?.schedule else { return nil }
        let minute = Int(now().timeIntervalSinceReferenceDate / .minute)
        if let builtGrid, builtGrid.week == week.first, builtGrid.minute == minute { return builtGrid.grid }
        let editor = WeekGrid.EditorRows(whole: AppConfig.Coaches.scheduleEditorRows,
                                         margin: AppConfig.Coaches.scheduleEditorMargin,
                                         expanded: expandedRows)
        let grid = WeekGrid(schedule: schedule, span: week, now: now(), editor: editor)
        builtGrid = BuiltGrid(week: week.first, minute: minute, grid: grid)
        gridBuilds += 1
        return grid
    }

    /// Never before the week that holds today: a past date takes no hours.
    var canShowPreviousWeek: Bool { week.start > WeekSpan(containing: now(), calendar: calendar).start }
    /// Never a week that begins past the booking horizon: no date in it takes hours of its own.
    var canShowNextWeek: Bool { week.next.start <= now().addingTimeInterval(AppConfig.Coaches.bookingHorizon) }

    func showNextWeek() {
        guard canShowNextWeek else { return }
        show(week.next)
    }

    func showPreviousWeek() {
        guard canShowPreviousWeek else { return }
        show(week.previous)
    }

    /// Reads the week on screen unless the screen holds an answer that is still good; a stale one stays up until
    /// the new one lands, and a failure with nothing to show offers a retry.
    func load() async {
        logOpenOnce()
        await load(week, force: false)
    }

    /// Pull-to-refresh and Try again: every kept answer is stale, and the week on screen is read again.
    func reload() async {
        answers = answers.mapValues { Answer(schedule: $0.schedule, version: Self.staleVersion) }
        await load(week, force: true)
    }

    /// A tap on a gap's mark: the hours it stood for are drawn as rows, closed half hours to open.
    func expand(_ range: ClosedRange<ClockTime>) {
        expandedRows.append(range)
        builtGrid = nil
    }

    /// Whether a tap on the cell opens or closes it: an open or a closed half hour that has not begun, on a date
    /// inside the booking horizon, of a week that is current. A requested or booked one is no toggle, nor is one
    /// a proposed time holds, and nothing of the past is.
    func canToggle(day: Int, row: ClockTime) -> Bool {
        guard isCurrent, let grid, let schedule = answers[week.first]?.schedule else { return false }
        return canToggle(day: day, row: row, on: grid, of: schedule)
    }

    /// A tap on a cell. A requested half hour leads to its request, and one a proposed time holds to the
    /// booking it is proposed for, both on the Coaching pane; an open or closed one is toggled on its date,
    /// shown at once and written as that date's override. A failed write was reported by the store, and the week
    /// is read again so the grid shows what is stored.
    func tap(day: Int, row: ClockTime) async {
        guard let grid, let schedule = answers[week.first]?.schedule else { return }
        if let booking = grid.cell(day: day, row: row).waitingBooking {
            onOpenRequest(booking)
            return
        }
        guard isCurrent, canToggle(day: day, row: row, on: grid, of: schedule),
              let instant = grid.instant(day: day, row: row),
              let edit = schedule.toggling(instant) else { return }
        guard edit.hours.count <= AppConfig.Coaches.maxOverrideIntervals else {
            hitStretchLimit = true
            return
        }
        hitStretchLimit = false
        let span = week
        show(ScheduleDay(date: edit.date, hours: edit.hours, overridden: true), in: span)
        await write(in: span) { [store] in await store.setHours(edit.hours, on: edit.date) }
    }

    /// Returns the column's changed dates to the general hours, then reads the week again for what they now are.
    /// The week is no base for an edit until that read is in; the general hours the store knows are shown
    /// meanwhile.
    func resetDay(_ column: Int) async {
        let dates = changedDates(inColumn: column)
        guard !dates.isEmpty else { return }
        hitStretchLimit = false
        let span = week
        if let rules = store.coach?.weeklyHours {
            for date in dates {
                show(ScheduleDay(date: date, hours: rules.hours(onWeekday: date.weekday).merged, overridden: false), in: span)
            }
        }
        answers[span.first]?.version = Self.staleVersion
        await enqueue { [weak self, store] in
            var landed = true
            for date in dates {
                let reset = await store.resetHours(on: date)
                landed = landed && reset
            }
            guard let self else { return }
            if !landed { self.writeEpoch += 1 }
            await self.read(span, force: true)
        }
    }

    private static let staleVersion = -1

    private func show(_ span: WeekSpan) {
        week = span
        hitStretchLimit = false
    }

    /// Puts one date's hours into the kept answer of `span`, as the backend will answer them once written.
    private func show(_ day: ScheduleDay, in span: WeekSpan) {
        guard let answer = answers[span.first] else { return }
        let days = answer.schedule.days.map { $0.date == day.date ? day : $0 }
        answers[span.first]?.schedule = CoachSchedule(timeZone: answer.schedule.timeZone,
                                                      stepMinutes: answer.schedule.stepMinutes,
                                                      days: days,
                                                      bookings: answer.schedule.bookings)
        builtGrid = nil
    }

    /// Runs `work` after everything asked before it, reads and writes alike, in a task of its own: the view's
    /// task that asked may be cancelled (another week), the order may not.
    private func enqueue(_ work: @escaping () async -> Void) async {
        let previous = lastAsked
        let task = Task {
            await previous?.value
            await work()
        }
        lastAsked = task
        await task.value
    }

    /// One write, in its turn. Landed, the kept answer already shows it; it is good for the version the write
    /// moved the counter to only when nothing else moved the counter meanwhile, else it stays owed a read. Failed
    /// (the store reported it), the writes waiting behind it are called off and the week is read again. Answers
    /// whether it landed.
    @discardableResult
    private func write(in span: WeekSpan, _ send: @escaping () async -> Bool) async -> Bool {
        let epoch = writeEpoch
        var landed = false
        await enqueue { [weak self] in
            guard let self, epoch == self.writeEpoch else { return }
            let before = self.changes.version
            landed = await send()
            if !landed {
                self.writeEpoch += 1
                self.answers[span.first]?.version = Self.staleVersion
                await self.read(span, force: true)
            } else if self.answers[span.first]?.version == before, self.changes.version == before + 1 {
                self.answers[span.first]?.version = self.changes.version
            }
        }
        return landed
    }

    private func load(_ span: WeekSpan, force: Bool) async {
        await enqueue { [weak self] in await self?.read(span, force: force) }
    }

    /// One read of a week, in its turn: every write asked before it has been answered, so its answer is the
    /// week as stored and takes the kept one's place whole.
    private func read(_ span: WeekSpan, force: Bool) async {
        let version = changes.version
        guard force || answers[span.first]?.version != version else { return }
        let zone = store.coach?.zone ?? span.zone
        let query = span.query(in: zone)
        do {
            let schedule = try await repository.schedule(from: query.from, days: query.days)
            answers[span.first] = Answer(schedule: schedule, version: version)
            builtGrid = nil
            failed.remove(span.first)
            logger.info(.coaches, "Loaded the coach's schedule, week of \(span.first.wireText) "
                + "(\(schedule.bookings.count) bookings)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.error(.coaches, "Loading the coach's schedule, week of \(span.first.wireText), failed: \(error)")
            if answers[span.first] == nil { failed.insert(span.first) }
            errorCenter.report(error)
        }
    }

    /// One line per screen instance, however often the view's task restarts.
    private func logOpenOnce() {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.coaches, "The coach's schedule opened")
    }
}
