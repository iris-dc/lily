import Foundation
import Testing
@testable import lily

/// What the coach changed is drawn over the week's answer until its write has an outcome, so the grid shows what
/// is stored whatever the order reads and writes land in: across two weeks tapped in quick succession, behind a
/// write that failed, and when the read after a failed write fails too.
@MainActor
struct CoachingScheduleEditsTests {
    private typealias Harness = CoachingScheduleHarness
    private typealias Write = ScriptedScheduleRepository.HoursWrite

    private let harness = Harness()
    private var repository: ScriptedScheduleRepository { harness.repository }

    /// Tuesday of the week after the one the harness opens on.
    private static let nextTuesday = Harness.tuesday.adding(days: 7)
    private static let morning = [HoursInterval("09:00", "12:00")]
    private static let withoutTen = [HoursInterval("09:00", "10:00"), HoursInterval("10:30", "12:00")]

    private func isOpen(_ viewModel: CoachingScheduleViewModel, _ time: String) -> Bool {
        if case .open = viewModel.tuesdayCell(time) { return true }
        return false
    }

    /// Both Tuesdays open in the morning, both weeks read and kept, the first of them on screen.
    private func twoKeptWeeks() async -> CoachingScheduleViewModel {
        harness.open(Self.morning)
        repository.general[Self.nextTuesday] = Self.morning
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.showNextWeek()
        await viewModel.load()
        viewModel.showPreviousWeek()
        await viewModel.load()
        #expect(repository.weekReads.count == 2, "the premise: each week was read once")
        return viewModel
    }

    /// The first week's write is out; the coach moves to the second, whose read queues behind it, and taps there.
    private func tapBothWeeks(_ viewModel: CoachingScheduleViewModel) async -> [Task<Void, Never>] {
        repository.writeHold.isEnabled = true
        let first = Task { await viewModel.tapTuesday("10:00") }
        await settle(until: { repository.writeHold.isHolding })
        viewModel.showNextWeek()
        let shown = Task { await viewModel.load() }
        await drain()
        let second = Task { await viewModel.tapTuesday("10:00") }
        await drain()
        #expect(!isOpen(viewModel, "10:00") && repository.hoursWrites.count == 1, "drawn at the tap, sent in its turn")
        return [first, shown, second]
    }

    @Test func aTapOnAKeptWeekBehindAnotherWeeksWriteStaysOnTheGridOnceBothLanded() async {
        let viewModel = await twoKeptWeeks()
        let asked = await tapBothWeeks(viewModel)

        repository.writeHold.release()
        for task in asked { await task.value }

        #expect(repository.overrides == [Harness.tuesday: Self.withoutTen, Self.nextTuesday: Self.withoutTen])
        #expect(!isOpen(viewModel, "10:00") && isOpen(viewModel, "09:00"), "the grid shows what is stored")
        #expect(viewModel.isCurrent && viewModel.edits.edits.isEmpty)

        await viewModel.tapTuesday("11:00")
        let withoutBoth = [HoursInterval("09:00", "10:00"), HoursInterval("10:30", "11:00"), HoursInterval("11:30", "12:00")]
        #expect(repository.overrides[Self.nextTuesday] == withoutBoth, "the next tap is computed over the stored hours")
    }

    @Test func aWriteQueuedOnAnotherWeekBehindOneThatFailedIsTakenBack() async {
        let viewModel = await twoKeptWeeks()
        repository.failingWrites = [AppError.availabilityUpdateFailed]
        let asked = await tapBothWeeks(viewModel)

        repository.writeHold.release()
        for task in asked { await task.value }

        #expect(harness.presentedError == .availabilityUpdateFailed)
        #expect(harness.writes == [Write(day: Harness.tuesday, hours: Self.withoutTen)], "the second was not sent")
        #expect(repository.overrides.isEmpty && isOpen(viewModel, "10:00"), "and its half hour is open again, as stored")
        #expect(viewModel.isCurrent && viewModel.edits.edits.isEmpty && !viewModel.isChanged(day: Harness.tuesdayColumn))
    }

