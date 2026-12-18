import Foundation
import Testing
@testable import lily

/// The caller's bookings as copies with an age: each carries the stay of the app it was asked for in, and one
/// from before the app was last in the background is read again, by itself, where a word on it asks
/// (`BookingWordGating`). Nothing is read for a return alone.
@MainActor
struct MyBookingsStoreRereadTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private let harness = CoachHarness()
    private var repository: FakeBookingRepository { harness.bookings }
    private var store: MyBookingsStore { harness.myBookings }

    private func seedAndLoad() async -> Booking {
        let request = Booking.fixture(id: "b1", startsAt: Self.start)
        repository.stored = ["b1": request, "b2": .fixture(id: "b2", startsAt: Self.start + .day)]
        await store.reload()
        return request
    }

    @Test func aCopyCarriesTheStayItsListWasAskedForIn() async {
        _ = await seedAndLoad()
        #expect(store.copy(of: "b1")?.stay == 0 && store.copy(of: "nobody-s") == nil)

        harness.stays.appWentToBackground()
        #expect(store.copy(of: "b1")?.stay == 0, "older than the return until it is read again")

        // A list asked for before the app left answers what was true then, whenever the answer arrives.
        repository.holdsRequests = true
        let reading = Task { await store.reload() }
        await settle(until: { repository.isHolding })
        harness.stays.appWentToBackground()
        repository.releaseRequests()
        await reading.value
        #expect(store.copy(of: "b1")?.stay == 1 && harness.stays.current == 2)
    }

    @Test func aBookingReadAgainUnchangedIsNoNewsAndIsOfThisStay() async {
        let request = await seedAndLoad()
        harness.stays.appWentToBackground()

        await store.read("b1")

        #expect(repository.lookedUpIDs == ["b1"] && repository.listedRoles == [.booker], "one booking, not the list")
        #expect(store.copy(of: "b1") == BookingCopy(booking: request, stay: 1))
        #expect(store.copy(of: "b2")?.stay == 0, "the others are as old as they were")
        #expect(harness.changes.version == 0, "nothing changed, so nobody is told")
    }

    @Test func aBookingReadAgainChangedTakesItsPlaceAndTheSiblingScreensAreTold() async {
        let request = await seedAndLoad()
        harness.stays.appWentToBackground()
        let approved = request.approving(at: Self.start - .day)
        repository.stored["b1"] = approved

        await store.read("b1")

        #expect(store.copy(of: "b1") == BookingCopy(booking: approved, stay: 1) && harness.changes.version == 1)
        await store.loadIfStale()
        #expect(repository.listedRoles == [.booker], "the store shows it already and does not read its list for it")
    }

    @Test func aBookingThatCannotBeReadStaysAsOldAsItWasAndThePopupSaysWhy() async {
        let request = await seedAndLoad()
        harness.stays.appWentToBackground()
        repository.lookupError = AppError.network

        await store.read("b1")

        #expect(store.copy(of: "b1") == BookingCopy(booking: request, stay: 0))
        #expect(harness.errorCenter.current?.error == .network && harness.changes.version == 0)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "b1", "again failed") == 1)
    }

    @Test func aBookingTheBackendNoLongerHasLeavesTheList() async {
        _ = await seedAndLoad()
        harness.stays.appWentToBackground()
        repository.stored["b1"] = nil

        await store.read("b1")

        #expect(store.bookings.map(\.id) == ["b2"] && store.copy(of: "b1") == nil && harness.changes.version == 1)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "b1", "gone") == 1)
    }

    /// A write's answer is the booking as the backend holds it now.
    @Test func aWritesAnswerIsACopyOfTheStayItLandedIn() async {
        let request = await seedAndLoad()
        harness.stays.appWentToBackground()

        store.apply(request.approving(at: Self.start - .day))

        #expect(store.copy(of: "b1")?.stay == 1 && store.copy(of: "b2")?.stay == 0)
    }

    /// An answer for a caller who left meanwhile is nobody's.
    @Test func aBookingReadForACallerWhoLeftIsDropped() async {
        _ = await seedAndLoad()
        let held = HeldBookingRepository(repository)
        held.holdsRequests = true
        let reader = BookingReread(repository: held,
                                   identity: harness.identity,
                                   errorCenter: harness.errorCenter,
                                   logger: harness.logger)

        let reading = Task { await reader.read("b1") }
        await settle(until: { held.isHolding })
        harness.identity.currentUserID = nil
        held.releaseRequests()

        #expect(await reading.value == .unanswered)
        #expect(harness.logger.count(in: .cache, at: .debug, mentioning: "Booking read again", "previous caller") == 1)
    }
}
