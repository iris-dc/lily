import Foundation
import Testing
@testable import lily

/// A tap on the coach's grid is computed from what the backend holds: while a reset, a read after a rule edit or
/// the read after a failed write is out, the grid takes no tap, and once they are in it shows what is stored.
@MainActor
struct CoachingScheduleTruthTests {
    private typealias Harness = CoachingScheduleHarness
    private typealias Write = ScriptedScheduleRepository.HoursWrite

    private let harness = Harness()
    private var repository: ScriptedScheduleRepository { harness.repository }

    private static let probes = ["08:00", "09:00", "10:00", "11:00", "11:30", "14:00", "15:00", "15:30", "16:30"]

    /// The probed half hours of Tuesday the grid draws open.
    private func shownOpen(_ viewModel: CoachingScheduleViewModel) -> [String] {
        Self.probes.filter {
            if case .open = viewModel.tuesdayCell($0) { return true }
            return false
        }
    }

    /// The probed half hours of Tuesday the backend holds open.
    private var storedOpen: [String] {
        let hours = repository.overrides[Harness.tuesday] ?? repository.general[Harness.tuesday] ?? []
        return Self.probes.filter { probe in
            let time = CoachTime.time(probe)
            return hours.contains { $0.from <= time && time < $0.to }
        }
    }

    /// "Show these hours" draws the gap as rows at once: the grid is kept per week and minute, so the kept one
    /// goes with the tap, not with the minute.
    @Test func aGapThatIsExpandedIsDrawnAsRowsAtOnce() async throws {
        harness.open([HoursInterval("09:00", "12:00")])
        let viewModel = await harness.makeLoadedViewModel()
        let before = try #require(viewModel.grid)
        let gaps = before.lines(within: AppConfig.Coaches.scheduleEditorRows).compactMap { line -> ClosedRange<ClockTime>? in
            if case .gap(let range) = line { return range }
            return nil
        }
        let gap = try #require(gaps.last, "the hours after the open ones are one mark")
        let builds = viewModel.gridBuilds
        #expect(!before.rows.contains(gap.lowerBound) && !before.rows.contains(gap.upperBound))

        viewModel.expand(gap)

        let after = try #require(viewModel.grid)
        #expect(after.rows.contains(gap.lowerBound) && after.rows.contains(gap.upperBound), "in the same minute")
        #expect(viewModel.gridBuilds == builds + 1, "built once more, for the tap")
    }

    /// The hours the coach just discarded are no base for an edit: a tap while the reset is out writes nothing.
    @Test func aTapWhileADayIsBeingResetWritesNothing() async {
        harness.open([HoursInterval("09:00", "12:00")])
        repository.overrides[Harness.tuesday] = [HoursInterval("14:00", "16:00")]
        let viewModel = await harness.makeLoadedViewModel()

        repository.writeHold.isEnabled = true
        let reset = Task { await viewModel.resetDay(Harness.tuesdayColumn) }
        await settle(until: { repository.writeHold.isHolding })
        let tap = Task { await viewModel.tapTuesday("15:00") }
        await drain()
        repository.writeHold.release()
        await reset.value
        await tap.value

        #expect(harness.writes == [Write(day: Harness.tuesday, hours: nil)], "the reset alone went out")
        #expect(repository.overrides.isEmpty && !viewModel.isChanged(day: Harness.tuesdayColumn))
        #expect(shownOpen(viewModel) == storedOpen && shownOpen(viewModel) == ["09:00", "10:00", "11:00", "11:30"])
    }

    /// After the reset the next tap edits the general hours, which is what the date now has.
    @Test func theTapAfterAResetEditsTheGeneralHours() async {
        harness.open([HoursInterval("09:00", "12:00")])
        repository.overrides[Harness.tuesday] = [HoursInterval("14:00", "16:00")]
        let viewModel = await harness.makeLoadedViewModel()

        await viewModel.resetDay(Harness.tuesdayColumn)
        await viewModel.tapTuesday("11:30")

        let trimmed = Write(day: Harness.tuesday, hours: [HoursInterval("09:00", "11:30")])
        #expect(harness.writes == [Write(day: Harness.tuesday, hours: nil), trimmed])
        #expect(shownOpen(viewModel) == storedOpen)
    }

