import Foundation
@testable import lily

/// The schedule page's view model over fakes: the slots boundary scripted, the booking writer and the bookings store
/// real over a fake bookings boundary, the clock held at the Sunday the coaches suites stand at.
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
    let coaching = CoachHarness()
    let clock = DateClock(MockCoachWorld.start)
    let booked = Recorded<Booking>()
    let coach = Coach.fixture(offers: [lesson, extended])

    init() {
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

    /// A device in `zone` whose week begins on `firstWeekday` (2 is Monday).
    func makeViewModel(coach: Coach? = nil,
                       in zone: TimeZone = CoachTime.berlin,
                       firstWeekday: Int = 2) -> CoachScheduleViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.firstWeekday = firstWeekday
        return CoachScheduleViewModel(coach: coach ?? self.coach,
                                      repository: repository,
                                      writer: coaching.writer,
                                      bookings: coaching.myBookings,
                                      changes: coaching.changes,
                                      errorCenter: coaching.errorCenter,
                                      logger: coaching.logger,
                                      calendar: calendar,
                                      now: { [clock] in clock.now },
                                      onBooked: booked.record)
    }

    /// The view model on the week of Monday 7 December with its starts loaded.
    func makeLoadedViewModel() async -> CoachScheduleViewModel {
        let viewModel = makeViewModel()
        viewModel.showNextWeek()
        await viewModel.load()
        return viewModel
    }
}

extension CoachScheduleViewModel {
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