    /// Offline, the usual way a write fails: the read after it fails too. The grid shows the stored hours, takes
    /// no edit, and the next tap asks for the read the week is owed instead of doing nothing.
    @Test func aFailedWriteWhoseRereadFailsShowsTheStoredHoursAndTheNextTapAsksForTheRead() async {
        harness.open(Self.morning)
        let viewModel = await harness.makeLoadedViewModel()
        repository.writeError = AppError.network
        repository.scheduleError = AppError.network

        await viewModel.tapTuesday("10:00")

        #expect(harness.presentedError == .network && repository.overrides.isEmpty)
        #expect(isOpen(viewModel, "10:00") && !viewModel.isChanged(day: Harness.tuesdayColumn), "nothing painted stays")
        #expect(!viewModel.canToggleTuesday("10:00"), "the outcome is unknown until a read answers")

        repository.writeError = nil
        repository.scheduleError = nil
        let reads = repository.weekReads.count
        await viewModel.tapTuesday("10:00")
        await settle(until: { viewModel.canToggleTuesday("10:00") })
        #expect(repository.weekReads.count == reads + 1 && harness.writes.count == 1, "the tap asked for the read alone")
        #expect(isOpen(viewModel, "10:00"))

        await viewModel.tapTuesday("10:00")
        #expect(repository.overrides[Harness.tuesday] == Self.withoutTen && !isOpen(viewModel, "10:00"))
    }

    /// Tuesday with hours of its own in the afternoon over the general morning, which the store knows as a rule,
    /// so a reset draws the morning while it is out.
    private func overriddenTuesday() async -> CoachingScheduleViewModel {
        repository.stored = .fixture(id: TestFixtures.user.id, weeklyHours: [.fixture(days: [2], from: 9, to: 12)])
        await harness.store.loadIfStale(quietly: true)
        harness.open(Self.morning)
        repository.overrides[Harness.tuesday] = [HoursInterval("14:00", "16:00")]
        return await harness.makeLoadedViewModel()
    }

    /// The same for a reset: the general hours drawn meanwhile leave the grid when the reset did not land.
    @Test func aResetThatFailedWithItsRereadShowsTheHoursTheDateStillHas() async {
        let viewModel = await overriddenTuesday()
        repository.writeError = AppError.network
        repository.scheduleError = AppError.network

        await viewModel.resetDay(Harness.tuesdayColumn)

        #expect(isOpen(viewModel, "14:00") && !isOpen(viewModel, "09:00"), "the date keeps its own hours")
        #expect(viewModel.isChanged(day: Harness.tuesdayColumn) && viewModel.edits.edits.isEmpty)
    }

    /// A reset that landed is shown even when the read after it failed.
    @Test func aResetThatLandedIsDrawnThoughItsRereadFailed() async {
        let viewModel = await overriddenTuesday()
        repository.scheduleError = AppError.network

        await viewModel.resetDay(Harness.tuesdayColumn)

        #expect(repository.overrides.isEmpty)
        #expect(isOpen(viewModel, "09:00") && !isOpen(viewModel, "14:00") && !viewModel.isChanged(day: Harness.tuesdayColumn))
        #expect(!viewModel.canToggleTuesday("09:00"), "still owed the read that failed")
    }

    /// A date's override is written whole: a tap computed over hours a read then found changed is not sent.
    @Test func anEditWhoseHoursChangedBeforeItWasSentIsCalledOff() async {
        let viewModel = await twoKeptWeeks()
        let asked = await tapBothWeeks(viewModel)
        repository.general[Self.nextTuesday] = [HoursInterval("09:00", "13:00")]

        repository.writeHold.release()
        for task in asked { await task.value }

        #expect(harness.writes == [Write(day: Harness.tuesday, hours: Self.withoutTen)])
        #expect(isOpen(viewModel, "10:00") && isOpen(viewModel, "12:30"), "the grid shows the hours as they are now")
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "2026-12-15", "called off") == 1)
    }
}
