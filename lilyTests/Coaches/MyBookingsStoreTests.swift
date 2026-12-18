import Foundation
import Testing
@testable import lily

/// The caller's bookings as one source: loading, what it exposes for the review entry points, and a write's answer
/// taken in place.
@MainActor
struct MyBookingsStoreTests {
    nonisolated static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private let harness = CoachHarness()
    private var store: MyBookingsStore { harness.myBookings }
    private var repository: FakeBookingRepository { harness.bookings }
    /// How often the popup was raised: every report leaves one line.
    private var reports: Int { harness.logger.count(in: .ui, at: .info, mentioning: "Presenting error") }

    private func seed(_ bookings: Booking...) {
        repository.stored = Dictionary(uniqueKeysWithValues: bookings.map { ($0.id, $0) })
    }

    @Test func loadIfStaleAsksForTheBookersSideOncePerTTL() async {
        seed(.fixture(id: "b2", startsAt: Self.start + .day), .fixture(id: "b1", startsAt: Self.start))
        var clock = Self.start
        let store = MyBookingsStore(repository: repository,
                                    identity: harness.identity,
                                    changes: harness.changes,
                                    stays: harness.stays,
                                    errorCenter: harness.errorCenter,
                                    logger: harness.logger,
                                    now: { clock })
        #expect(store.listState == .loading && !store.hasLoaded)

        await store.loadIfStale()
        await store.loadIfStale()
        #expect(repository.listedRoles == [.booker] && store.bookings.map(\.id) == ["b1", "b2"])
        #expect(store.listState == .content && store.hasLoaded && !store.loadFailed)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Loaded 2 bookings") == 1)

        clock += AppConfig.Lists.staleAfter
        await store.loadIfStale()
        #expect(repository.listedRoles.count == 2)
    }

    @Test func aChangeAnywhereOrAnotherCallerMakesTheListStale() async {
        await store.loadIfStale()
        #expect(store.listState == .empty)

        harness.changes.recordChange()
        await store.loadIfStale()
        #expect(repository.listedRoles.count == 2)

        harness.identity.currentUserID = "someone-else"
        await store.loadIfStale()
        #expect(repository.listedRoles.count == 3)
    }

    @Test func aFailedLoadIsReportedAndKeepsWhatIsShown() async {
        seed(.fixture())
        await store.reload()
        repository.listError = AppError.bookingsUnavailable

        await store.reload()
        #expect(store.loadFailed && store.bookings.count == 1 && store.listState == .content)
        #expect(harness.errorCenter.current?.error == .bookingsUnavailable)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "bookings", "failed") == 1)
    }

