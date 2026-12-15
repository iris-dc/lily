import Foundation
import Testing
@testable import lily

/// The schedule page's weeks as pages: which there are, what is read ahead of the week on screen and when, what
/// a failed read ahead says, and the choice that stays while its week is off screen. What a move does to a read
/// that is out is in `CoachScheduleReadsTests`.
@MainActor
struct CoachScheduleWeeksTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var repository: FakeCoachRepository { harness.repository }

    private func request(from day: String, days: Int = 7) -> FakeCoachRepository.SlotRequest {
        FakeCoachRepository.SlotRequest(coachID: "coach-1", offerID: Harness.lesson.id, from: CoachTime.day(day), days: days)
    }

    private func grid(of state: CoachScheduleState) -> WeekGrid? {
        if case .grid(let grid) = state { return grid }
        return nil
    }

    /// Ten weeks from the one that holds today, whichever is on screen; any of them can be shown, as the pages
    /// come to rest on it, and nothing else.
    @Test func theWeeksAreThePagesFromThisWeekToTheHorizon() {
        let viewModel = harness.makeViewModel()
        let weeks = viewModel.weeks
        #expect(weeks.count == 10 && weeks.first == viewModel.week && weeks.last?.first == CoachTime.day("2027-02-01"))

        viewModel.show(weeks[3])
        #expect(viewModel.week == weeks[3] && viewModel.weeks == weeks && viewModel.canShowPreviousWeek)
        viewModel.show(weeks[9].next)
        viewModel.show(weeks[0].previous)
        #expect(viewModel.week == weeks[3], "a week the page does not offer is not shown")
        viewModel.show(weeks[9])
        #expect(viewModel.week == weeks[9] && !viewModel.canShowNextWeek)
    }

    /// The first read brings the week after the one on screen, so that week holds its grid before it is shown.
    /// Moving on to it costs the read of the week after it, by itself, and nothing is asked for twice.
    @Test func theWeekAfterIsThereBeforeItIsShownAndTheOneAfterItIsReadAsThePageMoves() async throws {
        let viewModel = harness.makeViewModel()
        let next = viewModel.week.next
        #expect(viewModel.state(of: next) == .loading)

        await viewModel.load()

        #expect(repository.slotRequests == [request(from: "2026-11-30", days: 14)])
        let ahead = try #require(grid(of: viewModel.state(of: next)), "the week after is kept before it is shown")
        #expect(ahead.cell(day: 1, row: CoachTime.time("16:00")) == .free(startsAt: Harness.tuesdayAtFour))
        #expect(viewModel.state == .empty, "and the week on screen keeps its own starts")

        viewModel.showNextWeek()
        #expect(viewModel.grid == ahead, "it stands the moment it is on screen")
        await viewModel.load()
        await viewModel.load()
        #expect(repository.slotRequests == [request(from: "2026-11-30", days: 14), request(from: "2026-12-14")])

        viewModel.showNextWeek()
        await viewModel.load()
        #expect(repository.slotRequests.count == 3 && repository.slotRequests.last == request(from: "2026-12-21"))
    }

    /// A read ahead that fails is told to nobody and marks nothing: a fault is logged as an error, a refusal
    /// the read of the week on screen would meet as a warning. Once its week is the one on screen it is asked
    /// for again, and a failure then is told.
    @Test func aFailedReadAheadIsQuietAndItsWeekIsReadAgainOnceItIsOnScreen() async {
        let viewModel = harness.makeViewModel()
        await viewModel.load()
        viewModel.showNextWeek()
        let ahead = viewModel.week.next
        repository.error = .network

        await viewModel.load()

        #expect(harness.presentedError == nil && viewModel.grid != nil && viewModel.state(of: ahead) == .loading)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Reading ahead", "coach-1", "failed") == 1, "a fault")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Reading ahead") == 0)
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Loading starts") == 0)

        repository.error = nil
        repository.slotsErrors[Harness.lesson.id] = .offerNotFound
        await viewModel.load()
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Reading ahead", "coach-1", "failed") == 1, "a refusal")
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Reading ahead") == 1)
        #expect(harness.presentedError == nil && repository.fetchedIDs.isEmpty, "which earns no read of the coach")
        repository.slotsErrors = [:]
        repository.error = .network

        viewModel.showNextWeek()
        await viewModel.load()
        #expect(viewModel.state == .failed && harness.presentedError == .network, "the week on screen says so")
        #expect(repository.slotRequests.last == request(from: "2026-12-14", days: 14))
    }

    /// A page draws an answer once the pages stand, so a tap can land on a start the newest answer took away:
    /// that answer is asked, and the start is no choice. One it still offers is.
    @Test func aStartTheNewestAnswerHoldsAsTakenIsNoChoice() async {
        let viewModel = await harness.makeLoadedViewModel()
        harness.coaching.changes.recordChange()
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false),
                        CoachSlot(startsAt: Harness.saturdayAtNine, free: true)])
        await viewModel.load()

        viewModel.select(.free(startsAt: Harness.tuesdayAtFour))
        #expect(viewModel.selectedStart == nil && viewModel.selectedEnd == nil, "the cell a page still drew as free")
        viewModel.select(.free(startsAt: Harness.saturdayAtNine))
        #expect(viewModel.selectedStart == Harness.saturdayAtNine)
    }

    /// A start chosen stays chosen while its week is off screen, and Continue asks for it from any week. A
    /// change anywhere reads the choice's week again beside the one on screen: a start somebody took a page
    /// away goes, and its request with it.
    @Test func aStartChosenAPageAwayStaysChosenAndIsJudgedByItsOwnWeek() async {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.showNextWeek()
        await viewModel.load()
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour && viewModel.selectedEnd != nil)
        #expect(viewModel.grid == nil && viewModel.isSelected(.free(startsAt: Harness.tuesdayAtFour)))
        viewModel.beginRequest()
        #expect(viewModel.request?.startsAt == Harness.tuesdayAtFour)

        harness.coaching.changes.recordChange()
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false)])
        await viewModel.load()

        #expect(viewModel.selectedStart == nil && viewModel.request == nil)
        #expect(Array(repository.slotRequests.suffix(2)) == [request(from: "2026-12-14", days: 14), request(from: "2026-12-07")])
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "no longer free") == 1)
    }
}
