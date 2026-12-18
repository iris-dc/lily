import Foundation
import Testing
@testable import lily

/// The Coaching pane as a function of its list and the moment the view names, and the one calendar it is read
/// on: the device's, on the coach's own clock.
@MainActor
struct CoachingDashboardClockTests {
    private typealias Harness = CoachingDashboardHarness

    private let harness = Harness()
    private var repository: FakeBookingRepository { harness.repository }

    /// A Monday-first calendar on a clock in `zone`, as a device there would have it.
    private static func device(in zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.firstWeekday = 2
        return calendar
    }

    /// The pane on a device whose calendar is `calendar`, over the harness's fakes.
    private func makeViewModel(onDevice calendar: Calendar) -> CoachingDashboardViewModel {
        let messenger = SessionMessenger(conversations: harness.conversations, logger: harness.logger, chatIsOn: true)
        return CoachingDashboardViewModel(repository: harness.repository,
                                          identity: harness.coaching.identity,
                                          writer: harness.coaching.writer,
                                          store: harness.store,
                                          messaging: messenger,
                                          changes: harness.coaching.changes,
                                          words: harness.coaching.words,
                                          errorCenter: harness.coaching.errorCenter,
                                          logger: harness.logger,
                                          calendar: calendar,
                                          now: { [clock = harness.clock] in clock.now })
    }

    /// The sections are judged at the moment asked for, not by what the list said when it was read: the view
    /// names the minute, and nothing is read for it.
    @Test func aRequestWhoseStartPassedLeavesTheRequests() async {
        let piotr = harness.seed("piotr", "2026-12-08", "18:00")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        let start = CoachTime.instant("2026-12-08", "18:00")

        #expect(viewModel.agenda(at: start - .minute).requests == [piotr])
        #expect(viewModel.agenda(at: start).requests.isEmpty && viewModel.state == .content)
        #expect(viewModel.agenda.requests == [piotr], "the model's own clock has not moved")

        harness.clock.now = start
        #expect(viewModel.agenda.requests.isEmpty && viewModel.waitingCount == 0)
        #expect(repository.listedRoles.count == 1, "nothing is read for it")
    }

    /// Today's line follows the moment too: a session that is over is marked from its end, and at midnight the
    /// day is another.
    @Test func todaysLineFollowsTheMomentWithoutARead() async {
        let today = harness.seed("today", "2026-12-06", "16:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        let ends = CoachTime.instant("2026-12-06", "17:00")
        let midnight = CoachTime.instant("2026-12-07", "00:00")

        #expect(viewModel.agenda(at: ends - .minute).today == [CoachingTodayRow(booking: today, hasEnded: false)])
        #expect(viewModel.agenda(at: ends).today == [CoachingTodayRow(booking: today, hasEnded: true)])
        #expect(viewModel.agenda(at: midnight - .minute).today.count == 1)

        let nextDay = viewModel.agenda(at: midnight)
        #expect(nextDay.today.isEmpty && nextDay.thisWeek.isEmpty && nextDay.later.isEmpty)
        #expect(nextDay.sessionsThisWeek == 0, "Monday begins another week")
        #expect(repository.listedRoles.count == 1, "nothing is read for it")
    }

    /// A coach in Berlin whose phone is in New York on Sunday at 20:00, which is Monday 02:00 for the coach:
    /// Monday's 09:00 session is today's, the new week's first, and reads "09:00".
    @Test func thePaneGoesByTheCoachsClockWhereverTheDeviceIs() async {
        harness.clock.now = CoachTime.instant("2026-12-13", "20:00", in: CoachTime.newYork)
        let monday = harness.seed("monday", "2026-12-14", "09:00", approved: true)
        let viewModel = makeViewModel(onDevice: Self.device(in: CoachTime.newYork))
        await viewModel.loadIfStale()
        let now = harness.clock.now
        let format = SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: viewModel.calendar)

        #expect(viewModel.calendar.timeZone == CoachTime.berlin && viewModel.calendar.firstWeekday == 2)
        #expect(viewModel.agenda(at: now).today.map(\.booking) == [monday] && viewModel.agenda(at: now).later.isEmpty)
        #expect(viewModel.agenda(at: now).sessionsThisWeek == 1, "the week is counted on the same clock as the day")
        #expect(format.time(monday.startsAt) == "09:00" && format.day(monday.startsAt, relativeTo: now) == "Today")
        #expect(viewModel.isOnAnotherClock(at: now), "the pane says whose clock its times are on")
    }

    /// The clock is the own coach's once the store holds one, the one the bookings carry until then, and the
    /// device's with neither. The note follows the clocks, not the zones' names.
    @Test func theClockIsTheOwnCoachsThenTheBookingsThenTheDevices() async {
        let now = harness.clock.now
        let viewModel = makeViewModel(onDevice: Self.device(in: CoachTime.newYork))
        #expect(viewModel.calendar.timeZone == CoachTime.newYork && !viewModel.isOnAnotherClock(at: now))

        harness.seed("piotr", "2026-12-08", "18:00")
        await viewModel.loadIfStale()
        #expect(viewModel.calendar.timeZone == CoachTime.berlin && viewModel.isOnAnotherClock(at: now))

        harness.coaching.ownCoach.stored = Coach.fixture(id: TestFixtures.user.id, timeZone: CoachTime.kathmandu.identifier)
        await harness.store.reload()
        #expect(viewModel.calendar.timeZone == CoachTime.kathmandu && viewModel.isOnAnotherClock(at: now))

        let warsaw = makeViewModel(onDevice: Self.device(in: TimeZone(identifier: "Europe/Warsaw") ?? .gmt))
        harness.coaching.ownCoach.stored = Coach.fixture(id: TestFixtures.user.id)
        await harness.store.reload()
        #expect(warsaw.calendar.timeZone == CoachTime.berlin && !warsaw.isOnAnotherClock(at: now),
                "Warsaw's clock shows Berlin's time")
    }

    /// The week begins on the device's first weekday, on the coach's clock.
    @Test func theWeekBeginsOnTheDevicesFirstWeekday() async {
        var american = Self.device(in: CoachTime.newYork)
        american.firstWeekday = 1
        let saturday = harness.seed("saturday", "2026-12-12", "10:00", approved: true)
        let viewModel = makeViewModel(onDevice: american)
        let european = harness.makeViewModel()
        await viewModel.loadIfStale()
        await european.loadIfStale()

        let sundayFirst = viewModel.agenda(at: harness.clock.now)
        let mondayFirst = european.agenda(at: harness.clock.now)

        #expect(sundayFirst.thisWeek == [saturday] && sundayFirst.later.isEmpty && sundayFirst.sessionsThisWeek == 1,
                "Sunday the 6th begins a week that holds Saturday the 12th")
        #expect(mondayFirst.thisWeek.isEmpty && mondayFirst.later == [saturday] && mondayFirst.sessionsThisWeek == 0,
                "and ends one that began on Monday")
    }
}
