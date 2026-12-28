import Foundation
import Testing
@testable import lily

/// The schedule page's view model over fakes: the slots boundary scripted, with a read a test can park, the booking
/// writer and the bookings store real over a fake bookings boundary whose request can be parked, the messenger
/// real over a fake starter and a fake sender, the clock held at the Sunday the coaches suites stand at. The
/// caller's packs stand by on the same change counter, over a fake boundary of their own, for a page that is
/// made to read them; the writer moves their counts with the sessions it writes, as the composition root's does.
@MainActor
struct CoachScheduleHarness {
    static let lesson = CoachOffer.fixture()
    static let extended = CoachOffer.fixture(id: "0c0ac4e5-0000-4000-8000-000000000002",
                                             name: "Extended session",
                                             minutes: 90,
                                             euros: 60)
    /// Tuesday of the week after the clock's: a free start, and the one after it, which is taken.
    static let tuesdayAtFour = CoachTime.instant("2026-12-08", "16:00")
    static let tuesdayAtHalfPastFour = CoachTime.instant("2026-12-08", "16:30")
    static let saturdayAtNine = CoachTime.instant("2026-12-12", "09:00")

    let repository = FakeCoachRepository()
    /// What the page reads through: the fake, with a read of the starts a test can park.
    let reads: HeldCoachRepository
    let coaching = CoachHarness()
    /// What the page's writer writes through: the fake bookings boundary, with a request a test can park.
    let writes: HeldBookingRepository
    /// The page's own writer, over the stores and the counter every other writer of the harness shares.
    let writer: BookingWriter
    /// What "Say hello" opens and sends through once a request went through.
    let conversations = FakeConversationStarter()
    let sender = FakeRoomMessageSender()
    /// What the caller's packs are read from, and the store a page made `withPacks` takes its sessions from.
    let packs = FakePackRepository()
    let myPacks: MyPacksStore
    let clock = DateClock(MockCoachWorld.start)
    /// The app's stays, which a test counts on as the root view would.
    let stays = AppStays()
    /// Where the page's request raises its sheet: the host the Coaches tab presents it from, over the two ways
    /// it leads a caller on, with the wait for the sheet to stand whole held until a test releases it.
    let sheet: SessionRequestSheetHost
    let growth = HeldSleep()
    /// The frame an early Done gives the landing, held until a test lets it pass.
    let frames = HeldSleep()
    /// The requests the caller was led on with under the sheet, and with no sheet up.
    let ledOnUnderSheet = Recorded<SentRequest>()
    let booked = Recorded<SentRequest>()
    let coach = Coach.fixture(offers: [lesson, extended])

    init() {
        reads = HeldCoachRepository(repository)
        writes = HeldBookingRepository(coaching.bookings)
        myPacks = MyPacksStore(repository: packs,
                               identity: coaching.identity,
                               changes: coaching.changes,
                               errorCenter: coaching.errorCenter,
                               logger: coaching.logger,
                               // On the harness's clock: a session of the week it shows has not started yet.
                               now: { [clock] in clock.now })
        writer = BookingWriter(repository: writes,
                               store: coaching.myBookings,
                               packs: myPacks,
                               changes: coaching.changes,
                               identity: coaching.identity,
                               errorCenter: coaching.errorCenter,
                               logger: coaching.logger,
                               tryAgainDelay: .zero)
        sheet = RequestSheetHost(logger: coaching.logger,
                                 sleep: { [growth] in try await growth.sleep(for: $0) },
                                 frame: { [frames] in try? await frames.sleep(for: .zero) },
                                 leadsOnUnderSheet: ledOnUnderSheet.record,
                                 leadsOn: booked.record)
        repository.coaches = [coach.id: coach]
        answer([CoachSlot(startsAt: Self.tuesdayAtFour, free: true),
                CoachSlot(startsAt: Self.tuesdayAtHalfPastFour, free: false),
                CoachSlot(startsAt: Self.saturdayAtNine, free: true)])
    }

    var bookings: FakeBookingRepository { coaching.bookings }
    var presentedError: AppError? { coaching.errorCenter.current?.error }

    /// What the slots boundary answers from now on, whatever range is asked for; a grid keeps its own week's.
    func answer(_ slots: [CoachSlot]) {
        repository.slots = CoachSlots(timeZone: "Europe/Berlin",
                                      stepMinutes: AppConfig.Coaches.slotStepMinutes,
                                      from: CoachTime.day("2026-12-07"),
                                      days: AppConfig.Coaches.weekLength,
                                      slots: slots)
    }

    /// A device in `zone` whose week begins on `firstWeekday` (2 is Monday); the page opens on `offerID` where
    /// one is given, and reads the caller's packs only when made `withPacks`.
    func makeViewModel(coach: Coach? = nil,
                       in zone: TimeZone = CoachTime.berlin,
                       firstWeekday: Int = 2,
                       offerID: String? = nil,
                       withPacks: Bool = false) -> CoachScheduleViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.firstWeekday = firstWeekday
        let messenger = SessionMessenger(conversations: conversations, sender: sender, logger: coaching.logger, chatIsOn: true)
        return CoachScheduleViewModel(coach: coach ?? self.coach,
                                      offerID: offerID,
                                      repository: reads,
                                      writer: writer,
                                      bookings: coaching.myBookings,
                                      packs: withPacks ? myPacks : nil,
                                      changes: coaching.changes,
                                      errorCenter: coaching.errorCenter,
                                      messaging: messenger,
                                      logger: coaching.logger,
                                      calendar: calendar,
                                      now: { [clock] in clock.now },
                                      stay: { [stays] in stays.current },
                                      sheet: sheet)
    }

    /// The sheet has grown to its whole height: the wait for it ends, and what it held back has run.
    func letTheSheetStandWhole() async {
        await settle { !growth.held.isEmpty }
        growth.release()
        await drain()
    }

    /// Done on "Request sent", and the frame an early one gives the landing before the sheet goes.
    func tapDone() async {
        sheet.finish()
        await drain()
        guard !frames.held.isEmpty else { return }
        frames.release()
        await drain()
    }

    /// The view model on the week of Monday 7 December with its starts loaded.
    func makeLoadedViewModel() async -> CoachScheduleViewModel {
        let viewModel = makeViewModel()
        viewModel.showNextWeek()
        await viewModel.load()
        return viewModel
    }
}

/// What a test reads of, and does to, a page of starts: the schedule behind "Book a session" and the page where a
/// session's new time is picked.
extension CoachStartsPicking {
    /// What the week on screen holds.
    var state: CoachScheduleState { state(of: week) }

    /// Whether the week on screen says whose clock its times are on.
    var showsOwnZone: Bool { showsOwnZone(in: week) }

    /// The grid on screen; `nil` while the page shows anything else.
    var grid: WeekGrid? {
        if case .grid(let grid) = state { return grid }
        return nil
    }

    /// Taps the cell of `start`, as the grid would.
    func tap(_ start: Date, free: Bool = true) {
        select(free ? .free(startsAt: start) : .taken(startsAt: start))
    }
}
