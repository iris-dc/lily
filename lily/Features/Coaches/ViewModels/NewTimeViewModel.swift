import Foundation
import Observation

/// The page where another start is picked for a session: the starts this booking could move to
/// (`BookingRepository.moveSlots`), for its own length, with its own half hours free and whether or not its coach
/// still takes new requests, a week of the device's calendar at a time, opening on the week the session stands
/// in. The start the session has is never one to pick, whatever the read says. Answers are kept per week while
/// the screen lives; a change to anything of coaches makes them stale, and the week on screen is read again
/// while its old grid stays up. The choice is always a free start of the grid on screen: another week lets it
/// go, and so does an answer that no longer offers it. The chosen start is proposed through the booking writer.
/// The page is left for the session's own, with the booking as it then stands, once it has nothing more to
/// offer: the proposal landed, or the booking can take no new time any more or is gone, which the popup said.
/// After any other refusal, which the writer reported, the page stays and its starts are read again.
@Observable
final class NewTimeViewModel: CoachStartsPicking {
    /// What one load is for: the view's task restarts when either part moves.
    struct LoadKey: Hashable {
        let week: CalendarDay
        let version: Int
    }

    private struct Answer {
        let grid: WeekGrid
        /// The coach-changes version the answer was asked at.
        let version: Int
    }

    /// How the booking stands after a refusal, as far as the picking goes.
    private enum Standing {
        /// It can still take a new time, or nothing was learnt of it: the picking goes on.
        case movable
        /// It can take none any more: another proposal waits, it was called off, or it has begun.
        case settled(Booking)
        /// The backend no longer has it for the caller.
        case gone
    }

    /// The session as the page it was opened from held it.
    let booking: Booking
    /// The side the caller is on.
    let role: BookingRole
    /// The calendar the grid is drawn in: the device's week and zone.
    let calendar: Calendar
    private(set) var week: WeekSpan
    private(set) var selectedStart: Date?
    /// The proposal is out. The button stays as it is; a second tap is dropped, and the choice stands.
    private(set) var isProposing = false
    /// The page is being left for the session's own: nothing here is read or sent again.
    private(set) var hasLeft = false
    private var answers: [CalendarDay: Answer] = [:]
    private var failed: Set<CalendarDay> = []
    private var hasLoggedOpen = false

    private let bookings: any BookingRepository
    private let writer: any BookingWriting
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let now: () -> Date
    /// Where the page leads once it has nothing more to offer: back to the session's page, by the tab's path,
    /// with the booking as it now stands, or `nil` for one that is gone.
    private let onLeave: (Booking?) -> Void

    init(destination: NewTimeDestination,
         bookings: any BookingRepository,
         writer: any BookingWriting,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         calendar: Calendar = .current,
         now: @escaping () -> Date = { .now },
         onLeave: @escaping (Booking?) -> Void = { _ in }) {
        booking = destination.booking
        role = destination.role
        self.bookings = bookings
        self.writer = writer
        self.changes = changes
        self.errorCenter = errorCenter
        self.logger = logger
        self.calendar = calendar
        self.now = now
        self.onLeave = onLeave
        // A session is mostly moved by hours or a day, so the page opens where the session stands.
        week = WeekSpan(containing: max(destination.booking.startsAt, now()), calendar: calendar)
    }

    var loadKey: LoadKey { LoadKey(week: week.first, version: changes.version) }

    var state: CoachScheduleState {
        if let answer = answers[week.first] { return answer.grid.isEmpty ? .empty : .grid(answer.grid) }
        return failed.contains(week.first) ? .failed : .loading
    }

    /// When the session would end at the chosen start: it keeps its length.
    var selectedEnd: Date? {
        selectedStart?.addingTimeInterval(booking.endsAt.timeIntervalSince(booking.startsAt))
    }

    var showsOwnZone: Bool { week.isOnAnotherClock(than: booking.zone) }
    var canShowPreviousWeek: Bool { week.hasPrevious(at: now(), calendar: calendar) }
    var canShowNextWeek: Bool { week.hasNext(at: now()) }

    /// A tap on a cell: a free start is chosen, the chosen one let go again; nothing else is a choice, and the
    /// start the session has never is. The choice stands while it is being proposed.
    func select(_ cell: WeekGrid.Cell) {
        guard !isProposing, case .free(let start) = cell, start != booking.startsAt else { return }
        selectedStart = selectedStart == start ? nil : start
    }

    func showNextWeek() {
        guard canShowNextWeek else { return }
        show(week.next)
    }

    func showPreviousWeek() {
        guard canShowPreviousWeek else { return }
        show(week.previous)
    }

