import Foundation
import Testing
@testable import lily

/// Activity's sessions over the coaches' real stores: a list that has never answered for the caller is unread,
/// which the screen is told, and no empty history; beside a list that answered before, a failed read stays the
/// store's to tell.
@MainActor
struct SessionHistoryUnreadTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// After the fixtures below have ended.
    private static let now = start + .day

    private let harness = CoachHarness()
    private let clock = DateClock(SessionHistoryUnreadTests.now)
    private let own = Coach.fixture(id: TestFixtures.user.id)

    private var logger: SpyLogger { harness.logger }
    /// How often the popup was raised: every report leaves one line.
    private var reports: Int { logger.count(in: .ui, at: .info, mentioning: "Presenting error") }

    private func makeReader(coach: MyCoachStore? = nil) -> SessionHistoryReader {
        SessionHistoryReader(bookings: harness.myBookings,
                             coach: coach ?? harness.makeMyCoachStore(now: { [clock] in clock.now }),
                             repository: harness.bookings,
                             opener: SpyBookingNoticeOpener(),
                             logger: logger)
    }

    private static func finished(_ id: String) -> Booking {
        Booking.fixture(id: id, startsAt: start).approving(at: start - .day)
    }

    /// The bookings were never read for the caller and their read fails: there is no list to show, so the
    /// failure is thrown as the sessions', and the store, asked quietly, raised no popup of its own.
    @Test func bookingsThatNeverLoadedAndFailToAreThrownAsUnread() async {
        harness.bookings.listError = AppError.network
        let reader = makeReader()

        await #expect(throws: AppError.bookingsUnavailable) { try await reader.load() }

        #expect(harness.bookings.listedRoles == [.booker] && !harness.myBookings.hasLoaded)
        #expect(reports == 0, "the screen that asked tells it, once")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "none ever loaded") == 1)
        #expect(reader.sessions(now: Self.now).isEmpty)
    }

    /// Bookings that answered before stay on screen when a later read fails, and nothing is thrown: the list
    /// shown is the last answer, and that failure is told where the bookings are the screen's own.
    @Test func aFailedReadBesideBookingsThatAnsweredBeforeIsNotThisScreensNews() async throws {
        harness.bookings.stored = ["taken": Self.finished("taken")]
        let reader = makeReader()
        try await reader.load()

        harness.bookings.listError = AppError.network
        harness.changes.recordChange()
        try await reader.load()

        #expect(harness.bookings.listedRoles == [.booker, .booker] && harness.myBookings.loadFailed)
        #expect(reader.sessions(now: Self.now).map(\.id) == ["taken"] && reports == 0)
    }

    /// Whether the caller is a coach could not be read and never was: "no coach" is nobody's answer, so the
    /// sessions they may have given are unread, and nothing is asked for as a coach. Once the store has its
    /// answer the sessions given are read.
    @Test func aCoachTheStoreCouldNotReadIsThrownAsUnreadNotTakenForNoCoach() async throws {
        harness.ownCoach.loadError = AppError.network
        harness.bookings.stored = ["given": Self.finished("given")]
        let reader = makeReader()

        await #expect(throws: AppError.bookingsUnavailable) { try await reader.load() }
        #expect(harness.ownCoach.loadCount == 1 && harness.bookings.listedRoles == [.booker])
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "whether the caller is a coach") == 1)

        harness.ownCoach.loadError = nil
        harness.ownCoach.stored = own
        clock.advance(by: AppConfig.Lists.retryAfterFailure)
        try await reader.load()

        let roles = reader.sessions(now: Self.now).map(\.role)
        #expect(harness.bookings.listedRoles.last == .coach && roles.contains(.coach))
    }

    /// The backend answered that the caller is no coach: nothing was given, and nothing is thrown.
    @Test func noCoachAsTheBackendsAnswerIsAnEmptyHistory() async throws {
        let reader = makeReader()

        try await reader.load()

        #expect(harness.ownCoach.loadCount == 1 && harness.bookings.listedRoles == [.booker])
        #expect(reader.sessions(now: Self.now).isEmpty && reports == 0)
    }

    /// The last run's answer says coach and this run's read of it fails: the sessions given are still asked
    /// for, and read.
    @Test func aCoachKnownFromTheLastRunIsStillReadWhenTheirCoachCouldNotBe() async throws {
        harness.ownCoach.stored = own
        await harness.makeMyCoachStore().loadIfStale()
        harness.ownCoach.loadError = AppError.network
        harness.bookings.stored = ["given": Self.finished("given")]
        let store = harness.makeMyCoachStore()
        let reader = makeReader(coach: store)

        try await reader.load()

        #expect(store.isCoach && store.loadFailed && !store.hasLoaded)
        #expect(harness.bookings.listedRoles.contains(.coach))
        #expect(reader.sessions(now: Self.now).contains { $0.role == .coach && $0.id == "given" })
    }
}