    /// A read made beside a screen that shows something else reports nothing, at any change; the next reader that
    /// is not quiet is told, once.
    @Test func aQuietReadKeepsItsFailureForTheNextReader() async {
        seed(.fixture())
        repository.listError = AppError.bookingsUnavailable

        await store.loadIfStale(quietly: true)
        harness.changes.recordChange()
        await store.loadIfStale(quietly: true)
        #expect(repository.listedRoles == [.booker, .booker] && store.loadFailed)
        #expect(harness.errorCenter.current == nil && reports == 0, "no popup, at any change")
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "bookings", "failed") == 2)

        await store.loadIfStale()
        #expect(harness.errorCenter.current?.error == .bookingsUnavailable && reports == 1)
        await store.loadIfStale()
        #expect(repository.listedRoles == [.booker, .booker] && reports == 1, "told once, while it waits to ask again")
    }

    /// A reload asks inside the wait after a failed load, where `loadIfStale` does not; made quietly it reports
    /// nothing, and aloud it tells its own failure once.
    @Test func aReloadAsksInsideTheWaitAfterAFailureQuietlyOrAloud() async {
        repository.listError = AppError.bookingsUnavailable
        await store.loadIfStale(quietly: true)
        await store.loadIfStale(quietly: true)
        #expect(repository.listedRoles == [.booker], "the wait after a failure: nothing is asked")

        await store.reload(quietly: true)
        #expect(repository.listedRoles == [.booker, .booker] && store.loadFailed && !store.hasLoaded)
        #expect(harness.errorCenter.current == nil && reports == 0, "a quiet reload reports nothing")

        await store.reload()
        #expect(repository.listedRoles.count == 3 && reports == 1, "aloud, its own failure and no older one")

        repository.listError = nil
        await store.reload(quietly: true)
        #expect(repository.listedRoles.count == 4 && store.hasLoaded && !store.loadFailed)
    }

    /// A quiet read that answers leaves nothing to tell the next reader.
    @Test func aQuietReadThatAnswersLeavesNothingToTell() async {
        repository.listError = AppError.network
        await store.loadIfStale(quietly: true)
        repository.listError = nil
        harness.changes.recordChange()

        await store.loadIfStale(quietly: true)
        await store.loadIfStale()

        #expect(repository.listedRoles == [.booker, .booker] && !store.loadFailed)
        #expect(harness.errorCenter.current == nil && reports == 0)
    }

    @Test func aGuestHasNoBookingsAndIsAskedNothing() async {
        seed(.fixture())
        await store.reload()
        harness.identity.currentUserID = nil

        await store.loadIfStale()
        await store.reload()
        #expect(store.bookings.isEmpty && !store.hasLoaded && repository.listedRoles.count == 1)
    }

    /// The review prompt asks about the first booking the caller may review; a coach's page about its own.
    @Test func itExposesTheFirstBookingToReview() async {
        let other = Coach.fixture(id: "coach-2")
        seed(.fixture(id: "waiting"),
             .reviewable(id: "b-first"),
             Booking.reviewable(id: "b-other", coach: other),
             Booking.fixture(id: "later", startsAt: Self.start + .day))
        await store.loadIfStale()

        #expect(store.bookings.filter(\.canReview).map(\.id) == ["b-first", "b-other"])
        #expect(store.bookingToReview(coachID: "coach-2")?.id == "b-other" && store.bookingToReview(coachID: "coach-9") == nil)
        #expect(store.booking(id: "later")?.startsAt == Self.start + .day && store.booking(id: "missing") == nil)

        store.apply(Booking.reviewable(id: "b-first").markingReviewed())
        #expect(store.bookings.filter(\.canReview).map(\.id) == ["b-other"], "a reviewed session leaves the prompt")
    }

    /// A write's answer replaces the booking in place or lands where its start belongs, the siblings learn of it and
    /// this store does not reload for its own change.
    @Test func aWritesAnswerIsPlacedAndTellsTheSiblings() async {
        seed(.fixture(id: "b1", startsAt: Self.start), .fixture(id: "b3", startsAt: Self.start + 2 * .day))
        await store.loadIfStale()

        store.apply(.fixture(id: "b2", startsAt: Self.start + .day))
        store.apply(Booking.fixture(id: "b1", startsAt: Self.start).cancelling(by: .booker))
        #expect(store.bookings.map(\.id) == ["b1", "b2", "b3"] && store.bookings[0].status == .cancelled)
        #expect(harness.changes.version == 2)

        await store.loadIfStale()
        #expect(repository.listedRoles.count == 1, "its own change costs no request")
    }

    /// The store holds the caller's own side: a booking they did not make is left out and changes nothing.
    @Test func aBookingSomeoneElseMadeIsLeftOut() {
        store.apply(.fixture(id: "theirs", bookerId: "u-9"))
        #expect(store.bookings.isEmpty && harness.changes.version == 0)
        harness.identity.currentUserID = nil
        store.apply(.fixture())
        #expect(store.bookings.isEmpty)
    }

    @Test func theSessionsEndClearsTheBookings() async {
        seed(.fixture())
        await store.loadIfStale()

        store.sessionDidEnd()
        #expect(store.bookings.isEmpty && !store.hasLoaded && store.listState == .loading)
        #expect(harness.logger.count(in: .cache, at: .debug, mentioning: "Bookings cleared") == 1)
    }

    /// An answer for a caller who signed out while it was out is dropped.
    @Test func anAnswerForAPreviousCallerIsDropped() async {
        seed(.fixture())
        repository.holdsRequests = true
        let load = Task { await store.reload() }
        await settle { repository.isHolding }

        harness.identity.currentUserID = nil
        repository.releaseRequests()
        await load.value
        #expect(store.bookings.isEmpty)
    }
}