    /// A rule saved in the editor moved the general hours: until the grid has read them, a tap would pin the old
    /// ones on its date.
    @Test func aTapBeforeTheGridReadARuleEditWritesNothingAndTheNextOneEditsTheNewHours() async {
        harness.open([HoursInterval("08:00", "17:00")])
        let viewModel = await harness.makeLoadedViewModel()

        repository.general[Harness.tuesday] = [HoursInterval("12:00", "17:00")]
        harness.coaching.changes.recordChange()
        #expect(!viewModel.canToggleTuesday("16:30"), "the grid on screen is no longer the truth")
        await viewModel.tapTuesday("16:30")
        #expect(harness.writes.isEmpty)

        await viewModel.load()
        #expect(shownOpen(viewModel) == storedOpen && viewModel.canToggleTuesday("16:30"))
        await viewModel.tapTuesday("16:30")
        #expect(harness.writes == [Write(day: Harness.tuesday, hours: [HoursInterval("12:00", "16:30")])])
        #expect(shownOpen(viewModel) == storedOpen)
    }

    /// The same while the read is out: the tap waits for nothing and writes nothing, and the read's answer stands.
    @Test func aTapWhileTheWeekIsBeingReadWritesNothing() async {
        harness.open([HoursInterval("08:00", "17:00")])
        let viewModel = await harness.makeLoadedViewModel()
        repository.general[Harness.tuesday] = [HoursInterval("12:00", "17:00")]
        harness.coaching.changes.recordChange()

        repository.readHold.isEnabled = true
        let read = Task { await viewModel.load() }
        await settle(until: { repository.readHold.isHolding })
        await viewModel.tapTuesday("16:30")
        repository.readHold.release()
        await read.value

        #expect(harness.writes.isEmpty && shownOpen(viewModel) == storedOpen)
        #expect(shownOpen(viewModel) == ["14:00", "15:00", "15:30", "16:30"])
    }

    /// The first of two quick taps fails: the second was computed over hours that never landed, so it is not
    /// sent, and the grid goes back to what is stored.
    @Test func aWriteQueuedBehindOneThatFailedIsNotSentAndTheGridShowsWhatIsStored() async {
        harness.open([HoursInterval("09:00", "12:00")])
        let viewModel = await harness.makeLoadedViewModel()

        repository.writeHold.isEnabled = true
        repository.failingWrites = [AppError.availabilityUpdateFailed]
        let first = Task { await viewModel.tapTuesday("10:00") }
        await settle(until: { repository.writeHold.isHolding })
        let second = Task { await viewModel.tapTuesday("11:00") }
        await drain()
        repository.writeHold.release()
        await first.value
        await second.value

        #expect(harness.presentedError == .availabilityUpdateFailed)
        #expect(repository.overrides.isEmpty, "nothing landed")
        #expect(shownOpen(viewModel) == storedOpen && !viewModel.isChanged(day: Harness.tuesdayColumn))
        #expect(viewModel.canToggleTuesday("10:00"), "and the grid takes taps again")

        await viewModel.tapTuesday("11:00")
        let split = [HoursInterval("09:00", "11:00"), HoursInterval("11:30", "12:00")]
        #expect(repository.overrides[Harness.tuesday] == split && shownOpen(viewModel) == storedOpen)
    }

    /// Every cell asks the model for the grid: it is built once per schedule, not once per cell.
    @Test func theGridIsBuiltOncePerScheduleHoweverManyCellsAsk() async {
        harness.open([HoursInterval("09:00", "12:00")])
        let viewModel = await harness.makeLoadedViewModel()
        let before = viewModel.gridBuilds

        for half in 12..<44 {
            for day in 0..<AppConfig.Coaches.weekLength {
                _ = viewModel.canToggle(day: day, row: ClockTime(minutes: half * AppConfig.Coaches.slotStepMinutes))
            }
        }
        #expect(viewModel.grid != nil && viewModel.gridBuilds == before + 1)

        await viewModel.tapTuesday("10:00")
        #expect(viewModel.tuesdayCell("10:00") == .closed && viewModel.gridBuilds == before + 2, "an edit is a new schedule")
    }

    /// A change that arrived while a write was out (a request just made) is not swallowed by the write's landing:
    /// the week is read again.
    @Test func aChangeThatArrivedWhileAWriteWasOutIsStillRead() async {
        harness.open([HoursInterval("09:00", "12:00")])
        let viewModel = await harness.makeLoadedViewModel()

        repository.writeHold.isEnabled = true
        let tap = Task { await viewModel.tapTuesday("10:00") }
        await settle(until: { repository.writeHold.isHolding })
        harness.coaching.changes.recordChange()
        repository.writeHold.release()
        await tap.value
        await viewModel.load()

        #expect(repository.weekReads.count == 2, "the landing did not mark the week current")
        #expect(shownOpen(viewModel) == storedOpen)
    }
}
