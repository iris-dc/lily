import Foundation
import Testing
@testable import lily

/// The schedule page's reads of the starts as the page's own: a move takes down no read that is out and asks
/// for no week twice, a pull to refresh does not wait for the week the pages lead on to, and the page that
/// leaves the screen ends what is out. Each load runs in a task of its own that the next move cancels, as the
/// view's task does.
@MainActor
struct CoachScheduleReadsTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var repository: FakeCoachRepository { harness.repository }
    private var hold: RequestHold { harness.reads.slotsHold }

    private func request(from day: String, days: Int = 7) -> FakeCoachRepository.SlotRequest {
        FakeCoachRepository.SlotRequest(coachID: "coach-1", offerID: Harness.lesson.id, from: CoachTime.day(day), days: days)
    }

    /// The page is on the week of 7 December and the read ahead of the week after is out when the pages move
    /// on to that week. Nothing is asked for it again: the page waits for the read that is out, shows its grid
    /// when it answers, and then reads the week after that one.
    @Test func aMoveOntoAWeekWhoseReadAheadIsOutWaitsForItAndAsksForNothingTwice() async {
        let nextTuesday = CoachTime.instant("2026-12-15", "09:00")
        harness.answer([CoachSlot(startsAt: nextTuesday, free: true)])
        let viewModel = harness.makeViewModel()
        await viewModel.load()
        viewModel.showNextWeek()
        hold.isEnabled = true
        let shown = Task { await viewModel.load() }
        await settle { hold.isHolding }
        #expect(repository.slotRequests == [request(from: "2026-11-30", days: 14), request(from: "2026-12-14")])

        viewModel.showNextWeek()
        shown.cancel()
        let moved = Task { await viewModel.load() }
        await drain()
        #expect(viewModel.state == .loading && repository.slotRequests.count == 2, "the read that is out is waited for")

        hold.release()
        await shown.value
        await moved.value

        #expect(viewModel.grid?.cell(day: 1, row: CoachTime.time("09:00")) == .free(startsAt: nextTuesday))
        #expect(repository.slotRequests == [request(from: "2026-11-30", days: 14),
                                            request(from: "2026-12-14"),
                                            request(from: "2026-12-21")])
    }

    /// A finger that rests around the middle of two weeks shows the one, the other, the one again: the read
    /// ahead of the week after is asked for once, not once per crossing.
    @Test func aFingerCrossingTheHalfWayPointBackAndForthMakesOneRequest() async {
        let viewModel = harness.makeViewModel()
        await viewModel.load()
        let weeks = viewModel.weeks
        hold.isEnabled = true
        var loads: [Task<Void, Never>] = []

        for _ in 0..<3 {
            for week in [weeks[1], weeks[0]] {
                viewModel.show(week)
                loads.last?.cancel()
                loads.append(Task { await viewModel.load() })
                await drain()
            }
        }

        await settle { hold.isHolding }
        #expect(repository.slotRequests == [request(from: "2026-11-30", days: 14), request(from: "2026-12-14")])
        hold.release()
        for load in loads { await load.value }
        #expect(repository.slotRequests.count == 2 && viewModel.state(of: weeks[2]) == .empty, "and its answer is kept")
    }

    /// The page moves on before its first read answered: that read is not taken down, the week the page
    /// opened on is in hand when the pages come back to it, and the week it moved to came with it.
    @Test func aMoveTakesDownNoReadThatIsOut() async {
        let viewModel = harness.makeViewModel()
        hold.isEnabled = true
        let opening = Task { await viewModel.load() }
        await settle { hold.isHolding }

        viewModel.showNextWeek()
        opening.cancel()
        let moved = Task { await viewModel.load() }
        await drain()
        hold.release()
        await opening.value
        await moved.value

        #expect(repository.slotRequests == [request(from: "2026-11-30", days: 14), request(from: "2026-12-14")])
        #expect(viewModel.grid != nil, "the week the page moved to came with the first read")
        viewModel.showPreviousWeek()
        #expect(viewModel.state == .empty, "and the week it opened on is in hand")
    }

    /// A read that fails after the page moved on is told to nobody: the week then on screen speaks for itself.
    @Test func aReadThatFailsAfterThePageMovedOnIsToldToNobody() async {
        let viewModel = harness.makeViewModel()
        repository.error = .network
        hold.isEnabled = true
        let opening = Task { await viewModel.load() }
        await settle { hold.isHolding }

        viewModel.showNextWeek()
        opening.cancel()
        repository.error = nil
        hold.release()
        await opening.value

        #expect(harness.presentedError == nil && viewModel.state(of: viewModel.weeks[0]) == .loading)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Reading ahead", "2026-11-30", "failed") == 1)
        await viewModel.load()
        #expect(viewModel.grid != nil && harness.presentedError == nil)
    }

    /// The page that leaves the screen ends the read that is out: what becomes of it is nobody's failure, a
    /// read that waited behind it is not made, and a page that comes back reads anew.
    @Test func thePageThatLeavesTheScreenEndsWhatIsOut() async {
        repository.error = .network
        let viewModel = harness.makeViewModel()
        hold.isEnabled = true
        let opening = Task { await viewModel.load() }
        await settle { hold.isHolding }

        viewModel.endReads()
        hold.release()
        await opening.value

        #expect(viewModel.state == .loading && harness.presentedError == nil && repository.slotRequests.count == 1)
        #expect(harness.coaching.logger.count(in: .coaches, at: .error, mentioning: "failed") == 0)

        repository.error = nil
        await viewModel.load()
        #expect(viewModel.state == .empty && repository.slotRequests.count == 2)
    }

    /// A device west of the coach reads the week after by itself. A pull to refresh waits for the week on
    /// screen alone: the week the pages lead on to is read behind it, with nobody held until it answers.
    @Test func aReloadWaitsForTheWeekOnScreenAndTheReadAheadFollows() async {
        let viewModel = harness.makeViewModel(in: CoachTime.newYork, firstWeekday: 1)
        await viewModel.load()
        let both = [request(from: "2026-12-06", days: 8), request(from: "2026-12-13", days: 8)]
        #expect(repository.slotRequests == both)

        hold.isEnabled = true
        let reloaded = Recorded<Bool>()
        let reload = Task {
            await viewModel.reload()
            reloaded.record(true)
        }
        await settle { hold.isHolding }
        #expect(repository.slotRequests == both + [both[0]])
        hold.release()
        hold.isEnabled = true
        await settle { !reloaded.values.isEmpty }
        await settle { hold.isHolding }
        #expect(repository.slotRequests == both + both, "the week after is read behind a reload that did not wait for it")

        hold.release()
        await reload.value
        await viewModel.load()
        #expect(repository.slotRequests.count == 4)
    }
}
