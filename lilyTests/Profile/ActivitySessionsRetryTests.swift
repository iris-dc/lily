import Foundation
import Testing
@testable import lily

/// Activity's coach sessions over the real stores, where the wait after a failed load lives: "Try again" inside
/// that wait still asks the backend, for the caller's bookings and for their own coach, and a load that fails
/// raises one popup, the screen's, never the store's before it nor the store's after it.
@MainActor
struct ActivitySessionsRetryTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private let coaches = CoachHarness()
    private let opener = SpyBookingNoticeOpener()

    /// How often the popup was raised: every report leaves one line.
    private var popups: Int { coaches.logger.count(in: .ui, at: .info, mentioning: "Presenting error") }

    /// Activity over the harness's bookings store and `coach`, a day after the fixtures' sessions.
    private func makeViewModel(coach: any CoachProfileStore) -> ActivityViewModel {
        let reader = SessionHistoryReader(bookings: coaches.myBookings,
                                          coach: coach,
                                          repository: coaches.bookings,
                                          opener: opener,
                                          logger: coaches.logger)
        return ActivityViewModel(events: FakeEventRepository(),
                                 tournaments: FakeTournamentRepository(),
                                 sessions: reader,
                                 errorCenter: coaches.errorCenter,
                                 logger: coaches.logger,
                                 now: { Self.start + .day })
    }

    /// The bookings' first read fails: one popup, and the retry. The retry comes a moment later, inside the
    /// store's wait after a failure, and still asks; once the backend answers, the history shows and nothing
    /// more is told.
    @Test func tryAgainAsksForTheCallersBookingsInsideTheWaitAfterAFailure() async {
        coaches.bookings.listError = AppError.network
        let viewModel = makeViewModel(coach: coaches.makeMyCoachStore())

        await viewModel.load()
        #expect(viewModel.state == .failed && coaches.errorCenter.current?.error == .bookingsUnavailable)
        #expect(coaches.bookings.listedRoles == [.booker] && popups == 1, "one read, one popup")

        // Home, the Coaches root and the shell's sync read the same store aloud; inside its wait they ask
        // nothing, and the failure Activity told is not theirs to tell again.
        await coaches.myBookings.loadIfStale()
        #expect(coaches.bookings.listedRoles == [.booker] && popups == 1, "told once, by the screen that asked")

        await viewModel.load()
        #expect(coaches.bookings.listedRoles == [.booker, .booker], "the retry really asks")
        #expect(viewModel.state == .failed && popups == 2, "and tells its own failure once")

        let taken = Booking.fixture(id: "taken", startsAt: Self.start).approving(at: Self.start - .day)
        coaches.bookings.stored = [taken.id: taken]
        coaches.bookings.listError = nil
        coaches.errorCenter.dismiss()
        await viewModel.load()
        #expect(coaches.bookings.listedRoles == [.booker, .booker, .booker])
        #expect(viewModel.phase == .arrived && viewModel.sessions.map { $0.id } == ["taken"])
        #expect(coaches.errorCenter.current == nil && popups == 2, "an answer leaves nothing to tell")
    }

    /// Whether the caller is a coach cannot be read: the screen tells it, once, and the own-coach store's popup
    /// does not come before it. The retry asks the store again inside its wait, and an answer shows what the
    /// caller gave.
    @Test func aFailedReadOfTheOwnCoachRaisesOnePopupAndTheRetryAsksAgain() async {
        coaches.ownCoach.loadError = AppError.network
        let store = coaches.makeMyCoachStore()
        let viewModel = makeViewModel(coach: store)

        await viewModel.load()
        #expect(viewModel.state == .failed && coaches.errorCenter.current?.error == .bookingsUnavailable)
        #expect(coaches.ownCoach.loadCount == 1 && popups == 1, "one read and one popup, the screen's")
        #expect(coaches.bookings.listedRoles == [.booker], "nothing is asked for a coach nobody knows of")

        await store.loadIfStale()
        #expect(coaches.ownCoach.loadCount == 1 && popups == 1, "the next loud read of the store tells it no second time")

        await viewModel.load()
        #expect(coaches.ownCoach.loadCount == 2 && popups == 2, "the retry asks again and tells its failure once")

        let given = Booking.fixture(id: "given",
                                    coach: .fixture(id: TestFixtures.user.id),
                                    bookerId: "u-2",
                                    bookerName: "Piotr",
                                    startsAt: Self.start)
            .approving(at: Self.start - .day)
        coaches.bookings.stored = [given.id: given]
        coaches.ownCoach.stored = .fixture(id: TestFixtures.user.id)
        coaches.ownCoach.loadError = nil
        await viewModel.load()
        #expect(coaches.ownCoach.loadCount == 3 && store.isCoach && viewModel.phase == .arrived)
        #expect(coaches.bookings.listedRoles.contains(.coach), "the sessions given are read once the store says coach")
        #expect(viewModel.sessions.contains { $0.id == "given" && $0.role == .coach })
        #expect(popups == 2, "an answer leaves nothing to tell")
    }
}
