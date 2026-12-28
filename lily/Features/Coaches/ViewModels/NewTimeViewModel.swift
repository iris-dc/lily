import Foundation
import Observation

/// The page where another start is picked for a session: the starts this booking could move to
/// (`BookingRepository.moveSlots`), for its own length, with its own half hours free and whether or not its coach
/// still takes new requests, a week of the device's calendar at a time, opening on the week the session stands
/// in. The start the session has is never one to pick, whatever the read says. The weeks lie side by side as
/// pages (`weeks`), and the week after the one on screen is read with it, or as soon as it is the next, so it is
/// there before it slides in; so is the week before, once, where the page opens a page in (`+Starts`). The
/// reads are the page's own, so a move onto a week whose read is out waits for that read and asks for nothing
/// twice. Answers are kept per week while the screen lives (`KeptWeeks`); a change to
/// anything of coaches makes them stale, and so does the app's return from the background (`startsVersion`),
/// and the week on screen is read again while its old grid stays up. The
/// choice is a free start and stays while its week is off screen; an answer for its week that no longer offers
/// it lets it go. The chosen start is proposed through the booking writer.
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
    /// The starts read so far, week by week.
    var kept = KeptWeeks()
    /// The reads of the starts that are out: the page's own, so a move takes none of them down (`+Starts`).
    let reads = StartsFlight()
    /// The week before the one the page opened on, where it opened a page in, until it is read ahead: the one
    /// way back that would otherwise slide in empty.
    var weekBeforeOpening: WeekSpan?
    private var hasLoggedOpen = false

    let bookings: any BookingRepository
    private let writer: any BookingWriting
    let changes: ChangeTracker
    let errorCenter: ErrorCenter
    let logger: any Logging
    let now: () -> Date
    /// The stay of the app (`AppStays`): what was read in an earlier one is stale.
    let stay: () -> Int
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
         stay: @escaping () -> Int = { 0 },
         onLeave: @escaping (Booking?) -> Void = { _ in }) {
        booking = destination.booking
        self.stay = stay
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
        let opened = WeekSpan(containing: max(destination.booking.startsAt, now()), calendar: calendar)
        week = opened
        weekBeforeOpening = opened.hasPrevious(at: now(), calendar: calendar) ? opened.previous : nil
    }

    var loadKey: LoadKey { LoadKey(week: week.first, version: changes.version) }

    var coachZone: TimeZone { booking.zone }

    /// From the week that holds today to the last that begins within the booking horizon.
    var weeks: [WeekSpan] { week.pageable(at: now(), calendar: calendar) }

    func state(of week: WeekSpan) -> CoachScheduleState {
        kept.state(of: week)
    }

    /// When the session would end at the chosen start: it keeps its length.
    var selectedEnd: Date? {
        selectedStart?.addingTimeInterval(booking.endsAt.timeIntervalSince(booking.startsAt))
    }

    var canShowPreviousWeek: Bool { week.hasPrevious(at: now(), calendar: calendar) }
    var canShowNextWeek: Bool { week.hasNext(at: now()) }

    /// A tap on a cell: a free start is chosen, the chosen one let go again; nothing else is a choice, and the
    /// start the session has never is. The choice stands while it is being proposed. The cell is what a page
    /// draws, and a page draws an answer only once the pages stand: a start the newest answer holds as taken
    /// is let go at once, and one whose time came since it was read is no choice either. A new time owes no
    /// lead, so a start inside the hour is one.
    func select(_ cell: WeekGrid.Cell) {
        guard !isProposing, case .free(let start) = cell, start != booking.startsAt else { return }
        guard CoachSlot.canBeProposed(start, at: now()) else { return readAfterAStartsTimeCame() }
        selectedStart = selectedStart == start ? nil : start
        dropChoiceIfGone()
    }

    /// Another of the page's weeks comes on screen; the choice stays where it was made, also while it is being
    /// proposed.
    func show(_ span: WeekSpan) {
        guard span != week, weeks.contains(span) else { return }
        week = span
    }

    /// Reads the starts of the week on screen unless the screen holds an answer that is still good. An answer
    /// made stale by a change stays on screen until the new one lands; a failure with nothing to show offers a
    /// retry, which a booking that is gone could never pass: that one is reported and the page is left. Then,
    /// quietly and each only where its answer is not good any more, the week that holds the choice, so a start
    /// chosen a page away is judged by what can be asked for now, the week the pages lead on to and, once,
    /// the week before the one a page that opened a page in opened on.
    func load() async {
        logOpenOnce()
        await readShownWeek()
        await readChosenWeek()
        await readNextWeek()
        await readWeekBeforeOpening()
    }

    /// Pull-to-refresh and Try again: every kept answer is stale, and the week on screen is read again, and the
    /// choice's week. The week the pages lead on to follows, with nobody held until it answers.
    func reload() async {
        kept = kept.renewed()
        await readShownWeek()
        await readChosenWeek()
        followWithNextWeek()
    }

    /// The page left the screen: what it has out is ended, and a page that comes back reads anew.
    func endReads() {
        reads.end()
    }

    /// Proposes the chosen start as the session's new time and answers whether the proposal landed. With the
    /// booking in hand the page is left. Without one the writer reported why, and what follows is judged by
    /// how the booking then stands (`settle`).
    @discardableResult
    func propose() async -> Bool {
        guard let start = selectedStart, !isProposing, !hasLeft else { return false }
        // Chosen a while ago, perhaps: a start whose time came meanwhile would only be refused.
        guard CoachSlot.canBeProposed(start, at: now()) else {
            readAfterAStartsTimeCame()
            return false
        }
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

    /// Leaves the page, once, handing on the booking as it stands; the reads that are out end with it.
    func leave(with fresh: Booking?) {
        guard !hasLeft else { return }
        hasLeft = true
        reads.end()
        onLeave(fresh)
    }

    /// The answer's starts, the one the session has never free among them: it is no new time.
    func newTimes(in slots: CoachSlots) -> [CoachSlot] {
        slots.slots.map { $0.startsAt == booking.startsAt ? CoachSlot(startsAt: $0.startsAt, free: false) : $0 }
    }

    /// A choice the newest answer for its week no longer offers is dropped.
    func dropChoiceIfGone() {
        guard let selectedStart,
              let grid = kept.grid(of: WeekSpan(containing: selectedStart, calendar: calendar)),
              !grid.isFree(selectedStart) else { return }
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
