import Foundation
@testable import lily

/// The Coaching pane's view model over fakes: the bookings boundary scripted, the booking writer and the own-coach
/// store real, the clock held at the Sunday the coaches suites stand at, the week a Berlin one that begins on Monday.
@MainActor
struct CoachingDashboardHarness {
    /// The caller's own coach, whose bookings the pane lists.
    static let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
    /// Who booked every seeded booking.
    static let piotrID = "u-piotr"

    let coaching = CoachHarness()
    let conversations = FakeConversationStarter()
    let clock = DateClock(MockCoachWorld.start)
    /// The conversations the pane handed on for the tab's stack.
    let opened = Recorded<SportGroup>()
    let store: MyCoachStore
    /// What the booking writes answered for the coach's side, as the composition root keeps it for the pane.
    let answers: CoachAnswerLedger
    /// The writer the other screens write through, as the composition root wires it: the real booking writer,
    /// keeping what it answers for the coach's side.
    let screensWriter: CoachSideBookingWriter
    /// The packs boundary, scripted, and the caller's packs over it, on the harness's caller and change counter
    /// as the composition root shares them.
    let packRepository = FakePackRepository()
    let packs: MyPacksStore

    init() {
        store = coaching.makeMyCoachStore()
        let (writer, answers) = (coaching.writer, CoachAnswerLedger(logger: coaching.logger))
        self.answers = answers
        let (identity, changes) = (coaching.identity, coaching.changes)
        screensWriter = CoachSideBookingWriter(writer: writer, answers: answers, identity: identity, changes: changes)
        packs = MyPacksStore(repository: packRepository,
                             identity: coaching.identity,
                             changes: coaching.changes,
                             errorCenter: coaching.errorCenter,
                             logger: coaching.logger)
    }

    var repository: FakeBookingRepository { coaching.bookings }
    var logger: SpyLogger { coaching.logger }
    var presentedError: AppError? { coaching.errorCenter.current?.error }
    /// How often the popup was raised: every report leaves one line.
    var reports: Int { coaching.logger.count(in: .ui, at: .info, mentioning: "Presenting error") }

    /// The pane's packs over the harness's store, their writes through the real pack writer on the scripted
    /// packs boundary.
    func makePacksViewModel() -> CoachingPacksViewModel {
        let writer = PackWriter(repository: packRepository,
                                store: packs,
                                changes: coaching.changes,
                                identity: coaching.identity,
                                errorCenter: coaching.errorCenter,
                                logger: coaching.logger,
                                tryAgainDelay: .zero)
        return CoachingPacksViewModel(store: packs, writer: writer, logger: coaching.logger)
    }

    /// The pane over the real booking writer, or over `writer` when a test scripts the writes itself; its chat
    /// goes through the real session messenger over the scripted starter, or through `messaging` when a test
    /// says who can be written to.
    func makeViewModel(writer: (any BookingWriting)? = nil,
                       messaging: (any SessionMessaging)? = nil,
                       onSession: @escaping @MainActor (SessionDestination) -> Void = { _ in }) -> CoachingDashboardViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = 2
        let messenger = SessionMessenger(conversations: conversations, logger: coaching.logger, chatIsOn: true)
        return CoachingDashboardViewModel(repository: coaching.bookings,
                                          identity: coaching.identity,
                                          writer: writer ?? coaching.writer,
                                          store: store,
                                          messaging: messaging ?? messenger,
                                          changes: coaching.changes,
                                          answers: answers,
                                          words: coaching.words,
                                          errorCenter: coaching.errorCenter,
                                          logger: coaching.logger,
                                          calendar: calendar,
                                          now: { [clock] in clock.now },
                                          places: coaching.places,
                                          onConversation: opened.record,
                                          onSession: onSession)
    }

    /// Stores an hour's lesson Piotr asked the caller's coach for: waiting, or approved a day before the clock.
    @discardableResult
    func seed(_ id: String, _ day: String, _ time: String, approved: Bool = false) -> Booking {
        let request = Booking.fixture(id: id,
                                      coach: Self.own,
                                      bookerId: Self.piotrID,
                                      bookerName: "Piotr",
                                      startsAt: CoachTime.instant(day, time))
        let booking = approved ? request.approving(at: clock.now - .day) : request
        coaching.bookings.stored[id] = booking
        return booking
    }

    /// Stores a pack of five lessons Piotr asked the caller's coach for, which waits for the coach's answer.
    @discardableResult
    func seedPackRequest(_ id: String) -> SessionPack {
        let request = SessionPack.fixture(id: id, coach: Self.own, bookerId: Self.piotrID, bookerName: "Piotr")
        packRepository.stored[id] = request
        return request
    }
}

