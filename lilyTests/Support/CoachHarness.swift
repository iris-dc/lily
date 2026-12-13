import Foundation
@testable import lily

/// The two stores and the booking writer over fakes, wired as `CoachDependencies` wires them.
@MainActor
struct CoachHarness {
    let bookings = FakeBookingRepository()
    let ownCoach = FakeMyCoachRepository()
    /// The caller's display name: the test caller's, chosen, unless a test says otherwise.
    let names = FakeDisplayNames()
    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    let changes = ChangeTracker()
    let logger = SpyLogger()
    let snapshots = InMemoryListSnapshotStore()
    let errorCenter: ErrorCenter
    let myBookings: MyBookingsStore
    let writer: BookingWriter

    init() {
        errorCenter = ErrorCenter(logger: logger)
        myBookings = MyBookingsStore(repository: bookings,
                                     identity: identity,
                                     changes: changes,
                                     errorCenter: errorCenter,
                                     logger: logger)
        writer = BookingWriter(repository: bookings,
                               store: myBookings,
                               changes: changes,
                               identity: identity,
                               errorCenter: errorCenter,
                               logger: logger,
                               tryAgainDelay: .zero)
    }

    /// Built on demand, since it reads the snapshot the test may have seeded first.
    func makeMyCoachStore(now: @escaping () -> Date = { .now }) -> MyCoachStore {
        MyCoachStore(repository: ownCoach,
                     identity: identity,
                     changes: changes,
                     errorCenter: errorCenter,
                     logger: logger,
                     snapshots: snapshots,
                     tryAgainDelay: .zero,
                     now: now)
    }
}
