import Foundation
import Testing
@testable import lily

/// What a booker's write costs on the wire, counted at the API client under the remote repositories, the two
/// stores, the writer and the schedule page wired as the app wires them: a request that goes through is its POST
/// and nothing after it, and no booker's write asks for the caller's own coach again.
@MainActor
struct CoachRequestCountTests {
    private static let start = CoachTime.instant("2026-12-08", "16:00")

    private let client = FakeAPIClient()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let changes = ChangeTracker()
    private let logger = SpyLogger()
    private let clock = DateClock(MockCoachWorld.start)
    private let coach = Coach.fixture()
    private let errorCenter: ErrorCenter
    private let myBookings: MyBookingsStore
    private let myCoach: MyCoachStore
    private let writer: BookingWriter
    /// Where the page's request raises its sheet; Done on it leads the caller on under it.
    private let sheet: SessionRequestSheetHost
    private let booked = Recorded<SentRequest>()

    init() {
        let errorCenter = ErrorCenter(logger: logger)
        self.errorCenter = errorCenter
        sheet = RequestSheetHost(logger: logger, frame: {}, leadsOnUnderSheet: booked.record, leadsOn: booked.record)
        let bookings = RemoteBookingRepository(client: client)
        let clock = clock
        myBookings = MyBookingsStore(repository: bookings,
                                     identity: identity,
                                     changes: changes,
                                     stays: AppStays(),
                                     errorCenter: errorCenter,
                                     logger: logger,
                                     now: { clock.now })
        myCoach = MyCoachStore(repository: RemoteMyCoachRepository(client: client),
                               identity: identity,
                               changes: changes,
                               errorCenter: errorCenter,
                               logger: logger,
                               tryAgainDelay: .zero,
                               now: { clock.now })
        writer = BookingWriter(repository: bookings,
                               store: myBookings,
                               changes: changes,
                               identity: identity,
                               errorCenter: errorCenter,
                               logger: logger,
                               tryAgainDelay: .zero)
    }

    private var paths: [String] { client.requests.map { "\($0.method.rawValue) \($0.path)" } }
    private var ownCoachReads: Int { paths.filter { $0 == "GET /api/me/coach" }.count }
    private var slotsPath: String { "GET /api/coaches/\(coach.id)/slots" }

    private func makeSchedule() -> CoachScheduleViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = 2
        return CoachScheduleViewModel(coach: coach,
                                      repository: RemoteCoachRepository(client: client),
                                      writer: writer,
                                      bookings: myBookings,
                                      changes: changes,
                                      errorCenter: errorCenter,
                                      logger: logger,
                                      calendar: calendar,
                                      now: { [clock] in clock.now },
                                      sheet: sheet)
    }

    private func slots() -> CoachSlots {
        CoachSlots(timeZone: "Europe/Berlin",
                   stepMinutes: AppConfig.Coaches.slotStepMinutes,
                   from: CoachTime.day("2026-12-07"),
                   days: AppConfig.Coaches.weekLength,
                   slots: [CoachSlot(startsAt: Self.start, free: true)])
    }

    /// The backend's answer for someone who is no coach, for the next request alone.
    private func answerNoCoachOnce() async {
        client.error = APIError.http(status: 404, body: APIErrorBody(code: "COACH_NOT_FOUND", message: "m"))
        await myCoach.loadIfStale()
        client.error = nil
    }

    /// The page's task runs again on the change the booking records; it must find nothing worth a read.
    @Test func aRequestThatGoesThroughCostsItsPostAndNoReadAfterIt() async throws {
        let schedule = makeSchedule()
        schedule.showNextWeek()
        client.responses = [slots()]
        await schedule.load()
        schedule.select(.free(startsAt: Self.start))
        schedule.beginRequest()
        let key = schedule.loadKey

        client.responses = [Booking.fixture(coach: coach, startsAt: Self.start)]
        await schedule.submitRequest()
        #expect(schedule.loadKey != key, "the booking is a change the view's task restarts on")
        await schedule.load()
        // Done on the sheet that says the request was sent: leading on costs nothing either.
        sheet.finish()
        sheet.sheetGone()
        await drain()

        #expect(paths == [slotsPath, "POST /api/coaches/\(coach.id)/bookings"])
        #expect(booked.values.count == 1 && errorCenter.current == nil)
        #expect(myBookings.bookings.map(\.startsAt) == [Self.start], "the answer stands in the caller's bookings")
    }

    /// Asking, withdrawing and reviewing are a booker's writes: the caller's own coach is not what they change.
    @Test func aBookersWritesNeverAskForTheCallersOwnCoachAgain() async throws {
        await answerNoCoachOnce()
        #expect(ownCoachReads == 1 && myCoach.hasLoaded && !myCoach.isCoach)

        let pending = Booking.fixture(coach: coach, startsAt: Self.start)
        client.responses = [pending]
        let asked = try #require(await writer.request(.fixture(coachID: coach.id, offer: coach.offers[0], startsAt: Self.start)))
        await myCoach.loadIfStale()

        client.responses = [asked.cancelling(by: .booker)]
        #expect(await writer.cancel(asked) != nil)
        await myCoach.loadIfStale()

        let finished = Booking.reviewable(coach: coach)
        client.responses = [CoachReview.fixture()]
        #expect(await writer.review(finished, ReviewDraft(stars: 5)))
        await myCoach.loadIfStale()

        #expect(changes.version == 3, "each write told the lists")
        #expect(ownCoachReads == 1 && errorCenter.current == nil)
        #expect(paths == ["GET /api/me/coach",
                          "POST /api/coaches/\(coach.id)/bookings",
                          "POST /api/bookings/\(asked.id)/cancel",
                          "POST /api/bookings/\(finished.id)/review"])
    }

    /// "No coach" is an answer like any other: held for the freshness window, asked for again after it.
    @Test func noCoachIsAskedForOncePerFreshnessWindow() async {
        await answerNoCoachOnce()
        changes.recordChange()
        await myCoach.loadIfStale()
        await myCoach.loadIfStale()
        #expect(ownCoachReads == 1)

        clock.advance(by: AppConfig.Lists.staleAfter)
        await answerNoCoachOnce()
        #expect(ownCoachReads == 2 && !myCoach.isCoach && errorCenter.current == nil)
    }
}
