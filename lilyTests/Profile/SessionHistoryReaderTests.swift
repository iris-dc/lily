import Foundation
import Testing
@testable import lily

/// Activity's finished coach sessions over the coaches' own sources: the sessions taken are the bookings store's
/// and cost no request of their own, the sessions given are read for a coach alone, and a row leads to the
/// session's page the way a notice does.
@MainActor
struct SessionHistoryReaderTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// After the fixtures below have ended.
    private static let now = start + .day

    private let bookings = SpyBookingsStore()
    private let coach = SpyCoachProfileStore()
    private let repository = FakeBookingRepository()
    private let opener = SpyBookingNoticeOpener()
    private let logger = SpyLogger()

    private func makeReader() -> SessionHistoryReader {
        SessionHistoryReader(bookings: bookings, coach: coach, repository: repository, opener: opener, logger: logger)
    }

    /// A confirmed session with the fixture coach that began `hours` after the fixtures' start.
    private static func finished(_ id: String, startingAfter hours: Double = 0) -> Booking {
        Booking.fixture(id: id, startsAt: start + hours * .hour).approving(at: start - .day)
    }

    private func ids(of reader: SessionHistoryReader) -> [String] {
        reader.sessions(now: Self.now).map(\.id)
    }

    /// The store is the one source of the caller's own bookings: it is asked to load by its own rules, never to
    /// reload, the bookings boundary is not asked for that list, and what the store holds later shows at once.
    @Test func theSessionsTakenAreTheStoresAndCostNoRequestOfTheirOwn() async throws {
        bookings.bookings = [Self.finished("taken")]
        let reader = makeReader()

        try await reader.load()

        #expect(bookings.loadIfStaleCount == 1 && bookings.reloadCount == 0 && coach.loadIfStaleCount == 1)
        #expect(bookings.quietLoadCount == 1, "beside a history, a failure of that read is not this screen's news")
        #expect(repository.listedRoles.isEmpty, "someone who is no coach gave nothing, and nothing is asked")
        #expect(reader.sessions(now: Self.now) == [ActivitySession(booking: Self.finished("taken"), role: .booker)])

        bookings.apply(Self.finished("later", startingAfter: 3))
        #expect(ids(of: reader) == ["later", "taken"], "the store's own change needs no load here")
        #expect(reader.sessions(now: Self.start - .hour).isEmpty, "nothing has ended before it began")

        try await reader.load()
        #expect(bookings.loadIfStaleCount == 2, "each load leaves the freshness to the bookings store")
        #expect(coach.loadIfStaleCount == 1, "the own coach, once answered, is not read again for a history")
    }

    @Test func aCoachAlsoSeesTheSessionsTheyGave() async throws {
        bookings.bookings = [Self.finished("taken", startingAfter: 2)]
        coach.coach = .fixture(id: TestFixtures.user.id)
        repository.stored = ["given": Self.finished("given"), "newest": Self.finished("newest", startingAfter: 4)]
        let reader = makeReader()

        try await reader.load()

        let roles = reader.sessions(now: Self.now).map(\.role)
        #expect(repository.listedRoles == [.coach], "the coach's side alone is read here")
        #expect(ids(of: reader) == ["newest", "taken", "given"] && roles == [.coach, .booker, .coach])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Activity loaded 2 bookings") == 1)

        coach.coach = nil
        try await reader.load()
        #expect(ids(of: reader) == ["taken"], "someone who is a coach no more gave nothing")
        #expect(repository.listedRoles == [.coach], "and is asked nothing")
    }

    /// The store's snapshot said coach and the backend says otherwise: no sessions were given, nothing is thrown,
    /// and the store is asked again so the app settles on it.
    @Test func aCoachTheBackendDoesNotKnowGaveNothingAndTheStoreIsReadAgain() async throws {
        coach.coach = .fixture(id: TestFixtures.user.id)
        repository.listError = AppError.coachNotFound
        let reader = makeReader()

        try await reader.load()

        #expect(reader.sessions(now: Self.now).isEmpty && coach.reloadCount == 1)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "no coach behind the caller") == 1)
    }

    /// A failed read of the sessions given is the screen's to tell; what was read before stays.
    @Test func aFailedReadOfTheSessionsGivenIsThrownAndKeepsWhatWasRead() async throws {
        coach.coach = .fixture(id: TestFixtures.user.id)
        repository.stored = ["given": Self.finished("given")]
        let reader = makeReader()
        try await reader.load()

        repository.listError = AppError.network
        await #expect(throws: AppError.network) { try await reader.load() }

        #expect(ids(of: reader) == ["given"] && coach.reloadCount == 0)
    }

    /// A list that never answered and whose last read failed is asked for again at once, quietly, whatever its
    /// store's wait after a failure says: the load after a failed one is the screen's "Try again". Once it has
    /// answered it is left to its store's rules again.
    @Test func aLoadAfterAFailedReadOfTheCallersBookingsAsksAgain() async throws {
        bookings.loadFailed = true
        bookings.reloadAnswers = false
        let reader = makeReader()

        await #expect(throws: AppError.bookingsUnavailable) { try await reader.load() }
        #expect(bookings.reloadCount == 1 && bookings.quietReloadCount == 1 && bookings.loadIfStaleCount == 0)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "no bookings of the caller to show") == 1)

        bookings.reloadAnswers = true
        bookings.bookings = [Self.finished("taken")]
        try await reader.load()
        #expect(bookings.reloadCount == 2 && bookings.quietReloadCount == 2 && ids(of: reader) == ["taken"])
        #expect(logger.count(in: .coaches, at: .debug, mentioning: "asks for the caller's bookings again") == 2)

        try await reader.load()
        #expect(bookings.reloadCount == 2 && bookings.loadIfStaleCount == 1, "a list that answered follows its store's rules")
        #expect(bookings.takenFailureCount == 1, "the one failure thrown was taken from the store, to be told once")
    }

    /// A failure the reader throws is the screen's to tell, so the store that kept it is asked to hand it over:
    /// the bookings' where they are unread, the own coach's where it is, and the own coach's too where the
    /// sessions given cannot be read behind it. Nothing is taken where nothing is thrown, nor for a load the
    /// screen left.
    @Test func aFailureThrownIsTakenFromTheStoreThatKeptIt() async throws {
        let reader = makeReader()
        try await reader.load()
        #expect(bookings.takenFailureCount == 0 && coach.takenFailureCount == 0, "nothing thrown, nothing taken")

        coach.coach = .fixture(id: TestFixtures.user.id)
        repository.listError = AppError.network
        await #expect(throws: AppError.network) { try await reader.load() }
        #expect(coach.takenFailureCount == 1 && bookings.takenFailureCount == 0)

        repository.listError = CancellationError()
        await #expect(throws: CancellationError.self) { try await reader.load() }
        #expect(coach.takenFailureCount == 1, "a load the screen left tells nothing, so nothing is spent")
    }

    /// The own coach is read quietly, so what its failure means is told once, by the screen; after a failed
    /// read it is asked again at once, and nothing is asked of the bookings boundary until it answers.
    @Test func theOwnCoachIsReadQuietlyAndAskedAgainAfterAFailedRead() async throws {
        coach.readFails = true
        let reader = makeReader()

        await #expect(throws: AppError.bookingsUnavailable) { try await reader.load() }
        #expect(coach.loadIfStaleCount == 1 && coach.quietLoadCount == 1 && coach.reloadCount == 0)
        #expect(repository.listedRoles.isEmpty, "whether the caller is a coach is not known")
        #expect(coach.takenFailureCount == 1 && bookings.takenFailureCount == 0, "taken from the store that failed")

        await #expect(throws: AppError.bookingsUnavailable) { try await reader.load() }
        #expect(coach.reloadCount == 1 && coach.quietReloadCount == 1 && coach.loadIfStaleCount == 1, "asked again")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "cannot tell whether the caller is a coach") == 2)

        coach.readFails = false
        coach.reloaded = .fixture(id: TestFixtures.user.id)
        repository.stored = ["given": Self.finished("given")]
        try await reader.load()
        #expect(coach.reloadCount == 2 && coach.quietReloadCount == 2 && ids(of: reader) == ["given"])
        #expect(logger.count(in: .coaches, at: .debug, mentioning: "asks for the caller's coach again") == 2)
    }

    /// The session's page stands on the Coaches tab: a row asks for it as a notice does, on the side the caller
    /// was on, and says it is no news, so the coaches' lists are not read again for it. It hands its booking on
    /// for the page's first frame: a session the caller gave is in no store.
    @Test func aRowOpensItsSessionOnTheCallersSideWithItsBookingAndWithoutNewsForTheLists() async {
        let reader = makeReader()
        let (taken, given) = (ActivitySession.fixture(id: "b1", role: .booker), ActivitySession.fixture(id: "b2", role: .coach))

        await reader.open(taken)
        await reader.open(given)

        var expected = [
            SpyBookingNoticeOpener.Opened(role: .booker, bookingID: "b1", source: "Activity", tellingTheLists: false),
            SpyBookingNoticeOpener.Opened(role: .coach, bookingID: "b2", source: "Activity", tellingTheLists: false),
        ]
        (expected[0].preview, expected[1].preview) = (taken.booking, given.booking)
        #expect(opener.opened == expected)
    }
}
