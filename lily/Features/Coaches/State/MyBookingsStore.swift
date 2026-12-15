import Foundation
import Observation

/// The caller's bookings as the person who booked (`GET /api/me/bookings?role=booker`), kept for the app's lifetime
/// because more than one screen needs them: My sessions, the review prompt when the app opens after a session, and
/// "Write a review" on a coach's page. Loads through `StoreLoader` (the lists' staleness rules, one request at a
/// time, judged against the coach-changes version), takes a write's answer in place, and is cleared on sign-out.
@Observable
final class MyBookingsStore: BookingsStore, SessionObserver {
    private(set) var bookings: [Booking] = []
    private let loader: StoreLoader

    private let repository: any BookingRepository
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    private let logger: any Logging

    init(repository: any BookingRepository,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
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

    private func fetchMine() async throws -> [Booking] {
        try await repository.bookings(as: .booker)
    }

    private func applyMine(_ loaded: [Booking]) {
        bookings = loaded
        logger.info(.coaches, "Loaded \(loaded.count) bookings")
    }

    private func clear() {
        bookings = []
        loader.reset()
    }

    /// The backend's order: by start, the id settling a tie.
    private static func startsBefore(_ lhs: Booking, _ rhs: Booking) -> Bool {
        (lhs.startsAt, lhs.id) < (rhs.startsAt, rhs.id)
    }
}