/// A `BookingWriting` that parks an approval until released and then answers the booking approved, so a test can
/// act while the write is out; every other write answers nothing and is counted.
@MainActor
final class ParkedBookingWriter: BookingWriting, HoldsRequests {
    let hold = RequestHold()
    private(set) var approvedIDs: [String] = []
    /// The message each approval carried, in order; `nil` for one without.
    private(set) var approvalMessages: [String?] = []
    private(set) var otherWrites = 0

    func approve(_ booking: Booking, message: String?) async -> Booking? {
        approvedIDs.append(booking.id)
        approvalMessages.append(message)
        await hold.wait()
        return booking.approving(at: booking.createdAt)
    }

    func decline(_ booking: Booking) async -> Booking? {
        otherWrites += 1
        return nil
    }

    func cancel(_ booking: Booking) async -> Booking? {
        otherWrites += 1
        return nil
    }

    func request(_ request: BookingRequest) async -> Booking? {
        otherWrites += 1
        return nil
    }

    func review(_ booking: Booking, _ draft: ReviewDraft) async -> Bool {
        otherWrites += 1
        return false
    }
}

/// A `MyCoachRepository` whose schedule a test scripts date by date: the general hours, the overrides written over
/// them and the bookings in the range. Hours writes are recorded and stored the way the backend would; while
/// `writeHold` is enabled a write parks before it lands.
@MainActor
final class ScriptedScheduleRepository: MyCoachRepository {
    struct Read: Equatable {
        let from: CalendarDay
        let days: Int
    }

    struct HoursWrite: Equatable {
        let day: CalendarDay
        /// `nil` for a return to the general hours.
        let hours: [HoursInterval]?
    }

    var stored: Coach?
    /// The general hours of the dates that have any; every other date is closed.
    var general: [CalendarDay: [HoursInterval]] = [:]
    var overrides: [CalendarDay: [HoursInterval]] = [:]
    var bookings: [Booking] = []
    var scheduleError: (any Error)?
    /// Thrown by every hours write when set, before anything is stored.
    var writeError: (any Error)?
    /// Thrown by the next hours writes, one each, before `writeError` is consulted.
    var failingWrites: [any Error] = []
    let writeHold = RequestHold()
    /// Parks the reads of a whole week while enabled, so a test can act while the page's read is out.
    let readHold = RequestHold()
    private(set) var reads: [Read] = []
    private(set) var hoursWrites: [HoursWrite] = []

    /// The reads of a whole week, as the page makes them; the store's read-back of one date is not one.
    var weekReads: [Read] { reads.filter { $0.days >= AppConfig.Coaches.weekLength } }

    func coach() async throws -> Coach? {
        stored
    }

    func save(_ draft: CoachDraft) async throws -> Coach {
        throw AppError.coachUpdateFailed
    }

