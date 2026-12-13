import Foundation
import Testing
@testable import lily

/// The coach's own schedule page where a proposed new time holds half hours of the week on screen.
@MainActor
struct CoachingScheduleProposalTests {
    private typealias Harness = CoachingScheduleHarness

    private let harness = Harness()

    /// A half hour a proposed time holds is no toggle, though it stands inside the open hours, and a tap on it
    /// leads to the booking it is proposed for, as a requested one leads to its request; nothing is written.
    @Test func aHalfHourAProposedTimeHoldsIsNoToggleAndLeadsToItsBooking() async {
        let session = Booking.fixture(id: "session", startsAt: CoachTime.instant("2026-12-09", "10:00"))
            .approving(at: harness.clock.now)
            .proposed(by: .booker, movingBy: -1 * .day)
        harness.open([HoursInterval("09:00", "12:00")])
        harness.repository.bookings = [session]
        let viewModel = await harness.makeLoadedViewModel()

        let ten = CoachTime.instant("2026-12-08", "10:00")
        #expect(viewModel.tuesdayCell("10:00") == .proposed(session, startsAt: ten))
        #expect(viewModel.tuesdayCell("10:30") == .proposed(session, startsAt: ten + 30 * .minute))
        #expect(!viewModel.canToggleTuesday("10:00") && !viewModel.canToggleTuesday("10:30"))
        #expect(viewModel.canToggleTuesday("09:30") && viewModel.canToggleTuesday("11:00"), "the ones around it are the coach's")

        await viewModel.tapTuesday("10:30")

        #expect(harness.opened.values == [session] && harness.writes.isEmpty)
    }
}
