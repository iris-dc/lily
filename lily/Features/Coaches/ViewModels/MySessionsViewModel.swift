import Foundation
import Observation

/// My sessions: the caller's bookings from the bookings store, laid out as an agenda, and the cancel of one. The
/// store is the truth and reloads on its own rules; a cancel goes through the booking writer, which puts the answer
/// back into the store, so the row moves to the past ones without a reload. A request is withdrawn at a tap; a
/// confirmed session asks first. The coaches the cards open are fetched ahead, so a tapped card opens whole.
@Observable
final class MySessionsViewModel {
    /// The confirmed session whose cancel waits for the caller's word.
    var confirmation: Booking?
    /// The bookings a cancel is out for. Their buttons stay as they are; a second tap is dropped.
    private(set) var cancelling: Set<String> = []

    private let store: any BookingsStore
    private let writer: any BookingWriting
    private let logger: any Logging
    private let preloader: any CoachPreloading
    private let now: () -> Date

    init(store: any BookingsStore,
         writer: any BookingWriting,
         logger: any Logging,
         preloader: any CoachPreloading = NoOpCoachPreloader(),
         now: @escaping () -> Date = { .now }) {
        self.store = store
        self.writer = writer
        self.logger = logger
        self.preloader = preloader
        self.now = now
    }

    var state: ListState { store.listState }
    var agenda: SessionsAgenda { SessionsAgenda(bookings: store.bookings, now: now()) }
    /// The moment the rows are worded against ("Tomorrow", a finished session's standing).
    var moment: Date { now() }

    func canCancel(_ booking: Booking) -> Bool {
        booking.canCancel(now: now()) && !cancelling.contains(booking.id)
    }

    /// The row's cancel: a request the coach has not answered is withdrawn at once, a confirmed session only after
    /// the confirmation.
    func askToCancel(_ booking: Booking) async {
        guard canCancel(booking) else { return }
        if booking.status == .approved {
            confirmation = booking
        } else {
            await cancel(booking)
        }
    }

    /// Cancels through the writer, which reports a failure and keeps the store right either way.
    func cancel(_ booking: Booking) async {
        guard canCancel(booking) else { return }
        cancelling.insert(booking.id)
        defer { cancelling.remove(booking.id) }
        if await writer.cancel(booking) == nil {
            logger.debug(.coaches, "Booking \(booking.id) was not cancelled; the row stays as the store has it")
        }
    }

    func reload() async {
        await store.reload()
    }

    /// Offers the cards' coaches to the fetch-ahead, in the order the cards stand; it asks only for the ones the
    /// session does not hold, none twice at a time.
    func preloadCoaches() {
        let agenda = agenda
        preloader.preload(coachesOf: agenda.waiting + agenda.upcoming + agenda.calledOff + agenda.past)
    }
}