    func schedule(from day: CalendarDay, days: Int) async throws -> CoachSchedule {
        reads.append(Read(from: day, days: days))
        if days >= AppConfig.Coaches.weekLength { await readHold.wait() }
        if let scheduleError { throw scheduleError }
        let dates = (0..<days).map(day.adding(days:)).map { date in
            ScheduleDay(date: date, hours: overrides[date] ?? general[date] ?? [], overridden: overrides[date] != nil)
        }
        return CoachSchedule(timeZone: stored?.timeZone ?? "Europe/Berlin",
                             stepMinutes: AppConfig.Coaches.slotStepMinutes,
                             days: dates,
                             bookings: bookings)
    }

    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async throws {
        hoursWrites.append(HoursWrite(day: day, hours: hours))
        await writeHold.wait()
        try throwIfScripted()
        overrides[day] = hours
    }

    func resetHours(on day: CalendarDay) async throws {
        hoursWrites.append(HoursWrite(day: day, hours: nil))
        await writeHold.wait()
        try throwIfScripted()
        overrides[day] = nil
    }

    func saveInvitation(_ text: String?) async throws {
        throw AppError.coachUpdateFailed
    }

    private func throwIfScripted() throws {
        if !failingWrites.isEmpty { throw failingWrites.removeFirst() }
        if let writeError { throw writeError }
    }
}

/// The coach's own schedule page over a scripted schedule: a real own-coach store that writes to the same
/// repository, the clock held at the Sunday the coaches suites stand at, the grid on a Berlin device whose week
/// begins on Monday.
@MainActor
struct CoachingScheduleHarness {
    /// Tuesday of the week after the clock's, every half hour of it still ahead: column 1 of that week's grid.
    static let tuesday = CoachTime.day("2026-12-08")
    /// `nonisolated`: the view model's test helpers read it from synchronous code.
    nonisolated static let tuesdayColumn = 1

    let repository = ScriptedScheduleRepository()
    let coaching = CoachHarness()
    let clock = DateClock(MockCoachWorld.start)
    let opened = Recorded<Booking>()
    let store: MyCoachStore

    init() {
        store = MyCoachStore(repository: repository,
                             identity: coaching.identity,
                             changes: coaching.changes,
                             errorCenter: coaching.errorCenter,
                             logger: coaching.logger,
                             tryAgainDelay: .zero)
    }

    var logger: SpyLogger { coaching.logger }
    var presentedError: AppError? { coaching.errorCenter.current?.error }
    /// What the store sent to the backend, in order.
    var writes: [ScriptedScheduleRepository.HoursWrite] { repository.hoursWrites }

    /// Tuesday's general hours, as the coming week's schedule answers them.
    func open(_ hours: [HoursInterval]) {
        repository.general[Self.tuesday] = hours
    }

    func makeViewModel() -> CoachingScheduleViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = 2
        return CoachingScheduleViewModel(repository: repository,
                                         store: store,
                                         changes: coaching.changes,
                                         errorCenter: coaching.errorCenter,
                                         logger: coaching.logger,
                                         calendar: calendar,
                                         now: { [clock] in clock.now },
                                         onOpenRequest: opened.record)
    }

    /// The view model on the week of Monday 7 December with its schedule loaded.
    func makeLoadedViewModel() async -> CoachingScheduleViewModel {
        let viewModel = makeViewModel()
        viewModel.showNextWeek()
        await viewModel.load()
        return viewModel
    }
}

extension CoachingScheduleViewModel {
    /// Taps Tuesday's half hour at `time`, as the grid would.
    func tapTuesday(_ time: String) async {
        await tap(day: CoachingScheduleHarness.tuesdayColumn, row: CoachTime.time(time))
    }

    /// What stands in Tuesday's half hour at `time`; `nil` until the week answered.
    func tuesdayCell(_ time: String) -> WeekGrid.Cell? {
        grid?.cell(day: CoachingScheduleHarness.tuesdayColumn, row: CoachTime.time(time))
    }

    func canToggleTuesday(_ time: String) -> Bool {
        canToggle(day: CoachingScheduleHarness.tuesdayColumn, row: CoachTime.time(time))
    }
}
