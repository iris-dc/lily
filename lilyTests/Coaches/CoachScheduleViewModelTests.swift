import Foundation
import Testing
@testable import lily

/// The schedule page: which offer and week it shows, what it asks the backend for and when, the grid it builds in
/// the device's zone, and the rules of the choice.
@MainActor
struct CoachScheduleViewModelTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var repository: FakeCoachRepository { harness.repository }

    private func request(_ offer: CoachOffer, from day: String, days: Int = 7) -> FakeCoachRepository.SlotRequest {
        FakeCoachRepository.SlotRequest(coachID: "coach-1", offerID: offer.id, from: CoachTime.day(day), days: days)
    }

    /// The first offer and the week that holds today, asked for as the coach's dates with the week after it in
    /// the same request.
    @Test func thePageOpensOnTheFirstOfferAndThisWeek() async {
        let viewModel = harness.makeViewModel()
        #expect(viewModel.offer == Harness.lesson)
        #expect(viewModel.week.first == CoachTime.day("2026-11-30") && viewModel.state == .loading)

        await viewModel.load()
        await viewModel.load()

        #expect(repository.slotRequests == [request(Harness.lesson, from: "2026-11-30", days: 14)], "an answer in hand is kept")
        #expect(viewModel.state == .empty, "none of the answer's starts falls in this week")
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "Schedule of coach coach-1 opened") == 1)
    }

    @Test func theStartsOfTheWeekBecomeItsGrid() async throws {
        let viewModel = await harness.makeLoadedViewModel()

        let grid = try #require(viewModel.grid)
        #expect(grid.span.first == CoachTime.day("2026-12-07"))
        #expect(grid.rows == [CoachTime.time("09:00"), CoachTime.time("16:00"), CoachTime.time("16:30")])
        #expect(grid.cell(day: 1, row: CoachTime.time("16:00")) == .free(startsAt: Harness.tuesdayAtFour))
        #expect(grid.cell(day: 1, row: CoachTime.time("16:30")) == .taken(startsAt: Harness.tuesdayAtHalfPastFour))
        #expect(grid.cell(day: 5, row: CoachTime.time("09:00")) == .free(startsAt: Harness.saturdayAtNine))
        #expect(grid.cell(day: 0, row: CoachTime.time("16:00")) == .closed && !grid.hasCells(onDay: 0))
    }

    /// Going back to a week or an offer the screen has seen costs no request; going on to the week that was read
    /// ahead costs the read of the one after it.
    @Test func answersAreKeptPerOfferAndWeek() async {
        let viewModel = harness.makeViewModel()
        await viewModel.load()
        viewModel.showNextWeek()
        await viewModel.load()
        viewModel.showPreviousWeek()
        await viewModel.load()
        viewModel.chooseOffer(id: Harness.extended.id)
        await viewModel.load()
        viewModel.chooseOffer(id: Harness.lesson.id)
        viewModel.showNextWeek()
        await viewModel.load()

        #expect(repository.slotRequests == [request(Harness.lesson, from: "2026-11-30", days: 14),
                                            request(Harness.lesson, from: "2026-12-14"),
                                            request(Harness.extended, from: "2026-11-30", days: 14)])
    }

    /// A change to anything of coaches makes every kept answer stale: the pair on screen is read again, its old
    /// grid staying up meanwhile, and another week is read again when it is next shown.
    @Test func aChangeAnywhereReadsTheWeekAgainAndKeepsItsGridMeanwhile() async {
        let viewModel = harness.makeViewModel()
        await viewModel.load()
        viewModel.showNextWeek()
        await viewModel.load()
        let before = viewModel.loadKey

        harness.coaching.changes.recordChange()
        #expect(viewModel.loadKey != before, "the view's task restarts")
        #expect(viewModel.grid != nil, "the grid stays while the new answer is out")
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false)])
        await viewModel.load()

        #expect(repository.slotRequests.count == 3)
        #expect(viewModel.grid?.cell(day: 1, row: CoachTime.time("16:00")) == .taken(startsAt: Harness.tuesdayAtFour))
        viewModel.showPreviousWeek()
        await viewModel.load()
        #expect(repository.slotRequests.count == 4, "the other week's answer was stale too")
    }

    /// Never before the week that holds today, never a week that begins past the sixty days of the horizon.
    @Test func theWeeksStopAtThisWeekAndAtTheHorizon() {
        let viewModel = harness.makeViewModel()
        #expect(!viewModel.canShowPreviousWeek && viewModel.canShowNextWeek)
        viewModel.showPreviousWeek()
        #expect(viewModel.week.first == CoachTime.day("2026-11-30"))

        var steps = 0
        while viewModel.canShowNextWeek, steps < 20 {
            viewModel.showNextWeek()
            steps += 1
        }
        #expect(steps == 9 && viewModel.week.first == CoachTime.day("2027-02-01") && viewModel.canShowPreviousWeek)
        viewModel.showNextWeek()
        #expect(viewModel.week.first == CoachTime.day("2027-02-01"), "the arrow that is off does nothing")
    }

    /// A free start is chosen, the chosen one let go by a second tap; a taken start and a closed cell are no choice.
    @Test func onlyAFreeStartCanBeChosen() async {
        let viewModel = await harness.makeLoadedViewModel()
        #expect(viewModel.selectedStart == nil && viewModel.selectedEnd == nil)

        viewModel.tap(Harness.tuesdayAtHalfPastFour, free: false)
        viewModel.select(.closed)
        #expect(viewModel.selectedStart == nil)

        viewModel.tap(Harness.tuesdayAtFour)
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour)
        #expect(viewModel.selectedEnd == CoachTime.instant("2026-12-08", "17:00"), "an hour's lesson")
        #expect(viewModel.isSelected(.free(startsAt: Harness.tuesdayAtFour)))
        #expect(!viewModel.isSelected(.free(startsAt: Harness.saturdayAtNine)))
        viewModel.tap(Harness.saturdayAtNine)
        #expect(viewModel.selectedStart == Harness.saturdayAtNine, "one choice at a time")
        viewModel.tap(Harness.saturdayAtNine)
        #expect(viewModel.selectedStart == nil)
    }

    /// The choice is a start of the offer on screen: another offer lets it go, another week keeps it.
    @Test func anotherOfferLetsTheChoiceGoAndAnotherWeekKeepsIt() async {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.chooseOffer(id: Harness.extended.id)
        #expect(viewModel.selectedStart == nil && viewModel.offer == Harness.extended)

        viewModel.tap(Harness.tuesdayAtFour)
        #expect(viewModel.selectedEnd == CoachTime.instant("2026-12-08", "17:30"), "the end follows the offer's length")
        viewModel.chooseOffer(id: Harness.extended.id)
        viewModel.chooseOffer(id: "no-such-offer")
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour, "the same offer, or one the coach has not, changes nothing")
        viewModel.showNextWeek()
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour && viewModel.week.first == CoachTime.day("2026-12-14"))
        #expect(viewModel.isSelected(.free(startsAt: Harness.tuesdayAtFour)), "it stays chosen while its week is off screen")
        viewModel.chooseOffer(id: Harness.lesson.id)
        #expect(viewModel.selectedStart == nil)
    }

    /// A device in New York draws its own week, Sunday first, asks for the eight dates of the coach it touches,
    /// places a Berlin afternoon in its morning and says whose clock the times are on. Two of its weeks touch
    /// fifteen of the coach's dates, one more than a request may ask for: the week after is read by itself.
    @Test func aDeviceInAnotherZoneDrawsItsOwnWeekAndSaysSo() async throws {
        let viewModel = harness.makeViewModel(in: CoachTime.newYork, firstWeekday: 1)
        #expect(viewModel.week.first == CoachTime.day("2026-12-06") && viewModel.showsOwnZone)

        await viewModel.load()

        #expect(repository.slotRequests == [request(Harness.lesson, from: "2026-12-06", days: 8),
                                            request(Harness.lesson, from: "2026-12-13", days: 8)])
        let grid = try #require(viewModel.grid)
        #expect(grid.cell(day: 2, row: CoachTime.time("10:00")) == .free(startsAt: Harness.tuesdayAtFour))
        viewModel.tap(Harness.tuesdayAtFour)
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour, "the choice is the instant, whatever the wall clock")
    }

    /// The line is about the clock, not the zone's name: Warsaw keeps Berlin's time.
    @Test func theZoneIsNamedOnlyWhenTheClocksDiffer() throws {
        #expect(!harness.makeViewModel().showsOwnZone)
        let warsaw = try #require(TimeZone(identifier: "Europe/Warsaw"))
        #expect(!harness.makeViewModel(in: warsaw).showsOwnZone)
        #expect(harness.makeViewModel(in: CoachTime.kathmandu).showsOwnZone)
    }

    /// Nothing to show and the read failed: the page offers a retry. A failed re-read keeps the grid it has.
    @Test func aFailedReadOffersARetryAndAFailedRereadKeepsTheGrid() async {
        repository.error = .network
        let viewModel = harness.makeViewModel()
        viewModel.showNextWeek()
        await viewModel.load()
        #expect(viewModel.state == .failed && harness.presentedError == .network)
        #expect(harness.coaching.logger.count(in: .coaches, at: .error, mentioning: "coach-1", "failed") == 1)

        repository.error = nil
        await viewModel.reload()
        #expect(viewModel.grid != nil)

        repository.error = .coachesUnavailable
        await viewModel.reload()
        #expect(viewModel.grid != nil && harness.presentedError == .coachesUnavailable)
    }

    /// A caller cancelled before it asked (the week was flipped under it) asks for nothing, and nothing failed.
    /// What a move does to a read that is out is in `CoachScheduleReadsTests`.
    @Test func aCancelledCallerAsksForNothing() async {
        repository.error = .network
        let viewModel = harness.makeViewModel()
        let read = Task { await viewModel.load() }
        read.cancel()
        await read.value
        #expect(viewModel.state != .failed && harness.presentedError == nil && repository.slotRequests.isEmpty)
    }

    @Test func aCoachWithoutAnOfferShowsNothingAndAsksForNothing() async {
        let none = harness.makeViewModel(coach: .fixture(offers: []))
        await none.load()
        #expect(none.offer == nil && none.state == .empty && repository.slotRequests.isEmpty)
    }
}