    /// Reads the starts of the week on screen unless the screen holds an answer that is still good. An answer
    /// made stale by a change stays on screen until the new one lands; a failure with nothing to show offers a
    /// retry, which a booking that is gone could never pass: that one is reported and the page is left.
    func load() async {
        logOpenOnce()
        guard !hasLeft else { return }
        let (span, version) = (week, changes.version)
        guard answers[span.first]?.version != version else { return }
        let query = span.query(in: booking.zone)
        do {
            let slots = try await bookings.moveSlots(bookingID: booking.id, from: query.from, days: query.days)
            let horizon = now().addingTimeInterval(AppConfig.Coaches.bookingHorizon)
            answers[span.first] = Answer(grid: WeekGrid(slots: newTimes(in: slots), span: span, horizon: horizon),
                                         version: version)
            failed.remove(span.first)
            logger.info(.coaches, "Loaded \(slots.slots.count) starts for a new time of booking \(booking.id), "
                + "week of \(span.first.wireText)")
            dropChoiceIfGone()
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.error(.coaches, "Loading the starts for a new time of booking \(booking.id), "
                + "week of \(span.first.wireText) failed: \(error)")
            errorCenter.report(error)
            if AppError.wrapping(error) == .bookingNotFound {
                leave(with: nil)
            } else if answers[span.first] == nil {
                failed.insert(span.first)
            }
        }
    }

    /// Pull-to-refresh and Try again: every kept answer is stale, and the week on screen is read again.
    func reload() async {
        answers = answers.mapValues { Answer(grid: $0.grid, version: Self.staleVersion) }
        failed.remove(week.first)
        await load()
    }

    /// Proposes the chosen start as the session's new time and answers whether the proposal landed. With the
    /// booking in hand the page is left. Without one the writer reported why, and what follows is judged by
    /// how the booking then stands (`settle`).
    @discardableResult
    func propose() async -> Bool {
        guard let start = selectedStart, !isProposing, !hasLeft else { return false }
        isProposing = true
        defer { isProposing = false }
        let before = changes.version
        guard let proposed = await writer.propose(booking, startsAt: start) else {
            await settle(refusedAt: before)
            return false
        }
        logger.info(.coaches, "New time of booking \(booking.id) proposed by the \(role.wireName); leading back to the session")
        leave(with: proposed)
        return true
    }

    private static let staleVersion = -1

    /// After a refusal: a booking that can take no new time any more, or is gone, ends the picking, and the page
    /// is left for the session's own, which shows why. Otherwise the page stays: a refusal the booking earned
    /// was told to every screen as a change, which the view's task reads on; a start somebody took meanwhile
    /// changed nothing anyone was told of, so the starts are read again here.
    private func settle(refusedAt before: Int) async {
        switch await standing() {
        case .settled(let fresh):
            logger.info(.coaches, "Booking \(booking.id) can take no new time any more; leading back to the session")
            leave(with: fresh)
        case .gone:
            logger.warning(.coaches, "Booking \(booking.id) is gone; leading back to the session")
            leave(with: nil)
        case .movable:
            logger.debug(.coaches, "Booking \(booking.id) took no new time; its starts are read again")
            if changes.version == before { await reload() }
        }
    }

    /// Reads the booking after a refusal, quietly: the writer reported the refusal, and a read that fails
    /// leaves the picking as it was.
    private func standing() async -> Standing {
        do {
            let fresh = try await bookings.booking(id: booking.id)
            return fresh.canPropose(as: role, now: now()) ? .movable : .settled(fresh)
        } catch AppError.bookingNotFound {
            return .gone
        } catch {
            logger.debug(.coaches, "Reading booking \(booking.id) after its refused new time failed: \(error)")
            return .movable
        }
    }

    /// Leaves the page, once, handing on the booking as it stands.
    private func leave(with fresh: Booking?) {
        guard !hasLeft else { return }
        hasLeft = true
        onLeave(fresh)
    }

    /// The answer's starts, the one the session has never free among them: it is no new time.
    private func newTimes(in slots: CoachSlots) -> [CoachSlot] {
        slots.slots.map { $0.startsAt == booking.startsAt ? CoachSlot(startsAt: $0.startsAt, free: false) : $0 }
    }

    private func show(_ span: WeekSpan) {
        guard !isProposing else { return }
        week = span
        selectedStart = nil
    }

    /// A choice the newest answer no longer offers is dropped.
    private func dropChoiceIfGone() {
        guard let selectedStart, let answer = answers[week.first], !answer.grid.isFree(selectedStart) else { return }
        self.selectedStart = nil
        logger.info(.coaches, "The start chosen for a new time of booking \(booking.id) is no longer free; the choice is dropped")
    }

    /// One line per screen instance, however often the view's task restarts.
    private func logOpenOnce() {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.coaches, "New time of booking \(booking.id) opened by the \(role.wireName)")
    }
}
