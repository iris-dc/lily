import Foundation
@testable import lily

/// The page where a session's new time is picked, over fakes: the starts the booking could move to scripted on
/// the fake bookings boundary, the booking writer real over that boundary with a proposal that can be parked,
/// the clock held at the Sunday the coaches suites stand at. The session is a confirmed hour on Tuesday
/// 8 December at 16:00, in the week after the clock's; the week's answer reads that hour as taken, since it is no
/// new time, with two free starts beside it.
@MainActor
struct NewTimeHarness {
    static let sessionStart = CoachScheduleHarness.tuesdayAtFour
    static let tuesdayAtSix = CoachTime.instant("2026-12-08", "18:00")
    static let saturdayAtNine = CoachScheduleHarness.saturdayAtNine
    /// The person who booked the session the caller coaches.
    static let clientID = "u-2"

    let coaching = CoachHarness()
    /// What the page reads and its writer writes through: the fake bookings boundary, with a proposal a test
    /// can park.
    let writes: HeldBookingRepository
    let writer: BookingWriter
    let clock = DateClock(MockCoachWorld.start)
    /// The app's stays, which a test counts on as the root view would.
    let stays = AppStays()
    /// What the page handed on each time it was left: the booking as it then stood, `nil` for one that is gone.
    let left = Recorded<Booking?>()

    init() {
        writes = HeldBookingRepository(coaching.bookings)
        writer = BookingWriter(repository: writes,
                               store: coaching.myBookings,
                               changes: coaching.changes,
                               identity: coaching.identity,
                               errorCenter: coaching.errorCenter,
                               logger: coaching.logger,
                               tryAgainDelay: .zero)
        answer([CoachSlot(startsAt: Self.sessionStart, free: false),
                CoachSlot(startsAt: Self.tuesdayAtSix, free: true),
                CoachSlot(startsAt: Self.saturdayAtNine, free: true)])
    }

    var bookings: FakeBookingRepository { coaching.bookings }
    var presentedError: AppError? { coaching.errorCenter.current?.error }
    /// The bookings the page was left with, in order; a booking that is gone is left out.
    var handed: [Booking] { left.values.compactMap { $0 } }

    /// What the starts a booking could move to answer from now on, whatever booking and range are asked for; a
    /// grid keeps its own week's.
    func answer(_ slots: [CoachSlot]) {
        bookings.movableSlots = CoachSlots(timeZone: "Europe/Berlin",
                                           stepMinutes: AppConfig.Coaches.slotStepMinutes,
                                           from: CoachTime.day("2026-12-07"),
                                           days: AppConfig.Coaches.weekLength,
                                           slots: slots)
    }

    /// A confirmed session stored as the backend holds it: the caller's own with the fixture coach, or with
    /// `coached` one somebody booked with the caller, whose side is then the coach's.
    @discardableResult
    func seedSession(_ id: String = "session", coached: Bool = false, startsAt: Date? = nil) -> Booking {
        let startsAt = startsAt ?? Self.sessionStart
        let request: Booking
        if coached {
            bookings.cancellingSide = .coach
            request = Booking.fixture(id: id,
                                      coach: .fixture(id: TestFixtures.user.id, displayName: TestFixtures.displayName),
                                      bookerId: Self.clientID,
                                      bookerName: "Piotr",
                                      startsAt: startsAt)
        } else {
            request = Booking.fixture(id: id, startsAt: startsAt)
        }
        let session = request.approving(at: clock.now - .day)
        bookings.stored[id] = session
        return session
    }

    /// The page for `booking` on a device in `zone` whose week begins on Monday.
    func makeViewModel(for booking: Booking,
                       role: BookingRole = .booker,
                       in zone: TimeZone = CoachTime.berlin) -> NewTimeViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.firstWeekday = 2
        return NewTimeViewModel(destination: NewTimeDestination(booking: booking, role: role),
                                bookings: writes,
                                writer: writer,
                                changes: coaching.changes,
                                errorCenter: coaching.errorCenter,
                                logger: coaching.logger,
                                calendar: calendar,
                                now: { [clock] in clock.now },
                                stay: { [stays] in stays.current },
                                onLeave: left.record)
    }

    /// The page with the starts of the session's week loaded.
    func makeLoadedViewModel(for booking: Booking, role: BookingRole = .booker) async -> NewTimeViewModel {
        let viewModel = makeViewModel(for: booking, role: role)
        await viewModel.load()
        return viewModel
    }
}

extension NewTimeViewModel {
    /// The first start that can be asked for, from the week the page opened on onwards; one an hour or more
    /// ahead, so a world on the device's clock cannot pass it between the read and the write.
    func firstFreeStart(after soonest: Date = Date.now + .hour) async -> Date? {
        for _ in 0..<3 {
            await load()
            if let grid {
                for day in grid.days.indices {
                    for row in grid.rows {
                        if case .free(let start) = grid.cell(day: day, row: row), start > soonest { return start }
                    }
                }
            }
            guard canShowNextWeek else { return nil }
            showNextWeek()
        }
        return nil
    }
}
