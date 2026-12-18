import Foundation
import Observation

/// The caller's bookings as the person who booked (`GET /api/me/bookings?role=booker`), kept for the app's lifetime
/// because more than one screen needs them: My sessions, the review prompt when the app opens after a session, and
/// "Write a review" on a coach's page. Loads through `StoreLoader` (the lists' staleness rules, one request at a
/// time, judged against the coach-changes version), takes a write's answer in place, and is cleared on sign-out.
/// Each copy is stamped with the stay of the app it was asked for in, so a word on one from before the app's
/// last return finds it old and has it read again first (`BookingWordGating`); nothing is read on a return.
@Observable
final class MyBookingsStore: BookingsStore, SessionObserver {
    private(set) var bookings: [Booking] = []
    /// The stay each copy was read in.
    private var stamps = BookingStamps()
    private let loader: StoreLoader
    private let reread: BookingReread
    private let stays: AppStays

    private let repository: any BookingRepository
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    private let logger: any Logging

    init(repository: any BookingRepository,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         stays: AppStays,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.stays = stays
        reread = BookingReread(repository: repository, identity: identity, errorCenter: errorCenter, logger: logger)
        self.repository = repository
        self.identity = identity
        self.changes = changes
        self.logger = logger
        loader = StoreLoader(noun: "bookings",
                             category: .coaches,
                             identity: identity,
                             errorCenter: errorCenter,
                             logger: logger,
                             now: now,
                             version: { changes.version })
    }

    var isLoading: Bool { loader.isLoading }
    var loadFailed: Bool { loader.loadFailed }
    var hasLoaded: Bool { loader.hasLoaded }
    var listState: ListState {
        ListState(isInitialLoad: !hasLoaded && !loadFailed, isEmpty: bookings.isEmpty, loadFailed: loadFailed)
    }

    func booking(id: String) -> Booking? {
        bookings.first { $0.id == id }
    }

    func bookingToReview(coachID: String) -> Booking? {
        bookings.first { $0.canReview && $0.coachId == coachID }
    }

    func loadIfStale(quietly: Bool) async {
        guard identity.currentUserID != nil else {
            clear()
            return
        }
        await loader.loadIfStale(quietly: quietly, fetch: fetchMine, apply: applyMine)
    }

    func reload(quietly: Bool) async {
        guard identity.currentUserID != nil else {
            clear()
            return
        }
        await loader.reload(quietly: quietly, fetch: fetchMine, apply: applyMine)
    }

    @discardableResult
    func takeUntoldFailure() -> (any Error)? {
        loader.takeUntoldFailure()
    }

    func apply(_ booking: Booking) {
        guard let userID = identity.currentUserID, booking.bookerId == userID else {
            logger.debug(.cache, "Booking \(booking.id) is not the caller's own; left out of their bookings")
            return
        }
        var next = bookings
        next.removeAll { $0.id == booking.id }
        next.insert(booking, at: next.firstIndex { Self.startsBefore(booking, $0) } ?? next.endIndex)
        bookings = next
        stamps.bookingRead(booking.id, in: stays.current)
        // Recorded so the coach pages and lists behind reload; this store already shows it and does not, unless a
        // change it has not read yet was recorded before this one.
        let previous = changes.version
        changes.recordChange()
        loader.acknowledge(version: changes.version, after: previous)
        logger.debug(.cache, "Booking \(booking.id) placed in the caller's bookings; sibling screens invalidated")
    }

    func sessionDidEnd() {
        clear()
        logger.debug(.cache, "Bookings cleared on sign-out")
    }

    func copy(of bookingID: String) -> BookingCopy? {
        booking(id: bookingID).map { BookingCopy(booking: $0, stay: stamps.stay(of: bookingID)) }
    }

    /// One booking read again for a word on it. An answer that differs from the copy held is placed as a
    /// write's is, which tells the sibling screens; the same one only becomes a copy of this stay. A booking
    /// the backend no longer has leaves the list.
    func read(_ bookingID: String) async {
        let stay = stays.current
        switch await reread.read(bookingID) {
        case .fresh(let fresh):
            if fresh != booking(id: bookingID) { apply(fresh) }
            // Only what the store took: a booking it left out stays as old as it was.
            if booking(id: bookingID) == fresh { stamps.bookingRead(bookingID, in: stay) }
        case .gone:
            bookings.removeAll { $0.id == bookingID }
            changes.recordChange()
        case .unanswered:
            break
        }
    }

    /// The list with the stay it was asked for in, which is the one its copies are good for.
    private func fetchMine() async throws -> BookingsRead {
        let stay = stays.current
        return BookingsRead(bookings: try await repository.bookings(as: .booker), stay: stay)
    }

    private func applyMine(_ read: BookingsRead) {
        bookings = read.bookings
        stamps.listRead(in: read.stay)
        logger.info(.coaches, "Loaded \(read.bookings.count) bookings")
    }

    private func clear() {
        bookings = []
        stamps = BookingStamps()
        loader.reset()
    }

    /// The backend's order: by start, the id settling a tie.
    private static func startsBefore(_ lhs: Booking, _ rhs: Booking) -> Bool {
        (lhs.startsAt, lhs.id) < (rhs.startsAt, rhs.id)
    }
}
